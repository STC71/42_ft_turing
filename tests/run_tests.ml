open Types
open Tape
open Machine
open Complexity
open Parser
open Formatter

(* ----------------------------------------------------------------------------
 * Funcion: make_temp_file
 * Que hace: Crea un archivo temporal con el contenido `raw_text` y devuelve
 *   su ruta para poder probar casos de lectura y parseo de archivos/JSON sin
 *   ensuciar el repositorio.
 * Como lo hace: Usa `Filename.temp_file`, escribe el contenido en modo
 *   binario con `open_out_bin` y `output_string`, y cierra el canal de forma
 *   segura.
 * Por que esta hecha asi: Permite simular archivos inexistentes, vacios o
 *   JSON mal formados en pruebas automatizadas reproducibles.
 * Para que sirve: Verificar la robustez de `read_file_contents`,
 *   `parse_json_string` y `load_and_validate`.
 * ---------------------------------------------------------------------------- *)
let make_temp_file (prefix : string) (raw_text : string) : string =
  let path = Filename.temp_file prefix ".json" in
  let oc = open_out_bin path in
  let () = output_string oc raw_text in
  let () = close_out oc in
  path

(* ----------------------------------------------------------------------------
 * Funcion: remove_temp_file
 * Que hace: Elimina un archivo temporal si existe para mantener limpio el
 *   entorno tras ejecutar una prueba.
 * Como lo hace: Comprueba `Sys.file_exists path` y llama a `Sys.remove path`
 *   dentro de un bloque `try ... with` que ignora errores de limpieza.
 * Por que esta hecha asi: Evita que archivos temporales queden acumulados
 *   tras correr los tests.
 * Para que sirve: Limpieza ordenada de recursos temporales en la suite.
 * ---------------------------------------------------------------------------- *)
let remove_temp_file (path : string) : unit =
  try
    if Sys.file_exists path then Sys.remove path
  with _ -> ()

(* ----------------------------------------------------------------------------
 * Funcion: last_tape_string
 * Que hace: Extrae la representacion textual (`tape_to_string`) de la ultima
 *   configuracion (`configuration`) de un historial no vacio.
 * Como lo hace: Usa `List.rev` para acceder al ultimo elemento de `history`
 *   y formatea su cinta con `tape_to_string`.
 * Por que esta hecha asi: Reutiliza las funciones puras del motor y de
 *   `Tape` para comprobar el resultado final visible en la cinta.
 * Para que sirve: Verificar salidas como `1111<1>...`, `XYYX<y>` o `000<n>` en
 *   las pruebas de las maquinas.
 * ---------------------------------------------------------------------------- *)
let last_tape_string (history : configuration list) : string =
  match List.rev history with
  | [] -> ""
  | last_cfg :: _ -> tape_to_string last_cfg.tape

(* ----------------------------------------------------------------------------
 * Funcion: assert_true
 * Que hace: Evalua una condicion booleana de prueba y devuelve `Ok ()` si es
 *   verdadera o `Error descripcion` si falla.
 * Como lo hace: Comprueba `cond` con `if ... then Ok () else Error ...`.
 * Por que esta hecha asi: Estandariza los resultados de aserciones en
 *   `result` sin usar excepciones ni variables mutables.
 * Para que sirve: Componer pruebas unitarias y de integracion limpias.
 * ---------------------------------------------------------------------------- *)
let assert_true (label : string) (cond : bool) : (unit, string) result =
  if cond then Ok () else Error ("Fallo en prueba: " ^ label)

(* ----------------------------------------------------------------------------
 * Funcion: test_validation_errors
 * Que hace: Verifica que archivos inexistentes, archivos vacios, JSON
 *   corruptos, caracteres con longitud distinta de 1, `blank` ausente del
 *   alfabeto o `blank` en el `input` sean rechazados con `Error` sin crash.
 * Como lo hace: Ejecuta `load_and_validate` sobre rutas y cadenas invalidas
 *   temporales y comprueba que todos devuelvan `Error _`.
 * Por que esta hecha asi: Cubre los requisitos criticos de validacion y
 *   ausencia de crashes ante entradas mal formadas.
 * Para que sirve: Garantizar que el parser y el validador rechazan cualquier
 *   entrada inconsistente.
 * ---------------------------------------------------------------------------- *)
