# ==============================================================================
# Makefile para ft_turing
#
# Propósito:
#   - Compilar el proyecto tanto en bytecode (ocamlc) como en código máquina
#     nativo (ocamlopt), generando el ejecutable principal `ft_turing` en la
#     raíz del proyecto.
#   - Detectar automáticamente si faltan herramientas o librerías requeridas
#     (como `opam`, `ocamlc`, `ocamlopt`, `ocamlfind` o el paquete `yojson`)
#     e instalarlas vía OPAM sin exigir instalaciones manuales previas al
#     evaluador.
# ==============================================================================

NAME        := ft_turing
BYTE_BIN    := $(NAME).byte
NATIVE_BIN  := $(NAME).native

SRC_DIR     := src
BUILD_DIR   := _build

# Orden estricto de compilación según dependencias entre módulos
MODULES     := types tape machine formatter main
ML_FILES    := $(addprefix $(SRC_DIR)/, $(addsuffix .ml, $(MODULES)))

OCAMLC      := ocamlc
OCAMLOPT    := ocamlopt
OCAMLFIND   := ocamlfind
OPAM        := opam

# Paquetes OPAM requeridos por el proyecto
OPAM_PKGS   := yojson
PKGS_CSV    := $(subst $(space),$(comma),$(strip $(OPAM_PKGS)))
empty       :=
space       := $(empty) $(empty)
comma       := ,
FINDLIB_PKG := $(subst $(space),$(comma),$(strip $(OPAM_PKGS)))

.PHONY: all deps check-deps byte native clean fclean re help

all: deps native byte
	@cp -f $(NATIVE_BIN) $(NAME)

# Comprueba e instala vía OPAM las herramientas y librerías que falten
deps: check-deps

check-deps:
	@if ! command -v $(OPAM) >/dev/null 2>&1; then \
		echo "Error: 'opam' no está instalado en el sistema."; \
		exit 1; \
	fi
	@if ! command -v $(OCAMLC) >/dev/null 2>&1 || ! command -v $(OCAMLOPT) >/dev/null 2>&1 || ! command -v $(OCAMLFIND) >/dev/null 2>&1; then \
		echo "Detectadas herramientas OCaml/findlib faltantes. Instalando vía OPAM..."; \
		$(OPAM) update -y && $(OPAM) install -y ocamlfind; \
	fi
	@eval $$($(OPAM) env) && \
	for pkg in $(OPAM_PKGS); do \
		if ! $(OCAMLFIND) query "$$pkg" >/dev/null 2>&1; then \
			echo "Paquete OPAM '$$pkg' no encontrado. Instalando..."; \
			$(OPAM) install -y "$$pkg"; \
		fi; \
	done

# Compilación a bytecode con ocamlc
byte: deps $(BUILD_DIR)
	@eval $$($(OPAM) env) && \
	$(OCAMLC) -g -package $(FINDLIB_PKG) -linkpkg \
		-I $(BUILD_DIR) -output-dir $(BUILD_DIR) \
		-o $(BYTE_BIN) $(ML_FILES)

# Compilación a código nativo con ocamlopt
native: deps $(BUILD_DIR)
	@eval $$($(OPAM) env) && \
	$(OCAMLOPT) -O2 -package $(FINDLIB_PKG) -linkpkg \
		-I $(BUILD_DIR) -output-dir $(BUILD_DIR) \
		-o $(NATIVE_BIN) $(ML_FILES)

$(BUILD_DIR):
	@mkdir -p $(BUILD_DIR)

clean:
	@rm -rf $(BUILD_DIR)

fclean: clean
	@rm -f $(NAME) $(BYTE_BIN) $(NATIVE_BIN)

re: fclean all

help:
	@echo "Reglas disponibles en el Makefile:"
	@echo "  make / make all : instala dependencias OPAM si faltan y compila nativo + bytecode + ft_turing"
	@echo "  make deps       : comprueba e instala dependencias necesarias vía OPAM"
	@echo "  make native     : compila el ejecutable nativo con ocamlopt"
	@echo "  make byte       : compila el ejecutable bytecode con ocamlc"
	@echo "  make clean      : elimina archivos temporales de compilación"
	@echo "  make fclean     : elimina temporales y binarios generados"
	@echo "  make re         : recompilación completa desde cero"