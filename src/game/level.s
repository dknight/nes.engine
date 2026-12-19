.include "../core/constants.inc"
.include "level.inc"

.importzp ptr_lo
.importzp ptr_hi
.importzp page_count
.importzp player_x
.importzp player_y
.importzp player_hitbox_width
.importzp player_hitbox_height
.importzp collision_aabb_a_x
.importzp collision_aabb_a_y
.importzp collision_aabb_a_width
.importzp collision_aabb_a_height
.importzp collision_aabb_b_x
.importzp collision_aabb_b_y
.importzp collision_aabb_b_width
.importzp collision_aabb_b_height
.import game_load_level
.import ppu_load_palette
.import ppu_load_attributes
.import sprite_clear_oam
.import dma_transfer
.import collision_aabb_intersects
.import level_01
.import level_02

.exportzp current_level_ptr
.exportzp target_level_id
.exportzp target_spawn_x
.exportzp target_spawn_y
.exportzp player_spawn_override_valid
.export level_load
.export level_transition
.export level_transition_to_target
.export level_draw
.export level_check_exit

.segment "ZEROPAGE"

current_level_ptr: .res 2
target_level_id:   .res 1
target_spawn_x:    .res 1
target_spawn_y:    .res 1
target_spawn_valid: .res 1
player_spawn_override_valid: .res 1

.segment "RODATA"

level_descriptor_table:
    .word level_01, level_02
level_descriptor_table_end:

LEVEL_DESCRIPTOR_COUNT = (level_descriptor_table_end - level_descriptor_table) / 2

.assert LEVEL_01 = 0, error, "LEVEL_01 must match its descriptor table index"
.assert LEVEL_02 = 1, error, "LEVEL_02 must match its descriptor table index"
.assert LEVEL_DESCRIPTOR_COUNT = 2, error, "Update the level descriptor table"

.segment "CODE"

;==========================================================================
; Set the current level and load its map pointer.
;
; Input:
;   A = level descriptor low byte
;   X = level descriptor high byte
;
; Output:
;   current_level_ptr points to the level descriptor.
;   ptr_lo/ptr_hi point to the level map.
;
; Uses:
;   current_level_ptr
;   ptr_lo
;   ptr_hi
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc level_load
    STA current_level_ptr
    STX current_level_ptr+1
    LDA #TRANSITION_NO_SPAWN
    STA player_spawn_override_valid

    LDY #LEVEL_MAP

    LDA (current_level_ptr), Y
    STA ptr_lo

    INY

    LDA (current_level_ptr), Y
    STA ptr_hi

    RTS
.endproc

;==========================================================================
; Reload the selected level and restore PPU state.
;
; Input:
;   Current level selected with level_load.
;
; Output:
;   Current level systems and PPU contents reloaded.
;
; Uses:
;   current_level_ptr
;   ptr_lo
;   ptr_hi
;   PPU_MASK
;   PPU_CTRL
;   PPU_STATUS
;   PPU_SCROLL
;   PPU_ADDR
;   game_load_level
;   ppu_load_palette
;   ppu_load_attributes
;   sprite_clear_oam
;   dma_transfer
;
; Clobbers:
;   A, X, Y
;
;==========================================================================
.proc level_transition
    ; NMI is disabled below, so do not call wait_frame during the transition.
    ; The map, palette, and attributes are updated with rendering disabled.
    LDA #$00
    STA PPU_MASK
    STA PPU_CTRL

    JSR game_load_level
    JSR ppu_load_palette
    JSR ppu_load_attributes

    ; Clear the shadow OAM and transfer it while rendering is disabled.
    JSR sprite_clear_oam
    JSR dma_transfer

@wait_vblank:
    BIT PPU_STATUS
    BPL @wait_vblank

    ; Restore the PPU scroll/address state used during reset.
    LDA #$00
    STA PPU_SCROLL
    STA PPU_SCROLL
    LDA #$20
    STA PPU_ADDR
    LDA #$00
    STA PPU_ADDR

    ; Match the rendering and NMI configuration from reset.
    LDA #%00011110
    STA PPU_MASK
    LDA #%10000000
    STA PPU_CTRL

    RTS
.endproc

