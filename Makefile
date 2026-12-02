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
#   - Compilar y ejecutar la batería de pruebas en `tests/run_tests.ml`.
# ==============================================================================

NAME        := ft_turing
BYTE_BIN    := $(NAME).byte
NATIVE_BIN  := $(NAME).native
TEST_BIN    := tests/run_tests

SRC_DIR     := src
BUILD_DIR   := _build
TEST_SRC    := tests/run_tests.ml

# Orden estricto de compilación según dependencias entre módulos
MODULES     := types tape machine complexity parser formatter main
ML_FILES    := $(addprefix $(SRC_DIR)/, $(addsuffix .ml, $(MODULES)))
TEST_CMX    := $(addprefix $(BUILD_DIR)/, types.cmx tape.cmx machine.cmx complexity.cmx parser.cmx formatter.cmx)

OPAM        := opam
OCAMLFIND   := ocamlfind
OCAMLC      := $(OCAMLFIND) ocamlc
OCAMLOPT    := $(OCAMLFIND) ocamlopt

# Resolución limpia de la raíz de OPAM (prioriza OPAMROOT, luego sgoinfre, luego ~/.opam)
DEFAULT_SGOINFRE_ROOT := $(HOME)/sgoinfre/.opam
OPAM_ROOT := $(if $(OPAMROOT),$(OPAMROOT),$(if $(wildcard $(DEFAULT_SGOINFRE_ROOT)),$(DEFAULT_SGOINFRE_ROOT),$(HOME)/.opam))
OPAM_ROOT_FLAG := $(if $(OPAM_ROOT),--root=$(OPAM_ROOT),)
OPAM_SWITCH := default

# Paquetes OPAM requeridos por el proyecto
OPAM_PKGS   := yojson
empty       :=
space       := $(empty) $(empty)
comma       := ,
FINDLIB_PKG := $(subst $(space),$(comma),$(strip $(OPAM_PKGS)))

