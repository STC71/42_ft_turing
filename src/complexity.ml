open Types
open Machine

(* Clasificacion asintotica de complejidad temporal soportada por el modulo
   de analisis, alineada con las curvas clasicas de crecimiento frente a n. *)
type time_complexity =
  | Constant
  | Logarithmic
  | Linear
  | Linearithmic
  | Quadratic
  | Exponential
  | Factorial

(* Un punto de medicion empirica al ejecutar la maquina sobre una entrada de
   tamano `input_length` (en caracteres) durante `steps` transiciones. *)
type complexity_sample = {
  input_length : int;
  steps : int;
  sample_input : string;
}

(* Informe completo de complejidad temporal para una maquina dada:
   - samples: lista ordenada de muestras (longitud de entrada y pasos)
   - estimated: clase asintotica estimada a partir de las muestras
   - summary: explicacion clara y legible del comportamiento medido *)
type complexity_report = {
  samples : complexity_sample list;
  estimated : time_complexity;
  summary : string;
}

(* ----------------------------------------------------------------------------
 * Funcion: complexity_to_string
 * Que hace: Convierte un valor de `time_complexity` en su notacion Big-O
 *   estandar (`O(1)`, `O(log n)`, `O(n)`, `O(n log n)`, `O(n^2)`, `O(2^n)` o
 *   `O(n!)`).
 * Como lo hace: Aplica un `match` exhaustivo sobre los constructores de
 *   `time_complexity`.
 * Por que esta hecha asi: Garantiza que cada clase asintotica tenga una
 *   representacion uniforme y verificada en tiempo de compilacion.
 * Para que sirve: Mostrar la complejidad temporal estimada en reportes,
 *   pruebas y trazas del bonus.
 * ---------------------------------------------------------------------------- *)
let complexity_to_string (c : time_complexity) : string =
  match c with
  | Constant -> "O(1)"
  | Logarithmic -> "O(log n)"
  | Linear -> "O(n)"
  | Linearithmic -> "O(n log n)"
  | Quadratic -> "O(n^2)"
  | Exponential -> "O(2^n)"
  | Factorial -> "O(n!)"

(* ----------------------------------------------------------------------------
 * Funcion: count_executed_steps
 * Que hace: Calcula el numero de transiciones ejecutadas a partir del
 *   historial de configuraciones devuelto por `run_simulation`.
 * Como lo hace: Obtiene la longitud de `history` con `List.length` y resta 1
 *   (ya que el elemento inicial esta en el paso 0), devolviendo `0` si la
 *   lista es vacia o tiene un solo elemento.
 * Por que esta hecha asi: Reutiliza directamente el historial inmutable ya
 *   calculado por el motor sin duplicar simulaciones ni usar contadores
 *   mutables.
 * Para que sirve: Obtener con exactitud el coste temporal en pasos de una
 *   ejecucion concreta.
 * ---------------------------------------------------------------------------- *)
let count_executed_steps (history : configuration list) : int =
  let total_configs = List.length history in
  if total_configs <= 1 then 0 else total_configs - 1

(* ----------------------------------------------------------------------------
 * Funcion: repeat_char
 * Que hace: Construye una cadena de longitud `count` repitiendo el caracter
 *   `ch` mediante recursion funcional pura.
 * Como lo hace: Define una funcion recursiva `aux remaining acc` que va
 *   anteponiendo `ch` hasta llegar a `0` y convierte la lista acumulada a
 *   `string`.
 * Por que esta hecha asi: Evita mutaciones y muestra claramente la recursion
 *   funcional para generar cadenas de prueba de distintos tamanos `n`.
 * Para que sirve: Fabricar entradas de longitud creciente (por ejemplo `00`,
 *   `0000`, `00000000`) para observar como crecen los pasos de una maquina.
 * ---------------------------------------------------------------------------- *)
let repeat_char (ch : char) (count : int) : string =
  let safe_count = if count < 0 then 0 else count in
  let rec aux (rem : int) (acc : char list) : string =
    if rem = 0 then String.of_seq (List.to_seq (List.rev acc))
    else aux (rem - 1) (ch :: acc)
  in
  aux safe_count []

