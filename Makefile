# Created by nes.nvim
# More info and docs at https://github.com/dknight/nes.nvim

#--------------------------------------------------------------------------
# Project
#--------------------------------------------------------------------------
.DEFAULT_GOAL := all

TARGET ?= main

#--------------------------------------------------------------------------
# Debug
#--------------------------------------------------------------------------
DEBUG ?= 0

#--------------------------------------------------------------------------
# EMULATOR
#--------------------------------------------------------------------------
EMU ?= fceux

#--------------------------------------------------------------------------
# Directories
#--------------------------------------------------------------------------
SRC_DIR   ?= src
BUILD_DIR ?= build
LEVELS_DIR  ?= $(SRC_DIR)/game/levels

#--------------------------------------------------------------------------
# Tools
#--------------------------------------------------------------------------
CA65  ?= ca65
LD65  ?= ld65
SIM65 ?= sim65
LUA   ?= lua

CA65FLAGS := -D DEBUG=$(DEBUG)

#--------------------------------------------------------------------------
# NES files
#--------------------------------------------------------------------------
# Compile and link every level source, regardless of DEBUG.
LEVEL_SRC := $(wildcard $(LEVELS_DIR)/*.s)
LEVEL_OBJ := $(patsubst $(LEVELS_DIR)/%.s,$(BUILD_DIR)/game/levels/%.o,$(LEVEL_SRC))
LEVEL_MAPPING := $(LEVELS_DIR)/tile-symbols.txt
LEVEL_MAPS := $(wildcard $(LEVELS_DIR)/*.dat)
LEVEL_INCLUDES := $(patsubst %.dat,%.inc,$(LEVEL_MAPS))
SRC := $(filter-out $(LEVELS_DIR)/%.s,$(shell find $(SRC_DIR) -name '*.s' | sort)) $(LEVEL_SRC)
OBJ := $(patsubst $(SRC_DIR)/%.s,$(BUILD_DIR)/%.o,$(SRC))

ROM := $(BUILD_DIR)/$(TARGET).nes
CFG := nes.cfg

#--------------------------------------------------------------------------
# NES build
#--------------------------------------------------------------------------
all: $(ROM)

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

$(BUILD_DIR)/.build-config: FORCE | $(BUILD_DIR)
	@printf 'CA65FLAGS=%s\n' '$(CA65FLAGS)' > $@.tmp
	@if ! cmp -s $@.tmp $@; then mv $@.tmp $@; else rm $@.tmp; fi

# The converter scans the directory and generates an include for every map.
$(LEVEL_INCLUDES) &: $(LEVEL_MAPS) $(LEVEL_MAPPING) tools/map-coverter.lua
	$(LUA) tools/map-coverter.lua $(LEVELS_DIR)

$(LEVEL_OBJ): $(BUILD_DIR)/game/levels/%.o: $(LEVELS_DIR)/%.inc

$(BUILD_DIR)/%.o: $(SRC_DIR)/%.s $(BUILD_DIR)/.build-config
	@mkdir -p $(dir $@)
	$(CA65) $(CA65FLAGS) -g -I $(SRC_DIR) -I $(SRC_DIR)/game -I $(dir $<) -o $@ $<

$(ROM): $(OBJ)
	$(LD65) -C $(CFG) -o $@ --dbgfile $@.dbg --mapfile $@.map $^

#--------------------------------------------------------------------------
# 6502 simulation
#--------------------------------------------------------------------------
SIM_SRC ?= 

SIM_NAME := $(basename $(notdir $(SIM_SRC)))
SIM_DIR  := $(BUILD_DIR)/sim
SIM_OBJ  := $(SIM_DIR)/$(SIM_NAME).o
SIM_BIN  := $(SIM_DIR)/$(SIM_NAME)

$(SIM_OBJ): $(SIM_SRC)
	@mkdir -p $(SIM_DIR)
	$(CA65) -t sim6502 -o $@ $<

$(SIM_BIN): $(SIM_OBJ)
	$(LD65) -t sim6502 -o $@ $< sim6502.lib

simulate: $(SIM_BIN)
	@$(SIM65) --cycles $<; \
	status=$$?; \
	echo "Program exited with code: $$status"; \
	exit 0

.PHONY: all run clean simulate map maps FORCE

FORCE:

#--------------------------------------------------------------------------
# Goals
#--------------------------------------------------------------------------
map: $(ROM)
	@cat $(ROM).map || echo "Run 'make' to generate build project with map"

maps:
	$(LUA) tools/map-coverter.lua $(LEVELS_DIR)

run: $(ROM)
	$(EMU) $(ROM)

clean:
	rm -rf $(BUILD_DIR)

cr: clean run
