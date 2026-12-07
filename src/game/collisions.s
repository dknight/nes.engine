.include "level.inc"

.importzp scratch00
.importzp ptr_lo
.importzp ptr_hi
.exportzp collisions_ptr
.exportzp collisions_row_ptr
.export collisions_is_solid
.export collisions_get_tile
.export collisions_load_level

.segment "ZEROPAGE"

collisions_ptr: .res 2
collisions_row_ptr: .res 2

.segment "RODATA"

row_offset_lo:
.byte   0,32,64,96,128,160,192,224
.byte   0,32,64,96,128,160,192,224
.byte   0,32,64,96,128,160,192,224
.byte   0,32,64,96,128,160

row_offset_hi:
.byte   0,0,0,0,0,0,0,0
.byte   1,1,1,1,1,1,1,1
.byte   2,2,2,2,2,2,2,2
.byte   3,3,3,3,3,3

.segment "CODE"

;==========================================================================
; Check whether the tile at the specified coordinates blocks movement.
;
; Input:
;   A = tile_x (0..31)
;   Y = tile_y (0..29)
;
; Output:
;   C = 1 if the tile is solid.
;   C = 0 if the tile is passable.
;
; Uses:
;   collisions_ptr
;   collisions_row_ptr
;   scratch00
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc collisions_is_solid
	JSR collisions_get_tile

	CMP #TILE_WALL
	BEQ @wall
	CMP #TILE_UNUSED
	BEQ @wall
	; CMP #TILE_BRICK
	; BEQ @wall
	; CMP #TILE_WATER
	; BEQ @wall
	; etc.

	CLC
	RTS
@wall:
	SEC
	RTS
.endproc

;==========================================================================
; Get the logical tile ID at the specified tile coordinates.
;
; Input:
;   A = tile_x (0..31)
;   Y = tile_y (0..29)
;
; Output:
;   A = logical tile ID
;
; Uses:
;   scratch00
;   collisions_ptr
;   collisions_row_ptr
;
; Clobbers:
;   Y
;
;==========================================================================
.proc collisions_get_tile
	STA scratch00

	JSR collisions_get_row_ptr

	LDY scratch00
	LDA (collisions_row_ptr),Y

	RTS
.endproc

;==========================================================================
; Calculate a pointer to the specified tile row in the collision map.
;
; Input:
;   Y = tile_y
;
; Output:
;   collisions_row_ptr = collisions_ptr + tile_y * 32
;
; Uses:
;   collisions_ptr
;   ptr_lo
;   ptr_hi
;   collisions_row_ptr
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc collisions_get_row_ptr
	LDA collisions_ptr
	CLC
	ADC row_offset_lo,Y
	STA collisions_row_ptr

	LDA collisions_ptr+1
	ADC row_offset_hi,Y
	STA collisions_row_ptr+1

	RTS
.endproc

;==========================================================================
; Set the collision map pointer to the current level map.
;
; Input:
;   ptr_lo/ptr_hi point to the current level map.
;
; Output:
;   collisions_ptr points to the current level map.
;
; Uses:
;   ptr_lo/ptr_hi
;   collisions_ptr
;
; Clobbers:
;   A
;
;==========================================================================
.proc collisions_load_level
	LDA ptr_lo
	STA collisions_ptr

	LDA ptr_hi
	STA collisions_ptr+1

	RTS
.endproc
