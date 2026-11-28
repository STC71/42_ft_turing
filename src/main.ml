open Types
open Parser
open Machine
open Formatter

(* Tipo interno para representar la intencion de la linea de comandos tras
   analizar `Sys.argv` de forma pura y segura:
   - ShowHelp: se solicito `-h` o `--help`
   - RunMachine: ejecutar el archivo JSON indicado con la cadena de entrada *)
type cli_action =
  | ShowHelp
  | RunMachine of {
      json_file : string;
      input : string;
    }

(* ----------------------------------------------------------------------------
 * Funcion: parse_cli_args
 * Que hace: Analiza los argumentos pasados al programa (`argv_list`, excluyendo
 *   el nombre del ejecutable) y devuelve `Ok ShowHelp`, `Ok (RunMachine ...)`
 *   o `Error (UsageError ...)`.
 * Como lo hace: Aplica un `match` limpio sobre la lista de argumentos para
 *   reconocer `-h` o `--help` en cualquier posicion (cuando se pide ayuda) o
 *   validar exactamente dos argumentos posicionales `jsonfile` e `input`.
 * Por que esta hecha asi: Evita accesos peligrosos por indice sobre arrays y
 *   garantiza que cualquier llamada ambigua o incorrecta reciba un mensaje de
 *   uso claro sin provocar un crash.
 * Para que sirve: Interpretar la interfaz de linea de comandos de `ft_turing`.
 * ---------------------------------------------------------------------------- *)
let parse_cli_args (args : string list) : (cli_action, app_error) result =
  let has_help_flag =
    List.exists (fun arg -> arg = "-h" || arg = "--help") args
  in
  if has_help_flag then Ok ShowHelp
  else
    match args with
    | [ json_file; input ] -> Ok (RunMachine { json_file; input })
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
 *   `RunMachine`, devolviendo el texto final a imprimir o un `app_error`.
 * Como lo hace: Encadena `load_and_validate` y `run_simulation` con
 *   `Result.bind` y formatea el historial resultante con
 *   `Formatter.simulation_trace_to_string`.
 * Por que esta hecha asi: Mantiene la logica de negocio separada de los
 *   efectos de entrada/salida (`print_endline`, `prerr_endline`, `exit`),
 *   haciendo el flujo facil de razonar y defender.
 * Para que sirve: Orquestar de principio a fin la ejecucion de una consulta
 *   de usuario sobre una maquina de Turing.
 * ---------------------------------------------------------------------------- *)
let execute_action (action : cli_action) : (string, app_error) result =
  match action with
  | ShowHelp -> Ok (usage_string ())
  | RunMachine { json_file; input } ->
      Result.bind (load_and_validate json_file input) (fun (machine, valid_in) ->
          Result.map
            (fun history -> simulation_trace_to_string machine history)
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