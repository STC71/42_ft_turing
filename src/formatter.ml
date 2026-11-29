open Types
open Tape
open Machine
open Complexity

(* ----------------------------------------------------------------------------
 * Funcion: usage_string
 * Que hace: Construye el mensaje de ayuda y uso del programa con el formato
 *   esperado para `-h` y `--help`, incluyendo las opciones disponibles como
 *   `--complexity`.
 * Como lo hace: Concatena cadenas constantes con saltos de linea describiendo
 *   la sintaxis `ft_turing [-h] [--complexity] jsonfile input` y los
 *   argumentos posicionales y opcionales.
 * Por que esta hecha asi: Centralizar el texto de ayuda en una funcion pura
 *   evita duplicar cadenas y asegura que `-h` y `--help` muestren exactamente
 *   la misma informacion clara y consistente.
 * Para que sirve: Responder cuando el usuario solicita ayuda por linea de
 *   comandos o introduce un numero incorrecto de argumentos.
 * ---------------------------------------------------------------------------- *)
let usage_string () : string =
  "usage: ft_turing [-h] [--complexity] jsonfile input\n\n"
  ^ "positional arguments:\n"
  ^ "  jsonfile      json description of the machine\n"
  ^ "  input         input of the machine\n\n"
  ^ "optional arguments:\n"
  ^ "  -h, --help    show this help message and exit\n"
  ^ "  --complexity  compute and display time complexity report after execution"

(* ----------------------------------------------------------------------------
 * Funcion: char_list_to_csv
 * Que hace: Convierte una lista de caracteres en una cadena separada por
 *   comas (por ejemplo `1,., `).
 * Como lo hace: Usa `List.map` para transformar cada `char` en `string` de
 *   longitud 1 y `String.concat ","` para unirlos.
 * Por que esta hecha asi: Reemplaza bucles manuales con combinadores
 *   funcionales (`List.map` + `String.concat`) manteniendo total inmutabilidad.
 * Para que sirve: Formatear el alfabeto de la maquina en la cabecera inicial
 *   de la salida.
 * ---------------------------------------------------------------------------- *)
let char_list_to_csv (chars : char list) : string =
  (* Convertimos cada caracter en cadena de longitud 1 *)
  let items = List.map (fun c -> String.make 1 c) chars in
  String.concat "," items

(* ----------------------------------------------------------------------------
 * Funcion: string_list_to_spaced
 * Que hace: Convierte una lista de cadenas (como `states` o `finals`) en un
 *   texto separado por comas y espacios.
 * Como lo hace: Une los elementos con `String.concat ", "` de forma pura.
 * Por que esta hecha asi: Proporciona una presentacion legible y uniforme
 *   para listas de nombres de estado.
 * Para que sirve: Mostrar los estados y estados finales de la maquina en la
 *   cabecera descriptiva.
 * ---------------------------------------------------------------------------- *)
let string_list_to_spaced (items : string list) : string =
  String.concat ", " items

(* ----------------------------------------------------------------------------
 * Funcion: transition_to_string
 * Que hace: Formatea una regla de transicion individual partiendo del nombre
 *   del estado origen `from_state` con el formato
 *   `(<from_state>, <read>) -> (<to_state>, <write>, <ACTION>)`.
 * Como lo hace: Convierte `rule.read` y `rule.write` a cadenas de 1 caracter y
 *   usa `direction_to_string rule.action` para el sentido de movimiento.
 * Por que esta hecha asi: Mantiene la representacion de cada transicion clara,
 *   legible y fiel a la notacion de la maquina de Turing.
 * Para que sirve: Listar todas las reglas de la maquina antes de mostrar la
 *   ejecucion paso a paso.
 * ---------------------------------------------------------------------------- *)
let transition_to_string (from_state : string) (tr : transition) : string =
  let read_s = String.make 1 tr.read in
  let write_s = String.make 1 tr.write in
  let act_s = direction_to_string tr.action in
  "(" ^ from_state ^ ", " ^ read_s ^ ") -> (" ^ tr.to_state ^ ", " ^ write_s
  ^ ", " ^ act_s ^ ")"

(* ----------------------------------------------------------------------------
 * Funcion: machine_header_to_string
 * Que hace: Construye la cabecera descriptiva completa de una `turing_machine`
 *   incluyendo su nombre, alfabeto, blanco, estados, estado inicial, estados
 *   finales y todas sus transiciones.
 * Como lo hace: Usa `List.concat_map` y `List.map` sobre `machine.transitions`
 *   y `entry.rules` para generar cada linea de transicion y `String.concat "\n"`
 *   para componer el bloque completo.
 * Por que esta hecha asi: Separa el formateo de la definicion de la maquina
 *   del formateo de las configuraciones de la cinta, respetando el diseno
 *   modular y funcional.
 * Para que sirve: Mostrar al inicio de la ejecucion las propiedades y reglas
 *   cargadas desde el archivo JSON.
 * ---------------------------------------------------------------------------- *)
let machine_header_to_string (machine : turing_machine) : string =
  let alpha_line = "Alphabet: [" ^ char_list_to_csv machine.alphabet ^ "]" in
  let blank_line = "Blank: '" ^ String.make 1 machine.blank ^ "'" in
  let states_line =
    "States: [ " ^ string_list_to_spaced machine.states ^ " ]"
  in
  let initial_line = "Initial: " ^ machine.initial in
  let finals_line =
    "Finals: [ " ^ string_list_to_spaced machine.finals ^ " ]"
  in
  (* Transformamos cada bloque de transiciones en una lista plana de lineas *)
  let transition_lines =
    List.concat_map
      (fun entry ->
        List.map (fun tr -> transition_to_string entry.state_name tr) entry.rules)
      machine.transitions
  in
  let header_parts =
    [
      machine.name;
      alpha_line;
      blank_line;
      states_line;
      initial_line;
      finals_line;
    ]
    @ transition_lines
  in
  String.concat "\n" header_parts

