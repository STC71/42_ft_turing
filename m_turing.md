<a id="arriba"></a>
# La máquina de Turing: de la intuición cotidiana a la computación universal

<div align="center">

[![OCaml](https://img.shields.io/badge/OCaml-EC6813?style=for-the-badge)](https://ocaml.org/docs/)
[![Yojson](https://img.shields.io/badge/Yojson-4B6B88?style=for-the-badge)](https://github.com/ocaml-community/yojson)
[![JSON](https://img.shields.io/badge/JSON-000000?style=for-the-badge)](https://www.json.org/json-es.html)
[![OPAM](https://img.shields.io/badge/OPAM-EC6813?style=for-the-badge)](https://opam.ocaml.org/)
[![GNU Make](https://img.shields.io/badge/GNU_Make-427819?style=for-the-badge)](https://www.gnu.org/software/make/)
[![42 Málaga](https://img.shields.io/badge/42-Malaga-00A3E0?style=for-the-badge)](https://www.42malaga.com/)

</div>

**Guía conceptual en castellano**, elaborada para acompañar el simulador de una Máquina de Turing de 42 Málaga.

🔗 **Documentación relacionada:** [README del proyecto](./README.md) · [Guía de OCaml](./Ocaml.md) · [Guía JSON](./json.md)

## 🧭 Índice

- [Introducción](#mt-introduccion)
- [Anatomía de la máquina](#mt-anatomia)
- [Ejecución paso a paso](#mt-pasos)
- [Reglas y simulador](#mt-simulador)
- [Cinco máquinas del proyecto](#mt-maquinas)
- [Complejidad temporal](#mt-complejidad)
- [Resumen](#mt-resumen)
- [Lecturas relacionadas](#mt-lecturas)

---

<a id="mt-introduccion"></a>
## Introducción: La Idea que Cambió el Mundo

En 1936, mucho antes de que existieran las pantallas táctiles, los microprocesadores o internet, el matemático británico **Alan Turing** se hizo una pregunta aparentemente filosófica: *¿Qué significa exactamente «calcular» o «seguir un procedimiento mecánico»?*

En aquella época, la palabra *computadora* no designaba un aparato electrónico, sino a una persona —generalmente un matemático o calculista— que pasaba horas resolviendo operaciones con lápiz, papel y una goma de borrar siguiendo reglas estrictas. Turing observó cómo trabajaba esa persona y destiló la esencia pura de todo cálculo posible en un modelo mental extraordinariamente simple.

El resultado fue la **Máquina de Turing**: un dispositivo imaginario que, pese a su sencillez casi infantil, es capaz de ejecutar **cualquier algoritmo que pueda concebirse**, desde sumar dos números hasta simular el clima o ejecutar otro programa dentro de sí misma.

⬆️ [Volver arriba](#arriba)

---

<a id="mt-anatomia"></a>
## Parte I: ¿Qué es una Máquina de Turing? (La Anatomía Básica)

Para entender una Máquina de Turing no hace falta saber matemáticas avanzadas. Basta con imaginar a un **archivero muy metódico sentado frente a una tira de papel interminable**.

### 1. Los Cuatro Componentes Esenciales

1. **La Cinta Infinita (La Memoria):**
   Imagina un rollo de papel dividido en casillas cuadradas, una al lado de la otra, tan largo como sea necesario tanto hacia la izquierda como hacia la derecha. Cada casilla puede contener **un único símbolo** (un `0`, un `1`, una letra, o estar en blanco). Si el archivero necesita más espacio en cualquiera de los dos extremos, simplemente pega un tramo nuevo de papel en blanco.

2. **El Cabezal de Lectura y Escritura (La Atención y el Lápiz):**
   Es el mecanismo que apunta a **una sola casilla** en cada instante. Puede hacer tres cosas muy sencillas:
   * **Leer** el símbolo escrito en esa casilla.
   * **Escribir** un nuevo símbolo encima (borrando el anterior, como usar lápiz y goma).
   * **Desplazarse** exactamente una casilla hacia la izquierda (`LEFT`) o hacia la derecha (`RIGHT`).

3. **El Registro de Estado (La Memoria Mental del Momento):**
   El archivero no recuerda toda la cinta de golpe, pero sí sabe **en qué fase de su tarea se encuentra**. Por ejemplo: *«Estoy buscando el signo más»*, *«Ya he tachado un cero, ahora voy a buscar un uno»* o *«He terminado»*. A cada una de estas situaciones la llamamos **estado**.

4. **La Tabla de Transiciones (El Manual de Instrucciones):**
   Es el reglamento fijo que gobierna todo el proceso. Cada regla tiene la forma:
   > *«Si estoy en el **estado X** y bajo el cabezal leo el **símbolo Y**, entonces escribo el **símbolo Z**, muevo el cabezal hacia **IZQUIERDA o DERECHA**, y paso al **estado W**».*

```text
                       estado actual
                            |
                            v
... [a] [b] [1] [0] [1] [.] ...
              ^
       cabezal lee 1

Regla: (estado actual, simbolo leido) -> (simbolo escrito, movimiento, estado nuevo)
```

⬆️ [Volver arriba](#arriba)

---

<a id="mt-pasos"></a>
## Parte II: ¿Cómo Funciona Paso a Paso?

El funcionamiento de una Máquina de Turing es una coreografía determinista y repetitiva:

1. **Preparación:** Se escribe la palabra o problema inicial (el *input*) sobre la cinta. El resto de la cinta hacia ambos lados está llena de símbolos en blanco (por ejemplo, puntos `.`). El cabezal se coloca sobre el primer carácter de la entrada y la máquina arranca en su **estado inicial**.

2. **El Ciclo de Un Paso:**
   * Mira el estado actual y el símbolo bajo el cabezal.
   * Busca en su tabla de instrucciones la regla exacta para esa pareja `(estado, símbolo)`.
   * Escribe el nuevo símbolo en la casilla actual.
   * Mueve el cabezal una casilla a la izquierda o a la derecha.
   * Cambia al nuevo estado indicado por la regla.

3. **¿Cuándo Termina?**
   Existen dos desenlaces posibles:
   * **Parada Normal (Aceptación / Finalización):** La máquina alcanza uno de los **estados finales** designados (como `HALT`). En ese momento se detiene y el contenido que queda escrito en la cinta es el resultado del cálculo.
   * **Bloqueo (*Halting* por falta de regla):** La máquina se encuentra en un estado no final leyendo un símbolo para el cual **no existe ninguna instrucción definida**. Como no sabe qué hacer, se detiene informando de que la entrada no cumple el formato esperado o ha quedado bloqueada.

> **Analogía cotidiana: El revisor de trenes**
> Piensa en un revisor que recorre un vagón asiento por asiento. Solo puede mirar un billete a la vez (el cabezal), lleva una libreta donde marca los billetes ya revisados (escribir en la cinta), recuerda si está buscando pasajeros de primera o segunda clase (el estado) y solo avanza al asiento de la izquierda o de la derecha según un protocolo estricto (la tabla de transiciones).

```text
LEER -> BUSCAR REGLA -> ESCRIBIR -> MOVER CABEZAL -> CAMBIAR ESTADO
 ^                                                       |
 +---------- repetir hasta HALT o bloqueo <--------------+
```

⬆️ [Volver arriba](#arriba)

---

<a id="mt-simulador"></a>
## Parte III: Reglas de Construcción y Funcionamiento del Simulador

Antes de que una Máquina de Turing pueda ponerse a trabajar en nuestro simulador, debe cumplir un conjunto de reglas estrictas que garantizan que el modelo sea claro, coherente y seguro.

### 1. Cómo se Describe una Máquina (El Formato de Ficha)

Para definir una máquina de forma ordenada y legible utilizamos una estructura tipo ficha con campos bien identificados:
* **Nombre (`name`):** Identifica qué hace la máquina (por ejemplo, suma unaria o detección de palíndromos).
* **Alfabeto (`alphabet`):** Reúne en un solo conjunto los símbolos de entrada y los símbolos de trabajo auxiliares —incluido el carácter en blanco—. Cada símbolo debe tener una longitud exacta de **un solo carácter**, como si cada casilla de la cinta admitiera una única letra o cifra grande.
* **Carácter en blanco (`blank`):** Representa las casillas vacías de la cinta infinita. Debe pertenecer al alfabeto, pero **nunca puede formar parte de la cadena de entrada inicial**, porque la entrada es lo que está escrito sobre la cinta y el blanco representa el espacio vacío que la rodea.
* **Estados (`states`):** Enumera todas las situaciones o fases posibles de la máquina.
* **Estado inicial (`initial`):** Indica en qué estado arranca la máquina al comenzar la simulación; debe figurar entre los estados declarados.
* **Estados finales (`finals`):** Indica cuáles son los estados de parada válida; deben formar parte del conjunto de estados.
* **Transiciones (`transitions`):** Organiza las reglas por estado de origen. Cada transición indica qué símbolo lee (`read`), a qué estado pasa (`to_state`), qué símbolo escribe (`write`) y en qué dirección mueve el cabezal (`action`: izquierda o derecha).

> **Analogía cotidiana: El formulario de inscripción**
> Imagina inscribirte en un torneo de ajedrez: si el formulario deja en blanco el nombre, anota una casilla que no existe en el tablero o pone dos fichas distintas en la misma casilla sin regla clara, el árbitro rechaza la inscripción antes de empezar la partida. Así funciona la validación previa: evita errores ambiguos o fallos inesperados durante la ejecución.

### 2. Entrada, Expansión de la Cinta y Detección de Bloqueos

* **Validación de la entrada:** La cadena inicial debe componerse únicamente de símbolos válidos del alfabeto sin incluir el carácter en blanco. Si el archivo de descripción no existe, está vacío, tiene un formato roto, contiene contradicciones o la entrada no es válida, el programa informa del error de forma controlada sin interrumpirse bruscamente.
* **Expansión sin límites:** Si el cabezal avanza más allá del borde izquierdo o derecho actual de los símbolos conocidos, se añade automáticamente una celda en blanco para que la cinta se comporte como infinita en ambos sentidos.
* **Visualización paso a paso:** En cada transición se muestra el estado de la cinta marcando claramente la posición del cabezal (por ejemplo entre ángulos, como `<x>`), lo que permite seguir cada movimiento como una secuencia de fotogramas.
* **Bloqueo controlado:** Si la máquina llega a un punto sin transición definida para el par `(estado actual, símbolo leído)` antes de concluir, se detecta el bloqueo y se comunica qué ha ocurrido en lugar de dejar el proceso a medias.

### 3. Uso Desde la Línea de Órdenes (CLI) y Organización del Trabajo

El programa se utiliza desde la línea de órdenes —la ventana de texto donde escribes el nombre del programa junto con sus opciones y datos, como pedir en una ventanilla indicando qué deseas hacer—:
* Permite consultar la ayuda de uso (`-h` o `--help`) para ver cómo invocar el simulador.
* Recibe la descripción de la máquina y la cadena de entrada para ejecutar la simulación y mostrar la evolución de la cinta.
* Está organizado de forma modular siguiendo un enfoque funcional: cada parte tiene una responsabilidad clara y las transformaciones avanzan de un estado a otro sin depender de cambios ocultos o variables globales mutables, evitando además cierres propios de sesión interactiva en los archivos fuente.

```text
JSON + input
    |
    v
Parsear y validar -- error --> mensaje claro
    | valido
    v
Simular ----> HALT ----> resultado y traza
    |
    +-------> bloqueo --> error de ejecucion
```

⬆️ [Volver arriba](#arriba)

---

<a id="mt-maquinas"></a>
## Parte IV: Las Cinco Máquinas de la Parte Obligatoria

Para comprobar que el simulador resuelve problemas reales de cálculo, reconocimiento de lenguajes y metaprogramación, nuestro proyecto implementa **cinco máquinas** completas.

### 1. La Suma Unaria (`unary_add`): Calcular Sin Saber Aritmética

* **¿Qué es el sistema unario?**
  Es la forma más primitiva y natural de contar: representar cantidades mediante marcas idénticas. Si tienes 3 manzanas y 2 manzanas, en unario escribes `111+11=`. No hay dígitos del `0` al `9` ni llevadas; solo hay «palotes».

* **¿Cómo lo resuelve la máquina?**
  La máquina no «sabe sumar» como un humano; aplica un truco mecánico brillante:
  1. Avanza hacia la derecha saltando todos los `1` del primer grupo hasta encontrar el símbolo `+`.
  2. **Reemplaza el `+` por un `1`**, uniendo ambos grupos en una sola fila continua de unos.
  3. Continúa hasta el final de la fila donde está el símbolo `=`, lo borra escribiendo un espacio en blanco `.`, retrocede una casilla y **borra el `1` sobrante** (el que compensa haber sustituido el `+` por un `1`).

* **Entradas válidas y bloqueos:**
  Con una entrada válida como `111+11=`, el resultado final reúne los unos correspondientes ($3 + 2 = 5$). Si la entrada carece de estructura válida (por ejemplo, falta el separador esperado o sobran símbolos tras el cierre), la máquina se bloquea de forma controlada e informa del problema.

```text
111 + 11 =   -- reemplaza + por 1 y borra el 1 sobrante -->   11111
```

⬆️ [Volver arriba](#arriba)

---
### 2. El Detector de Palíndromos (`palindrome`): Comparar Extremos a Distancia

* **¿Qué es un palíndromo?**
  Una palabra o secuencia que se lee exactamente igual de izquierda a derecha que de derecha a izquierda, como `1001`, `0110` o la palabra *reconocer*.

* **El reto de la memoria limitada:**
  Como el cabezal solo ve una casilla a la vez, no puede mirar el principio y el final simultáneamente. ¿Cómo lo logra?

* **La estrategia del «tache por parejas»:**
  1. Lee el primer símbolo de la izquierda (por ejemplo, un `1`), lo tacha sustituyéndolo por una marca auxiliar (`Y` si era `1`, o `X` si era `0`) para recordar qué leyó, y viaja hasta el extremo derecho de la palabra.
  2. Comprueba si el último símbolo sin tachar coincide con el que leyó al principio:
     * **Si coincide:** Lo tacha también y regresa hacia la izquierda para repetir el proceso con el siguiente par interior.
     * **Si no coincide:** Sabe al instante que no es un palíndromo, viaja hasta el extremo derecho y escribe **`n`** (*no*) a la derecha del carácter más a la derecha de la cinta antes de detenerse.
  3. Si logra emparejar y tachar todos los símbolos (o queda uno solo en el centro), escribe **`y`** (*yes*) a la derecha del carácter más a la derecha de la cinta y se detiene.

> **Analogía cotidiana:** Es como doblar una tira de papel por la mitad para comprobar si los dibujos de ambos extremos coinciden, pero haciéndolo con un dedo que va y viene marcando cada pareja comprobada y dejando al final un sello de `y` o `n` en el margen derecho.

```text
marca extremo izq. -> busca extremo der. -> compara -> vuelve al centro
       |                                         |
       +-- si difieren: escribir n y parar       +-- si coinciden: repetir
```

⬆️ [Volver arriba](#arriba)

### 3. El Lenguaje $0^n1^n$ (`0n1n`): Equilibrio Exacto y Orden Estricto

* **¿Qué significa** $0^n1^n$**?**
  Representa todas las palabras formadas por una cantidad $n$ de ceros seguida **exactamente** por la misma cantidad $n$ de unos: por ejemplo `000111` o `0000011111`. En cambio, `001` (desequilibrado) o `0101` (desordenado) no pertenecen a este lenguaje.

* **Importancia teórica:**
  Este problema demuestra que una Máquina de Turing es más potente que los autómatas simples sin memoria ilimitada, porque puede emparejar cantidades arbitrariamente grandes sin importar cuántos ceros haya.

* **¿Cómo lo hace y cómo marca el resultado?**
  1. Busca el primer `0` disponible y lo marca como `X`.
  2. Viaja hacia la derecha saltando ceros y marcas previas hasta encontrar el primer `1` disponible, y lo marca como `Y`.
  3. Regresa al principio y repite el emparejamiento `0` con `1`.
  4. Al final verifica que no haya quedado ningún `0` suelto sin su `1`, ningún `1` sobrante, ni ningún `0` colocado después de un `1`. Antes de detenerse, escribe **`y`** o **`n`** a la derecha del carácter más a la derecha de la cinta.

```text
0 sin marcar -> marcar X -> buscar 1 sin marcar -> marcar Y -> volver
     +-- no quedan 0s -> comprobar que no sobren unos -> y / n
```

⬆️ [Volver arriba](#arriba)

### 4. El Lenguaje $0^{2n}$ (`0_2n`): Contar por Paridad

* **¿Qué significa** $0^{2n}$**?**
  Representa cualquier cadena formada exclusivamente por un **número par de ceros** (como `00` o `0000`), rechazando las cadenas de longitud impar (como `000` o `00000`).

* **¿Cómo lo resuelve y cómo marca el resultado?**
  Aquí la máquina alterna entre dos estados mentales principales: *«llevo una cantidad par»* y *«llevo una cantidad impar»*:
  1. Al leer el primer `0`, cambia al estado **impar** y avanza a la derecha.
  2. Al leer el segundo `0`, vuelve al estado **par** y avanza a la derecha.
  3. Continúa alternando con cada `0` que encuentra hasta llegar al final de la cadena:
     * Si la cantidad es par, escribe **`y`** a la derecha del carácter más a la derecha de la cinta antes de detenerse.
     * Si la cantidad es impar (o la entrada no corresponde), escribe **`n`** a la derecha del carácter más a la derecha de la cinta antes de detenerse.

```text
PAR --lee 0--> IMPAR --lee 0--> PAR --lee 0--> IMPAR ...
 |                                             |
+-- lee blanco: y                    lee blanco: n --+
```

⬆️ [Volver arriba](#arriba)

### 5. La Máquina Universal (`universal_unary_add`): El Nacimiento del Software

Esta quinta máquina encierra la idea más revolucionaria de Alan Turing: **una máquina capaz de simular a otra máquina**.

* **De hardware fijo a programa almacenado:**
  Las cuatro máquinas anteriores son como calculadoras de bolsillo diseñadas para una sola función: una solo suma, otra solo detecta palíndromos. Si querías hacer otra tarea, tenías que construir una máquina nueva.
  Turing demostró que no hace falta construir infinitas máquinas: basta con **describir las reglas de una máquina como texto en la propia cinta**, seguidas de los datos sobre los que debe trabajar.

* **¿Cómo funciona en nuestro proyecto?**
  En `universal_unary_add`, la entrada de la máquina simuladora contiene en la propia cinta el alfabeto, los estados, las transiciones y la entrada de la máquina de suma unaria codificados de forma estructurada (por ejemplo, separando la descripción y los datos con un delimitador `#`). La máquina universal lee y sigue esa especificación codificada para resolver la suma unaria sobre la entrada indicada, obteniendo un resultado coherente con la máquina original.

> **Analogía cotidiana: La receta y los ingredientes en la misma mesa**
> En lugar de contratar a un cocinero que solo sabe hacer tortillas, contratas a un chef capaz de leer cualquier receta escrita en una tarjeta y cocinar con los ingredientes colocados al lado. Eso es exactamente un ordenador moderno: un único procesador capaz de ejecutar cualquier programa cargado en su memoria.

```text
DESCRIPCION CODIFICADA + DATOS -> maquina universal -> simula las reglas descritas
```

⬆️ [Volver arriba](#arriba)

---

<a id="mt-complejidad"></a>
## Parte V: La Parte Bonus — Complejidad Temporal del Algoritmo

No basta con saber si un problema tiene solución; en informática es vital saber **cuánto cuesta resolverlo** a medida que los datos crecen. Esa es la esencia de nuestra **parte bonus**: estimar la **complejidad temporal** del algoritmo ejecutado por una máquina.

### 1. ¿Cómo se Mide el Tiempo en una Máquina de Turing?

En lugar de medir segundos (que dependen de la velocidad del hardware o de la carga del sistema), en una Máquina de Turing el tiempo se mide contando **el número total de transiciones (pasos)** que realiza el cabezal desde que arranca hasta que termina para una entrada de tamaño $n$.

### 2. Las Grandes Familias de Crecimiento

Al evaluar una máquina con entradas de longitud creciente, observamos cómo evoluciona el número de pasos:

* **Constante —** $O(1)$**:** Realiza prácticamente el mismo número de pasos sin importar si la entrada crece.
* **Lineal —** $O(n)$**:** Si duplicas el tamaño de la entrada, el número de pasos crece de forma proporcional (como ocurre en **`0_2n`**, al recorrer los ceros de la entrada).
* **Cuadrática —** $O(n^2)$**:** Si duplicas la entrada, los pasos crecen aproximadamente por cuatro, algo habitual cuando el cabezal debe ir y volver entre extremos en cada marca.
* **Exponencial —** $O(2^n)$**:** Cada nuevo símbolo duplica el coste, disparándose con rapidez.

Nuestro analizador de complejidad ejecuta la máquina sobre muestras de tamaño progresivo, recopila el número de pasos en cada caso y clasifica la complejidad temporal estimada. Esta funcionalidad se apoya sobre una base obligatoria sólida y sin fallos, ya que solo cuando el simulador y las cinco máquinas funcionan con precisión tiene pleno sentido evaluar el coste algorítmico de cada ejecución.

```text
n:       1   2   4   8
O(1):    1   1   1   1
O(n):    1   2   4   8
O(n^2):  1   4  16  64
```

⬆️ [Volver arriba](#arriba)

---

<a id="mt-resumen"></a>
## Resumen Final para Asentar los Conceptos

Para fijar las ideas esenciales de todo el recorrido:

* **Qué es:** Un modelo matemático de cálculo formado por una cinta infinita, un cabezal que lee, escribe y se mueve un paso a la izquierda o a la derecha, un estado actual y una tabla de transiciones.
* **Cómo opera:** En cada paso lee el símbolo bajo el cabezal, aplica la regla correspondiente a su estado actual, escribe el nuevo símbolo, desplaza el cabezal y cambia de estado hasta llegar a un estado final o bloquearse ante la falta de regla.
* **Qué garantizan las reglas y el simulador:** Toda máquina se valida antes de ejecutarse (alfabeto de símbolos de un carácter, carácter en blanco dentro del alfabeto pero ausente de la entrada, estados y transiciones coherentes), la cinta se expande cuando hace falta, cada paso muestra la cinta y el cabezal, y los errores o bloqueos se manejan de forma limpia y funcional.
* **Qué demuestran las cinco máquinas:** Desde sumar en unario (`unary_add`) y decidir propiedades formales escribiendo `'y'` o `'n'` a la derecha del último carácter antes de detenerse (`palindrome`, `0n1n` y `0_2n`), hasta ejecutar una máquina codificada dentro de otra (`universal_unary_add`).
* **Qué aporta la complejidad temporal (bonus):** Permite medir cómo crece el número de pasos al aumentar el tamaño de la entrada para comprender el esfuerzo algorítmico real de cada máquina.

⬆️ [Volver arriba](#arriba)

---

<a id="mt-lecturas"></a>
## Lecturas relacionadas

* [README del proyecto](./README.md) — compilación, uso, arquitectura y pruebas.
* [Guía de OCaml](./Ocaml.md) — representación de la cinta, flujo funcional y módulos.
* [Guía JSON](./json.md) — esquema de las máquinas y explicación detallada de cada fichero.
* [Máquina de Turing en Wikipedia en español](https://es.wikipedia.org/wiki/M%C3%A1quina_de_Turing) — referencia general en castellano.

⬆️ [Volver arriba](#arriba)

---

**Autor:** sternero<br>
Hecho con ❤️ en [42 Málaga](https://www.42malaga.com/)<br>
*Última actualización: diciembre de 2026*

⬆️ [Volver arriba](#arriba)