```ocaml
(* ============================================================================
 * Módulo: types.ml
 * Propósito: Definir los tipos fundamentales del dominio para ft_turing.
 *
 * ¿Por qué empezamos aquí?
 * Porque antes de leer un JSON, validar una entrada o mover el cabezal sobre
 * la cinta, necesitamos un vocabulario preciso y sin ambigüedades. Gracias al
 * sistema de tipos de OCaml, muchas incoherencias quedan imposibilitadas o
 * claramente separadas desde el diseño.
 *
 * Nota de estilo: Este archivo respeta el paradigma funcional (tipos
 * inmutables) y omite intencionadamente el token ";;" al final de las
 * expresiones, ya que solo pertenece al intérprete interactivo.
 * ============================================================================ *)

(* Dirección en la que puede desplazarse el cabezal de lectura/escritura tras
   escribir un símbolo en la cinta: un paso a la izquierda o a la derecha. *)
type direction =
  | Left
  | Right

(* Representa una única regla de transición para un símbolo leído bajo el
   cabezal desde un estado concreto:
   - read: carácter esperado en la casilla actual
   - to_state: estado al que pasa la máquina tras aplicar la regla
   - write: carácter que se escribe en la casilla actual antes de moverse
   - action: movimiento del cabezal (Left o Right) *)
type transition = {
  read : char;
  to_state : string;
  write : char;
  action : direction;
}

(* Agrupa todas las transiciones asociadas a un mismo estado de origen.
   Guardar pares (estado, lista de transiciones) permite recorrer y consultar
   reglas de forma clara e inmutable mediante funciones de lista. *)
type state_transitions = {
  state_name : string;
  rules : transition list;
}

(* Representa una Máquina de Turing ya validada sintáctica y semánticamente.
   Contiene todos los campos exigidos por la especificación JSON:
   - name: nombre descriptivo de la máquina
   - alphabet: alfabeto unificado (entrada + trabajo + blanco), cada uno de 1 char
   - blank: carácter blanco (incluido en alphabet, prohibido en el input)
   - states: lista exhaustiva de nombres de estados
   - initial: estado inicial (debe pertenecer a states)
   - finals: subconjunto de estados finales (cada uno debe pertenecer a states)
   - transitions: tabla de transiciones indexada por nombre de estado *)
type turing_machine = {
  name : string;
  alphabet : char list;
  blank : char;
  states : string list;
  initial : string;
  finals : string list;
  transitions : state_transitions list;
}

(* Representa una cinta infinita en ambos sentidos en un instante dado.
   Analogía cotidiana: imagina una fila infinita de casillas dividida en dos.
   - left: casillas a la izquierda del cabezal, guardadas en orden inverso
     (el elemento en la cabeza de `left` es la casilla justo a la izquierda del
     cabezal; así avanzar o retroceder cuesta O(1) sin reindexar todo).
   - head: carácter situado justo bajo el cabezal en este momento.
   - right: casillas a la derecha del cabezal, en orden normal (el primer
     elemento de `right` es la casilla inmediatamente a la derecha).
   Cuando `left` o `right` se quedan vacías, basta rellenar con `blank` para
   simular una cinta infinita sin cortes. *)
type tape = {
  left : char list;
  head : char;
  right : char list;
}

(* Configuración instantánea completa (o "fotografía" exacta) de la máquina en
   un turno concreto: en qué estado está, qué número de paso llevamos y cómo
   está la cinta con su cabezal. *)
type configuration = {
  state : string;
  step : int;
  tape : tape;
}

(* Resultado posible tras intentar ejecutar un paso de la máquina:
   - StepContinue: hubo transición válida y la máquina pasa a la siguiente
     configuración.
   - StepHalted: la máquina está en un estado final válido y termina su cómputo
     con normalidad.
   - StepBlocked: la máquina NO está en un estado final y NO existe ninguna
     transición aplicable para el símbolo leído en el estado actual. *)
type step_result =
  | StepContinue of configuration
  | StepHalted of configuration
  | StepBlocked of {
      configuration : configuration;
      reason : string;
    }

(* Categorías de error controladas para informar al usuario de forma clara y
   nunca provocar un fallo no manejado / crash:
   - UsageError: argumentos inválidos o petición de ayuda (-h / --help)
   - IoError: archivo inexistente, sin permisos, vacío o error de lectura
   - ParseError: JSON mal formado sintácticamente
   - ValidationError: descripción JSON o cadena de entrada inválida según las
     reglas semánticas de la máquina
   - ExecutionError: bloqueo de la máquina u otro problema durante la ejecución *)
type app_error =
  | UsageError of string
  | IoError of string
  | ParseError of string
  | ValidationError of string
  | ExecutionError of string

(* ----------------------------------------------------------------------------
 * Función: direction_to_string
 * Qué hace: Convierte un valor de tipo `direction` (`Left` o `Right`) en su
 *   representación textual en mayúsculas ("LEFT" o "RIGHT").
 * Cómo lo hace: Mediante un `match` exhaustivo sobre los constructores del
 *   tipo `direction`, devolviendo una cadena constante en cada caso.
 * Por qué está hecha así: Usar `match` obliga al compilador a verificar que
 *   se cubren todas las direcciones posibles sin depender de valores mágicos.
 * Para qué sirve: Mostrar la acción de movimiento del cabezal tanto al imprimir
 *   las transiciones de la máquina como al trazar cada paso de ejecución.
 * ---------------------------------------------------------------------------- *)
let direction_to_string (dir : direction) : string =
  match dir with
  | Left -> "LEFT" (* Movimiento de una casilla hacia la izquierda *)
  | Right -> "RIGHT" (* Movimiento de una casilla hacia la derecha *)

(* ----------------------------------------------------------------------------
 * Función: direction_of_string
 * Qué hace: Intenta transformar una cadena de texto ("LEFT" o "RIGHT") en un
 *   valor seguro de tipo `direction` envuelto en `result`.
 * Cómo lo hace: Evalúa la cadena con `match` y devuelve `Ok Left`, `Ok Right` o
 *   `Error` con un mensaje descriptivo si el texto no coincide con ninguna de
 *   las dos acciones válidas.
 * Por qué está hecha así: Evita lanzar excepciones o aceptar cadenas
 *   inválidas en el JSON; obliga a quien llame a la función a tratar el posible
 *   error de forma explícita.
 * Para qué sirve: Validar el campo `"action"` de cada transición al cargar y
 *   comprobar una descripción JSON de máquina de Turing.
 * ---------------------------------------------------------------------------- *)
let direction_of_string (raw_action : string) : (direction, string) result =
  match raw_action with
  | "LEFT" -> Ok Left (* Acción válida hacia la izquierda *)
  | "RIGHT" -> Ok Right (* Acción válida hacia la derecha *)
  | invalid ->
      (* Cualquier otro valor se rechaza con un mensaje explícito *)
      Error
        ("Accion de movimiento invalida: '"
        ^ invalid
        ^ "' (se esperaba LEFT o RIGHT)")

(* ----------------------------------------------------------------------------
 * Función: error_to_string
 * Qué hace: Formatea cualquier valor del tipo `app_error` en un mensaje legible
 *   para mostrar al usuario antes de finalizar el programa.
 * Cómo lo hace: Aplica un `match` sobre las cinco variantes de `app_error` y
 *   anteponiendo un prefijo descriptivo al detalle concreto del error.
 * Por qué está hecha así: Centraliza la presentación de errores en un solo
 *   punto funcional, garantizando coherencia en toda la aplicación y evitando
 *   mensajes opacos o caídas inesperadas.
 * Para qué sirve: Imprimir errores claros por salida/error estándar ante
 *   archivos inexistentes, JSON inválidos, inputs prohibidos o bloqueos de la
 *   máquina.
 * ---------------------------------------------------------------------------- *)
let error_to_string (err : app_error) : string =
  match err with
  | UsageError msg -> "Error de uso: " ^ msg
  | IoError msg -> "Error de entrada/salida: " ^ msg
  | ParseError msg -> "Error de formato JSON: " ^ msg
  | ValidationError msg -> "Error de validacion: " ^ msg
  | ExecutionError msg -> "Error de ejecucion: " ^ msg