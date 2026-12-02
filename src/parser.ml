open Types

(* ----------------------------------------------------------------------------
 * Funcion: read_file_contents
 * Que hace: Lee todo el contenido de un archivo desde disco de forma segura
 *   y lo devuelve envuelto en `result` (`Ok contenido` o `Error (IoError ...)`).
 * Como lo hace: Abre el archivo con `open_in_bin`, lee su tamano mediante
 *   `in_channel_length`, extrae los bytes con `really_input_string`, cierra el
 *   canal con `close_in_noerr` y comprueba que el archivo no este vacio.
 *   Cualquier excepcion de sistema (`Sys_error` u otra) se captura y se
 *   transforma en `Error (IoError ...)`.
 * Por que esta hecha asi: Encapsular la lectura de archivos y capturar
 *   excepciones impide que un archivo inexistente, sin permisos, directorio o
 *   vacio provoque un crash en el programa.
 * Para que sirve: Cargar desde disco la descripcion JSON de la Maquina de
 *   Turing antes de analizar su sintaxis.
 * ---------------------------------------------------------------------------- *)
let read_file_contents (path : string) : (string, app_error) result =
  try
    (* Comprobamos si la ruta corresponde a un directorio para dar un error claro *)
    if Sys.file_exists path && Sys.is_directory path then
      Error (IoError ("La ruta '" ^ path ^ "' es un directorio, no un archivo"))
    else
      (* Abrimos el archivo en modo binario para evitar alteraciones de saltos *)
      let ic = open_in_bin path in
      let length = in_channel_length ic in
      let content =
        try really_input_string ic length
        with exn ->
          close_in_noerr ic;
          raise exn
      in
      close_in_noerr ic;
      (* Rechazamos archivos vacios o formados solo por espacios/saltos *)
      if String.trim content = "" then
        Error (IoError ("El archivo '" ^ path ^ "' esta vacio"))
      else Ok content
  with
  | Sys_error msg ->
      Error (IoError ("No se pudo leer '" ^ path ^ "': " ^ msg))
  | exn ->
      Error
        (IoError
           ("Error inesperado al leer '" ^ path ^ "': " ^ Printexc.to_string exn))

(* ----------------------------------------------------------------------------
 * Funcion: parse_json_string
 * Que hace: Parsea una cadena de texto JSON usando `Yojson.Basic.from_string`
 *   y devuelve `Ok json` o `Error (ParseError ...)` sin lanzar excepciones.
 * Como lo hace: Invoca `Yojson.Basic.from_string` dentro de un `try ... with`
 *   capturando `Yojson.Json_error` o cualquier otra excepcion de parseo y
 *   convirtiendola en `ParseError`.
 * Por que esta hecha asi: Delega el analisis sintactico JSON a una libreria
 *   estandar del ecosistema OCaml (`yojson`), pero aisla sus excepciones para
 *   garantizar el requisito de nunca crashear ante JSON mal formados.
 * Para que sirve: Convertir el texto leido del archivo en un arbol JSON
 *   estructurado listo para validar sus campos.
 * ---------------------------------------------------------------------------- *)
let parse_json_string (raw_json : string) : (Yojson.Basic.t, app_error) result =
  try Ok (Yojson.Basic.from_string raw_json) with
  | Yojson.Json_error msg ->
      Error (ParseError ("JSON mal formado: " ^ msg))
  | exn ->
      Error (ParseError ("Error al parsear JSON: " ^ Printexc.to_string exn))

(* ----------------------------------------------------------------------------
 * Funcion: lookup_field
 * Que hace: Busca de forma funcional la clave `key` dentro de una lista de
 *   pares `(clave, valor_json)` de un objeto JSON.
 * Como lo hace: Usa `List.assoc_opt key assoc_list`, devolviendo `Some v` si
 *   la clave existe o `None` si falta.
 * Por que esta hecha asi: Evita excepciones `Not_found` y permite comprobar
 *   de forma limpia si cada campo obligatorio del JSON esta presente.
 * Para que sirve: Extraer cada campo (`name`, `alphabet`, `blank`, `states`,
 *   `initial`, `finals`, `transitions`) del objeto raiz o de cada transicion.
 * ---------------------------------------------------------------------------- *)
