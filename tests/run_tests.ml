open Types
open Tape
open Machine
open Complexity
open Parser
open Formatter

(* ----------------------------------------------------------------------------
 * Secuencia de colores ANSI y separador visual para la guia interactiva
 * ---------------------------------------------------------------------------- *)
let c_reset = "\027[0m"
let c_bold = "\027[1m"
let c_cyan = "\027[36m"
let c_green = "\027[32m"
let c_yellow = "\027[33m"
let c_blue = "\027[34m"
let c_magenta = "\027[35m"
let c_red = "\027[31m"

let total_steps = 5

let step_divider =
  "\n\n| -------------------------------------------------------------------- |\n\n"

(* ----------------------------------------------------------------------------
 * Funcion: wait_for_enter
 * Que hace: Pausa la ejecucion de la guia interactiva hasta que el evaluador
 *   pulse Intro, y a continuacion imprime el separador visual con dos saltos
 *   de linea antes y despues de la barra separadora.
 * Como lo hace: Escribe el aviso con `print_string`, vacia el bufer de `stdout`
 *   con `flush`, lee una linea con `read_line ()` capturando `End_of_file`
 *   si se redirige la entrada, e imprime `step_divider`.
 * Por que esta hecha asi: Permite avanzar con calma durante la defensa,
 *   comentar cada punto y ejecutar pruebas manuales sin que se pierda texto.
 * Para que sirve: Dar ritmo interactivo y separar visualmente cada paso.
 * ---------------------------------------------------------------------------- *)
let wait_for_enter () : unit =
  let () =
    print_string
      (c_yellow ^ "\n⏎ Pulsa Intro para continuar..." ^ c_reset)
  in
  let () = flush stdout in
  let () =
    try ignore (read_line ()) with End_of_file -> ()
  in
  print_string step_divider

(* ----------------------------------------------------------------------------
 * Funcion: print_step_header
 * Que hace: Imprime una ficha completa para el paso `step_num` de `total_steps`
 *   con su titulo, que se comprueba, como se realiza, contexto conceptual o
 *   analogia cotidiana, resultado esperado, comando manual sugerido y
 *   explicacion detallada de dicho comando.
 * Como lo hace: Muestra cada campo etiquetado con colores ANSI y emojis
 *   mediante `print_endline` de forma pura.
 * Por que esta hecha asi: Estandariza la informacion clave antes de ejecutar
 *   cada bloque para que la evaluacion sea transparente y didactica.
 * Para que sirve: Guiar paso a paso al evaluador durante la auditoria.
 * ---------------------------------------------------------------------------- *)
let print_step_header ~(step_num : int) ~(title : string) ~(what : string)
    ~(how : string) ~(context_note : string) ~(expected : string)
    ~(manual_cmd : string) ~(cmd_detail : string) : unit =
  let progress =
    "[Paso " ^ string_of_int step_num ^ " de " ^ string_of_int total_steps ^ "]"
  in
  print_endline
    (c_bold ^ c_cyan ^ "▶ " ^ progress ^ " · " ^ title ^ c_reset);
  print_endline (c_blue ^ "  📌 Que se comprueba: " ^ c_reset ^ what);
  print_endline (c_blue ^ "  ⚙️  Como se realiza: " ^ c_reset ^ how);
  print_endline
    (c_cyan ^ "  💡 Conceptos y analogia: " ^ c_reset ^ context_note);
  print_endline (c_green ^ "  🎯 Resultado esperado: " ^ c_reset ^ expected);
  print_endline
    (c_magenta ^ "  🧪 Prueba manual sugerida: " ^ c_reset ^ c_bold ^ manual_cmd
   ^ c_reset);
  print_endline (c_yellow ^ "  📖 Detalle del comando: " ^ c_reset ^ cmd_detail)

(* ----------------------------------------------------------------------------
 * Funcion: print_check_report
 * Que hace: Imprime un informe detallado de las subpruebas ejecutadas en un
 *   paso, explicando por que cada caso correcto es valido o que fallo se ha
 *   producido si algo no coincide.
 * Como lo hace: Recorre una lista de pares `(etiqueta, explicacion_y_resultado)`
 *   con `List.iter` sin mutar estado.
 * Por que esta hecha asi: Evita respuestas genericas y ofrece trazabilidad
 *   exacta de cada verificacion durante la defensa.
 * Para que sirve: Justificar el resultado de cada comprobacion ante el
 *   evaluador.
 * ---------------------------------------------------------------------------- *)
let print_check_report ~(passed : bool) ~(summary_ok : string)
    ~(summary_err : string) ~(items : (string * string) list) : unit =
  if passed then (
    print_endline (c_green ^ "  ✅ Correcto: " ^ summary_ok ^ c_reset);
    List.iter
      (fun (label, reason) ->
        print_endline
          (c_green ^ "     • [" ^ label ^ "] " ^ c_reset ^ reason))
      items)
  else (
    print_endline (c_red ^ "  ❌ Resultado incorrecto: " ^ summary_err ^ c_reset);
    List.iter
      (fun (label, reason) ->
        print_endline
          (c_red ^ "     • [" ^ label ^ "] " ^ c_reset ^ reason))
      items)

