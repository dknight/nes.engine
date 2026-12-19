.import collision_tiles_load_map
.import player_init
.import state_init
.import renderer_init
.import objects_pool_init
.import projectiles_init
.import objects_level_spawn
.import level_load
.import level_01
.import level_02

.exportzp game_timer
.export game_init
.export game_load_level

.segment "ZEROPAGE"

game_timer: .res 1

.segment "RODATA"

; Change to .word level_02 to start at level 2.
start_level_descriptor: .word level_01

.segment "CODE"

;==========================================================================
; Initialize game systems and load the first level.
;
; Input:
;   None
;
; Output:
;   Game systems initialized and the first level loaded.
;
; Uses:
;   game_timer
;
; Clobbers:
;   A, X, Y
;
;==========================================================================
.proc game_init
	LDA start_level_descriptor
	LDX start_level_descriptor+1
	JSR level_load

	JSR state_init
	JSR game_load_level

	; Init game timer
	LDA #$08
	STA game_timer

	RTS
.endproc

;==========================================================================
; Initialize game systems for the current level.
;
; Input:
;   current_level_ptr and ptr_lo/ptr_hi set by level_load.
;
; Output:
;   Collision map, player, objects, and renderer initialized for the level.
;   Game state and flags are preserved.
;
; Uses:
;   current_level_ptr
;   ptr_lo
;   ptr_hi
;
; Clobbers:
;   A, X, Y
;
;==========================================================================
.proc game_load_level
    JSR collision_tiles_load_map
    JSR player_init
    JSR objects_pool_init
    JSR projectiles_init
    JSR objects_level_spawn
    JSR renderer_init
    RTS
.endproc