let lookup_field (assoc_list : (string * Yojson.Basic.t) list) (key : string) :
    Yojson.Basic.t option =
  List.assoc_opt key assoc_list

(* ----------------------------------------------------------------------------
 * Funcion: extract_string_field
 * Que hace: Obtiene y valida que el campo `key` exista en `assoc_list` y sea
 *   de tipo cadena JSON (`String`).
 * Como lo hace: Busca `key` con `lookup_field` y aplica `match` sobre el
 *   resultado y su constructor JSON.
 * Por que esta hecha asi: Centraliza la extraccion tipada de campos de texto,
 *   produciendo mensajes de error claros tanto si falta el campo como si tiene
 *   un tipo incorrecto (numero, booleano, lista, nulo, etc.).
 * Para que sirve: Leer campos de texto como `name`, `blank`, `initial`,
 *   `read`, `to_state`, `write` y `action`.
 * ---------------------------------------------------------------------------- *)
let extract_string_field (assoc_list : (string * Yojson.Basic.t) list)
    (key : string) : (string, app_error) result =
  match lookup_field assoc_list key with
  | None ->
      Error (ValidationError ("Falta el campo obligatorio '" ^ key ^ "'"))
  | Some (`String s) -> Ok s
  | Some _ ->
      Error
        (ValidationError
           ("El campo '" ^ key ^ "' debe ser una cadena de texto"))

(* ----------------------------------------------------------------------------
 * Funcion: extract_string_list_field
 * Que hace: Obtiene y valida que el campo `key` exista en `assoc_list`, sea
 *   una lista JSON (`List`) y que todos sus elementos sean cadenas (`String`).
 * Como lo hace: Comprueba primero la presencia y tipo `List` del campo; luego
 *   recorre los elementos con `List.fold_left` acumulando una lista de
 *   cadenas en `result`, deteniendose con error si algun elemento no es texto.
 * Por que esta hecha asi: Recorre de forma funcional e inmutable sin
 *   mutaciones, garantizando que listas como `alphabet`, `states` y `finals`
 *   contengan unicamente cadenas validas.
 * Para que sirve: Extraer y prevalidar listas de cadenas del JSON antes de
 *   comprobar sus reglas semanticas.
 * ---------------------------------------------------------------------------- *)
let extract_string_list_field (assoc_list : (string * Yojson.Basic.t) list)
    (key : string) : (string list, app_error) result =
  match lookup_field assoc_list key with
  | None ->
      Error (ValidationError ("Falta el campo obligatorio '" ^ key ^ "'"))
  | Some (`List items) ->
      (* Acumulamos los elementos validados en orden inverso y luego invertimos *)
      let step_acc acc item =
        match (acc, item) with
        | Error _ as err, _ -> err
        | Ok valid_items, `String s -> Ok (s :: valid_items)
        | Ok _, _ ->
            Error
              (ValidationError
                 ("Todos los elementos de '" ^ key
                ^ "' deben ser cadenas de texto"))
      in
      let folded = List.fold_left step_acc (Ok []) items in
      Result.map List.rev folded
  | Some _ ->
      Error
        (ValidationError ("El campo '" ^ key ^ "' debe ser una lista JSON"))

(* ----------------------------------------------------------------------------
 * Funcion: parse_single_char_symbol
 * Que hace: Convierte una cadena de texto en un `char` comprobando que su
 *   longitud sea estrictamente igual a 1.
 * Como lo hace: Verifica `String.length s = 1`; si se cumple, extrae `s.[0]`
 *   envuelto en `Ok`; si no, devuelve `Error (ValidationError ...)`.
 * Por que esta hecha asi: Cumple explicitamente la regla de que cada simbolo
 *   del alfabeto (y el caracter en blanco o de transicion) sea una cadena de
 *   longitud 1, evitando caracteres vacios o cadenas largas camufladas.
 * Para que sirve: Validar simbolos de `alphabet`, `blank`, `read` y `write`.
 * ---------------------------------------------------------------------------- *)
let parse_single_char_symbol (context_label : string) (raw_sym : string) :
    (char, app_error) result =
  if String.length raw_sym = 1 then Ok raw_sym.[0]
  else
    Error
      (ValidationError
         (context_label ^ " '" ^ raw_sym
        ^ "' debe tener una longitud exacta de 1 caracter"))

(* ----------------------------------------------------------------------------
 * Funcion: validate_alphabet
 * Que hace: Valida la lista de cadenas del alfabeto, convirtiendo cada una en
 *   `char` de longitud 1, comprobando que no este vacia ni tenga duplicados y
 *   verificando que `blank` forme parte de ese alfabeto.
 * Como lo hace: Transforma cada cadena con `parse_single_char_symbol` y
 *   `List.fold_left`, comprueba duplicados con `List.exists` y verifica que
 *   `blank` este contenido en la lista resultante.
 * Por que esta hecha asi: Garantiza que el alfabeto sea un conjunto coherente
 *   de caracteres unicos y que el simbolo en blanco este debidamente declarado
 *   dentro del alfabeto de la maquina.
 * Para que sirve: Construir y validar el alfabeto (`char list`) de la
 *   `turing_machine`.
 * ---------------------------------------------------------------------------- *)
let validate_alphabet (raw_alphabet : string list) (blank : char) :
    (char list, app_error) result =
  if raw_alphabet = [] then
    Error (ValidationError "El campo 'alphabet' no puede estar vacio")
  else
    let add_char acc raw_c =
      match acc with
      | Error _ as err -> err
      | Ok valid_chars -> (
          match parse_single_char_symbol "El simbolo del alfabeto" raw_c with
          | Error _ as err -> err
          | Ok c ->
              if List.exists (fun existing -> existing = c) valid_chars then
                Error
                  (ValidationError
                     ("Simbolo duplicado en 'alphabet': '" ^ raw_c ^ "'"))
              else Ok (c :: valid_chars))
    in
    match List.fold_left add_char (Ok []) raw_alphabet with
    | Error _ as err -> err
    | Ok rev_chars ->
        let alphabet = List.rev rev_chars in
        (* El caracter blanco debe pertenecer obligatoriamente al alfabeto *)
        if List.exists (fun c -> c = blank) alphabet then Ok alphabet
        else
          Error
            (ValidationError
               ("El caracter 'blank' ('" ^ String.make 1 blank
              ^ "') debe formar parte de 'alphabet'"))

(* ----------------------------------------------------------------------------
 * Funcion: validate_states
 * Que hace: Valida que la lista de estados no este vacia, no contenga
 *   nombres vacios ni duplicados, que `initial` pertenezca a `states` y que
 *   `finals` sea un subconjunto valido de `states`.
 * Como lo hace: Usa `List.fold_left` y `List.exists` para comprobar nombres
 *   no vacios, ausencia de duplicados, pertenencia de `initial` y pertenencia
 *   de cada estado final dentro de `states`.
 * Por que esta hecha asi: Valida las reglas estructurales de los estados en
 *   funciones puras antes de simular, evitando estados iniciales o finales
 *   inexistentes o repetidos.
 * Para que sirve: Asegurar la coherencia del conjunto de estados de la
 *   Maquina de Turing.
 * ---------------------------------------------------------------------------- *)
let validate_states (states : string list) (initial : string)
    (finals : string list) : (string list, app_error) result =
  let has_state st_list target = List.exists (fun s -> s = target) st_list in
  let check_state acc st =
    match acc with
    | Error _ as err -> err
    | Ok seen ->
        if String.trim st = "" then
          Error (ValidationError "Los nombres de estado no pueden estar vacios")
        else if has_state seen st then
          Error (ValidationError ("Estado duplicado en 'states': '" ^ st ^ "'"))
        else Ok (st :: seen)
  in
  match List.fold_left check_state (Ok []) states with
  | Error _ as err -> err
  | Ok [] -> Error (ValidationError "El campo 'states' no puede estar vacio")
  | Ok _ ->
      if not (has_state states initial) then
        Error
          (ValidationError
             ("El estado inicial '" ^ initial
            ^ "' no pertenece a la lista 'states'"))
      else
        let check_final acc fin_st =
          match acc with
          | Error _ as err -> err
          | Ok () ->
              if has_state states fin_st then Ok ()
              else
                Error
                  (ValidationError
                     ("El estado final '" ^ fin_st
                    ^ "' no pertenece a la lista 'states'"))
        in
        let final_check = List.fold_left check_final (Ok ()) finals in
        Result.map (fun () -> states) final_check

(* ----------------------------------------------------------------------------
 * Funcion: parse_transition_item
 * Que hace: Valida y construye una `transition` a partir de un objeto JSON
 *   individual con claves `read`, `to_state`, `write` y `action`.
 * Como lo hace: Extrae cada campo tipado, comprueba que `read` y `write` sean
 *   caracteres de 1 byte pertenecientes a `alphabet`, que `to_state` pertenezca
 *   a `states`, que `action` sea `LEFT` o `RIGHT`, y que no haya dos reglas
 *   con el mismo `read` dentro del mismo estado.
 * Por que esta hecha asi: Asegura que cada transicion sea determinista y
 *   respete el alfabeto y los estados declarados en la maquina.
 * Para que sirve: Construir cada regla de transicion de forma segura.
 * ---------------------------------------------------------------------------- *)
let parse_transition_item (alphabet : char list) (states : string list)
    (already_read : char list) (json_item : Yojson.Basic.t) :
    (transition, app_error) result =
  let in_alphabet c = List.exists (fun a -> a = c) alphabet in
  let in_states s = List.exists (fun st -> st = s) states in
  match json_item with
  | `Assoc fields -> (
      match
        ( extract_string_field fields "read",
          extract_string_field fields "to_state",
          extract_string_field fields "write",
          extract_string_field fields "action" )
      with
      | Error err, _, _, _ | _, Error err, _, _ | _, _, Error err, _
      | _, _, _, Error err ->
          Error err
      | Ok raw_read, Ok to_state, Ok raw_write, Ok raw_action -> (
          match
            ( parse_single_char_symbol "El campo 'read'" raw_read,
              parse_single_char_symbol "El campo 'write'" raw_write )
          with
          | Error err, _ | _, Error err -> Error err
          | Ok read_c, Ok write_c -> (
              match direction_of_string raw_action with
              | Error msg -> Error (ValidationError msg)
              | Ok action_dir ->
                  if not (in_alphabet read_c) then
                    Error
                      (ValidationError
                         ("El caracter 'read' ('" ^ raw_read
                        ^ "') no pertenece a 'alphabet'"))
                  else if not (in_alphabet write_c) then
                    Error
                      (ValidationError
                         ("El caracter 'write' ('" ^ raw_write
                        ^ "') no pertenece a 'alphabet'"))
                  else if not (in_states to_state) then
                    Error
                      (ValidationError
                         ("El estado destino 'to_state' ('" ^ to_state
                        ^ "') no pertenece a 'states'"))
                  else if List.exists (fun r -> r = read_c) already_read then
                    Error
                      (ValidationError
                         ("Transicion duplicada para el caracter '" ^ raw_read
                        ^ "'"))
                  else
                    Ok
                      {
                        read = read_c;
                        to_state;
                        write = write_c;
                        action = action_dir;
                      })))
  | _ ->
      Error
        (ValidationError
           "Cada elemento de una lista de transiciones debe ser un objeto JSON")