(* ----------------------------------------------------------------------------
 * Funcion: make_temp_file
 * Que hace: Crea un archivo temporal con el contenido `raw_text` y devuelve
 *   su ruta para probar casos de lectura, formato o validacion sin ensuciar
 *   el repositorio.
 * Como lo hace: Solicita una ruta temporal con `Filename.temp_file`, escribe
 *   el contenido en binario con `open_out_bin` y `output_string`, y cierra el
 *   canal.
 * Por que esta hecha asi: Permite reproducir ficheros vacios, corruptos o con
 *   errores semanticos de forma aislada y determinista.
 * Para que sirve: Probar `read_file_contents`, parseo y `load_and_validate`.
 * ---------------------------------------------------------------------------- *)
let make_temp_file (prefix : string) (raw_text : string) : string =
  let path = Filename.temp_file prefix ".json" in
  let oc = open_out_bin path in
  let () = output_string oc raw_text in
  let () = close_out oc in
  path

(* ----------------------------------------------------------------------------
 * Funcion: remove_temp_file
 * Que hace: Elimina un archivo temporal si existe para mantener el entorno
 *   limpio tras cada prueba.
 * Como lo hace: Comprueba `Sys.file_exists path` y llama a `Sys.remove path`
 *   ignorando errores de borrado.
 * Por que esta hecha asi: Evita dejar archivos temporales acumulados tras
 *   ejecutar la bateria de pruebas.
 * Para que sirve: Limpieza ordenada de recursos temporales.
 * ---------------------------------------------------------------------------- *)
let remove_temp_file (path : string) : unit =
  try
    if Sys.file_exists path then Sys.remove path
  with _ -> ()

(* ----------------------------------------------------------------------------
 * Funcion: last_tape_string
 * Que hace: Obtiene la representacion textual (`tape_to_string`) de la cinta
 *   final de un historial de configuraciones no vacio.
 * Como lo hace: Invierte `history` con `List.rev` para tomar la ultima
 *   configuracion y aplica `tape_to_string`.
 * Por que esta hecha asi: Reutiliza las funciones puras del motor y de `Tape`.
 * Para que sirve: Comprobar el estado final de la cinta en las maquinas.
 * ---------------------------------------------------------------------------- *)
let last_tape_string (history : configuration list) : string =
  match List.rev history with
  | [] -> ""
  | last_cfg :: _ -> tape_to_string last_cfg.tape

(* ----------------------------------------------------------------------------
 * Funcion: string_contains
 * Que hace: Comprueba si `sub` aparece como subcadena dentro de `s`.
 * Como lo hace: Genera los indices validos con `List.init` y comprueba con
 *   `List.exists` y `String.sub`.
 * Por que esta hecha asi: Evita excepciones y facilita verificar marcas `'y'`
 *   o `'n'` en la cinta final.
 * Para que sirve: Validar las marcas de decision exigidas por el enunciado.
 * ---------------------------------------------------------------------------- *)
let string_contains (s : string) (sub : string) : bool =
  let len_s = String.length s in
  let len_sub = String.length sub in
  if len_sub = 0 then true
  else if len_sub > len_s then false
  else
    let indices = List.init (len_s - len_sub + 1) (fun i -> i) in
    List.exists (fun i -> String.sub s i len_sub = sub) indices

(* ----------------------------------------------------------------------------
 * Funcion: assert_true
 * Que hace: Convierte una condicion booleana en `Ok ()` o `Error mensaje`.
 * Como lo hace: Evalua `cond` con `if ... then Ok () else Error ...`.
 * Por que esta hecha asi: Mantiene la composicion funcional basada en `result`.
 * Para que sirve: Verificar cada asercion de forma limpia.
 * ---------------------------------------------------------------------------- *)
let assert_true (label : string) (cond : bool) : (unit, string) result =
  if cond then Ok () else Error ("Fallo en prueba: " ^ label)

(* ----------------------------------------------------------------------------
 * Funcion: run_all_checks
 * Que hace: Evalua secuencialmente una lista de resultados `(unit, string) result`
 *   deteniendose en el primer error.
 * Como lo hace: Usa `List.fold_left` propagando cualquier `Error`.
 * Por que esta hecha asi: Permite encadenar multiples aserciones sin bucles
 *   imperativos.
 * Para que sirve: Ejecutar grupos de pruebas de forma determinista.
 * ---------------------------------------------------------------------------- *)
let run_all_checks (checks : (unit, string) result list) : (unit, string) result =
  List.fold_left
    (fun acc item ->
      match (acc, item) with
      | Error _ as err, _ -> err
      | Ok (), Error err -> Error err
      | Ok (), Ok () -> Ok ())
    (Ok ()) checks

(* ----------------------------------------------------------------------------
 * Funcion: build_toplevel_terminator
 * Que hace: Construye en tiempo de ejecucion la secuencia de dos puntos y
 *   coma consecutivos sin escribirla como literal directo en este archivo.
 * Como lo hace: Concatena dos caracteres `';'` creados con `String.make 1 ';'`.
 * Por que esta hecha asi: Permite comprobar la ausencia del terminador de
 *   interprete interactivo en los archivos fuente sin crear falsos positivos
 *   en el propio codigo de pruebas.
 * Para que sirve: Auditar el cumplimiento de la regla del enunciado sobre el
 *   cierre de expresiones en archivos entregados.
 * ---------------------------------------------------------------------------- *)
let build_toplevel_terminator () : string =
  let sc = String.make 1 ';' in
  sc ^ sc

