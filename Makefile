.PHONY: all clean

# Source roots to scan for .fst/.fsti files.
# Current directory is scanned top-level only; other roots are recursive.
SOURCE_ROOT_DIRS=. helpers examples
SOURCES=$(shell { \
	for dir in $(SOURCE_ROOT_DIRS); do \
		if [ "$$dir" = "." ]; then \
			find "$$dir" -maxdepth 1 -type f \( -name '*.fst' -o -name '*.fsti' \); \
		else \
			find "$$dir" -type f \( -name '*.fst' -o -name '*.fsti' \); \
		fi; \
	done; \
} | sort)
ROOTS=$(filter %.fst,$(SOURCES)) # scan these files for dependences
OUTPUT_DIR=output
MAIN=Main.fst #this is the main entry point file of your project
EXECUTABLE=$(subst .fst,.exe, $(MAIN))
INCLUDE_PATHS=$(sort $(dir $(SOURCES)))

ifdef FSTAR_HOME
  ifeq ($(OS),Windows_NT)
    FSTAR_EXE := $(shell cygpath -m $(FSTAR_HOME)/bin/fstar.exe)
  else
    FSTAR_EXE := $(FSTAR_HOME)/bin/fstar.exe
  endif
else
  FSTAR_EXE := fstar.exe
endif

#cache_dir: where to find checked files
#odir: where to put all output artifacts
#include: where to find source and checked files
#already_cached: fstar ulib is already built

FSTAR=$(FSTAR_EXE) \
	--cache_dir $(OUTPUT_DIR) \
	--odir $(OUTPUT_DIR) \
	$(addprefix --include , $(INCLUDE_PATHS) $(OUTPUT_DIR)) \
	--already_cached 'Prims'

# all: $(EXECUTABLE)
all: verify

# generate a dependency graph
.depend: $(SOURCES)
	$(FSTAR) --dep full $(ROOTS) --extract '* -Prims -FStar' --output_deps_to $@

# this defines the $(ALL_ML_FILES) variable and dependences to produce them
include .depend

# call the makefile in output after extracting all ml files
$(OUTPUT_DIR)/$(EXECUTABLE): $(ALL_ML_FILES)
	$(MAKE) -C output $(EXECUTABLE)

# recipe to verify a file and produce its .checked file
$(OUTPUT_DIR)/%.checked:
	$(FSTAR) $< --cache_checked_modules

# recipe to extract a .ml from a .checked file
$(OUTPUT_DIR)/%.ml:
	$(FSTAR) $(notdir $(subst .checked,,$<)) --codegen OCaml --extract_module $(basename $(notdir $(subst .checked,,$<)))

verify: $(ALL_CHECKED_FILES)

clean:
	rm $(OUTPUT_DIR)/*.checked $(OUTPUT_DIR)/*.ml .depend
	$(MAKE) -C $(OUTPUT_DIR) clean
