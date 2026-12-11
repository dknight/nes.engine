.include "game.inc"
.include "level.inc"
.include "player.inc"
.include "../include/macros.inc"
.include "../core/input.inc"
.include "../gfx/gfx.inc"

.importzp ptr_lo
.importzp ptr_hi
.importzp current_level_ptr
.importzp controller01_state
.import sprite_draw_meta
.import collisions_is_solid

.exportzp player_x
.exportzp player_y
.exportzp player_width
.exportzp player_height
.exportzp player_hitbox_width
.exportzp player_hitbox_height
.exportzp player_next_x
.exportzp player_tile_x
.exportzp player_next_y
.exportzp player_tile_y
.exportzp player_collision_end_y
.exportzp player_collision_end_x
.export player_update
.export player_draw
.export player_init

.segment "ZEROPAGE"

player_x:               .res 1
player_y:               .res 1
player_width:			.res 1
player_height:			.res 1
player_hitbox_width:	.res 1
player_hitbox_height:   .res 1
player_next_x:          .res 1
player_tile_x:          .res 1
player_next_y:          .res 1
player_tile_y:          .res 1
player_collision_end_y: .res 1
player_collision_end_x: .res 1

.segment "RODATA"

;==========================================================================
; Player metasprite (16x16).
;
; Each entry follows the standard NES OAM format:
;   Y, TILE, ATTR, X
;==========================================================================
player_metasprite:
	.byte 0, $30, PALETTE_0, 0
	.byte 0, $31, PALETTE_0, 8
	.byte 8, $40, PALETTE_0, 0
	.byte 8, $41, PALETTE_0, 8

.segment "CODE"

;==========================================================================
; Process controller input and update the player's position.
;
; Input:
;   controller01_state
;
; Output:
;   player_x and/or player_y may be updated.
;
; Uses:
;   controller01_state
;   player_x
;   player_y
;
; Clobbers:
;   A, Y
;
;==========================================================================
.if PLAYER_DIAGONAL_ENABLED
	.proc player_update
		JSR player_horizontal_movement
		JSR player_vertical_movement
		RTS
	.endproc
.else
	.proc player_update
		LDA controller01_state
		AND #(BUTTON_LEFT | BUTTON_RIGHT)
		BNE @horizontal

		JSR player_vertical_movement
		RTS

	@horizontal:
		JSR player_horizontal_movement
		RTS
	.endproc
.endif

;==========================================================================
; Process horizontal player movement from controller input.
;
; Input:
;   controller01_state
;
; Output:
;   player_x may be updated.
;
; Uses:
;   controller01_state
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc player_horizontal_movement
	LDA controller01_state
	AND #(BUTTON_LEFT | BUTTON_RIGHT)

	CMP #BUTTON_LEFT
	BEQ @left

	CMP #BUTTON_RIGHT
	BEQ @right
	RTS

@left:
	JSR player_move_left
	RTS

@right:
	JSR player_move_right
	RTS
.endproc

;==========================================================================
; Process vertical player movement from controller input.
;
; Input:
;   controller01_state
;
; Output:
;   player_y may be updated.
;
; Uses:
;   controller01_state
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc player_vertical_movement
	LDA controller01_state
	AND #(BUTTON_UP | BUTTON_DOWN)

	CMP #BUTTON_UP
	BEQ @up

	CMP #BUTTON_DOWN
	BEQ @down
	RTS

@up:
	JSR player_move_up
	RTS

@down:
	JSR player_move_down
	RTS
.endproc

;==========================================================================
; Move the player up by PLAYER_SPEED if movement is allowed.
;
; Input:
;   player_x (pixels)
;   player_y (pixels)
;
; Output:
;   player_y updated if no collision is detected.
;
; Uses:
;   player_y
;   player_next_y
;   player_x
;   player_tile_x
;   player_tile_y
;   player_collision_end_x
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc player_move_up
	; Calculate next position
	LDA player_y
	SEC
	SBC #PLAYER_SPEED
	STA player_next_y

	; Check screen boundary
	CMP #PLAYER_MIN_Y
	BCC @blocked

	; Check vertical collision
	JSR player_check_vertical_collision
	BCS @blocked

	; Apply movement
	LDA player_next_y
	STA player_y

