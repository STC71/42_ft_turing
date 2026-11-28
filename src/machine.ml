open Types
open Tape

(* ----------------------------------------------------------------------------
 * Funcion: is_final_state
 * Que hace: Comprueba si un nombre de estado pertenece a la lista de estados
 *   finales (`finals`) de la Maquina de Turing.
 * Como lo hace: Utiliza `List.exists` comparando cada estado final con el
 *   estado consultado mediante igualdad estructural (`=`).
 * Por que esta hecha asi: `List.exists` expresa de forma declarativa y
 *   funcional ("existe al menos un estado final que coincida") sin necesidad
 *   de escribir un bucle manual con variables auxiliares.
 * Para que sirve: Saber en cada turno si la simulacion ya ha alcanzado un
 *   estado de parada valido y debe detenerse.
 * ---------------------------------------------------------------------------- *)
let is_final_state (machine : turing_machine) (state : string) : bool =
  (* Comprueba si `state` aparece en la lista `machine.finals` *)
  List.exists (fun final_st -> final_st = state) machine.finals

(* ----------------------------------------------------------------------------
 * Funcion: find_state_rules
 * Que hace: Busca la lista de reglas de transicion asociadas a un estado
 *   concreto dentro de la tabla `transitions` de la maquina.
 * Como lo hace: Usa `List.find_opt` para localizar el registro `state_transitions`
 *   cuyo `state_name` coincida con `state`. Si lo encuentra, devuelve su lista
 *   de reglas (`rules`); si no existe entrada para ese estado, devuelve `[]`.
 * Por que esta hecha asi: Devolver `transition list` (con lista vacia si no
 *   hay reglas registradas) evita excepciones tipo `Not_found` y permite tratar
 *   la ausencia de transiciones de forma uniforme como un caso sin regla
 *   aplicable.
 * Para que sirve: Filtrar primero por estado actual antes de buscar la regla
 *   correspondiente al caracter leido bajo el cabezal.
 * ---------------------------------------------------------------------------- *)
let find_state_rules (machine : turing_machine) (state : string) :
    transition list =
  match
    List.find_opt (fun entry -> entry.state_name = state) machine.transitions
  with
  | None ->
      (* El estado no tiene bloque de transiciones definido *)
      []
  | Some entry ->
      (* Devolvemos las reglas asociadas a ese estado *)
      entry.rules

(* ----------------------------------------------------------------------------
 * Funcion: find_transition
 * Que hace: Localiza la transicion aplicable para un estado dado y un
 *   caracter (`symbol`) leido bajo el cabezal.
 * Como lo hace: Obtiene las reglas del estado con `find_state_rules` y usa
 *   `List.find_opt` para buscar la primera regla cuyo campo `read` sea igual a
 *   `symbol`.
 * Por que esta hecha asi: Encapsula la consulta de la regla en una funcion
 *   pura que devuelve `transition option` (`Some regla` o `None`), haciendo
 *   explicito cuando la maquina carece de transicion para el simbolo actual.
 * Para que sirve: Determinar que accion tomar en un paso de simulacion o
 *   detectar que la maquina se ha bloqueado por falta de transicion.
 * ---------------------------------------------------------------------------- *)
let find_transition (machine : turing_machine) (state : string)
    (symbol : char) : transition option =
  (* Recuperamos las reglas disponibles para el estado actual *)
  let rules = find_state_rules machine state in
  (* Buscamos la regla que espera exactamente el simbolo leido *)
  List.find_opt (fun rule -> rule.read = symbol) rules

(* ----------------------------------------------------------------------------
 * Funcion: initial_configuration
 * Que hace: Construye la configuracion inicial (paso 0) de la Maquina de
 *   Turing a partir de la maquina validada y la cadena de entrada `input`.
 * Como lo hace: Crea la cinta inicial con `Tape.make_tape machine.blank input`
 *   y arma el registro `configuration` con `state = machine.initial`,
 *   `step = 0` y la cinta resultante.
 * Por que esta hecha asi: Centraliza el punto de partida de cualquier
 *   simulacion para que tanto la ejecucion paso a paso como la ejecucion
 *   completa comiencen siempre en el mismo estado inicial coherente.
 * Para que sirve: Obtener la "fotografia" inicial de la maquina antes de
 *   ejecutar la primera transicion.
 * ---------------------------------------------------------------------------- *)
let initial_configuration (machine : turing_machine) (input : string) :
    configuration =
  (* Creamos la cinta inicial con el cabezal sobre el primer caracter *)
  let start_tape = make_tape machine.blank input in
  { state = machine.initial; step = 0; tape = start_tape }

