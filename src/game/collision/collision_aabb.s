.exportzp collision_aabb_a_x
.exportzp collision_aabb_a_y
.exportzp collision_aabb_a_width
.exportzp collision_aabb_a_height
.exportzp collision_aabb_b_x
.exportzp collision_aabb_b_y
.exportzp collision_aabb_b_width
.exportzp collision_aabb_b_height
.export collision_aabb_intersects

.segment "ZEROPAGE"

collision_aabb_a_x: .res 1
collision_aabb_a_y: .res 1
collision_aabb_a_width: .res 1
collision_aabb_a_height: .res 1
collision_aabb_b_x: .res 1
collision_aabb_b_y: .res 1
collision_aabb_b_width: .res 1
collision_aabb_b_height: .res 1

.segment "CODE"

;==========================================================================
; Check whether two half-open AABBs overlap.
;
; Output:
;   C = 1 if the boxes overlap.
;   C = 0 if the boxes do not overlap.
;
; Input:
;   collision_aabb_a_x/y and collision_aabb_b_x/y contain the top-left
;   coordinates in pixels.
;   collision_aabb_a_width/height and collision_aabb_b_width/height contain
;   the box dimensions in pixels. Coordinates must be valid 8-bit positions,
;   dimensions must be nonzero, and each box must fit within the coordinate
;   range without wrapping.
;
; Uses:
;   collision_aabb_a_*
;   collision_aabb_b_*
;
; Clobbers:
;   A
;
;==========================================================================
.proc collision_aabb_intersects
	LDA collision_aabb_a_x
	CMP collision_aabb_b_x
	BCC @a_left

	SEC
	SBC collision_aabb_b_x
	CMP collision_aabb_b_width
	BCS @no_intersection
	JMP @check_vertical

@a_left:
	LDA collision_aabb_b_x
	SEC
	SBC collision_aabb_a_x
	CMP collision_aabb_a_width
	BCS @no_intersection

@check_vertical:
	LDA collision_aabb_a_y
	CMP collision_aabb_b_y
	BCC @a_above

	SEC
	SBC collision_aabb_b_y
	CMP collision_aabb_b_height
	BCS @no_intersection
	JMP @intersection

@a_above:
	LDA collision_aabb_b_y
	SEC
	SBC collision_aabb_a_y
	CMP collision_aabb_a_height
	BCS @no_intersection

@intersection:
	SEC
	RTS

@no_intersection:
	CLC
	RTS
.endproc