(* ----------------------------------------------------------------------------
 * Funcion: step_check_no_toplevel_terminator
 * Que hace: Comprueba que ningun archivo fuente `.ml` o `.mli` en `src/` o
 *   `tests/` use dos puntos y coma consecutivos como terminador de sentencia.
 * Como lo hace: Ejecuta `grep -rnE --include="*.ml" --include="*.mli"` con
 *   el patron de cierre al inicio o final de linea sobre `src/` y `tests/`.
 * Por que esta hecha asi: En el interprete interactivo se usan dos puntos y
 *   coma consecutivos para evaluar una frase, pero en codigo compilado son
 *   innecesarios y el enunciado prohibe dejarlos en los archivos entregados
 *   (como dejar marcas de tiza en la pizarra una vez terminado el dibujo).
 * Para que sirve: Verificar una regla generica clave del enunciado.
 * ---------------------------------------------------------------------------- *)
let step_check_no_toplevel_terminator () : (unit, string) result =
  let term = build_toplevel_terminator () in
  let regex = "^[[:space:]]*" ^ term ^ "|" ^ term ^ "[[:space:]]*$" in
  let grep_cmd =
    "grep -rnE --include=\"*.ml\" --include=\"*.mli\" \"" ^ regex
    ^ "\" src/ tests/ >/dev/null 2>&1"
  in
  let manual_cmd =
    "grep -rnE --include=\"*.ml\" --include=\"*.mli\" \"" ^ regex
    ^ "\" src/ tests/"
  in
  let cmd_detail =
    "Que hace: busca dos puntos y coma consecutivos al principio o final de "
    ^ "linea dentro de los archivos de codigo fuente OCaml. Como: '-r' "
    ^ "recorre carpetas, '-n' muestra el numero de linea, '-E' activa "
    ^ "expresiones regulares extendidas y '--include' limita la busqueda a "
    ^ "archivos .ml y .mli para no leer binarios compilados. Por que: "
    ^ "demuestra de forma objetiva que el codigo compila limpia y "
    ^ "funcionalmente sin depender del terminador de sesion interactiva."
  in
  let () =
    print_step_header ~step_num:1
      ~title:"Ausencia del terminador de interprete en archivos fuente"
      ~what:
        "Que no aparezcan dos puntos y coma consecutivos cerrando lineas o sentencias en los archivos .ml o .mli de src/ ni tests/."
      ~how:
        "Se lanza grep sobre los archivos fuente .ml y .mli de src/ y tests/ comprobando que no haya coincidencias."
      ~context_note:
        "Imagina una pizarra donde haces calculos provisionales con marcas de tiza: al entregar el trabajo limpio borras las marcas sobrantes porque el compilador ya delimita las definiciones por si solo."
      ~expected:
        "Cero coincidencias en archivos fuente (codigo de salida de grep distinto de 0)."
      ~manual_cmd ~cmd_detail
  in
  let no_matches = Sys.command grep_cmd <> 0 in
  let res = assert_true "no_toplevel_terminator_in_sources" no_matches in
  let details =
    [
      ( "src/*.ml",
        "Ningun modulo del nucleo funcional depende del cierre de sesion interactiva."
      );
      ( "tests/*.ml",
        "La propia bateria de pruebas respeta la misma convencion limpia de codigo compilado."
      );
    ]
  in
  let () =
    print_check_report
      ~passed:(Result.is_ok res)
      ~summary_ok:
        "No se hallaron cierres de interprete en los archivos fuente .ml/.mli."
      ~summary_err:
        "Se detectaron dos puntos y coma consecutivos actuando como cierre en algun archivo fuente."
      ~items:details
  in
  let () = wait_for_enter () in
  res

(* ----------------------------------------------------------------------------
 * Funcion: step_modules_guide
 * Que hace: Explica el proposito de cada modulo del proyecto (`types`,
 *   `tape`, `machine`, `complexity`, `parser`, `formatter`, `main`) y aclara
 *   que es la CLI (interfaz de linea de comandos) con ejemplos cotidianos.
 * Como lo hace: Muestra la funcion de cada archivo de `src/`, el flujo entre
 *   ellos y una explicacion clara de la CLI, esperando Intro para avanzar.
 * Por que esta hecha asi: Facilita defender la arquitectura modular en la
 *   evaluacion mostrando como cada pieza tiene una unica responsabilidad.
 * Para que sirve: Servir de guia tecnica y pedagogica durante la defensa.
 * ---------------------------------------------------------------------------- *)