(* ----------------------------------------------------------------------------
 * Funcion: build_probe_inputs
 * Que hace: Genera una lista de cadenas de prueba de tamanos crecientes
 *   compatibles con el alfabeto y el caracter `blank` de la maquina para
 *   medir su evolucion temporal.
 * Como lo hace: Filtra `machine.alphabet` para tomar el primer caracter
 *   valido distinto de `machine.blank` (o usa `'0'` como respaldo si no hay
 *   otro simbolo), y construye entradas de longitudes `1, 2, 4, 8, 16`.
 * Por que esta hecha asi: Asegura que las cadenas de prueba respeten la
 *   regla de no incluir `blank` en la entrada y permitan observar curvas de
 *   crecimiento progresivas en distintos tamanos `n`.
 * Para que sirve: Alimentar el muestreo empirico de pasos frente a longitud
 *   de entrada sin depender de una sola entrada fija.
 * ---------------------------------------------------------------------------- *)
let build_probe_inputs (machine : turing_machine) : string list =
  let candidate_chars =
    List.filter (fun c -> c <> machine.blank) machine.alphabet
  in
  let probe_char =
    match candidate_chars with
    | first_sym :: _ -> first_sym
    | [] -> '0'
  in
  let sizes = [ 1; 2; 4; 8; 16 ] in
  List.map (fun n -> repeat_char probe_char n) sizes

(* ----------------------------------------------------------------------------
 * Funcion: collect_samples
 * Que hace: Ejecuta la maquina sobre una lista de entradas de prueba y
 *   recopila las muestras validas (`complexity_sample`) que terminan en un
 *   estado final sin bloquearse.
 * Como lo hace: Usa `List.fold_left` sobre las entradas de prueba, llamando
 *   a `run_simulation` para cada una y acumulando `(longitud, pasos, input)`
 *   cuando la simulacion devuelve `Ok history`.
 * Por que esta hecha asi: Filtra de forma funcional las ejecuciones que se
 *   bloquean (por ejemplo en maquinas que exigen una sintaxis concreta como
 *   `11+11=`) para no contaminar la curva de crecimiento valido con
 *   bloqueos tempranos.
 * Para que sirve: Reunir los datos empiricos necesarios para estimar la
 *   complejidad temporal.
 * ---------------------------------------------------------------------------- *)
let collect_samples (machine : turing_machine) (probe_inputs : string list) :
    complexity_sample list =
  let step_probe acc sample_in =
    match run_simulation machine sample_in with
    | Error _ -> acc
    | Ok history ->
        let sample =
          {
            input_length = String.length sample_in;
            steps = count_executed_steps history;
            sample_input = sample_in;
          }
        in
        sample :: acc
  in
  List.rev (List.fold_left step_probe [] probe_inputs)

(* ----------------------------------------------------------------------------
 * Funcion: classify_growth
 * Que hace: Estima la clase de complejidad temporal (`time_complexity`) a
 *   partir de la lista de muestras `(longitud, pasos)` recogidas.
 * Como lo hace: Examina tanto la razon maxima `steps / n` y `steps / n^2`
 *   como la progresion entre muestras consecutivas (`step_growth / size_growth`)
 *   mediante `List.fold_left` sin mutaciones.
 * Por que esta hecha asi: Permite distinguir entre crecimiento constante,
 *   lineal, cuasilineal/cuadratico o exponencial a partir de las trayectorias
 *   reales registradas por la maquina.
 * Para que sirve: Asignar una etiqueta asintotica (`O(1)`, `O(log n)`,
 *   `O(n)`, `O(n log n)`, `O(n^2)`, `O(2^n)`) al algoritmo ejecutado.
 * ---------------------------------------------------------------------------- *)
