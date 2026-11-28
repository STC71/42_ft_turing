open Types

(* ----------------------------------------------------------------------------
 * Funcion: make_tape
 * Que hace: Construye una cinta inicial a partir del caracter en blanco
 *   (`blank`) y de la cadena de entrada (`input`), colocando el cabezal sobre
 *   el primer caracter de la entrada (o sobre `blank` si la entrada esta vacia).
 * Como lo hace: Convierte la cadena `input` en una lista de caracteres
 *   mediante `String.to_seq` y `List.of_seq`, y usa `match` sobre esa lista
 *   para separar el primer caracter (`head`) del resto (`right`), dejando
 *   `left` vacia al inicio.
 * Por que esta hecha asi: Permite inicializar la cinta de forma puramente
 *   funcional sin mutar variables ni depender de indices manuales sobre un
 *   array, y maneja de forma segura el caso de una entrada vacia.
 * Para que sirve: Crear la cinta de partida en el paso 0 antes de empezar a
 *   simular las transiciones de la Maquina de Turing.
 * ---------------------------------------------------------------------------- *)
let make_tape (blank : char) (input : string) : tape =
  (* Convertimos la cadena de entrada en una lista ordenada de caracteres *)
  let chars = List.of_seq (String.to_seq input) in
  match chars with
  | [] ->
      (* Si no hay caracteres de entrada, la casilla inicial contiene `blank` *)
      { left = []; head = blank; right = [] }
  | first_char :: rest_chars ->
      (* El primer caracter queda bajo el cabezal y el resto a la derecha *)
      { left = []; head = first_char; right = rest_chars }

(* ----------------------------------------------------------------------------
 * Funcion: read_symbol
 * Que hace: Devuelve el caracter que se encuentra actualmente bajo el cabezal
 *   de la cinta.
 * Como lo hace: Lee directamente el campo `head` del registro `tape`.
 * Por que esta hecha asi: Centraliza la lectura de la cinta en una funcion
 *   clara y explicita, facilitando futuras extensiones (como trazas o
 *   contadores del bonus) sin acoplar otros modulos a los campos internos.
 * Para que sirve: Consultar el simbolo leido en cada transicion antes de
 *   decidir que escribir y hacia donde mover el cabezal.
 * ---------------------------------------------------------------------------- *)
let read_symbol (t : tape) : char =
  t.head

(* ----------------------------------------------------------------------------
 * Funcion: write_symbol
 * Que hace: Devuelve una nueva cinta identica a `t`, pero escribiendo el
 *   caracter `symbol` en la casilla que esta actualmente bajo el cabezal.
 * Como lo hace: Crea un nuevo registro `tape` conservando `left` y `right` y
 *   sustituyendo `head` por `symbol` mediante sintaxis funcional de
 *   actualizacion de registros (`{ t with head = symbol }`).
 * Por que esta hecha asi: Respeta la inmutabilidad funcional; en lugar de
 *   sobrescribir en memoria una estructura existente, produce un nuevo estado
 *   de cinta limpio y predecible.
 * Para que sirve: Ejecutar la operacion de escritura de una transicion de la
 *   Maquina de Turing sobre la casilla activa.
 * ---------------------------------------------------------------------------- *)
let write_symbol (t : tape) (symbol : char) : tape =
  { t with head = symbol }

(* ----------------------------------------------------------------------------
 * Funcion: move_head
 * Que hace: Desplaza el cabezal una casilla hacia la izquierda (`Left`) o
 *   hacia la derecha (`Right`) sobre una cinta infinita, rellenando con `blank`
 *   si se alcanza un extremo aun no visitado.
 * Como lo hace: Usa un `match` sobre `dir`.
 *   - Si es `Left`: inspecciona `t.left`. Si hay elemento `prev_char :: rest_left`,
 *     ese pasa a ser el nuevo `head`, el antiguo `head` entra delante de
 *     `t.right`, y `left` pasa a ser `rest_left`. Si `t.left` esta vacia (`[]`),
 *     el nuevo `head` es `blank` y `left` sigue vacia.
 *   - Si es `Right`: inspecciona `t.right`. Si hay elemento `next_char :: rest_right`,
 *     ese pasa a ser el nuevo `head`, el antiguo `head` entra delante de
 *     `t.left`, y `right` pasa a ser `rest_right`. Si `t.right` esta vacia (`[]`),
 *     el nuevo `head` es `blank` y `right` sigue vacia.
 * Por que esta hecha asi: Al guardar `left` invertida y `right` en orden
 *   normal, cada movimiento de un paso cuesta tiempo constante O(1) en cabeza
 *   de lista y simula una cinta infinita en ambos sentidos sin limites fijos.
 * Para que sirve: Mover el cabezal tras escribir un simbolo en cada paso de
 *   la simulacion.
 * ---------------------------------------------------------------------------- *)
let move_head (blank : char) (t : tape) (dir : direction) : tape =
  match dir with
  | Left -> (
      match t.left with
      | [] ->
          (* Extremo izquierdo alcanzado: aparece un blanco bajo el cabezal *)
          { left = []; head = blank; right = t.head :: t.right }
      | prev_char :: rest_left ->
          (* Avanzamos hacia la izquierda: `prev_char` pasa a ser `head` *)
          { left = rest_left; head = prev_char; right = t.head :: t.right })
  | Right -> (
      match t.right with
      | [] ->
          (* Extremo derecho alcanzado: aparece un blanco bajo el cabezal *)
          { left = t.head :: t.left; head = blank; right = [] }
      | next_char :: rest_right ->
          (* Avanzamos hacia la derecha: `next_char` pasa a ser `head` *)
          { left = t.head :: t.left; head = next_char; right = rest_right })

(* ----------------------------------------------------------------------------
 * Funcion: tape_to_string
 * Que hace: Convierte la cinta completa en una cadena legible mostrando el
 *   caracter bajo el cabezal encerrado entre angulos `<x>` junto con su
 *   contexto izquierdo y derecho.
 * Como lo hace: Invierte `t.left` con `List.rev` para recuperar el orden real
 *   de izquierda a derecha, convierte cada lista de caracteres en cadena y
 *   concatena `parte_izquierda ^ "<" ^ cabezal ^ ">" ^ parte_derecha`.
 * Por que esta hecha asi: Permite visualizar de un vistazo en que casilla
 *   esta situado el cabezal y que simbolos lo rodean en cada transicion,
 *   cumpliendo con el formato de traza esperado por la especificacion.
 * Para que sirve: Mostrar por terminal o guardar en archivo la evolucion de la
 *   cinta paso a paso durante la ejecucion o la evaluacion.
 * ---------------------------------------------------------------------------- *)
let tape_to_string (t : tape) : string =
  (* `List.rev t.left` restaura el orden natural de izquierda a derecha *)
  let ordered_left = List.rev t.left in
  (* Convertimos la lista izquierda en texto *)
  let left_str = String.of_seq (List.to_seq ordered_left) in
  (* Formateamos el simbolo actual del cabezal como <x> *)
  let head_str = "<" ^ String.make 1 t.head ^ ">" in
  (* Convertimos la lista derecha en texto *)
  let right_str = String.of_seq (List.to_seq t.right) in
  left_str ^ head_str ^ right_str