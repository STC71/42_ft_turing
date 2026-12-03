<a id="arriba"></a>
# 🐫 Guía práctica de OCaml para `ft_turing`

<div align="center">

[![OCaml](https://img.shields.io/badge/OCaml-EC6813?style=for-the-badge)](https://ocaml.org/docs/)
[![Yojson](https://img.shields.io/badge/Yojson-4B6B88?style=for-the-badge)](https://github.com/ocaml-community/yojson)
[![JSON](https://img.shields.io/badge/JSON-000000?style=for-the-badge)](https://www.json.org/json-es.html)
[![OPAM](https://img.shields.io/badge/OPAM-EC6813?style=for-the-badge)](https://opam.ocaml.org/)
[![GNU Make](https://img.shields.io/badge/GNU_Make-427819?style=for-the-badge)](https://www.gnu.org/software/make/)
[![42 Málaga](https://img.shields.io/badge/42-Malaga-00A3E0?style=for-the-badge)](https://www.42malaga.com/)

</div>

> **«Aprender un lenguaje funcional no es aprender trucos raros: es aprender a describir transformaciones de datos sin efectos colaterales ocultos.»**

Esta guía está pensada para que cualquier persona —incluso sin experiencia previa en programación o viniendo de lenguajes como C, C++, Python o JavaScript— entienda **qué hace cada pieza de código en `ft_turing`, cómo funciona por dentro, por qué se elige esa solución y para qué sirve**.

📌 **Guía viva y acumulativa:** en cada bloque del proyecto ampliamos este documento incorporando todo lo aprendido y lo nuevo del módulo correspondiente, sumando siempre sin perder explicaciones previas.

🔗 **Navegación cruzada de la documentación:**
* 🏠 **[`README.md`](./README.md)** — Visión general del proyecto, historia de la Máquina de Turing, compilación y uso.
* 🧩 **[`json.md`](./json.md)** — Guía visual y práctica para entender los archivos JSON y las 5 máquinas de Turing.
* 🧠 **[`m_turing.md`](./m_turing.md)** — Explicación conceptual de la máquina, su ejecución y el análisis de complejidad.

---

### 🧭 Índice

- [1. Paradigma funcional](#s1)
- [2. Compilación y herramientas](#s2)
- [3. Bloques básicos de OCaml](#s3)
- [4. Listas y pattern matching](#s4)
- [5. Representación de la cinta](#s5)
- [6. Funciones de listas](#s6)
- [7. Recursión y simulación](#s7)
- [8. Plegados y errores](#s8)
- [9. Formateo y frontera de E/S](#s9)
- [10. Diseño genérico del simulador](#s10)
- [11. Complejidad temporal](#s11)
- [12. Pruebas](#s12)
- [13. Convenciones de comentarios](#s13)
- [14. Módulos del proyecto](#s14)
- [15. Auditoría y casos borde](#s15)
- [Recursos oficiales y lecturas relacionadas](#s16)

---

<a id="s1"></a>
## 🧭 1. ¿Qué es el paradigma funcional y por qué importa aquí?

En la programación imperativa tradicional (como un bucle `for` que va tachando casillas en una hoja de cálculo y modificando variables sueltas), el estado cambia en el sitio a cada paso. En el **paradigma funcional**, en vez de *machacar* datos existentes, **transformamos datos de entrada en nuevos datos de salida** mediante funciones.

### 🍳 Ejemplo cotidiano: una receta de cocina frente a una pizarra borrable

* **Estilo imperativo:** tienes un bol donde vas echando cosas, sacando cosas y sobrescribiendo notas en una pizarra; si pierdes el orden, cuesta saber qué había antes.
* **Estilo funcional:** cada paso toma una cesta con ingredientes y devuelve una cesta nueva con el paso hecho, sin borrar lo anterior. Si algo sale mal, sabes exactamente qué entró en cada transformación.

En `ft_turing` esto encaja de maravilla: cada paso de la Máquina de Turing toma una **configuración actual** (cinta, posición del cabezal, estado) y devuelve una **nueva configuración** (o indica que terminó o se bloqueó).

### ✅ Reglas funcionales clave de este proyecto

* Usar funciones puras siempre que sea posible, apoyándose en herramientas como `map`, `fold`, `iter`, funciones anónimas y constantes.
* No apoyarse en estilo imperativo por costumbre.
* **Nunca** escribir `;;` en los archivos del proyecto: `;;` solo sirve para terminar una expresión en el intérprete interactivo (*toplevel*).

⬆️ [Volver arriba](#arriba)

---

<a id="s2"></a>
## 🛠️ 2. Compilación y herramientas: `ocamlc`, `ocamlopt` y `OPAM`

En OCaml existen dos compiladores principales para transformar nuestro código (`.ml`) en programas ejecutables:

| Herramienta | ¿Qué hace? | Analogía cotidiana |
| :--- | :--- | :--- |
| **`ocamlc`** | Compila a **bytecode**, un formato intermedio rápido de compilar y portable. | Traducir un manual a un idioma universal que lee un intérprete especial. |
| **`ocamlopt`** | Compila a **código máquina nativo**, optimizado para la CPU del equipo; ideal para rendimiento. | Fabricar una herramienta a medida directamente para el taller donde va a trabajar. |
| **`OPAM`** | Gestor de paquetes y entornos de OCaml; instala librerías y dependencias automáticamente. | El encargado de compras que trae las herramientas exactas que necesita el taller antes de empezar. |

El `Makefile` del proyecto se encarga de compilar con `ocamlc` y `ocamlopt` y de comprobar/instalar las dependencias necesarias mediante `OPAM`. `make` y `opam` deben estar instalados; el Makefile puede inicializar el switch de OPAM e instalar las herramientas OCaml y librerías que falten.

### ⚙️ ¿Cómo funciona el `Makefile` del proyecto?

* **Orden de módulos:** en OCaml, un archivo que usa otro debe compilarse después de él. Por eso `MODULES := types tape machine complexity parser formatter main` incluye explícitamente `parser` antes de `formatter` y `main`, respetando toda la cadena de dependencias.
* **Comprobación automática de `OPAM`:** antes de compilar, `check-deps` verifica con `ocamlfind query` si `yojson` está instalado y, si falta, ejecuta `opam install -y yojson`.
* **Doble objetivo y pruebas:** `make build` genera tanto `ft_turing.native` (con `ocamlopt -O2`) como `ft_turing.byte` (con `ocamlc -g`) y copia el binario nativo a `./ft_turing`. El comando `make` sin objetivos muestra la ayuda; `make test` compila y ejecuta `tests/run_tests.ml`, y `make fclean` limpia también `tests/run_tests`.

⬆️ [Volver arriba](#arriba)

---

<a id="s3"></a>
## 🧩 3. Cómo leer los bloques de construcción básicos de OCaml

### 3.1. Valores y funciones (`let`)

En OCaml, `let` define un nombre asociado a un valor o a una función. A diferencia de una variable reasignable clásica, un valor ligado con `let` es inmutable por defecto.

```ocaml
(* Definimos una constante con el simbolo de cinta vacia por defecto *)
let default_blank = '_'

(* Definimos una funcion pura que suma 1 a un numero entero *)
let next_step current_step = current_step + 1
```

### 3.2. Tipos algebraicos de datos (ADT): menús cerrados sin ambigüedad

Imagina un **semáforo** o un **botón de ascensor**: solo puede estar en ciertos estados concretos. En OCaml podemos definir tipos propios donde cada caso es explícito y el compilador nos avisa si olvidamos tratar alguno.

```ocaml
(* Direccion de movimiento del cabezal: solo puede ser izquierda o derecha *)
type direction =
  | Left
  | Right
```

### 3.3. *Pattern matching* (`match ... with`): comprobar todos los casos

El *pattern matching* es como un interruptor inteligente que examina el valor de un dato y ejecuta la rama correspondiente, obligándonos a contemplar todas las posibilidades.

```ocaml
(* Convierte una direccion en un texto legible para mostrarla al usuario *)
let direction_to_string dir =
  match dir with
  | Left -> "LEFT"
  | Right -> "RIGHT"
```

### 3.4. `option` y `result`: adiós a los *crashes* silenciosos

En muchos lenguajes, cuando algo falla (no existe un archivo, falta una transición, la entrada está vacía), se lanza una excepción sin avisar o se devuelve un valor ambiguo. En OCaml usamos tipos explícitos:

* **`'a option`**: o hay un valor (`Some x`) o no hay nada (`None`).
* **`('a, 'b) result`**: o todo salió bien (`Ok valor`) o hubo un error controlado (`Error motivo`).

> 💡 **¿Por qué importa tanto en `ft_turing`?** Porque el programa **nunca debe crashear** ante entradas inválidas, JSON corruptos o máquinas bloqueadas: cada caso dudoso se expresa de forma visible en el tipo de retorno.

⬆️ [Volver arriba](#arriba)

---

<a id="s4"></a>
## 📜 4. Listas y `match` sobre listas (`[]` y `x :: xs`)

En OCaml, una lista (`'a list`) es una secuencia de elementos del mismo tipo construida de forma recursiva a partir de dos únicas formas:

* **`[]`** (la lista vacía): no tiene ningún elemento.
* **`x :: xs`** (se lee *"x cons xs"*): tiene un primer elemento **`x`** (la cabeza) seguido del resto de la lista **`xs`** (la cola, que también es una lista, y puede estar vacía o tener más elementos).

### 🚂 Ejemplo cotidiano: un tren con vagones

Imagina un tren donde el primer vagón es `x` y todo lo que va enganchado detrás es `xs`. Si el tren no tiene vagones, es `[]`.

Cuando usamos `match` sobre una lista:

```ocaml
let describe_list items =
  match items with
  | [] -> "La lista esta vacia"
  | head :: tail ->
      "El primer elemento es '" ^ head ^ "' y quedan "
      ^ string_of_int (List.length tail)
      ^ " elementos detras"
```

* Si `items` es `[]`, entra en la primera rama.
* Si `items` tiene al menos un elemento, OCaml divide automáticamente el primer elemento en `head` y el resto en `tail`.

⬆️ [Volver arriba](#arriba)

---

<a id="s5"></a>
## 🎞️ 5. Cómo funciona la cinta infinita con dos listas (`left` invertida y `right`)

Una Máquina de Turing tiene una cinta que se extiende sin límite hacia la izquierda y hacia la derecha, con un cabezal mirando una casilla concreta. En un lenguaje funcional, una lista normal se accede muy rápido por su primer elemento (`x :: xs`), pero ir hasta el final de una lista larga cada vez que nos movemos sería lento.

Por eso representamos la cinta como:

```ocaml
type tape = {
  left : char list;
  head : char;
  right : char list;
}
```

```text
Orden visible en la cinta:    ... [a] [b] <c> [d] [e] ...
Representación OCaml:              left  head  right
                                   [b; a]  c   [d; e]
```

La lista `left` se guarda al revés para que la celda vecina al cabezal sea siempre su primer elemento.

### 🔍 ¿Cómo se colocan los elementos en `left` y `right`?

Supón que en la cinta real tenemos esta secuencia de izquierda a derecha:

`[ 'a' ] [ 'b' ] [ <c> ] [ 'd' ] [ 'e' ]`

donde **`<c>`** es la casilla bajo el cabezal (`head = 'c'`):

* A la **derecha** del cabezal (`right`), el orden natural ya es `'d' :: 'e' :: []`: el primer elemento de `right` es `'d'`, que es la casilla inmediatamente vecina a la derecha.
* A la **izquierda** del cabezal (`left`), guardamos los elementos **invertidos**: `'b' :: 'a' :: []`. ¿Por qué? Porque la casilla **inmediatamente pegada al cabezal por la izquierda** es `'b'`, y al ponerla en la cabeza de `left`, leerla o quitarla al movernos a `Left` es instantáneo (`O(1)`).

### ↔️ ¿Qué ocurre al mover el cabezal (`move_head`)?

1. **Mover a `RIGHT`:**
   * El carácter actual `head` se guarda delante de `left` (`t.head :: t.left`), porque ahora queda a la izquierda del cabezal.
   * Si `t.right` tiene `next_char :: rest_right`, `next_char` pasa a ser el nuevo `head` y `rest_right` queda como `t.right`.
   * Si `t.right` está vacía (`[]`), significa que hemos llegado a una zona nunca antes explorada a la derecha: colocamos `blank` como nuevo `head` y dejamos `right = []`.
2. **Mover a `LEFT`:**
   * El carácter actual `head` se guarda delante de `right` (`t.head :: t.right`), porque ahora queda a la derecha del cabezal.
   * Si `t.left` tiene `prev_char :: rest_left`, `prev_char` pasa a ser el nuevo `head` y `rest_left` queda como `t.left`.
   * Si `t.left` está vacía (`[]`), hemos llegado a un extremo izquierdo nuevo: colocamos `blank` como nuevo `head` y dejamos `left = []`.

### 🌟 ¿Por qué usar esta estructura?

* **Inmutabilidad y simplicidad:** cada movimiento construye un nuevo registro `tape` sin mutaciones ni punteros frágiles.
* **Eficiencia en los desplazamientos locales:** moverse un paso a la izquierda o a la derecha toma el primer elemento de `left` o `right` en tiempo constante.
* **Cinta infinita real a efectos del cálculo:** nunca hay un límite artificial de tamaño; al pisar un extremo vacío aparece `blank` automáticamente.
* **Visualización fiel (`tape_to_string`):** para mostrar la cinta en pantalla en orden natural de izquierda a derecha, basta invertir `t.left` con `List.rev` (`'a' :: 'b' :: []`), concatenar la parte izquierda, poner `<head>` y añadir la parte derecha.

⬆️ [Volver arriba](#arriba)

---

<a id="s6"></a>
## 🔎 6. Buscar, filtrar y dividir listas sin bucles: `List.exists`, `List.filter`, `List.find_opt` y `List.partition`

Cuando trabajamos con listas en OCaml, en vez de escribir bucles `for` o `while` con una variable booleana o un puntero que cambia, usamos funciones de orden superior de `List` que reciben una **función anónima** (`fun elemento -> ...`).

### ✔️ `List.exists`: ¿cumple algún elemento la condición?

Piensa en preguntar en una sala: *«¿Hay alguien aquí que se llame "HALT"?»*. Basta con que **al menos un** elemento cumpla la condición para que `List.exists` devuelva `true` (y `false` si ninguno cumple).

```ocaml
(* Comprueba si `state` aparece dentro de la lista `machine.finals` *)
let is_final_state machine state =
  List.exists (fun final_st -> final_st = state) machine.finals
```

### 🧹 `List.filter`: quédate solo con los elementos que cumplen la regla

Piensa en filtrar una cesta de piezas para quedarte solo con las que no son el carácter `blank`. `List.filter` devuelve una nueva lista con los elementos que devuelven `true` sin tocar la lista original.

```ocaml
(* Filtra el alfabeto para obtener simbolos validos distintos de blank *)
let candidate_chars =
  List.filter (fun c -> c <> machine.blank) machine.alphabet
```

### ✂️ `List.partition`: separa una lista en dos cestas a la vez

Piensa en separar las cartas de una mesa en dos montones: las que son opciones especiales (`--complexity`) y las que son argumentos normales (`jsonfile`, `input`). `List.partition` recorre la lista una sola vez y devuelve un par `(cumplen, no_cumplen)`:

```ocaml
(* Separa las banderas `--complexity` de los argumentos posicionales *)
let complexity_flags, positional_args =
  List.partition (fun arg -> arg = "--complexity") args
```

### 🎯 `List.find_opt`: dame el primero que encaje (si existe)

Piensa en buscar en una libreta de reglas la primera ficha que coincida con lo que necesitas, sabiendo que **puede no existir**. `List.find_opt` devuelve:

* `Some coincidencia` si encuentra un elemento que cumple el predicado.
* `None` si recorre toda la lista y no encuentra ninguno.

```ocaml
(* Busca la primera regla cuya casilla `read` coincida con `symbol` *)
let find_transition machine state symbol =
  let rules = find_state_rules machine state in
  List.find_opt (fun rule -> rule.read = symbol) rules
```

> 💡 **¿Por qué `List.find_opt` y no `List.find`?** Porque `List.find` lanza una excepción `Not_found` si no encuentra nada, mientras que `List.find_opt` devuelve `None` de forma segura para que podamos tratar la falta de regla como un bloqueo controlado (`StepBlocked`).

⬆️ [Volver arriba](#arriba)

---

<a id="s7"></a>
## 🔁 7. Recursión funcional y acumulador: cómo avanza `run_simulation`

En programación funcional, el equivalente natural a repetir una acción hasta llegar a una condición de parada es la **recursión**: una función que se llama a sí misma pasando el **nuevo estado** como argumento.

En `src/machine.ml`, `run_simulation` define una función interna `loop acc current_cfg`:

* **`current_cfg`** es la configuración en la que está la máquina en este instante.
* **`acc`** (el **acumulador**) va guardando las configuraciones ya visitadas a medida que avanzamos.

### 🗂️ Analogía cotidiana: ir apilando fotos sobre la mesa

Imagina que en cada paso haces una foto de la cinta y del estado y la pones **arriba de un montón (`acc`)**:

1. Si `step_once` devuelve **`StepContinue next_cfg`**: colocas `current_cfg` encima de `acc` (`current_cfg :: acc`) y llamas a `loop (current_cfg :: acc) next_cfg`.
2. Si `step_once` devuelve **`StepHalted final_cfg`**: pones `final_cfg` arriba del montón y, como fuimos apilando del primero al último, al darle la vuelta con **`List.rev (final_cfg :: acc)`** recuperamos la historia en orden cronológico del paso `0` hasta el final.
3. Si `step_once` devuelve **`StepBlocked { configuration = blocked_cfg; reason }`**: devolvemos `Error (ExecutionError ...)` con el motivo y el paso exacto donde se atascó la máquina, sin *crashes* ni bucles infinitos silenciosos por falta de regla.

⬆️ [Volver arriba](#arriba)

---

<a id="s8"></a>
## 🧺 8. Plegar listas con `List.fold_left` y encadenar fallos con `Result.bind`

En `src/parser.ml` validamos listas (símbolos del alfabeto, estados, transiciones, caracteres del *input*) y encadenamos pasos que pueden fallar sin usar bucles imperativos ni `match` infinitos.

### 🧮 `List.fold_left`: resumir o validar una lista paso a paso

Piensa en ir pasando lista en lista una **carpeta de control (`acc`)** que empieza en un valor inicial (`Ok []` o `Ok ()`). Por cada elemento de la lista, la función revisa el elemento y devuelve la carpeta actualizada (o `Error ...` si algo falla).

```ocaml
(* Ejemplo conceptual: valida cada caracter de entrada sin usar bucles *)
let folded = List.fold_left check_char (Ok ()) chars
```

Si un elemento produce `Error msg`, las siguientes vueltas ven `Error msg` y lo conservan tal cual sin romper nada.

### 🔗 `Result.bind` y `Result.map`: tuberías de pasos que pueden fallar

Imagina una cadena de montaje con estaciones de control:

* Leer el archivo puede fallar (`IoError`).
* Parsear el JSON puede fallar (`ParseError`).
* Validar la máquina puede fallar (`ValidationError`).
* Validar el `input` puede fallar (`ValidationError`).

Con **`Result.bind`**, si el paso anterior dio `Ok valor`, pasamos `valor` a la siguiente función; si dio `Error err`, saltamos directamente al final con ese `Error err`. Y **`Result.map`** transforma el valor final cuando todo ha salido `Ok`.

### 🛡️ `try ... with` en la frontera con el sistema externo

Cuando interactuamos con el sistema de archivos (`open_in_bin`, `really_input_string`) o con librerías externas (`Yojson.Basic.from_string`), pueden lanzarse excepciones del sistema. En `src/parser.ml` las capturamos con `try ... with` en el borde mismo de la entrada/salida y las convertimos en `Error (IoError ...)` o `Error (ParseError ...)` para que el resto del programa trabaje siempre con `result` y nunca crashee.

```text
Argumentos --> lectura JSON --> parseo --> validacion --> simulacion --> formato
                  |              |           |              |
                  +--------------+-----------+--------------+--> error explicito
```

⬆️ [Volver arriba](#arriba)

---

<a id="s9"></a>
## 🎨 9. Transformar listas para formatear y aislar la frontera de E/S (`formatter.ml` y `main.ml`)

Al formatear la máquina y su traza (`src/formatter.ml`) y conectar la CLI (`src/main.ml`), aplicamos dos ideas muy prácticas de la programación funcional:

### 🔄 `List.map` y `List.concat_map` para construir salidas limpias

* **`List.map f lista`** aplica la función `f` a cada elemento de `lista` y devuelve una nueva lista del mismo tamaño con los resultados.
* **`List.concat_map f lista`** es como hacer `List.map` cuando `f` devuelve una lista en cada paso, y luego **aplanar** todas esas listas en una sola lista continua (ideal cuando cada estado tiene varias transiciones y queremos una lista plana de líneas).

### 🚧 Núcleo puro vs. frontera con el exterior

* **`parse_cli_args` y `execute_action`** son funciones puras en su lógica de decisión: reciben datos y devuelven un `result` (`Ok texto` o `Error app_error`) sin depender de imprimir en pantalla ni salir del proceso.
* **`run_app` y el punto de entrada `let () = ...`** están en la frontera externa: reciben `Sys.argv`, llaman a la lógica pura, imprimen en `stdout` o `stderr` y devuelven `0` o `1` a `exit`. Así es más fácil probar, razonar y explicar cada pieza.

⬆️ [Volver arriba](#arriba)

---

<a id="s10"></a>
## 🧬 10. Cómo el simulador permanece 100 % genérico ante cualquier `.json`

Uno de los pilares de diseño de `ft_turing` es que **el código OCaml no contiene ni una sola regla programada a mano para sumar, detectar palíndromos o contar ceros**:

* Todo el conocimiento de cada problema vive exclusivamente en los ficheros `.json` de `machines/` (ver **[`json.md`](./json.md)**).
* El motor en `src/` (`parser.ml`, `tape.ml`, `machine.ml`) solo sabe interpretar el alfabeto, el símbolo `blank`, los estados y las transiciones declaradas en el JSON.
* Por eso la 5.ª máquina (`machines/universal_unary_add.json`) puede simular a `unary_add` leyendo su descripción codificada directamente desde la cinta sin cambiar ni una línea del programa OCaml.

⬆️ [Volver arriba](#arriba)

---

<a id="s11"></a>
## ⏱️ 11. Cómo funciona el módulo de complejidad temporal (`src/complexity.ml` y `--complexity`)

En `src/complexity.ml` (conectado con `src/formatter.ml` y `src/main.ml` mediante la opción `--complexity`) medimos y clasificamos el coste temporal del algoritmo ejecutado por una Máquina de Turing sin usar ni una sola variable mutable:

### 📐 11.1. Contar pasos desde datos inmutables
Como `run_simulation` ya devuelve la lista completa de configuraciones recorridas (`history`), el número de transiciones ejecutadas es simplemente `List.length history - 1`. No hace falta modificar `step_once` con contadores globales ni referencias mutables (`ref`).

### 📊 11.2. Muestreo con `List.fold_left` y números en coma flotante (`float_of_int`)
En OCaml los operadores aritméticos distinguen estrictamente entre enteros (`+`, `-`, `*`, `/`) y decimales (`+.`, `-.`, `*.`, `/.`). Para calcular razones como $\text{pasos} / n$ o $\text{pasos} / n^2$ en `classify_growth`, convertimos los enteros explícitamente con `float_of_int` y usamos `/.` y `*.`, evitando errores de tipos en compilación y manteniendo total precisión en la comparación de tasas de crecimiento.

### 🔌 11.3. Composición limpia con la salida (`simulation_with_complexity_to_string`)
Cuando `parse_cli_args` detecta `--complexity`, `execute_action` llama a `simulation_with_complexity_to_string`, que compone el texto de la traza paso a paso con el bloque formateado del informe de complejidad temporal sin duplicar lógica.

⬆️ [Volver arriba](#arriba)

---

<a id="s12"></a>
## 🧪 12. Escribir pruebas funcionales limpias en OCaml (`tests/run_tests.ml` y `make test`)

Para probar el proyecto sin depender de herramientas externas pesadas ni variables mutables, en `tests/run_tests.ml` (invocado automáticamente por la regla `make test` del `Makefile`) aplicamos los mismos principios funcionales del núcleo:

* **Funciones de aserción que devuelven `result` (`(unit, string) result`):** cada grupo de pruebas (`test_validation_errors`, `test_machines_and_blocking`, `test_complexity_and_cli`) devuelve `Ok ()` o `Error mensaje`, encadenándose con `Result.bind`.
* **Archivos temporales limpios (`Filename.temp_file` + `Sys.remove`):** nos permiten probar archivos vacíos, JSON rotos o reglas inválidas en disco y borrarlos al terminar.
* **Salida explícita en `stdout` / `stderr` y código de retorno (`exit 0` / `exit 1`):** facilita comprobar con `make test` o en scripts automatizados si toda la batería pasó o qué prueba falló.

⬆️ [Volver arriba](#arriba)

---

<a id="s13"></a>
## 📝 13. Convención de comentarios en el código de `ft_turing`

Para que cualquier persona pueda leer el código sin perderse:

1. **Cada función** lleva un comentario inicial que explica **qué hace**, **cómo lo hace**, **por qué se ha diseñado así** y **para qué sirve** dentro del proyecto.
2. **Las líneas clave** llevan comentarios breves en español explicando el paso concreto que se realiza.
3. **Nada de `;;`** en los archivos `.ml` o `.mli`.

⬆️ [Volver arriba](#arriba)

---

<a id="s14"></a>
## 🗺️ 14. Índice de módulos acumulados

* **`src/types.ml`** *(completado)*: define los tipos fundamentales del modelo de Máquina de Turing, el estado de la cinta, el resultado de cada paso y los tipos de error.
* **`src/tape.ml`** *(completado)*: implementa la creación, lectura, escritura, movimiento de cabezal y formateo visible de la cinta infinita (`<x>`).
* **`src/machine.ml`** *(completado)*: implementa la comprobación de estados finales, búsqueda de transiciones, ejecución de un paso (`step_once`) y simulación recursiva completa (`run_simulation`) con detección de bloqueos.
* **`src/complexity.ml`** *(completado)*: mide pasos ejecutados, ejecuta muestreos de tamaño creciente y clasifica la complejidad temporal (`O(1)`, `O(n)`, `O(n^2)`, etc.).
* **`src/parser.ml`** *(completado)*: implementa lectura segura de archivos, parseo JSON sin *crashes*, validación sintáctica y semántica de la máquina y validación de la cadena de entrada.
* **`src/formatter.ml`** *(completado)*: formatea la cabecera de la máquina, las transiciones, la traza paso a paso de cinta y cabezal, el informe de complejidad combinado, el mensaje de uso y la escritura segura a archivo.
* **`src/main.ml`** *(completado)*: analiza argumentos de línea de comandos (`-h`, `--help`, `--complexity`), ejecuta la simulación de forma controlada y gestiona salidas y códigos de retorno.
* **`Makefile`** *(completado)*: compila con `ocamlc` y `ocamlopt`, incluye `parser` en el orden de módulos, verifica/instala dependencias vía `OPAM` y expone `make test`.
* **`machines/*.json`** *(completados)*: las 5 descripciones JSON requeridas (`unary_add.json`, `palindrome.json`, `0n1n.json`, `0_2n.json`, `universal_unary_add.json`).
* **`tests/run_tests.ml`** *(completado)*: batería de pruebas automatizadas en OCaml funcional para validaciones, las 5 máquinas, bloqueos, complejidad y CLI.

⬆️ [Volver arriba](#arriba)

---

<a id="s15"></a>
## 🛡️ 15. Ampliación: Razones de crecimiento relativo y casos borde en la auditoría final

Siguiendo la filosofía de sumar sobre la base ya construida, en la revisión final del proyecto se han reforzado dos puntos clave del código OCaml:

### 📈 15.1. Factor de crecimiento entre muestras consecutivas en `classify_growth` (`src/complexity.ml`)
Además de comparar $\text{pasos}/n$ y $\text{pasos}/n^2$ frente a umbrales fijos, `classify_growth` mantiene en su tupla acumuladora de `List.fold_left` el registro anterior (`prev`) para calcular el factor `steps_f /. prev_steps` al duplicar el tamaño de entrada:
* Si `max_lin_r <= 1.5` y el factor entre muestras se mantiene cerca de `1.0` (`<= 1.25`), la curva es **constante** ($O(1)$).
* Si `max_lin_r <= 6.0` y al duplicar $n$ los pasos crecen aproximadamente por un factor $\le 2.6$, la curva es **lineal** ($O(n)$).
* Si `max_quad_r <= 4.0` y el factor de crecimiento se mantiene $\le 4.5$ (el comportamiento teórico de duplicar $n$ en un algoritmo $O(n^2)$, donde $(2n)^2 = 4n^2$), se clasifica como **cuadrática** ($O(n^2)$).

### 🧪 15.2. Pruebas de bloqueo ante entradas parcialmente válidas (`tests/run_tests.ml`)
Un caso borde habitual en máquinas de Turing es una entrada que empieza bien (`"111+11="`) pero contiene caracteres extra después del delimitador esperado (`"111+11=1"`). En `tests/run_tests.ml`, `check_blocked` verifica que tanto `unary_add.json` como `universal_unary_add.json` devuelvan `Error (ExecutionError _)` en ese escenario, garantizando que nunca acepten resultados con símbolos residuales en la cinta.

⬆️ [Volver arriba](#arriba)

---

<a id="s16"></a>
## 🔗 Recursos oficiales y lecturas relacionadas

* [Documentación oficial de OCaml](https://ocaml.org/docs/)
* [Gestor de paquetes OPAM](https://opam.ocaml.org/)
* [Repositorio de Yojson](https://github.com/ocaml-community/yojson)
* [README del proyecto](./README.md) · [Guía JSON](./json.md) · [Fundamentos de la máquina de Turing](./m_turing.md)

---

**Autor:** sternero<br>
Hecho con ❤️ en [42 Málaga](https://www.42malaga.com/)<br>
*Última actualización: diciembre de 2026*

⬆️ [Volver arriba](#arriba)