let test_validation_errors () : (unit, string) result =
  let empty_path = make_temp_file "ft_empty_" "" in
  let bad_json_path = make_temp_file "ft_badjson_" "{ bad json" in
  let bad_alpha_path =
    make_temp_file "ft_badalpha_"
      "{\"name\":\"m\",\"alphabet\":[\"ab\",\".\"],\"blank\":\".\",\"states\":[\"s\",\"H\"],\"initial\":\"s\",\"finals\":[\"H\"],\"transitions\":{}}"
  in
  let valid_path =
    make_temp_file "ft_valid_"
      "{\"name\":\"m\",\"alphabet\":[\"0\",\".\"],\"blank\":\".\",\"states\":[\"s\",\"H\"],\"initial\":\"s\",\"finals\":[\"H\"],\"transitions\":{\"s\":[{\"read\":\"0\",\"to_state\":\"H\",\"write\":\"0\",\"action\":\"RIGHT\"}]}}"
  in
  let res_missing = load_and_validate "/tmp/no_existe_ft_turing_999.json" "0" in
  let res_empty = load_and_validate empty_path "0" in
  let res_bad_json = load_and_validate bad_json_path "0" in
  let res_bad_alpha = load_and_validate bad_alpha_path "0" in
  let res_blank_in_input = load_and_validate valid_path "." in
  let res_outside_alpha = load_and_validate valid_path "1" in
  let () = remove_temp_file empty_path in
  let () = remove_temp_file bad_json_path in
  let () = remove_temp_file bad_alpha_path in
  let () = remove_temp_file valid_path in
  match
    ( res_missing,
      res_empty,
      res_bad_json,
      res_bad_alpha,
      res_blank_in_input,
      res_outside_alpha )
  with
  | Error _, Error _, Error _, Error _, Error _, Error _ -> Ok ()
  | _ ->
      Error
        "Alguna validacion invalida no devolvio Error controlado como se esperaba"

(* ----------------------------------------------------------------------------
 * Funcion: test_machines_and_blocking
 * Que hace: Ejecuta las maquinas de `machines/` sobre casos validos e
 *   invalidos, comprobando resultados en la cinta y deteccion de bloqueo.
 * Como lo hace: Llama a `load_and_validate` y `run_simulation` sobre
 *   `unary_add.json`, `palindrome.json`, `0n1n.json`, `0_2n.json` y
 *   `universal_unary_add.json`, verificando tanto las cintas finales como el
 *   bloqueo en entradas sin transicion aplicable o con basura tras `=`.
 * Por que esta hecha asi: Valida de extremo a extremo la integracion entre
 *   archivos JSON reales, cinta infinita, motor de pasos y manejo de bloqueo.
 * Para que sirve: Asegurar que las 5 maquinas funcionan segun lo esperado.
 * ---------------------------------------------------------------------------- *)
