open Types
open Parser
open Machine
open Formatter

(* Tipo interno para representar la intencion de la linea de comandos tras
   analizar `Sys.argv` de forma pura y segura:
   - ShowHelp: se solicito `-h` o `--help`
   - RunMachine: ejecutar el archivo JSON indicado con la cadena de entrada,
     incluyendo o no el informe de complejidad temporal (`show_complexity`) *)
type cli_action =
  | ShowHelp
  | RunMachine of {
      json_file : string;
      input : string;
      show_complexity : bool;
    }

(* ----------------------------------------------------------------------------
 * Funcion: parse_cli_args
 * Que hace: Analiza los argumentos pasados al programa (`argv_list`, excluyendo
 *   el nombre del ejecutable) y devuelve `Ok ShowHelp`, `Ok (RunMachine ...)`,
 *   o `Error (UsageError ...)`.
 * Como lo hace: Comprueba primero si aparece `-h` o `--help`; si no, separa
 *   las banderas opcionales como `--complexity` del resto de argumentos
 *   posicionales mediante `List.partition` y exige exactamente dos argumentos
 *   posicionales (`jsonfile` e `input`).
 * Por que esta hecha asi: Permite pasar `--complexity` de forma flexible
 *   sin afectar la validacion estricta del numero de argumentos ni provocar
 *   accesos fuera de rango o crashes.
 * Para que sirve: Interpretar la interfaz de linea de comandos de `ft_turing`.
 * ---------------------------------------------------------------------------- *)
let parse_cli_args (args : string list) : (cli_action, app_error) result =
  let has_help_flag =
    List.exists (fun arg -> arg = "-h" || arg = "--help") args
  in
  if has_help_flag then Ok ShowHelp
  else
    (* Separamos la opcion `--complexity` del resto de argumentos *)
    let complexity_flags, positional_args =
      List.partition (fun arg -> arg = "--complexity") args
    in
    let show_complexity = List.length complexity_flags > 0 in
    match positional_args with
    | [ json_file; input ] ->
        Ok (RunMachine { json_file; input; show_complexity })
    | [] ->
        Error
          (UsageError
             ("Faltan argumentos obligatorios.\n\n" ^ usage_string ()))
    | [ _ ] ->
        Error
          (UsageError
             ("Falta el argumento 'input'.\n\n" ^ usage_string ()))
    | _ ->
        Error
          (UsageError
             ("Demasiados argumentos.\n\n" ^ usage_string ()))

(* ----------------------------------------------------------------------------
 * Funcion: execute_action
 * Que hace: Ejecuta una `cli_action` ya validada: muestra la ayuda si es
 *   `ShowHelp`, o carga el JSON, valida la entrada y simula la maquina si es
 *   `RunMachine`, anadiendo el informe de complejidad temporal si se pidio
 *   `--complexity`, y devolviendo el texto final o un `app_error`.
 * Como lo hace: Encadena `load_and_validate` y `run_simulation` con
 *   `Result.bind` y formatea el historial con `simulation_trace_to_string` o
 *   `simulation_with_complexity_to_string` segun `show_complexity`.
 * Por que esta hecha asi: Mantiene la logica de negocio separada de los
 *   efectos de entrada/salida (`print_endline`, `prerr_endline`, `exit`),
 *   haciendo el flujo facil de razonar y defender.
 * Para que sirve: Orquestar de principio a fin la ejecucion de una consulta
 *   de usuario sobre una maquina de Turing.
 * ---------------------------------------------------------------------------- *)
let execute_action (action : cli_action) : (string, app_error) result =
  match action with
  | ShowHelp -> Ok (usage_string ())
  | RunMachine { json_file; input; show_complexity } ->
      Result.bind (load_and_validate json_file input) (fun (machine, valid_in) ->
          Result.map
            (fun history ->
              if show_complexity then
                simulation_with_complexity_to_string machine history
              else simulation_trace_to_string machine history)
            (run_simulation machine valid_in))

(* ----------------------------------------------------------------------------
 * Funcion: run_app
 * Que hace: Punto de entrada funcional de la aplicacion que toma la lista de
 *   argumentos de linea de comandos, ejecuta la accion y escribe el resultado
 *   en salida estandar o el error en error estandar, devolviendo el codigo de
 *   salida (`0` si todo fue bien, `1` si hubo error).
 * Como lo hace: Encadena `parse_cli_args` y `execute_action`, usando `match`
 *   sobre el `result` final para emitir la salida correspondiente de forma
 *   controlada.
 * Por que esta hecha asi: Garantiza que cualquier error de uso, archivo,
 *   JSON, validacion o bloqueo de la maquina se informe con claridad y
 *   termine con codigo de error `1` en lugar de lanzar una excepcion no
 *   capturada.
 * Para que sirve: Conectar la interfaz CLI con el motor de ejecucion y el
 *   sistema de codigos de salida del proceso.
 * ---------------------------------------------------------------------------- *)
let run_app (args : string list) : int =
  let outcome = Result.bind (parse_cli_args args) execute_action in
  match outcome with
  | Ok output_text ->
      let () = print_endline output_text in
      0
  | Error err ->
      let () = prerr_endline (error_to_string err) in
      1

(* Punto de entrada del programa: extraemos los argumentos omitiendo `argv.(0)`
   y delegamos en `run_app` para salir con el codigo correspondiente. *)
let () =
  let argv_list =
    match Array.to_list Sys.argv with
    | [] -> []
    | _prog_name :: rest_args -> rest_args
  in
  let exit_code = run_app argv_list in
  exit exit_code