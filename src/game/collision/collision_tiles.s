.include "level.inc"

.importzp scratch00
.importzp ptr_lo
.importzp ptr_hi

.exportzp collision_tiles_map_ptr
.exportzp collision_tiles_row_ptr
.export collision_tiles_is_solid
.export collision_tiles_get_tile
.export collision_tiles_load_map

.segment "ZEROPAGE"

collision_tiles_map_ptr: .res 2
collision_tiles_row_ptr: .res 2

.segment "RODATA"

row_offset_lo:
.repeat LEVEL_MAP_HEIGHT, row
.byte <(row * LEVEL_MAP_WIDTH)
.endrepeat
row_offset_lo_end:
.assert (row_offset_lo_end - row_offset_lo) = LEVEL_MAP_HEIGHT, error, "Collision row offset table has incorrect height"

row_offset_hi:
.repeat LEVEL_MAP_HEIGHT, row
.byte >(row * LEVEL_MAP_WIDTH)
.endrepeat
row_offset_hi_end:
.assert (row_offset_hi_end - row_offset_hi) = LEVEL_MAP_HEIGHT, error, "Collision row offset table has incorrect height"

.segment "CODE"

;==========================================================================
; Check whether the tile at the specified coordinates blocks movement.
;
; Output:
;   C = 1 if the tile is solid.
;   C = 0 if the tile is passable.
;
; Input:
;   A = tile_x (0..LEVEL_MAP_WIDTH-1).
;   Y = tile_y (0..LEVEL_MAP_HEIGHT-1).
;   Out-of-range coordinates are treated as solid.
;
; Uses:
;   collision_tiles_get_tile
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc collision_tiles_is_solid
	JSR collision_tiles_get_tile

	CMP #TILE_WALL
	BEQ @solid
	CMP #TILE_UNUSED
	BEQ @solid

	CLC
	RTS
@solid:
	SEC
	RTS
.endproc

;==========================================================================
; Get the logical tile ID at the specified tile coordinates.
;
; Output:
;   A = logical tile ID.
;
; Input:
;   A = tile_x (0..LEVEL_MAP_WIDTH-1).
;   Y = tile_y (0..LEVEL_MAP_HEIGHT-1).
;   Out-of-range coordinates return TILE_UNUSED.
;
; Uses:
;   scratch00
;   collision_tiles_map_ptr
;   collision_tiles_row_ptr
;
; Clobbers:
;   Y
;
;==========================================================================
.proc collision_tiles_get_tile
	STA scratch00

	CMP #LEVEL_MAP_WIDTH
	BCS @out_of_range

	TYA
	CMP #LEVEL_MAP_HEIGHT
	BCS @out_of_range

	JSR collision_tiles_get_row_ptr

	LDY scratch00
	LDA (collision_tiles_row_ptr),Y

	RTS

@out_of_range:
	LDA #TILE_UNUSED
	RTS
.endproc

;==========================================================================
; Calculate a pointer to the specified tile row in the collision map.
;
; Output:
;   collision_tiles_row_ptr = collision_tiles_map_ptr + tile_y * LEVEL_MAP_WIDTH.
;
; Input:
;   Y = tile_y (0..LEVEL_MAP_HEIGHT-1).
;
; Uses:
;   collision_tiles_map_ptr
;   collision_tiles_row_ptr
;
; Clobbers:
;   A
;
;==========================================================================
.proc collision_tiles_get_row_ptr
	LDA collision_tiles_map_ptr
	CLC
	ADC row_offset_lo,Y
	STA collision_tiles_row_ptr

	LDA collision_tiles_map_ptr+1
	ADC row_offset_hi,Y
	STA collision_tiles_row_ptr+1

	RTS
.endproc

;==========================================================================
; Set the collision map pointer to the current level map.
;
; Output:
;   collision_tiles_map_ptr points to the current level map.
;
; Input:
;   ptr_lo/ptr_hi point to the current level map.
;
; Uses:
;   ptr_lo/ptr_hi
;   collision_tiles_map_ptr
;
; Clobbers:
;   A
;
;==========================================================================
.proc collision_tiles_load_map
	LDA ptr_lo
	STA collision_tiles_map_ptr

	LDA ptr_hi
	STA collision_tiles_map_ptr+1

	RTS
.endproc