let test_machines_and_blocking () : (unit, string) result =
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
  let tests =
    [
      check_ok "unary_add_ok" "machines/unary_add.json" "111+11=" "1111<1>...";
      check_blocked "unary_add_blocked_missing_plus" "machines/unary_add.json" "111=";
      check_blocked "unary_add_blocked_trailing_char" "machines/unary_add.json" "111+11=1";
      check_ok "palindrome_yes" "machines/palindrome.json" "1001" "YXXYy<.>";
      check_ok "palindrome_no" "machines/palindrome.json" "1010" "Y010n<.>";
      check_ok "0n1n_yes" "machines/0n1n.json" "000111" "XXXYYYy<.>";
      check_ok "0n1n_no" "machines/0n1n.json" "00011" "XXXYYn<.>";
      check_ok "0_2n_yes" "machines/0_2n.json" "0000" "0000y<.>";
      check_ok "0_2n_no" "machines/0_2n.json" "000" "000n<.>";
      check_ok "universal_unary_add_ok" "machines/universal_unary_add.json"
        "A:1+=/I:S/F:H/T:S1>L1R;L1>L1R;L+>C1R;C1>R1R;R1>R1R;R=>V1R;V1>E1L;E1>H1L#111+11="
        "A:1+=/I:S/F:H/T:S1>L1R;L1>L1R;L+>C1R;C1>R1R;R1>R1R;R=>V1R;V1>E1L;E1>H1L#1111<1>...";
      check_blocked "universal_unary_add_blocked_trailing" "machines/universal_unary_add.json"
        "A:1+=/I:S/F:H/T:S1>L1R;L1>L1R;L+>C1R;C1>R1R;R1>R1R;R=>V1R;V1>E1L;E1>H1L#111+11=1";
    ]
  in
  List.fold_left
    (fun acc item ->
      match (acc, item) with
      | Error _ as err, _ -> err
      | Ok (), Error err -> Error err
      | Ok (), Ok () -> Ok ())
    (Ok ()) tests

(* ----------------------------------------------------------------------------
 * Funcion: test_complexity_and_cli
 * Que hace: Comprueba que el modulo `Complexity` genera muestras y clasifica
 *   la complejidad temporal de `0_2n.json` como lineal (`O(n)`), y que la CLI
 *   soporta `--help` y `--complexity`.
 * Como lo hace: Carga `machines/0_2n.json`, llama a `analyze_machine_complexity`
 *   y `complexity_report_to_string`, y verifica `parse_cli_args` con `--help`
 *   y `--complexity`.
 * Por que esta hecha asi: Verifica tanto la logica del bonus como su
 *   integracion con la interfaz de linea de comandos.
 * Para que sirve: Validar el modulo bonus antes de la defensa y revision final.
 * ---------------------------------------------------------------------------- *)
let test_complexity_and_cli () : (unit, string) result =
  match load_and_validate "machines/0_2n.json" "00" with
  | Error err ->
      Error ("complexity_test: no se pudo cargar 0_2n.json -> " ^ error_to_string err)
  | Ok (machine, _) ->
      let report = analyze_machine_complexity machine in
      let report_str = complexity_report_to_string report in
      let has_samples = List.length report.samples > 0 in
      let is_linear = report.estimated = Linear in
      let has_header = String.length report_str > 0 in
      let cli_help_ok = Sys.command "./ft_turing --help >/dev/null 2>&1" = 0 in
      let cli_comp_ok =
        Sys.command
          "./ft_turing --complexity machines/0_2n.json 00 >/dev/null 2>&1" = 0
      in
      assert_true "complexity_samples_and_cli"
        (has_samples && is_linear && has_header && cli_help_ok && cli_comp_ok)

(* ----------------------------------------------------------------------------
 * Funcion: main
 * Que hace: Ejecuta todos los grupos de pruebas de la suite e imprime un
 *   resumen claro en salida estandar o error estandar, devolviendo codigo `0`
 *   si todas pasan o `1` si alguna falla.
 * Como lo hace: Encadena las funciones de prueba mediante `Result.bind` y
 *   evalua el resultado final con `match`.
 * Por que esta hecha asi: Permite ejecutar la bateria completa de forma
 *   determinista, funcional y sin variables mutables.
 * Para que sirve: Punto de entrada de la suite de pruebas en `tests/run_tests.ml`.
 * ---------------------------------------------------------------------------- *)
let () =
  let suite_result =
    Result.bind (test_validation_errors ()) (fun () ->
        Result.bind (test_machines_and_blocking ()) (fun () ->
            test_complexity_and_cli ()))
  in
  match suite_result with
  | Ok () ->
      let () = print_endline "Todas las pruebas de ft_turing pasaron correctamente." in
      exit 0
  | Error msg ->
      let () = prerr_endline msg in
      exit 1