<a id="arriba"></a>
# 🧩 Guía visual y práctica de JSON para `ft_turing`

<div align="center">

[![OCaml](https://img.shields.io/badge/OCaml-EC6813?style=for-the-badge)](https://ocaml.org/docs/)
[![Yojson](https://img.shields.io/badge/Yojson-4B6B88?style=for-the-badge)](https://github.com/ocaml-community/yojson)
[![JSON](https://img.shields.io/badge/JSON-000000?style=for-the-badge)](https://www.json.org/json-es.html)
[![OPAM](https://img.shields.io/badge/OPAM-EC6813?style=for-the-badge)](https://opam.ocaml.org/)
[![GNU Make](https://img.shields.io/badge/GNU_Make-427819?style=for-the-badge)](https://www.gnu.org/software/make/)
[![42 Málaga](https://img.shields.io/badge/42-Malaga-00A3E0?style=for-the-badge)](https://www.42malaga.com/)

</div>

> **«Un buen formato de datos es como una partitura musical bien escrita: cualquier intérprete puede leerla sin dudas y ejecutar exactamente la melodía prevista.»**

Esta guía está diseñada para que **cualquier persona** —sin necesidad de saber programación, ni JSON, ni teoría de autómatas— pueda abrir cualquiera de los ficheros `.json` de la carpeta `machines/` y entender **qué significa cada línea, cómo funciona cada máquina paso a paso y por qué está construida así**.

🔗 **Navegación cruzada de la documentación:**

* 🏠 [**`README.md`**](./README.md) — Visión general del proyecto, historia de la Máquina de Turing, compilación y uso.

* 🐫 [**`Ocaml.md`**](./Ocaml.md) — Guía práctica de OCaml desde cero aplicada al código del simulador.
* 🧠 [**`m_turing.md`**](./m_turing.md) — Fundamentos conceptuales, ejecución de las máquinas y complejidad temporal.

### 🧭 Índice

- [1. JSON explicado de forma sencilla](#json-intro)
- [2. Estructura de una máquina JSON](#json-esquema)
- [Cómo leer una transición](#json-regla)
- [3. Las cinco máquinas](#json-maquinas)
  - [Suma unaria](#json-unary)
  - [Palíndromos](#json-palindrome)
  - [Lenguaje $0^n1^n$](#json-0n1n)
  - [Lenguaje $0^{2n}$](#json-02n)
  - [Máquina universal](#json-universal)
- [4. Pruebas](#json-pruebas)
- [5. Auditoría y casos borde](#json-auditoria)
- [Lecturas relacionadas](#json-lecturas)

---

<a id="json-intro"></a>
## 📦 1. ¿Qué es JSON en palabras de andar por casa?

**JSON** (*JavaScript Object Notation*, notación de objetos de JavaScript) es un formato de texto para representar datos con **llaves `{ }`**, **corchetes `[ ]`** y **parejas `"clave": valor`**.

### 🗂️ Analogía cotidiana: una ficha de biblioteca

Imagina una ficha de cartulina donde apuntas los datos de un libro:

* Un **objeto JSON `{ ... }`** es la ficha completa con campos con nombre (`"titulo"`, `"autor"`, `"paginas"`).

* Una **lista JSON `[ ... ]`** es una enumeración ordenada de elementos separados por comas (por ejemplo, una lista de capítulos).

* Una **cadena de texto `"..."`** es cualquier palabra o símbolo entre comillas dobles.

En `ft_turing`, cada archivo `.json` es la **ficha técnica completa de una Máquina de Turing**: dice cómo se llama, qué letras conoce, cuál es su casilla vacía, en qué estados puede estar y qué reglas sigue en cada situación.

⬆️ [Volver arriba](#arriba)

---

<a id="json-esquema"></a>
## 🏗️ 2. Anatomía de una Máquina de Turing en JSON

Todos los archivos de `machines/` siguen exactamente la misma plantilla con **7 campos obligatorios**:

| Campo JSON | Tipo | ¿Qué representa? | Regla estricta de validación | 
| ----- | ----- | ----- | ----- | 
| **`"name"`** | Texto (`string`) | El nombre identificador de la máquina. | No puede estar vacío. | 
| **`"alphabet"`** | Lista de textos | Todos los símbolos que la máquina puede leer o escribir en la cinta. | Cada elemento debe tener **longitud exacta de 1 carácter** y no repetirse. | 
| **`"blank"`** | Texto (`string`) | El carácter que representa una casilla vacía de la cinta infinita. | Debe tener longitud 1, **pertenecer a `alphabet`** y **no aparecer nunca en el `input`**. | 
| **`"states"`** | Lista de textos | Todos los estados mentales o fases posibles de la máquina. | Lista no vacía, sin nombres vacíos ni duplicados. | 
| **`"initial"`** | Texto (`string`) | El estado en el que arranca la máquina en el paso `0`. | Debe pertenecer a `states`. | 
| **`"finals"`** | Lista de textos | Los estados de parada válida donde la máquina termina su trabajo. | Debe ser un subconjunto válido de `states`. | 
| **`"transitions"`** | Objeto (`{ ... }`) | El libro de instrucciones agrupado por estado. | Cada clave debe estar en `states` y contener una lista de reglas deterministas. | 

```text
Archivo JSON --> parseo --> validacion de campos y reglas --> maquina lista
                                      |
                                      +-- si algo no cuadra: error explicito
```

⬆️ [Volver arriba](#arriba)

---

<a id="json-regla"></a>
### 🔎 ¿Cómo se lee una regla dentro de `"transitions"`?

Cada regla tiene 4 piezas:

```json
{ "read": "1", "to_state": "scan_left_ones", "write": "1", "action": "RIGHT" }
```

Léelo como una frase en español:

> *«Si estoy en este estado y **leo (`read`)** un `'1'` bajo el cabezal, **escribo (`write`)** un `'1'`, muevo el cabezal un paso a la **derecha (`action`: `RIGHT` o `LEFT`)** y paso al estado **`to_state`** (`scan_left_ones`).»*

```text
(estado actual, simbolo leido)
             |
             v
          transicion
             |
             +-- escribir un simbolo
             +-- mover LEFT o RIGHT
             +-- cambiar al estado destino
```

⬆️ [Volver arriba](#arriba)

---

<a id="json-maquinas"></a>
## 🤖 3. Las 5 Máquinas de Turing de `machines/` explicadas paso a paso

<a id="json-unary"></a>
### ➕ Máquina 1: `machines/unary_add.json` — Suma unaria

#### 💡 ¿Qué es la notación unaria?

En lugar de escribir `3 + 2 = 5` en base 10, en **unario** cada número se representa con tantos palotes (`1`) como indique su valor:

* El `3` se escribe `111`.

* El `2` se escribe `11`.

* La operación `3 + 2 =` se escribe en la cinta como: **`111+11=`**.

#### ⚙️ ¿Cómo resuelve la suma nuestra máquina?

1. **`start`**: verifica que el primer sumando tenga al menos un `1`.

2. **`scan_left_ones`**: avanza hacia la derecha saltando todos los `1` del primer número hasta encontrar el símbolo `+`. Cuando lo ve, **cambia el `+` por un `1`** (uniendo ambos grupos de unos).

3. **`check_second_operand`**: comprueba que después del `+` haya al menos un `1` válido.

4. **`scan_right_ones`**: sigue avanzando hasta encontrar el signo `=`, borra el `=` escribiendo `.` (blanco) y pasa a verificar que no quede basura detrás.

5. **`verify_end`**: comprueba que la casilla siguiente al `=` sea el blanco `.` antes de retroceder hacia la izquierda.

6. **`erase_extra`**: como al sustituir `+` por `1` añadimos un `1` de más, borra ese último `1` escribiendo `.` y entra en **`HALT`**.

#### 🧪 Ejemplos de prueba y complejidad esperada

* **Entrada válida:** `"111+11="` → Resultado en cinta: **`11111`** (5 unos).

* **Entradas inválidas:** `"111="` (falta `+` y segundo sumando) o `"111+11=1"` (basura tras `=`) → La máquina detecta que no hay regla válida y **se bloquea** informando con claridad.

* **Complejidad temporal teórica:** $O(n)$ (recorre la cinta de izquierda a derecha una sola vez y retrocede una casilla).

⬆️ [Volver arriba](#arriba)

---

<a id="json-palindrome"></a>
### 🔄 Máquina 2: `machines/palindrome.json` — Decisor de palíndromos

#### 💡 ¿Qué problema resuelve?

Un **palíndromo** es una palabra que se lee igual de izquierda a derecha que de derecha a izquierda (por ejemplo `1001`, `01010`, `11`).
Antes de detenerse, la máquina debe escribir **`'y'`** (sí) o **`'n'`** (no) **justo a la derecha del carácter más a la derecha de la cinta**.

#### ⚙️ ¿Cómo funciona por dentro?

Piensa en comprobar una palabra tapando con fichas de colores los extremos que ya has comparado:

1. **`check_next`**: lee el primer carácter sin marcar de la izquierda:

   * Si es `0`, lo marca como `X` y pasa a `match_zero_go_right`.

   * Si es `1`, lo marca como `Y` y pasa a `match_one_go_right`.

   * Si ya solo quedan marcas (`X`/`Y`) o blanco (`.`), significa que todos los pares coincidieron: avanza hasta el borde derecho y escribe **`'y'`**.

2. **`match_zero_go_right` / `match_one_go_right`**: viaja hasta el final de la parte aún sin marcar de la derecha.

3. **`match_zero_check_end` / `match_one_check_end`**: mira el último carácter sin marcar:

   * Si coincide con el de la izquierda, lo marca (`X` o `Y`) y regresa hacia la izquierda (`return_left`) para repetir con el siguiente par.

   * Si no coincide, avanza hasta el extremo derecho de la palabra (`fail_go_end`) y escribe **`'n'`**.

#### 🧪 Ejemplos de prueba y complejidad esperada

* `"1001"` → Cinta final: `XYYX<y>` (termina en `HALT` con **`y`** a la derecha).

* `"1010"` → Cinta final: `X010<n>` (termina en `HALT` con **`n`** a la derecha).

* **Complejidad temporal teórica:** $O(n^2)$ (en cada una de las $n/2$ parejas recorre la cinta de extremo a extremo).

⬆️ [Volver arriba](#arriba)

---

<a id="json-0n1n"></a>
### ⚖️ Máquina 3: `machines/0n1n.json` — Lenguaje $0^n1^n$

#### 💡 ¿Qué problema resuelve?

Decide si la entrada está formada por $n$ **ceros seguidos exactamente de** $n$ **unos** (por ejemplo `000111` con $n=3$, o `0000011111` con $n=5$), escribiendo **`'y'`** o **`'n'`** a la derecha del último carácter antes de parar.

#### ⚙️ ¿Cómo funciona por dentro?

1. **`find_zero`**: busca el primer `0` sin marcar de la izquierda y lo marca como `X`.

   * Si en lugar de un `0` encuentra una `Y`, significa que ya no quedan ceros pendientes y pasa a `verify_no_extra_ones` para asegurarse de que no sobran unos al final.

   * Si encuentra un `1` suelto antes de tiempo, va al final (`fail_go_end`) y escribe **`'n'`**.

2. **`find_one`**: avanza hacia la derecha saltando ceros (`0`) y unos ya emparejados (`Y`) hasta encontrar el primer `1` libre, lo marca como `Y` y vuelve hacia la izquierda (`return_to_zero`).

   * Si llega al final (`.`) sin encontrar un `1` para ese `0`, escribe **`'n'`**.

3. **`verify_no_extra_ones`**: recorre las `Y` restantes; si llega al blanco `.` sin hallar ningún `0` ni `1` suelto, escribe **`'y'`**.

#### 🧪 Ejemplos de prueba y complejidad esperada

* `"000111"` → Cinta final: `XXXYYY<y>` (**`y`**).

* `"00011"` → Cinta final: `XXXYY<n>` (**`n`**, faltó un `1`).

* `"0101"` → Cinta final: `XY01<n>` (**`n`**, los ceros y unos están mezclados).

* **Complejidad temporal teórica:** $O(n^2)$ (va y vuelve emparejando cada `0` con su `1` correspondiente).

⬆️ [Volver arriba](#arriba)

---

<a id="json-02n"></a>
### 👯 Máquina 4: `machines/0_2n.json` — Lenguaje $0^{2n}$

#### 💡 ¿Qué problema resuelve?

Decide si la entrada es una cadena de ceros cuya longitud es un **número par** (`00`, `0000`, `000000`), y rechaza longitudes impares (`0`, `000`, `00000`) o símbolos distintos de `0`, escribiendo **`'y'`** o **`'n'`** a la derecha del último carácter.

#### ⚙️ ¿Cómo funciona por dentro?

Usa dos estados como un **interruptor de luz (encendido / apagado)**:

1. **`even_zeros`** *(estado inicial, cuenta par)*:

   * Si lee `0`, avanza a la derecha y cambia a `odd_zeros`.

   * Si lee `.` (fin de cadena), llevamos un número par de ceros: escribe **`'y'`** y entra en `HALT`.

2. **`odd_zeros`** *(cuenta impar)*:

   * Si lee `0`, avanza a la derecha y vuelve a `even_zeros`.

   * Si lee `.` (fin de cadena), llevamos un número impar de ceros: escribe **`'n'`** y entra en `HALT`.

#### 🧪 Ejemplos de prueba y complejidad esperada

* `"0000"` → Cinta final: `0000<y>` (**`y`**).

* `"00000"` → Cinta final: `00000<n>` (**`n`**).

* **Complejidad temporal teórica:** $O(n)$ (realiza una única pasada lineal sobre la cadena de entrada).

* **Comprobación con `--complexity`:** `./ft_turing --complexity machines/0_2n.json "0000"` muestra la traza y confirma el crecimiento lineal `O(n)`.

⬆️ [Volver arriba](#arriba)

---

<a id="json-universal"></a>
### 🌀 Máquina 5: `machines/universal_unary_add.json` — Simulador de `unary_add` codificado en cinta

#### 💡 ¿Por qué es tan especial esta máquina?

Alan Turing demostró que una Máquina de Turing puede recibir **en su propia cinta** la descripción de *otra* máquina (alfabeto, estados, transiciones) junto con los datos de entrada de esa máquina, y simularla paso a paso.

#### 🧬 Nuestro formato de codificación (`encoding`) en la cinta

Dividimos la cinta de entrada en **dos zonas separadas por `#`**:

```text
<DESCRIPCION_DE_LA_MAQUINA_SIMULADA>#<CINTA_DE_ENTRADA_SIMULADA>
```

Ejemplo completo de entrada para simular `111+11=`:

```text
A:1.+=/I:S/F:H/T:S1>L1R;L1>L1R;L+>C1R;C1>R1R;R1>R1R;R=>V.R;V.>E.L;E1>H.L#111+11=
```

| Segmento codificado | Significado | 
| ----- | ----- | 
| **`A:1.+=/`** | Alfabeto de la máquina simulada (`1`, `.`, `+`, `=`). | 
| **`I:S/`** | Estado inicial de la máquina simulada (`S` = `start`). | 
| **`F:H/`** | Estado final de la máquina simulada (`H` = `HALT`). | 
| **`T:S1>L1R;...`** | Lista de transiciones separadas por `;`. Cada regla `q r > q' w d` indica: desde el estado `q`, al leer `r`, pasa a `q'`, escribe `w` y mueve `d` (`L` o `R`). | 
| **`#`** | Separador entre el programa codificado y los datos de trabajo. | 
| **`111+11=`** | Cinta de entrada sobre la que opera la máquina simulada. | 

#### ⚙️ ¿Cómo ejecuta la simulación?

1. **`parse_header`**: recorre y valida los símbolos de la cabecera codificada (`A:`, `I:`, `F:`, `T:...`) hasta cruzar el separador `#`.

2. **`sim_S` → `sim_L` → `sim_C` → `sim_R` → `sim_V` → `sim_E` → `HALT`**: reproduce exactamente cada transición codificada sobre la zona de datos derecha, verificando con `sim_V` el fin de cinta tras `=` y dejando el resultado **`11111`** en la cinta al detenerse en `HALT`.

#### 🧪 Complejidad temporal esperada

* **Complejidad temporal teórica:** $O(n)$ (recorre la cabecera codificada y la suma unaria en una sola pasada lineal).

⬆️ [Volver arriba](#arriba)

---

<a id="json-pruebas"></a>
## 🧪 4. Cómo se prueban estos JSON en `tests/run_tests.ml` y `make test`

Ejecutando **`make test`** (que compila y lanza `tests/run_tests.ml`), se verifica automáticamente:
* Que las 5 máquinas de `machines/` se cargan, validan y producen la cinta final esperada (`1111<1>`, `XYYX<y>`, `XXXYYY<y>`, `0000<y>`, etc.).
* Que las entradas inválidas para una máquina (como `"111="` o `"111+11=1"` en `unary_add.json`) activan la detección de bloqueo (`ExecutionError`) sin crashear.
* Que archivos vacíos, JSON mal formados o entradas con caracteres prohibidos son rechazados de forma limpia.

⬆️ [Volver arriba](#arriba)

---

<a id="json-auditoria"></a>
## 🛡️ 5. Ampliación: Control de fin de cinta tras `=` y trazabilidad en defensa

En la auditoría final de las máquinas JSON se ha añadido una comprobación explícita de fin de entrada tras el signo `=` en las dos máquinas de suma unaria:

* **`verify_end` en `machines/unary_add.json`:** al leer `=`, la máquina escribe `.` y avanza una casilla a la derecha hacia `verify_end`. Solo si esa casilla contiene el símbolo blanco `.` retrocede hacia `erase_extra` para borrar el `1` sobrante; si encuentra cualquier otro carácter (como `"111+11=1"` o `"111+11=="`), queda bloqueada de forma controlada sin dar por buena una cinta sucia.
* **`sim_V` en `machines/universal_unary_add.json`:** replica exactamente esa misma verificación en la máquina simuladora (`R=>V.R;V.>E.L;E1>H.L`), manteniendo una correspondencia 1 a 1 entre la tabla de transiciones codificada en la cinta y los estados del JSON.
* **Limpieza de estados declarados en `machines/palindrome.json`:** todos los estados declarados en `"states"` forman parte activa del grafo de transiciones, facilitando su lectura y defensa en evaluación.

⬆️ [Volver arriba](#arriba)

---

<a id="json-lecturas"></a>
## 🔗 Recursos y siguientes lecturas

* 🏠 [**`README.md`**](./README.md)**:** comandos de ejecución, arquitectura general, módulo de complejidad, pruebas y contexto histórico.

* 🐫 [**`Ocaml.md`**](./Ocaml.md)**:** cómo lee, valida, ejecuta, prueba y analiza la complejidad nuestro código OCaml sin mutaciones ni *crashes*.
* 🧠 [**`m_turing.md`**](./m_turing.md) — Fundamentos teóricos y recorrido de las cinco máquinas.
* 📘 [JSON en español](https://www.json.org/json-es.html) — Referencia del formato JSON.
* 🧰 [Yojson](https://github.com/ocaml-community/yojson) — Biblioteca OCaml utilizada para leer JSON.

⬆️ [Volver arriba](#arriba)

---

**Autor:** sternero<br>
Hecho con ❤️ en [42 Málaga](https://www.42malaga.com/)<br>
*Última actualización: diciembre de 2026*

⬆️ [Volver arriba](#arriba)