(* ----------------------------------------------------------------------------
 * Funcion: step_once
 * Que hace: Ejecuta un unico paso de la Maquina de Turing a partir de una
 *   `configuration` dada y devuelve un `step_result` (`StepHalted`,
 *   `StepContinue` o `StepBlocked`).
 * Como lo hace:
 *   1. Comprueba primero si `cfg.state` es un estado final (`is_final_state`).
 *      Si lo es, devuelve `StepHalted cfg`.
 *   2. En caso contrario, lee el simbolo actual con `Tape.read_symbol cfg.tape`
 *      y busca una regla con `find_transition`.
 *   3. Si no hay regla (`None`), devuelve `StepBlocked` explicando que no existe
 *      transicion para el estado y simbolo actuales.
 *   4. Si hay regla (`Some rule`), escribe `rule.write` en la cinta, mueve el
 *      cabezal segun `rule.action` usando `machine.blank` y construye la
 *      siguiente `configuration` con `state = rule.to_state` y `step = cfg.step + 1`.
 * Por que esta hecha asi: Separar un solo paso en una funcion pura permite
 *   registrar cada transicion intermedia (para imprimir la cinta paso a paso o
 *   contar pasos en el bonus) sin mezclar logica de paso con bucles de control.
 * Para que sirve: Hacer avanzar la maquina exactamente un turno y conocer si
 *   continua, termina en estado final o queda bloqueada.
 * ---------------------------------------------------------------------------- *)
let step_once (machine : turing_machine) (cfg : configuration) : step_result =
  if is_final_state machine cfg.state then
    (* Si ya estamos en un estado final, el calculo ha terminado con exito *)
    StepHalted cfg
  else
    (* Leemos el caracter situado bajo el cabezal en la configuracion actual *)
    let current_symbol = read_symbol cfg.tape in
    match find_transition machine cfg.state current_symbol with
    | None ->
        (* No hay transicion definida para (estado, simbolo) en un estado no final *)
        let symbol_str = String.make 1 current_symbol in
        let reason =
          "Maquina bloqueada en el estado '" ^ cfg.state
          ^ "' al leer el simbolo '" ^ symbol_str
          ^ "' (no existe transicion definida y el estado no es final)"
        in
        StepBlocked { configuration = cfg; reason }
    | Some rule ->
        (* Escribimos el nuevo simbolo en la casilla actual *)
        let written_tape = write_symbol cfg.tape rule.write in
        (* Movemos el cabezal hacia la izquierda o derecha sobre cinta infinita *)
        let moved_tape = move_head machine.blank written_tape rule.action in
        (* Construimos la configuracion del siguiente paso *)
        let next_cfg =
          {
            state = rule.to_state;
            step = cfg.step + 1;
            tape = moved_tape;
          }
        in
        StepContinue next_cfg

(* ----------------------------------------------------------------------------
 * Funcion: run_simulation
 * Que hace: Ejecuta la simulacion completa de la Maquina de Turing desde la
 *   configuracion inicial hasta alcanzar un estado final o quedar bloqueada,
 *   devolviendo el historial ordenado de configuraciones recorridas y el
 *   resultado final (`Ok history` si termino en estado final, o `Error` con el
 *   detalle del bloqueo si quedo bloqueada).
 * Como lo hace: Define una funcion auxiliar recursiva `loop acc current_cfg`
 *   que acumula cada configuracion visitada en `acc` (en orden inverso por
 *   eficiencia en listas) y llama a `step_once`. Al detenerse en `StepHalted`,
 *   invierte `acc` con `List.rev` para devolver la traza cronologica completa.
 *   Si encuentra `StepBlocked`, devuelve `Error (ExecutionError ...)` con el
 *   motivo y el paso en que ocurrio el bloqueo.
 * Por que esta hecha asi: La recursion funcional evita bucles `while` y
 *   variables mutables, manteniendo trazabilidad total de cada paso ejecutado
 *   y manejando el bloqueo como un error controlado sin excepciones ni crashes.
 * Para que sirve: Simular de principio a fin una maquina sobre una entrada,
 *   entregando tanto la secuencia de configuraciones para mostrar/guardar como
 *   el veredicto final de parada o bloqueo.
 * ---------------------------------------------------------------------------- *)
let run_simulation (machine : turing_machine) (input : string) :
    (configuration list, app_error) result =
  let start_cfg = initial_configuration machine input in
  (* Funcion recursiva pura que recorre la computacion acumulando configuraciones *)
  let rec loop (acc : configuration list) (current_cfg : configuration) :
      (configuration list, app_error) result =
    match step_once machine current_cfg with
    | StepHalted final_cfg ->
        (* Añadimos la configuracion final e invertimos para orden cronologico *)
        Ok (List.rev (final_cfg :: acc))
    | StepContinue next_cfg ->
        (* Guardamos la configuracion actual y continuamos con la siguiente *)
        loop (current_cfg :: acc) next_cfg
    | StepBlocked { configuration = blocked_cfg; reason } ->
        (* Informamos claramente del bloqueo incluyendo el numero de paso *)
        let detail =
          reason ^ " (en el paso " ^ string_of_int blocked_cfg.step ^ ")"
        in
        Error (ExecutionError detail)
  in
  loop [] start_cfg