;==========================================================================
; Load and transition to the level selected by target_level_id.
; Uses the cached transition spawn when present; otherwise the destination
; level's player_init uses its LEVEL_PLAYER_START pointer.
;
; Output:
;   C = 1 - destination ID is valid and transition completed
;   C = 0 - destination ID is not in the descriptor table
;
; Uses:
;   target_level_id
;   level_descriptor_table
;
; Clobbers:
;   A, X, Y, P
;
;==========================================================================
.proc level_transition_to_target
    LDA target_level_id
    CMP #LEVEL_DESCRIPTOR_COUNT
    BCS @invalid_destination

    ASL A
    TAX

    LDA level_descriptor_table, X
    STA ptr_lo
    INX
    LDA level_descriptor_table, X
    TAX
    LDA ptr_lo
    JSR level_load
    LDA target_spawn_valid
    STA player_spawn_override_valid
    LDA #TRANSITION_NO_SPAWN
    STA target_spawn_valid
    JSR level_transition

    SEC
    RTS

@invalid_destination:
    CLC
    RTS
.endproc

;==========================================================================
; Draw the current level map into the PPU nametable.
; The map is written directly to VRAM ($2000-$23BF). Rendering must be
; disabled or the PPU must be in VBlank, and the level map must contain
; exactly LEVEL_MAP_WIDTH * LEVEL_MAP_HEIGHT tiles.
;
; Input:
;   current_level_ptr
;
; Output:
;   Nametable written to VRAM.
;
; Uses:
;   ptr_lo
;   ptr_hi
;   page_count
;
; Clobbers:
;   A, X, Y
;
;==========================================================================
.proc level_draw
    ; Get the map pointer from the current descriptor. ptr_lo/ptr_hi are
    ; shared temporaries and may no longer point at this map.
    LDY #LEVEL_MAP
    LDA (current_level_ptr), Y
    STA ptr_lo
    INY
    LDA (current_level_ptr), Y
    STA ptr_hi

	; Reset PPU latch
	LDA PPU_STATUS

	; VRAM = $2000
	LDA #$20
	STA PPU_ADDR
	LDA #$00
	STA PPU_ADDR

	; Three full pages (3 × 256 = 768 bytes)
	LDA #$03
	STA page_count

@page_loop:
	LDY #$00

@page_bytes:
	; Read tile and write to PPU
	LDA (ptr_lo),Y
	STA PPU_DATA

	INY
	BNE @page_bytes

	INC ptr_hi

	DEC page_count
	BNE @page_loop

	; Last 192 bytes
	LDY #$00

@last_chunk:
	LDA (ptr_lo),Y
	STA PPU_DATA

	INY
	CPY #$C0
	BNE @last_chunk

	RTS
.endproc

;==========================================================================
; Checks whether the player's hitbox intersects the current level exit zone.
;
; Input:
;   current_level_ptr
;   player_x
;   player_y
;   player_hitbox_width
;   player_hitbox_height
;
; Output:
;   C = 1 - exit zone triggered
;   C = 0 - no exit zone or no intersection
;
; Uses:
;   ptr_lo
;   ptr_hi
;   collision_aabb_a_*
;   collision_aabb_b_*
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc level_check_exit
    ; Get exit zone pointer from level descriptor
    LDY #LEVEL_EXIT_ZONE

    LDA (current_level_ptr), Y
    STA ptr_lo

    INY

    LDA (current_level_ptr), Y
    STA ptr_hi

    ; Check for null pointer
    ; $0000 means this level has no exit zone
    LDA ptr_lo
    ORA ptr_hi
    BEQ @no_exit

    ; AABB A = Player hitbox
    LDA player_x
    STA collision_aabb_a_x

    LDA player_y
    STA collision_aabb_a_y

    LDA player_hitbox_width
    STA collision_aabb_a_width

    LDA player_hitbox_height
    STA collision_aabb_a_height

    ; AABB B = Exit zone
    LDY #$00

    LDA (ptr_lo), Y
    STA collision_aabb_b_x

    INY

    LDA (ptr_lo), Y
    STA collision_aabb_b_y

    INY

    LDA (ptr_lo), Y
    SEC
    SBC collision_aabb_b_x
    STA collision_aabb_b_width

    INY

    LDA (ptr_lo), Y
    SEC
    SBC collision_aabb_b_y
    STA collision_aabb_b_height

    ; Check AABB intersection
    JSR collision_aabb_intersects
    BCC @no_exit

    ; Read destination level ID from transition data
    LDY #TRANSITION_DESTINATION_OFFSET
    LDA (ptr_lo), Y
    STA target_level_id

    ; Cache an optional destination spawn for level_transition_to_target.
    LDY #TRANSITION_HAS_SPAWN_OFFSET
    LDA (ptr_lo), Y
    STA target_spawn_valid
    BEQ @no_spawn

    LDY #TRANSITION_SPAWN_X_OFFSET
    LDA (ptr_lo), Y
    STA target_spawn_x
    INY
    LDA (ptr_lo), Y
    STA target_spawn_y

@no_spawn:
    SEC
    RTS

@no_exit:
    CLC
    RTS
.endproc
