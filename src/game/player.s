.include "game.inc"
.include "level.inc"
.include "player.inc"
.include "../core/input.inc"
.include "../gfx/gfx.inc"

.importzp ptr_lo
.importzp ptr_hi
.importzp current_level_ptr
.importzp target_spawn_x
.importzp target_spawn_y
.importzp player_spawn_override_valid
.importzp controller01_state
.import sprite_draw_meta
.importzp collision_move_x
.importzp collision_move_y
.importzp collision_move_width
.importzp collision_move_height
.import collision_move_check_vertical
.import collision_move_check_horizontal

.exportzp player_x
.exportzp player_y
.exportzp player_facing
.exportzp player_width
.exportzp player_height
.exportzp player_hitbox_width
.exportzp player_hitbox_height
.exportzp player_next_x
.exportzp player_next_y
.export player_update
.export player_draw
.export player_init

.segment "ZEROPAGE"

player_x:               .res 1
player_y:               .res 1
player_facing:          .res 1
player_width:			.res 1
player_height:			.res 1
player_hitbox_width:	.res 1
player_hitbox_height:   .res 1
player_next_x:          .res 1
player_next_y:          .res 1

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
;   player_hitbox_width
;   player_hitbox_height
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
	LDA #PLAYER_DIRECTION_UP
	STA player_facing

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
;   player_hitbox_width
;   player_hitbox_height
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
	LDA #PLAYER_DIRECTION_RIGHT
	STA player_facing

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
;   player_hitbox_width
;   player_hitbox_height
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
	LDA #PLAYER_DIRECTION_DOWN
	STA player_facing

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
;   player_hitbox_width
;   player_hitbox_height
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
	LDA #PLAYER_DIRECTION_LEFT
	STA player_facing

@blocked:
	RTS
.endproc

;==========================================================================
; Check vertical collision along the player's leading edge.
;
; Output:
;   C = 1 if collision detected.
;   C = 0 if movement is allowed.
;
; Input:
;   player_y       Current Y position.
;   player_next_y  Proposed Y position.
;
; Uses:
;   player_x
;   player_y
;   player_next_y
;   player_hitbox_width
;   player_hitbox_height
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc player_check_vertical_collision
	JSR player_prepare_collision_box
	LDA player_next_y
	JSR collision_move_check_vertical
	RTS
.endproc

;==========================================================================
; Check horizontal collision along the player's leading edge.
;
; Determines movement direction and checks every tile along the
; corresponding vertical edge of the player's bounding box.
;
; Output:
;   C = 1 if collision detected.
;   C = 0 if movement is allowed.
;
; Input:
;   player_x       Current X position.
;   player_y       Current Y position.
;   player_next_x  Proposed X position.
;
; Uses:
;   player_x
;   player_y
;   player_next_x
;   player_hitbox_width
;   player_hitbox_height
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc player_check_horizontal_collision
	JSR player_prepare_collision_box
	LDA player_next_x
	JSR collision_move_check_horizontal
	RTS
.endproc

;==========================================================================
; Copy the player's current bounding box to the movement collision checker.
;
; Output:
;   collision_move_x/y/width/height contain the player's bounding box.
;
; Input:
;   player_x/y
;   player_hitbox_width/height
;
; Uses:
;   player_x/y/hitbox_width/hitbox_height
;   collision_move_x/y/width/height
;
; Clobbers:
;   A
;
;==========================================================================
.proc player_prepare_collision_box
	LDA player_x
	STA collision_move_x
	LDA player_y
	STA collision_move_y
	LDA player_hitbox_width
	STA collision_move_width
	LDA player_hitbox_height
	STA collision_move_height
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
;   A transition spawn override is used when present; otherwise the current
;   level's LEVEL_PLAYER_START coordinates are used.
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
	LDA player_spawn_override_valid
	BEQ @level_start

	LDA target_spawn_x
	STA player_x
	LDA target_spawn_y
	STA player_y
	LDA #$00
	STA player_spawn_override_valid
	JMP @position_loaded

@level_start:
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

@position_loaded:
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
	LDA #PLAYER_DIRECTION_UP
	STA player_facing

	RTS
.endproc