let step_modules_guide () : (unit, string) result =
  let cmd_detail =
    "Que hace: lista los archivos dentro de src/ con sus permisos, tamano y "
    ^ "fecha de modificacion. Como: 'ls -la src/' combina '-l' (formato "
    ^ "detallado) y '-a' (incluye archivos ocultos si existieran). Por que: "
    ^ "permite verificar rapidamente que todos los modulos esperados estan "
    ^ "presentes y no hay archivos residuales mezclados con el codigo."
  in
  let () =
    print_step_header ~step_num:2
      ~title:"Guia explicativa de todos los modulos y del concepto de CLI"
      ~what:
        "Comprender que hace cada modulo (types, tape, machine, complexity, parser, formatter y main) y como funciona la CLI (interfaz de linea de comandos)."
      ~how:
        "Se revisa uno a uno cada modulo de src/, su analogia cotidiana y como se comunica con la CLI y los archivos de descripcion."
      ~context_note:
        "Que es la CLI (Command-Line Interface / interfaz de linea de comandos)? Es la forma de hablar con el programa escribiendo ordenes en la terminal, como pedir en una ventanilla indicando el servicio y los datos exactos (por ejemplo: './ft_turing maquina.json 1001')."
      ~expected:
        "Claridad total sobre la separacion de responsabilidades y el flujo funcional de datos entre modulos."
      ~manual_cmd:"ls -la src/" ~cmd_detail
  in
  print_endline
    "  • src/types.ml      -> Define los tipos de datos (estados, direcciones IZQUIERDA/DERECHA, cinta, errores y configuraciones). Analogia: las fichas y el reglamento del juego.";
  print_endline
    "  • src/tape.ml       -> Representa la cinta infinita de forma inmutable y mueve el cabezal anadiendo celdas en blanco cuando se llega a un extremo. Analogia: un rollo de cinta que se alarga solo con tramos vacios si hace falta.";
  print_endline
    "  • src/machine.ml    -> Ejecuta transicion a transicion, comprueba si se alcanza un estado final o si la maquina se bloquea. Analogia: el arbitro que aplica la regla correspondiente o avisa si no hay movimiento posible.";
  print_endline
    "  • src/complexity.ml -> Mide cuantos pasos se realizan al variar la longitud de entrada y estima la complejidad temporal (bonus). Analogia: anotar cuantos pasos tarda una tarea al duplicar el tamano del paquete.";
  print_endline
    "  • src/parser.ml     -> Lee el archivo de descripcion, interpreta su estructura y valida que sintaxis, alfabeto, estados, transiciones y entrada sean coherentes. Analogia: el control de calidad que revisa que el formulario este completo y sin datos contradictorios.";
  print_endline
    "  • src/formatter.ml  -> Da formato legible a la cinta marcando el cabezal (por ejemplo <x>), a las trazas paso a paso, a los errores y a los informes. Analogia: el marcador de pantalla que muestra en que casilla esta la ficha en cada turno.";
  print_endline
    "  • src/main.ml       -> Lee los argumentos de la CLI (-h, --help, --complexity, archivo e entrada), orquesta la ejecucion y devuelve el codigo de salida apropiado. Analogia: la recepcion que interpreta la peticion del usuario y coordina el trabajo.";
  let () =
    print_check_report ~passed:true
      ~summary_ok:
        "Arquitectura modular clara, cohesiva y separada por responsabilidades."
      ~summary_err:""
      ~items:
        [
          ( "Acoplamiento bajo",
            "La cinta y el motor no dependen de como se lee el archivo ni de como se imprime por pantalla."
          );
          ( "Trazabilidad",
            "Cada error o paso se representa de forma explicita mediante tipos y resultados funcionales."
          );
        ]
  in
  let () = wait_for_enter () in
  Ok ()

(* ----------------------------------------------------------------------------
 * Funcion: step_validation_and_edge_cases
 * Que hace: Comprueba casos limite de archivos, formato de descripcion,
 *   reglas semanticas de la maquina y validacion de la cadena de entrada.
 * Como lo hace: Crea ficheros temporales con distintos fallos tipicos y
 *   comprueba que `load_and_validate` rechace todos mediante `Error`.
 * Por que esta hecha asi: Garantiza que el programa nunca se cuelga ni
 *   acepta definiciones incoherentes o entradas invalidas.
 * Para que sirve: Validar la robustez del analisis y la validacion previa a
 *   la simulacion.
 * ---------------------------------------------------------------------------- *)
