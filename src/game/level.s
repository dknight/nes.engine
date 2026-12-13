.include "../core/constants.inc"
.include "level.inc"

.importzp ptr_lo
.importzp ptr_hi
.importzp page_count
.import game_load_level
.import ppu_load_palette
.import ppu_load_attributes
.import sprite_clear_oam
.import dma_transfer

.exportzp current_level_ptr
.export level_load
.export level_transition
.export level_draw

.segment "ZEROPAGE"

current_level_ptr: .res 2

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