@blocked:
	RTS
.endproc

;==========================================================================
; Move the player right by PLAYER_SPEED if movement is allowed.
;
; Input:
;   player_x (pixels)
;   player_y (pixels)
;
; Output:
;   player_x updated if no collision is detected.
;
; Uses:
;   player_x
;   player_next_x
;   player_y
;   player_tile_x
;   player_tile_y
;   player_collision_end_y
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc player_move_right
	; Calculate next position
	LDA player_x
	CLC
	ADC #PLAYER_SPEED
	STA player_next_x

	; Check screen boundary
	CMP #(PLAYER_MAX_X + 1)
	BCS @blocked

	; Check horizontal collision
	JSR player_check_horizontal_collision
	BCS @blocked

	; Apply movement
	LDA player_next_x
	STA player_x

@blocked:
	RTS

.endproc

;==========================================================================
; Move the player down by PLAYER_SPEED if movement is allowed.
;
; Input:
;   player_x (pixels)
;   player_y (pixels)
;
; Output:
;   player_y updated if no collision is detected.
;
; Uses:
;   player_y
;   player_next_y
;   player_x
;   player_tile_x
;   player_tile_y
;   player_collision_end_x
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc player_move_down
	; Calculate next position
	LDA player_y
	CLC
	ADC #PLAYER_SPEED
	STA player_next_y

	; Check screen boundary
	CMP #(PLAYER_MAX_Y + 1)
	BCS @blocked

	; Check vertical collision
	JSR player_check_vertical_collision
	BCS @blocked

	; Apply movement
	LDA player_next_y
	STA player_y

@blocked:
	RTS
.endproc

;==========================================================================
; Move the player left by PLAYER_SPEED if movement is allowed.
;
; Input:
;   player_x (pixels)
;   player_y (pixels)
;
; Output:
;   player_x updated if no collision is detected.
;
; Uses:
;   player_x
;   player_next_x
;   player_y
;   player_tile_x
;   player_tile_y
;   player_collision_end_y
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc player_move_left
	; Calculate next position
	LDA player_x
	SEC
	SBC #PLAYER_SPEED
	STA player_next_x

	; Check screen boundary
	CMP #PLAYER_MIN_X
	BCC @blocked

	; Check horizontal collision
	JSR player_check_horizontal_collision
	BCS @blocked

	; Apply movement
	LDA player_next_x
	STA player_x

@blocked:
	RTS
.endproc

;==========================================================================
; Check vertical collision along the player's leading edge.
;
; Input:
;   player_y       Current Y position.
;   player_next_y  Proposed Y position.
;
; Output:
;   C = 1 if collision detected.
;   C = 0 if movement is allowed.
;
; Uses:
;   player_x
;   player_y
;   player_next_y
;   player_tile_x
;   player_tile_y
;   player_collision_end_x
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc player_check_vertical_collision
	; Determine movement direction
	LDA player_next_y
	CMP player_y
	BCC @moving_up

@moving_down:
	; Calculate player's bottom edge tile coordinate.
	; Expects player's y position in A.
	LDA player_next_y
	CLC
	ADC player_height
	SEC
	SBC #1
	macro_pixel_to_tile
	STA player_tile_y
	JMP @calculate_horizontal_range

@moving_up:
	; Calculate top edge of the proposed position
	LDA player_next_y
	macro_pixel_to_tile
	STA player_tile_y

@calculate_horizontal_range:
	; Calculate left tile
	LDA player_x
	macro_pixel_to_tile
	STA player_tile_x

	; Calculate player's right edge tile coordinate.
	; Expects player's x position in A.
	LDA player_x
	CLC
	ADC player_width
	SEC
	SBC #1
	macro_pixel_to_tile
	STA player_collision_end_x

