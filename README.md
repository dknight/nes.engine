# NES Game engine

>[!NOTE]
> This project is under active development. Features, internal APIs, and
> project structure may change as development progresses.

![NES Engine](docs/images/nes-gurl.png)<br>

![GitHub Actions Workflow Status](https://img.shields.io/github/actions/workflow/status/dknight/nes.engine/makefile.yml)
![GitHub last
commit](https://img.shields.io/github/last-commit/dknight/nes.engine)
![Language](https://img.shields.io/badge/language-6502%20Assembly-purple)
![Assembler](https://img.shields.io/badge/assembler-cc65-orange)
![GitHub repo size](https://img.shields.io/github/repo-size/dknight/nes.engine?color=blue)
![License](https://img.shields.io/github/license/dknight/nes.engine?color=blue)

A lightweight NES game engine written in 6502 Assembly using the cc65 toolchain.

The goal of this project is to provide a small, modular foundation for NES game development, handling common hardware-related tasks and providing reusable game systems while keeping the underlying hardware accessible to the developer.

Rather than hiding the NES hardware behind high-level abstractions, this engine provides reusable routines and building blocks that make game development easier while retaining control over the hardware and memory.

## Features

- iNES header and cartridge configuration
- Reset and NMI handlers
- Controller input handling
- OAM DMA transfers
- Palette loading
- Nametable loading
- Sprite and metasprite rendering
- Timer system
- Collision detection system (includes hitboxes)
- Modular source code and build system
- Object pool utilities
- Levels loading, drawing and transition
- Projectiles system (WIP)

A simple demo is included where the player can be moved using the D-pad, with
basic collision detection.

![NES Demo](docs/images/nesdemo.gif)

## Requirements

- [cc65](https://cc65.github.io/)
- [GNU Make](https://www.gnu.org/software/make/)
- [GNU Bash](https://www.gnu.org/software/bash/) or a POSIX-compatible shell for running `configure` and project scripts
- [Lua](https://www.lua.org) - required only for optional tools and maps
  generation from human-readable text files to TILE format.

## Build

```sh
./configure
make
```

Build artifacts are saved in the **build/** directory.

### Make commands

- `make` - build ROM;
- `make run` - build and run in emulator;
- `make clean` - deletes build artifacts and **build/** directory;
- `make simulate` - not used currently in this project, emulate 6502 assembler program;
- `make map` - output memory map.

### Make variables and defaults

- `TARGET ?= main` file name of NES ROM output.
- `SRC_DIR ?= src` source files directory.
- `BUILD_DIR ?= build` directory where NES ROM output and compiled object are
  saved.
- `CA65  ?= ca65`  - 6502 Compiler.
- `LD65  ?= ld65`  - 6502 Linker.
- `SIM65 ?= sim65` - 6502 Simulator (not used in this project).
- `SIM_SRC ?= `    - 6502 Simulator input file (not used in this project).
- `DEBUG=1`        - Enables simple break points support, like:
  ```asm
    @debug:
      JMP @debug
  ```

## Project Structure

```
.
├── assets/         CHR graphics and other binary assets
├── build/          Build output
├── docs/           Project documentation
├── maps/           Level map source files
├── src/
│   ├── core/       Hardware abstraction and low-level NES functionality
│   ├── game/       Game-specific logic
│   ├── gfx/        Graphics and rendering routines
│   ├── include/    Shared constants, macros, and definitions
│   └── main.s      Main game loop
└── tools/          Development and build helper scripts
```

## Roadmap

Planned features:

- PRG bank switching
- Mapper support
- Sound engine
- Animation system
- Camera and scrolling support

## Development

For a Linux NES development environment setup guide, see:
[Setting up NES Development on GNU/Linux](https://www.whoop.ee/post/nes-development-on-linux.html).

Also, if you are interested in NES and 6502 assembler development, I would like
to recommend checking my [nes.nvim](https://github.com/dknight/nes.nvim/)
plugin for Neovim.

## License

- MIT 2026-2027
- [ansicolors.lua](https://github.com/kikito/ansicolors.lua) MIT
- NES/Famicom is a trademark of [Nintendo Co., Ltd](https://www.nintendo.com/).