(* ----------------------------------------------------------------------------
 * Funcion: validate_transitions
 * Que hace: Valida la seccion `transitions` completa del JSON, comprobando
 *   que sea un objeto JSON cuyas claves correspondan a estados validos de
 *   `states` y cuyos valores sean listas de transiciones validas.
 * Como lo hace: Verifica que el nodo sea `Assoc`, comprueba que cada clave
 *   pertenezca a `states` y no este repetida, y valida cada regla de su lista
 *   acumulando los simbolos `read` ya vistos en ese estado.
 * Por que esta hecha asi: Evita transiciones huérfanas asociadas a estados no
 *   declarados o duplicados y garantiza transiciones coherentes por estado.
 * Para que sirve: Construir la tabla `state_transitions list` de la
 *   `turing_machine`.
 * ---------------------------------------------------------------------------- *)
let validate_transitions (alphabet : char list) (states : string list)
    (transitions_json : Yojson.Basic.t) :
    (state_transitions list, app_error) result =
  let in_states s = List.exists (fun st -> st = s) states in
  match transitions_json with
  | `Assoc entries ->
      let fold_entry acc (st_name, rules_json) =
        match acc with
        | Error _ as err -> err
        | Ok (seen_states, parsed_entries) ->
            if not (in_states st_name) then
              Error
                (ValidationError
                   ("La clave en 'transitions' ('" ^ st_name
                  ^ "') no pertenece a 'states'"))
            else if List.exists (fun s -> s = st_name) seen_states then
              Error
                (ValidationError
                   ("Estado duplicado en 'transitions': '" ^ st_name ^ "'"))
            else (
              match rules_json with
              | `List raw_rules ->
                  let fold_rule rule_acc item =
                    match rule_acc with
                    | Error _ as err -> err
                    | Ok (seen_reads, rev_rules) -> (
                        match
                          parse_transition_item alphabet states seen_reads
                            item
                        with
                        | Error _ as err -> err
                        | Ok tr -> Ok (tr.read :: seen_reads, tr :: rev_rules))
                  in
                  (match List.fold_left fold_rule (Ok ([], [])) raw_rules with
                  | Error _ as err -> err
                  | Ok (_, rev_rules) ->
                      let entry =
                        { state_name = st_name; rules = List.rev rev_rules }
                      in
                      Ok (st_name :: seen_states, entry :: parsed_entries))
              | _ ->
                  Error
                    (ValidationError
                       ("Las transiciones del estado '" ^ st_name
                      ^ "' deben ser una lista JSON")))
      in
      (match List.fold_left fold_entry (Ok ([], [])) entries with
      | Error _ as err -> err
      | Ok (_, rev_entries) -> Ok (List.rev rev_entries))
  | _ ->
      Error
        (ValidationError "El campo 'transitions' debe ser un objeto JSON")