@check_column:
	; Check current tile
	LDA player_tile_x
	LDY player_tile_y
	JSR collisions_is_solid
	BCS @collision

	; Have we checked the last column
	LDA player_tile_x
	CMP player_collision_end_x
	BEQ @no_collision

	; Move to the next column
	INC player_tile_x
	JMP @check_column

@collision:
	SEC
	RTS

@no_collision:
	CLC
	RTS
.endproc

;==========================================================================
; Check horizontal collision along the player's leading edge.
;
; Determines movement direction and checks every tile along the
; corresponding vertical edge of the player's bounding box.
;
; Input:
;   player_x       Current X position.
;   player_y       Current Y position.
;   player_next_x  Proposed X position.
;
; Output:
;   C = 1 if collision detected.
;   C = 0 if movement is allowed.
;
; Uses:
;   player_tile_x
;   player_tile_y
;   player_collision_end_y
;   player_next_x
;   player_x
;   player_y
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc player_check_horizontal_collision
	; Determine movement direction
	LDA player_next_x
	CMP player_x
	BCC @moving_left

@moving_right:
	; Calculate player's right edge tile coordinate.
	; Expects player's x position in A.
	LDA player_next_x
	CLC
	ADC player_width
	SEC
	SBC #1
	macro_pixel_to_tile
	STA player_tile_x
	JMP @calculate_vertical_range

@moving_left:
	; Calculate left edge of the proposed position
	LDA player_next_x
	macro_pixel_to_tile
	STA player_tile_x

@calculate_vertical_range:
	; Calculate top tile
	LDA player_y
	macro_pixel_to_tile
	STA player_tile_y

	; Calculate player's bottom edge tile coordinate.
	; Expects player's Y position in A.
	LDA player_y
	CLC
	ADC player_height
	SEC
	SBC #1
	macro_pixel_to_tile
	STA player_collision_end_y

@check_row:
	; Check current tile
	LDA player_tile_x
	LDY player_tile_y
	JSR collisions_is_solid
	BCS @collision

	; Have we checked the last row?
	LDA player_tile_y
	CMP player_collision_end_y
	BEQ @no_collision

	; Move to the next row
	INC player_tile_y
	JMP @check_row

@collision:
	SEC
	RTS

@no_collision:
	CLC
	RTS
.endproc

;==========================================================================
; Draw the player metasprite.
;
; Input:
;   player_x (pixels)
;   player_y (pixels)
;
; Output:
;   Player sprite written to OAM.
;
; Uses:
;   player_x
;   player_y
;   ptr_lo
;   ptr_hi
;
; Clobbers:
;   A, X, Y
;
;==========================================================================
.proc player_draw
	; Load metasprite pointer
	LDA #<player_metasprite
	STA ptr_lo

	LDA #>player_metasprite
	STA ptr_hi

	; Pass player coordinates
	LDA player_x
	LDX player_y

	JSR sprite_draw_meta

	RTS
.endproc

;==========================================================================
; Initialize the player position and size and hitboxes.
;
; Input:
;   None
;
; Output:
;   player_x receives the X coordinate from the current level's start position.
;   player_y receives the Y coordinate from the current level's start position.
;
; Uses:
;   current_level_ptr
;   ptr_lo
;   ptr_hi
;   player_x
;   player_y
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc player_init
	LDY #LEVEL_PLAYER_START
	LDA (current_level_ptr), Y
	STA ptr_lo
	INY
	LDA (current_level_ptr), Y
	STA ptr_hi

	LDY #$00
	LDA (ptr_lo), Y
	STA player_x

	INY
	LDA (ptr_lo), Y
	STA player_y

	; Drawing sizes
	LDA #PLAYER_WIDTH
	STA player_width
	LDA #PLAYER_HEIGHT
	STA player_height

	; Player hitboxes
	LDA #PLAYER_HITBOX_WIDTH
	STA player_hitbox_width
	LDA #PLAYER_HITBOX_HEIGHT
	STA player_hitbox_height

	RTS
.endproc
