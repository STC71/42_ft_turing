<a id="arriba"></a>
# ⚙️ ft_turing — Simulador Funcional de Máquina de Turing

<div align="center">

[![OCaml](https://img.shields.io/badge/OCaml-EC6813?style=for-the-badge)](https://ocaml.org/docs/)
[![Yojson](https://img.shields.io/badge/Yojson-4B6B88?style=for-the-badge)](https://github.com/ocaml-community/yojson)
[![JSON](https://img.shields.io/badge/JSON-000000?style=for-the-badge)](https://www.json.org/json-es.html)
[![OPAM](https://img.shields.io/badge/OPAM-EC6813?style=for-the-badge)](https://opam.ocaml.org/)
[![GNU Make](https://img.shields.io/badge/GNU_Make-427819?style=for-the-badge)](https://www.gnu.org/software/make/)
[![42 Málaga](https://img.shields.io/badge/42-Malaga-00A3E0?style=for-the-badge)](https://www.42malaga.com/)

</div>

> **«Comprender cómo funciona una máquina de cálculo desde su raíz nos permite ver el software no como magia oscura, sino como reglas claras aplicadas paso a paso.»**

La máquina de Turing, concebida por **Alan Turing** en 1936, es un pilar fundamental en la historia de la informática. <br>
Este concepto revolucionario representa un modelo teórico de computación, poniendo las bases de cómo las máquinas podrían procesar información de manera universal. <br>
Su importancia histórica radica en que proporcionó el marco conceptual esencial para la construcción de computadoras modernas. <br>
Alan Turing introdujo la noción de "problema decidible" en sus investigaciones durante la década de 1930. 
> La decibilidad es un concepto clave en la teoría de la computación que se refiere a la capacidad de un problema para ser resuelto mediante un algoritmo. <br>Un problema es decidible si existe un procedimiento sistemático que puede determinar la respuesta correcta para cada instancia del problema en un tiempo finito. <br> Este concepto es fundamental para entender qué problemas pueden ser abordados por una máquina de Turing y cuáles están más allá de los límites de la computación. <br> Además, la decibilidad es esencial para comprender la naturaleza de los problemas y desarrollar así soluciones algorítmicas efectivas.

En resumen: el trabajo de **Alan Turing** estableció un marco teórico para explorar los límites de lo que puede ser computado, utilizando la máquina de Turing como modelo para representar algoritmos. 
La Máquina de Turing no solo impulsó el desarrollo tecnológico, sino que también transformó la comprensión misma de lo que es posible computar.

> ft_turing es un simulador en paradigma funcional de una Máquina de Turing determinista de una sola cinta y un solo cabezal, alimentada mediante descripciones en formato JSON.

El proyecto está diseñado para cumplir de forma estricta con todas las especificaciones técnicas, de estilo funcional, de robustez y de evaluación, incluyendo la parte obligatoria completa del proyecto y el módulo adicional de **complejidad temporal**.

📚 **Documentación didáctica enlazada del proyecto:**
* 🐫 **[`Ocaml.md`](./Ocaml.md):** guía completa paso a paso de OCaml desde cero aplicada al código de `ft_turing`, con ejemplos cotidianos.
* 🧩 **[`json.md`](./json.md):** guía visual y práctica para entender el formato JSON, las 5 máquinas de Turing y la codificación de la máquina simuladora.
* 🧠 **[`m_turing.md`](./m_turing.md):** explicación conceptual de la máquina de Turing, las máquinas implementadas y la complejidad temporal.

### 🧭 Índice

- [Qué es una máquina de Turing](#concepto)
- [Requisitos del proyecto](#requisitos)
- [Compilación y uso rápido](#compilar)
- [Flujo de ejecución](#flujo)
- [Máquinas incluidas](#maquinas)
- [Crear una máquina propia](#maquina-propia)
- [Complejidad temporal](#complejidad)
- [Pruebas](#pruebas)
- [Solución de problemas](#ayuda)
- [Estructura](#estructura)
- [Estado del proyecto](#estado)
- [Auditoría y casos borde](#auditoria)

---

<a id="concepto"></a>
## 🧠 ¿Qué es una Máquina de Turing?

La máquina de Turing ha sido fundamental en la desarrollo de la informática moderna. <br>
Al proporcionar un modelo teórico para la computación, Turing estableció las bases sobre las cuales se construyeron las computadoras actuales. <br>
La idea de una máquina capaz de ejecutar cualquier algoritmo ha influido en el diseño de los sistemas informáticos, permitiendo la creación de dispositivos que procesan información de manera eficiente y versátil.

**¿Cómo funciona?**


Imagina una **tira de papel dividida en casillas** que se extiende sin fin hacia la izquierda y hacia la derecha (la **cinta**), y un **operario o lector** situado sobre una casilla concreta en cada instante (el **cabezal**).

En cada paso, el operario mira:
1. En qué **estado** mental o de tarea se encuentra (por ejemplo, *«buscando el signo igual»* o *«borrando un uno»*).
2. Qué **símbolo** hay escrito en la casilla que tiene justo delante.

Según una tabla de reglas (**transiciones**), decide tres cosas al instante:
* Qué símbolo **escribir** en la casilla actual (puede ser el mismo o cambiarlo).
* Hacia dónde **moverse** el cabezal: un paso a la **izquierda** (`LEFT`) o un paso a la **derecha** (`RIGHT`).
* A qué **estado** pasar en el siguiente turno.

Con este mecanismo tan simple —leer, escribir, moverse y cambiar de estado— se puede formalizar cualquier algoritmo computable.

**¿Por qué es tan importante?**

> La Máquina de Turing es importante porque demostró en 1936 que **cualquier cálculo o tarea lógica se puede resolver siguiendo pasos muy simples y automáticos**, sentando la base de todos los ordenadores modernos.

* Aunque sus pasos son mínimos, una Máquina de Turing puede ejecutar cualquier algoritmo o cálculo que haga un ordenador moderno, siempre que tenga tiempo y memoria suficientes. 
* Sirve para saber qué problemas se pueden resolver con reglas paso a paso y cuáles no.
* El concepto de computación universal introducido por Turing ha sido clave para el avance de la tecnología digital. Las computadoras modernas, desde los teléfonos inteligentes hasta los superordenadores, se basan en principios que Turing describió hace más de ocho décadas. Su visión de una máquina capaz de simular cualquier proceso computacional ha permitido el desarrollo de software y hardware que transforman cómo vivimos y trabajamos.
* La máquina de Turing sigue siendo un modelo esencial para entender y expandir las capacidades de las máquinas en el mundo digital actual.
  
> Se trata de una de las ideas más influyentes de la informática teórica pese a no haberse construido como una máquina física.

- Es el modelo de las computadoras actuales: Explicó cómo una máquina puede leer datos, cambiar su estado y seguir instrucciones paso a paso. Hoy, cualquier móvil o PC funciona bajo esa misma lógica básica.
- Definió qué es un algoritmo: Ayudó a poner reglas claras a la idea de «algoritmo» (una receta exacta de pasos para resolver un problema).
- Mostró los límites de calcular: Sirvió para entender qué problemas sí puede resolver una máquina y cuáles no, incluso si tiene tiempo y memoria de sobra.
- Impulsó el software y la IA: Al imaginar una máquina capaz de ejecutar distintas instrucciones según los datos, abrió el camino a los programas informáticos y a la inteligencia artificial.

### 📽️ Videos relacionados:
¿Qué es una máquina de Turing? [Video 1](https://youtu.be/iaXLDz_UeYY?si=43sdzoffSOgNZHwl) ... [Video 2](https://youtu.be/Es2NwtUwVc0?si=i5A_nz_R9XnFTtu_) ... [Video 3](https://youtu.be/NS-NQ5mCSs8?si=c8eRAuOsn6J1EAAJ)

⬆️ [Volver arriba](#arriba)


---

<a id="requisitos"></a>
## 📋 Requisitos y Reglas del Proyecto

Para que la implementación sea válida y supere con excelencia tanto la revisión de código como la defensa técnica, se respetan las siguientes exigencias:

| Ámbito | Regla / Exigencia | Detalle clave |
| :--- | :--- | :--- |
| **Paradigma** | Programación funcional estricta | Priorizar inmutabilidad, recursión, `map`, `fold`, `iter`, funciones anónimas y constantes; evitar lógica imperativa innecesaria. |
| **Sintaxis OCaml** | Sin `;;` en código fuente | El token `;;` pertenece al intérprete interactivo y **nunca** debe aparecer en los archivos entregados. |
| **Compilación y OPAM** | `Makefile` con `ocamlc` y `ocamlopt` | Requiere `make` y `opam` instalados; comprueba el switch e instala mediante OPAM las herramientas OCaml y librerías que falten. Compila en bytecode y código nativo. |
| **Interfaz CLI** | Soporte de `-h`, `--help` y `--complexity` | Muestra la ayuda (`ft_turing [-h] [--complexity] jsonfile input`) y permite activar el informe de complejidad temporal. |
| **Validación JSON e input** | Cero *crashes* y rechazo seguro | Valida sintaxis y semántica del JSON y de la entrada; rechaza archivos inexistentes, vacíos, mal formados o inconsistentes con mensajes claros. |
| **Reglas del alfabeto** | Caracteres de longitud 1 y `blank` | Cada símbolo del alfabeto tiene longitud exacta de `1`; el carácter `blank` pertenece al alfabeto y **nunca** puede formar parte de la entrada. |
| **Ejecución y bloqueo** | Traza paso a paso y detección de bloqueo | Muestra al menos el estado de la cinta y la posición del cabezal en cada transición (en terminal o archivo) y avisa claramente si la máquina queda bloqueada. |
| **Bonus (Complejidad)** | Análisis de complejidad temporal | Calcula y clasifica el crecimiento temporal (`O(1)`, `O(n)`, `O(n^2)`, etc.) del algoritmo ejecutado cuando la parte obligatoria está perfecta. |
| **Defensa del código** | Dominio total del diseño | Todo el código debe estar claro, modular y explicado para poder justificar cualquier decisión durante la evaluación. |

⬆️ [Volver arriba](#arriba)

---

<a id="compilar"></a>
## 🛠️ Compilación y Uso Rápido

```bash
# Muestra los comandos disponibles del Makefile
make help

# Compila en código nativo y bytecode; instala las dependencias OPAM que falten
make build

# Muestra la ayuda del programa
./ft_turing --help

# Ejecuta las 5 máquinas incluidas en machines/
./ft_turing machines/unary_add.json "111+11="
./ft_turing machines/palindrome.json "1001"
./ft_turing machines/0n1n.json "000111"
./ft_turing machines/0_2n.json "0000"
./ft_turing machines/universal_unary_add.json "A:1.+=/I:S/F:H/T:S1>L1R;L1>L1R;L+>C1R;C1>R1R;R1>R1R;R=>V.R;V.>E.L;E1>H.L#111+11="

# Ejecuta una máquina mostrando además el informe de complejidad temporal (Bonus)
./ft_turing --complexity machines/0_2n.json "0000"

# Compila y ejecuta directamente la batería de pruebas mediante el Makefile
make test
```

⬆️ [Volver arriba](#arriba)

---

<a id="flujo"></a>
## 🔄 Flujo de Ejecución

```text
Argumentos CLI
      |
      v
Leer JSON --> Validar maquina e input
                    |
                    v
             Ejecutar transiciones
               /             \
              v               v
       Traza de cinta    --complexity
               \             /
                +-----+-----+
                      |
                      v
             Resultado o error claro
```

⬆️ [Volver arriba](#arriba)

---

<a id="maquinas"></a>
## 🤖 Las 5 Máquinas de Turing Incluidas (`machines/`)

Tienes la explicación detallada, paso a paso y con ejemplos en **[`json.md`](./json.md)**:

1. **`machines/unary_add.json` (Suma unaria):** suma dos números en notación unaria con formato `1...+1...=` (por ejemplo `111+11=` → `11111`) y bloquea de forma controlada entradas con formato inválido.
2. **`machines/palindrome.json` (Palíndromo):** decide si la cadena sobre `{0, 1}` es un palíndromo, escribiendo `'y'` o `'n'` a la derecha del último carácter antes de detenerse.
3. **`machines/0n1n.json` (Lenguaje $0^n1^n$):** decide si la entrada pertenece al lenguaje $0^n1^n$ (por ejemplo `000111` o `0000011111`), escribiendo `'y'` o `'n'` a la derecha del último carácter antes de detenerse.
4. **`machines/0_2n.json` (Lenguaje $0^{2n}$):** decide si la entrada es una cadena de ceros de longitud par (por ejemplo `00` o `0000`, pero no `000` ni `00000`), escribiendo `'y'` o `'n'` a la derecha del último carácter antes de detenerse.
5. **`machines/universal_unary_add.json` (Simulador de suma unaria):** máquina capaz de simular `unary_add` recibiendo en su cinta su alfabeto, estados, transiciones e input codificados.

⬆️ [Volver arriba](#arriba)

---

<a id="maquina-propia"></a>
## 🧩 Crear y Ejecutar una Máquina Propia

El simulador carga la descripción desde el archivo JSON indicado en la línea de comandos, por lo que puedes probar una máquina nueva sin modificar el código OCaml. Cada descripción debe incluir los siete campos obligatorios:

| Campo | Qué contiene |
|---|---|
| `name` | Nombre no vacío de la máquina. |
| `alphabet` | Símbolos únicos de un carácter, incluido el símbolo blanco. |
| `blank` | Símbolo blanco; debe pertenecer al alfabeto y no aparecer en la entrada. |
| `states` | Estados únicos y no vacíos. |
| `initial` | Estado inicial, declarado en `states`. |
| `finals` | Lista de estados de parada, incluidos en `states`. |
| `transitions` | Reglas agrupadas por estado de origen. |

Cada transición indica qué hacer al leer un símbolo:

```json
{ "read": "1", "to_state": "HALT", "write": "1", "action": "RIGHT" }
```

La regla escribe `1`, mueve el cabezal una casilla a la derecha y cambia al estado `HALT`. Las acciones válidas son `LEFT` y `RIGHT`; asegúrate también de que cada transición apunte a un estado declarado y no haya dos reglas para el mismo símbolo leído en un estado. La [guía de JSON](./json.md) explica el formato completo con ejemplos.

Guarda la descripción, por ejemplo, como `machines/mi_maquina.json`, y ejecútala igual que las incluidas:

```bash
./ft_turing machines/mi_maquina.json "111"
./ft_turing --complexity machines/mi_maquina.json "111"
```

El programa valida el JSON y la entrada antes de simular. Si una configuración no tiene una transición aplicable y no está en un estado final, informa del bloqueo en lugar de continuar silenciosamente.

⬆️ [Volver arriba](#arriba)

---

<a id="complejidad"></a>
## 📊 Bonus: Módulo de Complejidad Temporal (`src/complexity.ml` y `--complexity`)

El módulo `src/complexity.ml`, integrado directamente en `src/formatter.ml` y `src/main.ml` mediante la opción **`--complexity`**, implementa en estilo puramente funcional el análisis de **complejidad temporal** (`O(1)`, `O(log n)`, `O(n)`, `O(n log n)`, `O(n^2)`, `O(2^n)`, `O(n!)`):
* Cuenta el número exacto de transiciones ejecutadas a partir del historial inmutable de configuraciones (`count_executed_steps`).
* Genera entradas de prueba de tamaño creciente compatibles con el alfabeto de la máquina (`build_probe_inputs` y `collect_samples`).
* Clasifica la curva de crecimiento observada (`classify_growth`) y adjunta el informe al final de la traza cuando se pasa `--complexity`.

⬆️ [Volver arriba](#arriba)

---

<a id="pruebas"></a>
## 🧪 Batería de Pruebas (`tests/run_tests.ml` y `make test`)

La suite en `tests/run_tests.ml` (ejecutable cómodamente con **`make test`**) comprueba de forma funcional y sin *crashes*:
* **Validaciones de archivos, JSON y `input`:** rutas inexistentes, archivos vacíos, JSON mal formados, símbolos de longitud distinta de 1, `blank` en la entrada o símbolos fuera del alfabeto.
* **Simulación y bloqueo de las 5 máquinas:** cintas finales esperadas en `unary_add`, `palindrome`, `0n1n`, `0_2n` y `universal_unary_add`, así como detección de bloqueo (`ExecutionError`) en entradas inválidas.
* **Complejidad y CLI:** cálculo de muestras y estimación asintótica en `Complexity`, más soporte de `--help` y `--complexity`.

⬆️ [Volver arriba](#arriba)

---

<a id="ayuda"></a>
## 🧰 Solución de Problemas

| Situación | Qué comprobar |
|---|---|
| `make` no genera el ejecutable | `make` muestra la ayuda; ejecuta `make build` para compilar y crear `./ft_turing`. |
| Falla la comprobación de dependencias | El Makefile requiere que `opam` esté instalado. Después configura el switch e instala mediante OPAM las herramientas OCaml y `yojson` que falten. |
| El programa rechaza el archivo o la entrada | Comprueba que el JSON tenga los siete campos obligatorios, que todos los símbolos de la entrada pertenezcan al alfabeto y que no incluyas el símbolo `blank`. |
| La máquina termina con un bloqueo | Revisa que exista una transición para el estado y símbolo actuales, o que la máquina llegue a uno de sus estados finales. Un bloqueo indica que no hay una regla aplicable. |
| Quieres empezar desde una compilación limpia | Ejecuta `make fclean` y después `make build`; esto elimina los binarios y artefactos generados por el proyecto antes de recompilar. |

⬆️ [Volver arriba](#arriba)

---

<a id="estructura"></a>
## 🗂️ Estructura del Repositorio

```text
ft_turing/
+-- Makefile          # Compilacion, dependencias OPAM y pruebas
+-- README.md         # Guia general y comandos del proyecto
+-- Ocaml.md          # Guia practica de OCaml funcional
+-- json.md           # Formato JSON y maquinas implementadas
+-- m_turing.md       # Fundamentos y conceptos teoricos
+-- src/              # Codigo fuente en OCaml
+-- machines/         # Descripciones JSON de las maquinas
+-- tests/            # Bateria de pruebas automatizadas
```

⬆️ [Volver arriba](#arriba)

---

<a id="estado"></a>
## 🚧 Estado Actual del Avance

* **`src/types.ml`**, **`src/tape.ml`**, **`src/machine.ml`**, **`src/complexity.ml`**, **`src/parser.ml`**, **`src/formatter.ml`**, **`src/main.ml`** y **`Makefile`** *(completados e integrados con `parser`, `--complexity` y `make test`)*.
* **`machines/unary_add.json`**, **`machines/palindrome.json`**, **`machines/0n1n.json`**, **`machines/0_2n.json`** y **`machines/universal_unary_add.json`** *(completados)*.
* **`tests/run_tests.ml`** *(completado: cubre validaciones, las 5 máquinas, bloqueos, complejidad y opciones CLI)*.
* **`Ocaml.md`**, **`json.md`** y **`README.md`** *(ampliados y enlazados entre sí al finalizar todas las implementaciones)*.

⬆️ [Volver arriba](#arriba)

---

<a id="auditoria"></a>
## 🛡️ Auditoría Final de Calidad y Casos Borde (Preparación 125 %)

Tras revisar de extremo a extremo el motor funcional, las 5 descripciones JSON, el módulo de complejidad y la suite de pruebas frente a la especificación del proyecto, se han consolidado los siguientes refinamientos sin alterar la arquitectura base:

* **Verificación estricta de fin de cinta en `unary_add.json` y `universal_unary_add.json`:** además de validar la presencia de ambos sumandos y del signo `=`, las máquinas comprueban ahora mediante los estados `verify_end` / `sim_V` que tras `=` solo exista el carácter blanco `.`, bloqueando de forma controlada entradas con basura posterior como `"111+11=1"` o `"111+11=="`.
* **Higiene de estados en `palindrome.json`:** se ha depurado la lista de estados declarados manteniendo únicamente los estados alcanzables en la máquina determinista.
* **Clasificación asintótica reforzada en `src/complexity.ml`:** `classify_growth` evalúa conjuntamente las cotas de razón ($\text{pasos}/n$ y $\text{pasos}/n^2$) y el factor de crecimiento relativo entre muestras consecutivas (`max_step_factor`) para distinguir con mayor precisión curvas constantes, lineales, cuadráticas y exponenciales.
* **Cobertura ampliada en `tests/run_tests.ml`:** la batería verifica tanto las cintas finales exactas de las 5 máquinas (incluyendo `universal_unary_add.json` con su cadena de reglas actualizada) como el bloqueo controlado ante símbolos residuales tras `=`.

⬆️ [Volver arriba](#arriba)

---

**Autor:** sternero<br>
Hecho con ❤️ en [42 Málaga](https://www.42malaga.com/)<br>
*Última actualización: diciembre de 2026*

⬆️ [Volver arriba](#arriba)