(* ----------------------------------------------------------------------------
 * Funcion: machine_of_json
 * Que hace: Transforma y valida un valor JSON ya parseado en una estructura
 *   `turing_machine` completa y segura.
 * Como lo hace: Comprueba que la raiz sea un objeto (`Assoc`), extrae y
 *   valida `name`, `blank`, `alphabet`, `states`, `initial`, `finals` y
 *   `transitions` encadenando resultados con `Result.bind` / `match`.
 * Por que esta hecha asi: Centraliza toda la validacion semantica de la
 *   descripcion de la maquina en un punto claro y composable.
 * Para que sirve: Obtener una `turing_machine` lista para validar el `input`
 *   y simularse.
 * ---------------------------------------------------------------------------- *)
let machine_of_json (json : Yojson.Basic.t) : (turing_machine, app_error) result =
  match json with
  | `Assoc root_fields -> (
      match
        ( extract_string_field root_fields "name",
          extract_string_field root_fields "blank",
          extract_string_list_field root_fields "alphabet",
          extract_string_list_field root_fields "states",
          extract_string_field root_fields "initial",
          extract_string_list_field root_fields "finals",
          lookup_field root_fields "transitions" )
      with
      | Error err, _, _, _, _, _, _
      | _, Error err, _, _, _, _, _
      | _, _, Error err, _, _, _, _
      | _, _, _, Error err, _, _, _
      | _, _, _, _, Error err, _, _
      | _, _, _, _, _, Error err, _ ->
          Error err
      | _, _, _, _, _, _, None ->
          Error
            (ValidationError "Falta el campo obligatorio 'transitions'")
      | ( Ok name,
          Ok raw_blank,
          Ok raw_alphabet,
          Ok raw_states,
          Ok initial,
          Ok finals,
          Some transitions_json ) ->
          if String.trim name = "" then
            Error
              (ValidationError "El campo 'name' no puede estar vacio")
          else (
            match parse_single_char_symbol "El campo 'blank'" raw_blank with
            | Error err -> Error err
            | Ok blank -> (
                match validate_alphabet raw_alphabet blank with
                | Error _ as err -> err
                | Ok alphabet -> (
                    match validate_states raw_states initial finals with
                    | Error _ as err -> err
                    | Ok states -> (
                        match
                          validate_transitions alphabet states transitions_json
                        with
                        | Error _ as err -> err
                        | Ok transitions ->
                            Ok
                              {
                                name;
                                alphabet;
                                blank;
                                states;
                                initial;
                                finals;
                                transitions;
                              })))))
  | _ ->
      Error
        (ValidationError
           "La raiz de la descripcion JSON debe ser un objeto")

(* ----------------------------------------------------------------------------
 * Funcion: validate_input
 * Que hace: Valida que la cadena de entrada (`input`) para una maquina dada
 *   no contenga el caracter `blank` y que todos sus caracteres pertenezcan al
 *   `alphabet` de la maquina.
 * Como lo hace: Convierte `input` en lista de caracteres y usa `List.fold_left`
 *   para verificar que cada caracter sea distinto de `machine.blank` y exista en
 *   `machine.alphabet`.
 * Por que esta hecha asi: Aplica de forma estricta la regla de que `blank`
 *   no puede formar parte de la entrada y que todo simbolo de entrada debe ser
 *   reconocible en el alfabeto de la maquina.
 * Para que sirve: Rechazar entradas invalidas antes de iniciar la simulacion.
 * ---------------------------------------------------------------------------- *)
let validate_input (machine : turing_machine) (input : string) :
    (string, app_error) result =
  let chars = List.of_seq (String.to_seq input) in
  let in_alphabet c = List.exists (fun a -> a = c) machine.alphabet in
  let check_char acc c =
    match acc with
    | Error _ as err -> err
    | Ok () ->
        if c = machine.blank then
          Error
            (ValidationError
               "La cadena de entrada no puede contener el caracter 'blank'")
        else if not (in_alphabet c) then
          Error
            (ValidationError
               ("El caracter '" ^ String.make 1 c
              ^ "' de la entrada no pertenece al alfabeto de la maquina"))
        else Ok ()
  in
  Result.map (fun () -> input) (List.fold_left check_char (Ok ()) chars)

(* ----------------------------------------------------------------------------
 * Funcion: load_and_validate
 * Que hace: Coordina la lectura de un archivo JSON, su parseo sintactico, su
 *   validacion semantica como maquina de Turing y la validacion de la cadena
 *   de entrada en un solo flujo funcional.
 * Como lo hace: Encadena `read_file_contents`, `parse_json_string`,
 *   `machine_of_json` y `validate_input` mediante `Result.bind`, devolviendo
 *   un par `(turing_machine * string)` si todo es valido o el primer
 *   `app_error` encontrado.
 * Por que esta hecha asi: `Result.bind` permite encadenar pasos que pueden
 *   fallar de forma limpia, declarativa y sin piramides de `match` anidadas.
 * Para que sirve: Proveer a la aplicacion una unica puerta de entrada segura
 *   para cargar y validar maquina e input antes de simular.
 * ---------------------------------------------------------------------------- *)
let load_and_validate (json_path : string) (input : string) :
    (turing_machine * string, app_error) result =
  Result.bind (read_file_contents json_path) (fun raw_json ->
      Result.bind (parse_json_string raw_json) (fun json_ast ->
          Result.bind (machine_of_json json_ast) (fun machine ->
              Result.map
                (fun valid_input -> (machine, valid_input))
                (validate_input machine input))))