(* ----------------------------------------------------------------------------
 * Funcion: step_line_to_string
 * Que hace: Formatea una configuracion (`configuration`) mostrando el estado
 *   de la cinta con el cabezal visible (`<x>`), el estado actual y la
 *   transicion que se aplicara desde ese paso (o indicacion de parada si es
 *   un estado final).
 * Como lo hace: Obtiene la cinta formateada con `Tape.tape_to_string cfg.tape`,
 *   comprueba si `cfg.state` es final con `Machine.is_final_state`, y si no
 *   lo es busca la regla aplicable con `Machine.find_transition` para mostrar
 *   la transicion correspondiente.
 * Por que esta hecha asi: Permite observar en cada paso tanto la cinta y la
 *   posicion exacta del cabezal como la regla que gobierna el avance o el
 *   estado final alcanzado.
 * Para que sirve: Generar la traza paso a paso de la simulacion en terminal
 *   o en archivo.
 * ---------------------------------------------------------------------------- *)
let step_line_to_string (machine : turing_machine) (cfg : configuration) :
    string =
  let tape_repr = tape_to_string cfg.tape in
  let current_sym = read_symbol cfg.tape in
  if is_final_state machine cfg.state then
    tape_repr ^ "  [" ^ cfg.state ^ " - HALT]"
  else
    match find_transition machine cfg.state current_sym with
    | None ->
        tape_repr ^ "  (" ^ cfg.state ^ ", " ^ String.make 1 current_sym
        ^ ") -> BLOCKED"
    | Some tr ->
        tape_repr ^ "  " ^ transition_to_string cfg.state tr

(* ----------------------------------------------------------------------------
 * Funcion: simulation_trace_to_string
 * Que hace: Construye el documento completo de salida de una simulacion
 *   exitosa: cabecera de la maquina seguida de cada configuracion/transicion
 *   en orden cronologico.
 * Como lo hace: Mapea `step_line_to_string machine` sobre `history` con
 *   `List.map` y une todas las lineas con `String.concat "\n"`.
 * Por que esta hecha asi: Produce un texto autocontenido y puramente
 *   funcional que puede enviarse tanto a la terminal como a un archivo de log.
 * Para que sirve: Entregar al usuario o al evaluador la traza completa de la
 *   ejecucion de la maquina de Turing.
 * ---------------------------------------------------------------------------- *)
let simulation_trace_to_string (machine : turing_machine)
    (history : configuration list) : string =
  let header = machine_header_to_string machine in
  let trace_lines = List.map (step_line_to_string machine) history in
  String.concat "\n" (header :: trace_lines)

(* ----------------------------------------------------------------------------
 * Funcion: simulation_with_complexity_to_string
 * Que hace: Combina la traza completa de la simulacion con el informe de
 *   complejidad temporal calculado para la maquina.
 * Como lo hace: Genera la traza base con `simulation_trace_to_string`,
 *   calcula el informe con `Complexity.analyze_machine_complexity machine`, lo
 *   formatea con `Complexity.complexity_report_to_string` y une ambos bloques
 *   separados por una linea en blanco.
 * Por que esta hecha asi: Reutiliza las funciones puras de traza y
 *   complejidad sin duplicar logica ni introducir mutaciones.
 * Para que sirve: Mostrar el resultado completo de la ejecucion junto con el
 *   analisis del bonus de complejidad temporal cuando se solicita
 *   `--complexity`.
 * ---------------------------------------------------------------------------- *)
let simulation_with_complexity_to_string (machine : turing_machine)
    (history : configuration list) : string =
  let trace_text = simulation_trace_to_string machine history in
  let report = analyze_machine_complexity machine in
  let report_text = complexity_report_to_string report in
  trace_text ^ "\n\n" ^ report_text

(* ----------------------------------------------------------------------------
 * Funcion: write_output_to_file
 * Que hace: Escribe una cadena de texto en un archivo de salida de forma
 *   segura, devolviendo `Ok ()` o `Error (IoError ...)` sin lanzar
 *   excepciones no controladas.
 * Como lo hace: Abre el canal de escritura con `open_out_bin`, escribe el
 *   contenido con `output_string`, cierra con `close_out_noerr` y captura
 *   cualquier excepcion en `try ... with`.
 * Por que esta hecha asi: Permite guardar trazas largas en archivo cuando
 *   convenga sin arriesgar un crash ante fallos de disco o permisos.
 * Para que sirve: Soportar el registro de la traza de la cinta a un archivo
 *   ademas de la salida por terminal.
 * ---------------------------------------------------------------------------- *)
let write_output_to_file (out_path : string) (content : string) :
    (unit, app_error) result =
  try
    let oc = open_out_bin out_path in
    let () =
      try output_string oc content
      with exn ->
        close_out_noerr oc;
        raise exn
    in
    close_out_noerr oc;
    Ok ()
  with
  | Sys_error msg ->
      Error
        (IoError ("No se pudo escribir en '" ^ out_path ^ "': " ^ msg))
  | exn ->
      Error
        (IoError
           ("Error inesperado al escribir en '" ^ out_path ^ "': "
          ^ Printexc.to_string exn))