PYTHON ?= python

ASM_SOURCES := $(wildcard tests/asm/*.S)
HEX_TESTS := $(patsubst tests/asm/%.S,tests/hex/%.hex,$(ASM_SOURCES))

.PHONY: all assemble test clean vivado

all: assemble

assemble: $(HEX_TESTS)

tests/hex/%.hex: tests/asm/%.S tools/assemble.py
	$(PYTHON) tools/assemble.py $< -o $@

test: assemble
	$(PYTHON) scripts/run_tests.py

vivado:
	vivado -mode batch -source vivado/create_project.tcl

clean:
	rm -rf build obj_dir tests/hex/*.hex