let step_validation_and_edge_cases () : (unit, string) result =
  let cmd_detail =
    "Que hace: invoca ./ft_turing pasando una ruta de archivo que no existe y "
    ^ "una entrada '0'. Como: envia dos argumentos posicionales en la CLI "
    ^ "(el archivo de descripcion y la cadena de entrada). Por que: permite "
    ^ "comprobar en vivo que ante un archivo inexistente el programa informa "
    ^ "del error con claridad y termina con codigo distinto de cero sin "
    ^ "provocar un fallo no controlado."
  in
  let () =
    print_step_header ~step_num:3
      ~title:"Validacion de formato, semantica y casos limite de entrada"
      ~what:
        "Rechazar con error controlado archivos inexistentes o vacios, texto mal formado, campos obligatorios ausentes o de tipo incorrecto, simbolos de longitud distinta de 1, duplicados, caracter en blanco fuera del alfabeto, transiciones hacia estados inexistentes, lecturas duplicadas y caracter en blanco dentro de la entrada."
      ~how:
        "Se generan archivos temporales con cada tipo de error y se comprueba que load_and_validate devuelva Error en todos ellos."
      ~context_note:
        "Que es un archivo con formato estructurado tipo ficha (JSON)? Es un formato de texto con etiquetas y listas (como una ficha de matricula con campos 'nombre', 'alfabeto', 'estados', etc.). Igual que rechazas una matricula sin nombre o con un dato imposible, el programa rechaza descripciones incompletas o incoherentes."
      ~expected:
        "Todos los casos invalidos son rechazados de forma controlada sin caidas ni excepciones sin capturar."
      ~manual_cmd:"./ft_turing archivo_inexistente.json 0" ~cmd_detail
  in
  let empty_path = make_temp_file "ft_empty_" "" in
  let bad_json_path = make_temp_file "ft_badjson_" "{ sin cerrar" in
  let missing_field_path =
    make_temp_file "ft_missing_field_"
      "{\"name\":\"m\",\"alphabet\":[\"0\",\".\"],\"blank\":\".\",\"states\":[\"s\",\"H\"],\"initial\":\"s\",\"transitions\":{}}"
  in
  let bad_type_path =
    make_temp_file "ft_badtype_"
      "{\"name\":\"m\",\"alphabet\":123,\"blank\":\".\",\"states\":[\"s\",\"H\"],\"initial\":\"s\",\"finals\":[\"H\"],\"transitions\":{}}"
  in
  let bad_alpha_len_path =
    make_temp_file "ft_badalpha_"
      "{\"name\":\"m\",\"alphabet\":[\"ab\",\".\"],\"blank\":\".\",\"states\":[\"s\",\"H\"],\"initial\":\"s\",\"finals\":[\"H\"],\"transitions\":{}}"
  in
  let dup_alpha_path =
    make_temp_file "ft_dupalpha_"
      "{\"name\":\"m\",\"alphabet\":[\"0\",\"0\",\".\"],\"blank\":\".\",\"states\":[\"s\",\"H\"],\"initial\":\"s\",\"finals\":[\"H\"],\"transitions\":{}}"
  in
  let blank_not_in_alpha_path =
    make_temp_file "ft_blankalpha_"
      "{\"name\":\"m\",\"alphabet\":[\"0\",\".\"],\"blank\":\"_\",\"states\":[\"s\",\"H\"],\"initial\":\"s\",\"finals\":[\"H\"],\"transitions\":{}}"
  in
  let bad_to_state_path =
    make_temp_file "ft_badstate_"
      "{\"name\":\"m\",\"alphabet\":[\"0\",\".\"],\"blank\":\".\",\"states\":[\"s\",\"H\"],\"initial\":\"s\",\"finals\":[\"H\"],\"transitions\":{\"s\":[{\"read\":\"0\",\"to_state\":\"NO_EXISTE\",\"write\":\"0\",\"action\":\"RIGHT\"}]}}"
  in
  let dup_read_path =
    make_temp_file "ft_dupread_"
      "{\"name\":\"m\",\"alphabet\":[\"0\",\".\"],\"blank\":\".\",\"states\":[\"s\",\"H\"],\"initial\":\"s\",\"finals\":[\"H\"],\"transitions\":{\"s\":[{\"read\":\"0\",\"to_state\":\"H\",\"write\":\"0\",\"action\":\"RIGHT\"},{\"read\":\"0\",\"to_state\":\"H\",\"write\":\".\",\"action\":\"LEFT\"}]}}"
  in
  let valid_path =
    make_temp_file "ft_valid_"
      "{\"name\":\"m\",\"alphabet\":[\"0\",\".\"],\"blank\":\".\",\"states\":[\"s\",\"H\"],\"initial\":\"s\",\"finals\":[\"H\"],\"transitions\":{\"s\":[{\"read\":\"0\",\"to_state\":\"H\",\"write\":\"0\",\"action\":\"RIGHT\"}]}}"
  in
  let checks =
    [
      assert_true "missing_file"
        (Result.is_error
           (load_and_validate "/tmp/no_existe_ft_turing_999.json" "0"));
      assert_true "empty_file"
        (Result.is_error (load_and_validate empty_path "0"));
      assert_true "malformed_json"
        (Result.is_error (load_and_validate bad_json_path "0"));
      assert_true "missing_finals_field"
        (Result.is_error (load_and_validate missing_field_path "0"));
      assert_true "wrong_alphabet_type"
        (Result.is_error (load_and_validate bad_type_path "0"));
      assert_true "symbol_length_not_one"
        (Result.is_error (load_and_validate bad_alpha_len_path "0"));
      assert_true "duplicate_alphabet_symbol"
        (Result.is_error (load_and_validate dup_alpha_path "0"));
      assert_true "blank_outside_alphabet"
        (Result.is_error (load_and_validate blank_not_in_alpha_path "0"));
      assert_true "transition_unknown_to_state"
        (Result.is_error (load_and_validate bad_to_state_path "0"));
      assert_true "duplicate_transition_read"
        (Result.is_error (load_and_validate dup_read_path "0"));
      assert_true "blank_forbidden_in_input"
        (Result.is_error (load_and_validate valid_path "."));
      assert_true "char_outside_alphabet_in_input"
        (Result.is_error (load_and_validate valid_path "1"));
    ]
  in
  let () = remove_temp_file empty_path in
  let () = remove_temp_file bad_json_path in
  let () = remove_temp_file missing_field_path in
  let () = remove_temp_file bad_type_path in
  let () = remove_temp_file bad_alpha_len_path in
  let () = remove_temp_file dup_alpha_path in
  let () = remove_temp_file blank_not_in_alpha_path in
  let () = remove_temp_file bad_to_state_path in
  let () = remove_temp_file dup_read_path in
  let () = remove_temp_file valid_path in
  let res = run_all_checks checks in
  let details =
    [
      ( "archivo inexistente o vacio",
        "Es correcto rechazarlos porque no existe descripcion valida de la maquina que simular."
      );
      ( "estructura mal formada o campo faltante",
        "Es correcto rechazarlos porque falta informacion estructural obligatoria (como los estados finales o un bloque cerrado)."
      );
      ( "tipo incorrecto o simbolo de longitud distinta de 1",
        "Es correcto rechazarlos porque el alfabeto requiere simbolos de un unico caracter y tipos coherentes."
      );
      ( "duplicados o caracter en blanco fuera del alfabeto",
        "Es correcto rechazarlos porque generan ambiguedad o contradicen la definicion formal del alfabeto."
      );
      ( "estado destino inexistente o lectura duplicada",
        "Es correcto rechazarlos porque apuntar a un estado inexistente o duplicar una lectura rompe la coherencia de las transiciones."
      );
      ( "caracter en blanco o simbolo ajeno en la entrada",
        "Es correcto rechazarlos porque el caracter en blanco representa celdas vacias no permitidas en la entrada y todo simbolo debe pertenecer al alfabeto."
      );
    ]
  in
  let () =
    print_check_report
      ~passed:(Result.is_ok res)
      ~summary_ok:
        "Todos los casos invalidos fueron rechazados de forma limpia y controlada."
      ~summary_err:
        "Alguna entrada o descripcion invalida no fue rechazada como se esperaba."
      ~items:details
  in
  let () = wait_for_enter () in
  res

