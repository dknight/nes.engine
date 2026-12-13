.include "../../include/macros.inc"

.import collision_tiles_is_solid

.exportzp collision_move_x
.exportzp collision_move_y
.exportzp collision_move_width
.exportzp collision_move_height
.export collision_move_check_vertical
.export collision_move_check_horizontal

.segment "ZEROPAGE"

collision_move_x: .res 1
collision_move_y: .res 1
collision_move_width: .res 1
collision_move_height: .res 1

collision_move_next: .res 1
collision_move_tile_edge: .res 1
collision_move_tile_cursor: .res 1
collision_move_tile_end: .res 1

.segment "CODE"

;==========================================================================
; Check vertical movement against the collision map.
;
; Output:
;   C = 1 if a solid tile blocks movement.
;   C = 0 if the leading edge is passable.
;
; Input:
;   A = proposed Y position in pixels.
;   collision_move_x/y = current top-left position in pixels.
;   collision_move_width/height = hitbox dimensions in pixels; both must be
;   nonzero. The hitbox and proposed position must remain within the map.
;
; Uses:
;   collision_move_x/y/width/height
;   collision_tiles_is_solid
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc collision_move_check_vertical
	STA collision_move_next
	CMP collision_move_y
	BCC @moving_up

@moving_down:
	LDA collision_move_next
	CLC
	ADC collision_move_height
	SEC
	SBC #1
	macro_pixel_to_tile
	STA collision_move_tile_edge
	JMP @calculate_horizontal_range

@moving_up:
	LDA collision_move_next
	macro_pixel_to_tile
	STA collision_move_tile_edge

@calculate_horizontal_range:
	LDA collision_move_x
	macro_pixel_to_tile
	STA collision_move_tile_cursor

	LDA collision_move_x
	CLC
	ADC collision_move_width
	SEC
	SBC #1
	macro_pixel_to_tile
	STA collision_move_tile_end

@check_column:
	LDA collision_move_tile_cursor
	LDY collision_move_tile_edge
	JSR collision_tiles_is_solid
	BCS @collision

	LDA collision_move_tile_cursor
	CMP collision_move_tile_end
	BEQ @no_collision

	INC collision_move_tile_cursor
	JMP @check_column

@collision:
	SEC
	RTS

@no_collision:
	CLC
	RTS
.endproc

;==========================================================================
; Check horizontal movement against the collision map.
;
; Output:
;   C = 1 if a solid tile blocks movement.
;   C = 0 if the leading edge is passable.
;
; Input:
;   A = proposed X position in pixels.
;   collision_move_x/y = current top-left position in pixels.
;   collision_move_width/height = hitbox dimensions in pixels; both must be
;   nonzero. The hitbox and proposed position must remain within the map.
;
; Uses:
;   collision_move_x/y/width/height
;   collision_tiles_is_solid
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc collision_move_check_horizontal
	STA collision_move_next
	CMP collision_move_x
	BCC @moving_left

@moving_right:
	LDA collision_move_next
	CLC
	ADC collision_move_width
	SEC
	SBC #1
	macro_pixel_to_tile
	STA collision_move_tile_edge
	JMP @calculate_vertical_range

@moving_left:
	LDA collision_move_next
	macro_pixel_to_tile
	STA collision_move_tile_edge

@calculate_vertical_range:
	LDA collision_move_y
	macro_pixel_to_tile
	STA collision_move_tile_cursor

	LDA collision_move_y
	CLC
	ADC collision_move_height
	SEC
	SBC #1
	macro_pixel_to_tile
	STA collision_move_tile_end

@check_row:
	LDA collision_move_tile_edge
	LDY collision_move_tile_cursor
	JSR collision_tiles_is_solid
	BCS @collision

	LDA collision_move_tile_cursor
	CMP collision_move_tile_end
	BEQ @no_collision

	INC collision_move_tile_cursor
	JMP @check_row

@collision:
	SEC
	RTS

@no_collision:
	CLC
	RTS
.endproc