# Paleta ANSI para salida clara y visual en terminal
RESET       := \033[0m
BOLD        := \033[1m
RED         := \033[31m
GREEN       := \033[32m
YELLOW      := \033[33m
BLUE        := \033[34m
CYAN        := \033[36m

.PHONY: all build deps check-deps byte native test clean fclean re help

# Por defecto, `make` muestra la ayuda del proyecto
all: help

# Regla explícita para compilar dependencias + nativo + bytecode + binario principal
build: deps native byte
	@echo "$(CYAN)📦 Copiando binario nativo a ./$(NAME)...$(RESET)"
	@cp -f $(NATIVE_BIN) $(NAME) || { echo "$(RED)❌ Error al copiar $(NATIVE_BIN) a ./$(NAME)$(RESET)"; exit 1; }
	@echo "$(GREEN)✅ Binario ./$(NAME) listo para usar.$(RESET)"

# Comprueba e instala vía OPAM las herramientas y librerías que falten
deps: check-deps

check-deps:
	@echo "$(CYAN)🔍 Comprobando entorno y dependencias OPAM...$(RESET)"
	@if ! command -v $(OPAM) >/dev/null 2>&1; then \
		echo "$(RED)❌ Error: 'opam' no está instalado en el sistema.$(RESET)"; \
		exit 1; \
	fi
	@if [ ! -d "$(OPAM_ROOT)" ]; then \
		echo "$(YELLOW)⚠️  OPAM no inicializado aún. Inicializando automáticamente...$(RESET)"; \
		$(OPAM) init $(OPAM_ROOT_FLAG) --bare --no-setup -y || { echo "$(RED)❌ Error al inicializar OPAM.$(RESET)"; exit 1; }; \
	fi
	@if ! $(OPAM) switch show $(OPAM_ROOT_FLAG) >/dev/null 2>&1; then \
		echo "$(YELLOW)⚠️  No hay switch activo en OPAM. Configurando switch '$(OPAM_SWITCH)'...$(RESET)"; \
		if $(OPAM) switch list-available $(OPAM_ROOT_FLAG) --short 2>/dev/null | grep -qx "$(OPAM_SWITCH)"; then \
			$(OPAM) switch create $(OPAM_ROOT_FLAG) $(OPAM_SWITCH) -y || { echo "$(RED)❌ Error al crear switch '$(OPAM_SWITCH)'.$(RESET)"; exit 1; }; \
		else \
			$(OPAM) switch create $(OPAM_ROOT_FLAG) $(OPAM_SWITCH) ocaml-base-compiler -y || { echo "$(RED)❌ Error al crear switch '$(OPAM_SWITCH)' con ocaml-base-compiler.$(RESET)"; exit 1; }; \
		fi; \
	fi
	@eval $$($(OPAM) env $(OPAM_ROOT_FLAG) --switch=$(OPAM_SWITCH)) && \
	if ! command -v ocamlc >/dev/null 2>&1 || ! command -v ocamlopt >/dev/null 2>&1 || ! command -v $(OCAMLFIND) >/dev/null 2>&1; then \
		echo "$(YELLOW)⚠️  Herramientas OCaml/findlib faltantes. Instalando vía OPAM...$(RESET)"; \
		$(OPAM) install $(OPAM_ROOT_FLAG) --switch=$(OPAM_SWITCH) -y ocaml-base-compiler ocamlfind || { echo "$(RED)❌ Error instalando ocaml-base-compiler/ocamlfind.$(RESET)"; exit 1; }; \
	fi
	@eval $$($(OPAM) env $(OPAM_ROOT_FLAG) --switch=$(OPAM_SWITCH)) && \
	for pkg in $(OPAM_PKGS); do \
		if ! $(OCAMLFIND) query "$$pkg" >/dev/null 2>&1; then \
			echo "$(YELLOW)⚠️  Paquete OPAM '$$pkg' no encontrado. Instalando...$(RESET)"; \
			$(OPAM) install $(OPAM_ROOT_FLAG) --switch=$(OPAM_SWITCH) -y "$$pkg" || { echo "$(RED)❌ Error instalando paquete '$$pkg'.$(RESET)"; exit 1; }; \
		fi; \
	done
	@echo "$(GREEN)✅ Dependencias OPAM verificadas correctamente.$(RESET)"

# Compilación a bytecode con ocamlc (artefactos intermedios en $(BUILD_DIR))
byte: deps $(BUILD_DIR)
	@echo "$(CYAN)🐪 Compilando bytecode ($(BYTE_BIN)) con ocamlc...$(RESET)"
	@eval $$($(OPAM) env $(OPAM_ROOT_FLAG) --switch=$(OPAM_SWITCH)) && \
	for ml in $(ML_FILES); do \
		base=$$(basename "$$ml" .ml); \
		echo "$(BLUE)  -> Compilando $$ml...$(RESET)"; \
		$(OCAMLC) -g -package $(FINDLIB_PKG) -I $(BUILD_DIR) -c "$$ml" || { echo "$(RED)❌ Error compilando $$ml (bytecode)$(RESET)"; exit 1; }; \
		mv -f "$(SRC_DIR)/$$base.cmi" "$(SRC_DIR)/$$base.cmo" "$(BUILD_DIR)/" || { echo "$(RED)❌ Error moviendo artefactos de $$base (bytecode)$(RESET)"; exit 1; }; \
	done && \
	$(OCAMLC) -g -package $(FINDLIB_PKG) -linkpkg -I $(BUILD_DIR) \
		$(addprefix $(BUILD_DIR)/, $(addsuffix .cmo, $(MODULES))) \
		-o $(BYTE_BIN) || { echo "$(RED)❌ Falló el enlazado en bytecode ($(BYTE_BIN)).$(RESET)"; exit 1; }
	@echo "$(GREEN)✅ Bytecode $(BYTE_BIN) compilado con éxito.$(RESET)"

# Compilación a código nativo con ocamlopt (artefactos intermedios en $(BUILD_DIR))
native: deps $(BUILD_DIR)
	@echo "$(CYAN)⚡ Compilando ejecutable nativo ($(NATIVE_BIN)) con ocamlopt...$(RESET)"
	@eval $$($(OPAM) env $(OPAM_ROOT_FLAG) --switch=$(OPAM_SWITCH)) && \
	for ml in $(ML_FILES); do \
		base=$$(basename "$$ml" .ml); \
		echo "$(BLUE)  -> Compilando $$ml...$(RESET)"; \
		$(OCAMLOPT) -O2 -package $(FINDLIB_PKG) -I $(BUILD_DIR) -c "$$ml" || { echo "$(RED)❌ Error compilando $$ml (nativo)$(RESET)"; exit 1; }; \
		mv -f "$(SRC_DIR)/$$base.cmi" "$(SRC_DIR)/$$base.cmx" "$(SRC_DIR)/$$base.o" "$(BUILD_DIR)/" || { echo "$(RED)❌ Error moviendo artefactos de $$base (nativo)$(RESET)"; exit 1; }; \
	done && \
	$(OCAMLOPT) -O2 -package $(FINDLIB_PKG) -linkpkg -I $(BUILD_DIR) \
		$(addprefix $(BUILD_DIR)/, $(addsuffix .cmx, $(MODULES))) \
		-o $(NATIVE_BIN) || { echo "$(RED)❌ Falló el enlazado nativo ($(NATIVE_BIN)).$(RESET)"; exit 1; }
	@echo "$(GREEN)✅ Ejecutable nativo $(NATIVE_BIN) compilado con éxito.$(RESET)"

# Compila y ejecuta la batería de pruebas unitarias y de integración
test: native $(TEST_SRC)
	@echo "$(CYAN)🧪 Compilando y ejecutando batería de pruebas ($(TEST_SRC))...$(RESET)"
	@eval $$($(OPAM) env $(OPAM_ROOT_FLAG) --switch=$(OPAM_SWITCH)) && \
	$(OCAMLOPT) -O2 -package $(FINDLIB_PKG) -linkpkg \
		-I $(BUILD_DIR) -I $(SRC_DIR) \
		$(TEST_CMX) $(TEST_SRC) -o $(TEST_BIN) && \
	./$(TEST_BIN) || { echo "$(RED)❌ Alguna prueba en $(TEST_SRC) ha fallado.$(RESET)"; exit 1; }
	@echo "$(GREEN)🎉 Todas las pruebas han superado la validación.$(RESET)"

$(BUILD_DIR):
	@echo "$(BLUE)📁 Creando directorio de compilación $(BUILD_DIR)...$(RESET)"
	@mkdir -p $(BUILD_DIR)

clean:
	@echo "$(YELLOW)🧹 Limpiando archivos temporales de compilación ($(BUILD_DIR))...$(RESET)"
	@rm -rf $(BUILD_DIR)
	@echo "$(GREEN)✅ Temporales eliminados.$(RESET)"

fclean: clean
	@echo "$(YELLOW)🗑️  Eliminando binarios y artefactos generados...$(RESET)"
	@rm -f $(NAME) $(BYTE_BIN) $(NATIVE_BIN) $(TEST_BIN)
	@echo "$(GREEN)✅ Limpieza completa realizada.$(RESET)"

re: fclean build
	@echo "$(GREEN)🔄 Recompilación completa finalizada.$(RESET)"

help:
	@echo "$(BOLD)$(CYAN)==============================================================================$(RESET)"
	@echo "$(BOLD)$(CYAN) ⚙️  Makefile — ft_turing (Simulador Funcional de Máquina de Turing)$(RESET)"
	@echo "$(BOLD)$(CYAN)==============================================================================$(RESET)"
	@echo "  $(GREEN)make / make help$(RESET) : muestra esta ayuda visual"
	@echo "  $(GREEN)make build      $(RESET) : instala dependencias OPAM si faltan y compila nativo + bytecode + ./ft_turing"
	@echo "  $(GREEN)make deps       $(RESET) : comprueba e instala dependencias necesarias vía OPAM"
	@echo "  $(GREEN)make native     $(RESET) : compila el ejecutable nativo con ocamlfind ocamlopt"
	@echo "  $(GREEN)make byte       $(RESET) : compila el ejecutable bytecode con ocamlfind ocamlc"
	@echo "  $(GREEN)make test       $(RESET) : compila y ejecuta la batería de pruebas en tests/run_tests.ml"
	@echo "  $(GREEN)make clean      $(RESET) : elimina archivos temporales de compilación (_build)"
	@echo "  $(GREEN)make fclean     $(RESET) : elimina temporales y binarios generados"
	@echo "  $(GREEN)make re         $(RESET) : limpieza completa (fclean) y compilación desde cero (build)"
	@echo "$(BOLD)$(CYAN)==============================================================================$(RESET)"