(* ----------------------------------------------------------------------------
 * Funcion: step_machines_and_subject_rules
 * Que hace: Comprueba la expansion de la cinta, las situaciones de bloqueo
 *   y las 5 maquinas solicitadas en el enunciado (suma unaria, palindromo,
 *   0^n1^n, 0^{2n} y simulacion de suma unaria), incluyendo las marcas 'y' / 'n'.
 * Como lo hace: Ejecuta `load_and_validate` y `run_simulation` sobre casos
 *   validos y bloqueados comprobando cinta final, marcas `'y'`/`'n'` y
 *   `ExecutionError`.
 * Por que esta hecha asi: Verifica tanto el calculo correcto como las reglas
 *   concretas de decision y manejo de bloqueos exigidas por el enunciado.
 * Para que sirve: Auditar de forma exhaustiva la parte obligatoria.
 * ---------------------------------------------------------------------------- *)
let step_machines_and_subject_rules () : (unit, string) result =
  let cmd_detail =
    "Que hace: ejecuta la maquina de palindromos sobre la entrada '1001' "
    ^ "mostrando la evolucion de la cinta en cada paso. Como: pasa como "
    ^ "argumentos la ruta de machines/palindrome.json y la cadena '1001' a "
    ^ "./ft_turing. Por que: permite comprobar visualmente como la maquina "
    ^ "compara los extremos y escribe 'y' antes de detenerse, tal como "
    ^ "indica el enunciado."
  in
  let ctx_detail =
    "• Suma unaria: sumar contando con marcas iguales (como sumar 3 palotes '111' + 2 palotes '11' juntandolos en unario).\n"
    ^ "  • Palindromo: palabra que se lee igual de izquierda a derecha que de derecha a izquierda (como 'reconocer' o '1001').\n"
    ^ "  • 0^n1^n: una cantidad n de ceros seguida exactamente de la misma cantidad n de unos (por ejemplo '000111').\n"
    ^ "  • 0^{2n}: una cantidad par de ceros (como '00' o '0000', pero no '000').\n"
    ^ "  • Marcas 'y' / 'n': escribir 'y' (si) o 'n' (no) en la cinta antes de parar, como poner un sello de «cumple» o «no cumple» al final del expediente.\n"
    ^ "  • Simulacion de suma unaria: una maquina que recibe en su propia entrada tanto las reglas/datos de la maquina sumadora como la suma a calcular, como una maquina programable que lee las instrucciones en el mismo papel."
  in
  let () =
    print_step_header ~step_num:4
      ~title:"Reglas finas del enunciado, bloqueos y las 5 maquinas"
      ~what:
        "Expansion de cinta, deteccion de bloqueos, suma unaria, deteccion de palindromos, idiomas 0^n1^n y 0^{2n} (escribiendo 'y' o 'n' antes de detenerse) y simulacion de suma unaria."
      ~how:
        "Se cargan y simulan las maquinas de machines/ (mas un caso de movimiento a la izquierda) verificando cintas finales, marcas 'y'/'n' y bloqueos controlados."
      ~context_note:ctx_detail
      ~expected:
        "Cintas finales exactas, presencia de 'y'/'n' en los decisores de palindromo, 0^n1^n y 0^{2n}, y error controlado de bloqueo cuando no hay transicion aplicable."
      ~manual_cmd:"./ft_turing machines/palindrome.json 1001" ~cmd_detail
  in
  let left_tape_path =
    make_temp_file "ft_left_tape_"
      "{\"name\":\"move_left\",\"alphabet\":[\"1\",\".\"],\"blank\":\".\",\"states\":[\"s0\",\"s1\",\"H\"],\"initial\":\"s0\",\"finals\":[\"H\"],\"transitions\":{\"s0\":[{\"read\":\"1\",\"to_state\":\"s1\",\"write\":\"1\",\"action\":\"LEFT\"}],\"s1\":[{\"read\":\".\",\"to_state\":\"H\",\"write\":\"1\",\"action\":\"RIGHT\"}]}}"
  in
  let check_ok label json_file input expected_last_tape =
    match load_and_validate json_file input with
    | Error err -> Error (label ^ ": fallo al cargar -> " ^ error_to_string err)
    | Ok (machine, valid_in) -> (
        match run_simulation machine valid_in with
        | Error err ->
            Error (label ^ ": fallo al ejecutar -> " ^ error_to_string err)
        | Ok history ->
            let got = last_tape_string history in
            if got = expected_last_tape then Ok ()
            else
              Error
                (label ^ ": cinta final esperada '" ^ expected_last_tape
               ^ "', obtenida '" ^ got ^ "'"))
  in
  let check_decider_mark label json_file input expected_tape expected_mark =
    match check_ok label json_file input expected_tape with
    | Error err -> Error err
    | Ok () ->
        if string_contains expected_tape expected_mark then Ok ()
        else
          Error
            (label ^ ": se esperaba marca '" ^ expected_mark ^ "' en '"
           ^ expected_tape ^ "'")
  in
  let check_blocked label json_file bad_input =
    match load_and_validate json_file bad_input with
    | Error err ->
        Error
          (label ^ ": fallo inesperado al validar input -> " ^ error_to_string err)
    | Ok (machine, valid_in) -> (
        match run_simulation machine valid_in with
        | Error (ExecutionError _) -> Ok ()
        | Error other ->
            Error
              (label ^ ": se esperaba ExecutionError por bloqueo, llego "
             ^ error_to_string other)
        | Ok _ ->
            Error (label ^ ": se esperaba bloqueo pero la maquina termino"))
  in
  let res_left = check_ok "left_tape_expansion" left_tape_path "1" "1<1>" in
  let () = remove_temp_file left_tape_path in
  let checks =
    [
      res_left;
      check_ok "unary_add_ok" "machines/unary_add.json" "111+11="
        "1111<1>...";
      check_blocked "unary_add_blocked_missing_plus"
        "machines/unary_add.json" "111=";
      check_blocked "unary_add_blocked_trailing_char"
        "machines/unary_add.json" "111+11=1";
      check_decider_mark "palindrome_yes" "machines/palindrome.json" "1001"
        "YXXYy<.>" "y";
      check_decider_mark "palindrome_no" "machines/palindrome.json" "1010"
        "Y010n<.>" "n";
      check_decider_mark "0n1n_yes" "machines/0n1n.json" "000111"
        "XXXYYYy<.>" "y";
      check_decider_mark "0n1n_no" "machines/0n1n.json" "00011"
        "XXXYYn<.>" "n";
      check_decider_mark "0_2n_yes" "machines/0_2n.json" "0000"
        "0000y<.>" "y";
      check_decider_mark "0_2n_no" "machines/0_2n.json" "000" "000n<.>" "n";
      check_ok "universal_unary_add_ok" "machines/universal_unary_add.json"
        "A:1+=/I:S/F:H/T:S1>L1R;L1>L1R;L+>C1R;C1>R1R;R1>R1R;R=>V1R;V1>E1L;E1>H1L#111+11="
        "A:1+=/I:S/F:H/T:S1>L1R;L1>L1R;L+>C1R;C1>R1R;R1>R1R;R=>V1R;V1>E1L;E1>H1L#1111<1>...";
      check_blocked "universal_unary_add_blocked_trailing"
        "machines/universal_unary_add.json"
        "A:1+=/I:S/F:H/T:S1>L1R;L1>L1R;L+>C1R;C1>R1R;R1>R1R;R=>V1R;V1>E1L;E1>H1L#111+11=1";
    ]
  in
  let res = run_all_checks checks in
  let details =
    [
      ( "expansion de cinta",
        "Es correcto porque al mover el cabezal mas alla de los simbolos iniciales se crean celdas en blanco sin perder posiciones."
      );
      ( "suma unaria y bloqueos",
        "Es correcto porque '111+11=' produce el resultado esperado en unario y las entradas mal cerradas o incompletas disparan ExecutionError en vez de colgarse."
      );
      ( "palindromo, 0^n1^n y 0^{2n} con 'y'/'n'",
        "Es correcto porque cada decisor valida el patron correspondiente y escribe 'y' o 'n' antes de detenerse, cumpliendo el enunciado."
      );
      ( "simulacion de suma unaria",
        "Es correcto porque la maquina universal interpreta la descripcion y la entrada codificadas en la cinta y reproduce el computo de suma unaria."
      );
    ]
  in
  let () =
    print_check_report
      ~passed:(Result.is_ok res)
      ~summary_ok:
        "Todas las maquinas y reglas finas del enunciado se comportaron segun lo esperado."
      ~summary_err:
        "Alguna maquina, marca 'y'/'n' o caso de bloqueo no coincidió con lo esperado."
      ~items:details
  in
  let () = wait_for_enter () in
  res