let classify_growth (samples : complexity_sample list) : time_complexity =
  match samples with
  | [] -> Constant
  | [ single ] ->
      if single.steps <= 1 then Constant else Linear
  | first :: rest ->
      (* Calculamos maximos de steps/n, steps/n^2 y factor de crecimiento relativo *)
      let max_lin_r, max_quad_r, max_step_factor, _ =
        List.fold_left
          (fun (best_lin, best_quad, best_factor, prev) curr ->
            let n = float_of_int (max 1 curr.input_length) in
            let steps_f = float_of_int curr.steps in
            let lin_r = steps_f /. n in
            let quad_r = steps_f /. (n *. n) in
            let prev_steps = float_of_int (max 1 prev.steps) in
            let factor = steps_f /. prev_steps in
            ( max best_lin lin_r,
              max best_quad quad_r,
              max best_factor factor,
              curr ))
          ( float_of_int first.steps /. float_of_int (max 1 first.input_length),
            float_of_int first.steps
            /. (float_of_int (max 1 first.input_length)
               *. float_of_int (max 1 first.input_length)),
            1.0,
            first )
          rest
      in
      if max_lin_r <= 1.5 && max_step_factor <= 1.25 then Constant
      else if max_lin_r <= 6.0 && max_step_factor <= 2.6 then Linear
      else if max_quad_r <= 4.0 && max_step_factor <= 4.5 then Quadratic
      else Exponential

(* ----------------------------------------------------------------------------
 * Funcion: analyze_machine_complexity
 * Que hace: Construye un `complexity_report` completo para una maquina dada,
 *   combinando las muestras medidas, la complejidad estimada y un resumen
 *   descriptivo en espanol.
 * Como lo hace: Genera entradas de prueba con `build_probe_inputs`, recolecta
 *   muestras con `collect_samples`, estima la clase con `classify_growth` y
 *   redacta un resumen claro con el numero de muestras y el rango de pasos.
 * Por que esta hecha asi: Agrupa en un unico valor inmutable toda la
 *   informacion del analisis de complejidad temporal para facilitar su
 *   visualizacion o exportacion.
 * Para que sirve: Cumplir el objetivo del bonus de calcular y presentar la
 *   complejidad temporal del algoritmo de la maquina.
 * ---------------------------------------------------------------------------- *)
let analyze_machine_complexity (machine : turing_machine) : complexity_report =
  let probes = build_probe_inputs machine in
  let samples = collect_samples machine probes in
  let estimated = classify_growth samples in
  let sample_count = List.length samples in
  let summary =
    if sample_count = 0 then
      "No se obtuvieron ejecuciones completas validas con entradas "
      ^ "uniformes automaticas para estimar la curva empirica; se recomienda "
      ^ "evaluar con entradas validas especificas del lenguaje de la maquina."
    else
      "Complejidad temporal estimada " ^ complexity_to_string estimated
      ^ " a partir de " ^ string_of_int sample_count
      ^ " ejecuciones de tamano creciente (medicion empirica sobre entradas aceptadas)."
  in
  { samples; estimated; summary }

(* ----------------------------------------------------------------------------
 * Funcion: complexity_report_to_string
 * Que hace: Formatea un `complexity_report` en un bloque de texto legible
 *   listando cada muestra `(n, pasos)` y la complejidad temporal estimada.
 * Como lo hace: Mapea cada `complexity_sample` a una linea descriptiva con
 *   `List.map` y une el encabezado, las muestras y el resumen con
 *   `String.concat "\n"`.
 * Por que esta hecha asi: Separa el calculo del analisis de su presentacion
 *   textual, respetando el diseno funcional del proyecto.
 * Para que sirve: Mostrar por terminal o guardar en archivo el resultado del
 *   bonus de complejidad temporal.
 * ---------------------------------------------------------------------------- *)
let complexity_report_to_string (report : complexity_report) : string =
  let sample_lines =
    List.map
      (fun s ->
        "  - n = " ^ string_of_int s.input_length ^ " -> "
        ^ string_of_int s.steps ^ " pasos (input: \"" ^ s.sample_input ^ "\")")
      report.samples
  in
  let header =
    "=== Analisis de Complejidad Temporal ("
    ^ complexity_to_string report.estimated ^ ") ==="
  in
  let body =
    if sample_lines = [] then [ report.summary ]
    else sample_lines @ [ report.summary ]
  in
  String.concat "\n" (header :: body)