(* ----------------------------------------------------------------------------
 * Funcion: step_bonus_and_cli
 * Que hace: Audita la parte opcional (complejidad temporal con --complexity)
 *   y el comportamiento de la CLI (-h, --help, argumentos invalidos), recordando
 *   que la parte opcional solo puntua si la obligatoria esta completa y sin
 *   fallos.
 * Como lo hace: Ejecuta `analyze_machine_complexity` sobre `0_2n.json` y
 *   comprueba los codigos de salida de `./ft_turing` con distintas flags.
 * Por que esta hecha asi: Verifica tanto el calculo de complejidad temporal
 *   como la interfaz de linea de comandos de forma reproducible.
 * Para que sirve: Validar la parte opcional y la usabilidad de la CLI.
 * ---------------------------------------------------------------------------- *)
let step_bonus_and_cli () : (unit, string) result =
  let cmd_detail =
    "Que hace: lanza el analisis de complejidad temporal sobre "
    ^ "machines/0_2n.json con la entrada '00'. Como: '--complexity' activa "
    ^ "el modo opcional de complejidad en la CLI antes de la ruta del "
    ^ "archivo y la entrada. Por que: permite observar como crece el numero "
    ^ "de pasos al aumentar el tamano de entrada, teniendo en cuenta que la "
    ^ "parte opcional solo se evalua si la obligatoria es perfecta."
  in
  let () =
    print_step_header ~step_num:5
      ~title:"Evaluacion de la parte opcional (complejidad temporal) y CLI"
      ~what:
        "Estimacion de complejidad temporal lineal en 0_2n.json, generacion de informe no vacio, soporte de -h / --help / --complexity y rechazo de argumentos invalidos."
      ~how:
        "Se llama a analyze_machine_complexity y se invoca ./ft_turing con distintas opciones comprobando los codigos de retorno."
      ~context_note:
        "La complejidad temporal mide como crecen los pasos de ejecucion al hacer mas grande la entrada (como notar que revisar una lista de 100 fichas lleva aproximadamente el doble de tiempo que revisar 50 fichas: crecimiento lineal). Recuerda que en el sistema de evaluacion la parte opcional solo puntua si la obligatoria esta completa y sin fallos."
      ~expected:
        "Clasificacion lineal en 0_2n.json, informe generado, salida 0 en -h/--help/--complexity y salida distinta de 0 ante argumentos invalidos."
      ~manual_cmd:"./ft_turing --complexity machines/0_2n.json 00" ~cmd_detail
  in
  match load_and_validate "machines/0_2n.json" "00" with
  | Error err ->
      Error
        ("complexity_test: no se pudo cargar 0_2n.json -> "
       ^ error_to_string err)
  | Ok (machine, _) ->
      let report = analyze_machine_complexity machine in
      let report_str = complexity_report_to_string report in
      let has_samples = List.length report.samples > 0 in
      let is_linear = report.estimated = Linear in
      let has_header = String.length report_str > 0 in
      let cli_short_help_ok =
        Sys.command "./ft_turing -h >/dev/null 2>&1" = 0
      in
      let cli_long_help_ok =
        Sys.command "./ft_turing --help >/dev/null 2>&1" = 0
      in
      let cli_comp_ok =
        Sys.command
          "./ft_turing --complexity machines/0_2n.json 00 >/dev/null 2>&1" = 0
      in
      let cli_no_args_fails = Sys.command "./ft_turing >/dev/null 2>&1" <> 0 in
      let cli_unknown_flag_fails =
        Sys.command "./ft_turing --flag-inexistente >/dev/null 2>&1" <> 0
      in
      let res =
        assert_true "complexity_samples_and_cli"
          (has_samples && is_linear && has_header && cli_short_help_ok
         && cli_long_help_ok && cli_comp_ok && cli_no_args_fails
         && cli_unknown_flag_fails)
      in
      let details =
        [
          ( "complejidad en 0_2n.json",
            "Es correcto porque el recorrido de la cinta crece de forma lineal con la longitud de entrada."
          );
          ( "ayuda (-h / --help) y --complexity",
            "Es correcto porque devuelven codigo 0 y muestran la informacion solicitada con claridad."
          );
          ( "argumentos invalidos",
            "Es correcto porque ejecutar sin argumentos o con una opcion desconocida devuelve codigo distinto de cero sin fallar de forma inesperada."
          );
        ]
      in
      let () =
        print_check_report
          ~passed:(Result.is_ok res)
          ~summary_ok:
            "El modulo de complejidad y las opciones de la CLI funcionaron correctamente."
          ~summary_err:
            "Alguna comprobacion de complejidad o de argumentos de la CLI no supero la prueba."
          ~items:details
      in
      let () = wait_for_enter () in
      res

(* ----------------------------------------------------------------------------
 * Funcion: main
 * Que hace: Orquesta los pasos interactivos de la guia y devuelve codigo `0`
 *   si todo se supera o `1` si alguna comprobacion falla.
 * Como lo hace: Encadena las etapas con `Result.bind` y muestra el resultado
 *   final en `stdout` o `stderr`.
 * Por que esta hecha asi: Mantiene un flujo funcional limpio sin estado
 *   mutable.
 * Para que sirve: Punto de entrada de `tests/run_tests.ml`.
 * ---------------------------------------------------------------------------- *)
let () =
  let () =
    print_endline
      (c_bold ^ c_cyan
     ^ "\n╔════════════════════════════════════════════════════════════════════╗"
     ^ c_reset);
    print_endline
      (c_bold ^ c_cyan
     ^ "║        FT_TURING · GUIA INTERACTIVA DE AUDITORIA Y DEFENSA         ║"
     ^ c_reset);
    print_endline
      (c_bold ^ c_cyan
     ^ "╚════════════════════════════════════════════════════════════════════╝\n"
     ^ c_reset)
  in
  let suite_result =
    Result.bind (step_check_no_toplevel_terminator ()) (fun () ->
        Result.bind (step_modules_guide ()) (fun () ->
            Result.bind (step_validation_and_edge_cases ()) (fun () ->
                Result.bind (step_machines_and_subject_rules ()) (fun () ->
                    step_bonus_and_cli ()))))
  in
  match suite_result with
  | Ok () ->
      let () =
        print_endline
          (c_bold ^ c_green
         ^ "\n🎉 Todas las etapas de la guia y validacion pasaron correctamente."
         ^ c_reset)
      in
      exit 0
  | Error msg ->
      let () = prerr_endline (c_bold ^ c_red ^ "\n❌ " ^ msg ^ c_reset) in
      exit 1