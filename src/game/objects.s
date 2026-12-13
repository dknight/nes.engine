.include "objects.inc"
.include "projectiles.inc"
.include "game.inc"
.include "player.inc"
.include "level.inc"
.include "include/macros.inc"
.include "gfx/gfx.inc"

.export objects_pool_init
.export objects_pool_clear
.export objects_draw
.export objects_level_spawn
.export objects_collision_update
.export object_check_player_collision
.export object_check_projectile_collision

.importzp ptr_lo
.importzp ptr_hi
.importzp sprite_x
.importzp current_level_ptr
.importzp player_x
.importzp player_y
.importzp player_hitbox_width
.importzp player_hitbox_height
.import projectile_active
.import projectile_x
.import projectile_y
.import projectile_width
.import projectile_height
.importzp collision_aabb_a_x
.importzp collision_aabb_a_y
.importzp collision_aabb_a_width
.importzp collision_aabb_a_height
.importzp collision_aabb_b_x
.importzp collision_aabb_b_y
.importzp collision_aabb_b_width
.importzp collision_aabb_b_height
.import collision_aabb_intersects
.import sprite_draw
.import sprite_draw_meta

.segment "BSS"

sprite_tile_tmp: .res 1

.segment "ZEROPAGE"

object_level_idx: .res 1
object_level_cnt: .res 1
object_draw_idx:  .res 1
object_collision_idx: .res 1
object_collision_width:  .res 1
object_collision_height: .res 1
object_collision_x: .res 1
object_collision_y: .res 1
object_collision_sprite_size: .res 1
object_projectile_idx: .res 1

.segment "RODATA"

; Object dimensions are stored in lookup tables indexed by object type.
; Alternatively, width and height can be stored directly in each object
; instance, at the cost of 2 additional bytes of RAM per object.
; Example:
;  - object_x: .res OBJECT_POOL_SIZE
;  - object_y: .res OBJECT_POOL_SIZE
object_width_tbl:
	.byte 8 ; life
	.byte 16 ; treasure
object_width_tbl_end:

object_height_tbl:
	.byte 8 ; life
	.byte 16 ; treasure
object_height_tbl_end:

object_hitbox_width_tbl:
    .byte 4 ; life
    .byte 8 ; treasure
object_hitbox_width_tbl_end:

object_hitbox_height_tbl:
    .byte 4 ; life
    .byte 8 ; treasure
object_hitbox_height_tbl_end:

object_tile_tbl:
	.byte TILE_TREASURE ; treasure
	.byte TILE_LIFE ; life
object_tile_tbl_end:

object_collision_behavior_tbl:
    .byte OBJECT_COLLISION_DESPAWN ; Treasure
    .byte OBJECT_COLLISION_DESPAWN ; Life
object_collision_behavior_tbl_end:

object_projectile_behavior_tbl:
    .byte OBJECT_PROJECTILE_PASS ; Treasure bonus
    .byte OBJECT_PROJECTILE_PASS ; Life bonus
object_projectile_behavior_tbl_end:

object_life_metasprite_tbl:
	.byte 0, $32, PALETTE_1, 0
	.byte 0, $33, PALETTE_1, 8
	.byte 8, $42, PALETTE_1, 0
	.byte 8, $43, PALETTE_1, 8
object_life_metasprite_tbl_end:

;--------------------------------------------------------------------------
; Compile-time checks >>>
;--------------------------------------------------------------------------

OBJ_WIDTH_CNT  = object_width_tbl_end - object_width_tbl
OBJ_HEIGHT_CNT = object_height_tbl_end - object_height_tbl
OBJ_HITBOX_WIDTH_CNT = object_hitbox_width_tbl_end - object_hitbox_width_tbl
OBJ_HITBOX_HEIGHT_CNT = object_hitbox_height_tbl_end - object_hitbox_height_tbl
OBJ_TILE_CNT   = object_tile_tbl_end - object_tile_tbl
OBJ_COLLISION_BEHAVIOR_CNT = object_collision_behavior_tbl_end - object_collision_behavior_tbl
OBJ_PROJECTILE_BEHAVIOR_CNT = object_projectile_behavior_tbl_end - object_projectile_behavior_tbl

.assert OBJ_WIDTH_CNT = OBJ_HEIGHT_CNT, error, "Object width and height tables differ in size"
.assert OBJ_WIDTH_CNT = OBJ_HITBOX_WIDTH_CNT, error, "Object width and hitbox width tables differ in size"
.assert OBJ_WIDTH_CNT = OBJ_HITBOX_HEIGHT_CNT, error, "Object width and hitbox height tables differ in size"
.assert OBJ_WIDTH_CNT = OBJ_TILE_CNT, error, "Object width and tile tables differ in size"
.assert OBJ_WIDTH_CNT = OBJ_COLLISION_BEHAVIOR_CNT, error, "Object width and collision behavior tables differ in size"
.assert OBJ_WIDTH_CNT = OBJ_PROJECTILE_BEHAVIOR_CNT, error, "Object width and projectile behavior tables differ in size"
.assert OBJECT_TYPE_TREASURE < OBJ_WIDTH_CNT, error, "Treasure object type has no dimensions"
.assert OBJECT_TYPE_LIFE < OBJ_WIDTH_CNT, error, "Life object type has no dimensions"

.assert OBJ_WIDTH_CNT <= OBJECT_POOL_SIZE, error, "Object width table exceeds object pool capacity"
.assert OBJ_HEIGHT_CNT <= OBJECT_POOL_SIZE, error, "Object height table exceeds object pool capacity"
.assert OBJ_TILE_CNT <= OBJECT_POOL_SIZE, error, "Object tile table exceeds object pool capacity"

;--------------------------------------------------------------------------
; <<<
;--------------------------------------------------------------------------

.segment "BSS"

; Array index corresponds to the object slot ID. For example, object_x + 3
; contains the X coordinate of the object in slot 3.
object_active: .res OBJECT_POOL_SIZE
object_type:   .res OBJECT_POOL_SIZE
object_x:      .res OBJECT_POOL_SIZE
object_y:      .res OBJECT_POOL_SIZE

.segment "CODE"

;==========================================================================
; Initialize every object pool array.
;
; Input:
;   None
;
; Output:
;   All object pool arrays initialized to zero.
;
; Uses:
;   objects_pool_clear
;
; Clobbers:
;   A, X
;
;==========================================================================
.proc objects_pool_init
	JSR objects_pool_clear
	RTS
.endproc

;==========================================================================
; Find and activate the first free slot in the object pool.
;
; Input:
;   None
;
; Output:
;   X - Index of the free slot or $FF if the pool is full.
;
; Uses:
;   object_active
;
; Clobbers:
;   A, X
;
;==========================================================================
.proc object_spawn
	LDX #$00 ; index of objects array

@find_slot:
	LDA object_active, X
	BEQ @found

	INX
	CPX #OBJECT_POOL_SIZE
	BNE @find_slot

	; No free slot, return $FF
	LDX #$FF
	RTS

@found:
	LDA #OBJECT_ACTIVE
	STA object_active, X

	RTS
.endproc

;==========================================================================
; Spawn the objects defined for the current level.
;
; Input:
;   None
;
; Output:
;   Level objects added to available pool slots.
;
; Uses:
;   current_level_ptr
;   object_level_idx
;   object_level_cnt
;   object_active
;   object_type
;   object_x
;   object_y
;   ptr_lo
;   ptr_hi
;
; Clobbers:
;   A, X, Y
;
;==========================================================================
.proc objects_level_spawn
	; The descriptor stores the object count and pointers to each table.
	LDY #LEVEL_OBJECT_COUNT
	LDA (current_level_ptr), Y
	STA object_level_cnt
	LDY #$00

@loop:
	CPY object_level_cnt
	BEQ @done

	STY object_level_idx

	; Allocate object slot.
	JSR object_spawn

	; Object pool is full.
	CPX #$FF
	BEQ @next

	; Set object type.
	LDY #LEVEL_OBJECTS_TYPE
	LDA (current_level_ptr), Y
	STA ptr_lo
	INY
	LDA (current_level_ptr), Y
	STA ptr_hi
	LDY object_level_idx
	LDA (ptr_lo), Y
	JSR object_set_type
	BCS @invalid_type

	; Set object X coordinate.
	LDY #LEVEL_OBJECTS_X
	LDA (current_level_ptr), Y
	STA ptr_lo
	INY
	LDA (current_level_ptr), Y
	STA ptr_hi
	LDY object_level_idx
	LDA (ptr_lo), Y
	JSR object_set_x

	; Set object Y coordinate.
	LDY #LEVEL_OBJECTS_Y
	LDA (current_level_ptr), Y
	STA ptr_lo
	INY
	LDA (current_level_ptr), Y
	STA ptr_hi
	LDY object_level_idx
	LDA (ptr_lo), Y
	JSR object_set_y

@next:
	LDY object_level_idx
	INY
	JMP @loop

@invalid_type:
	JSR object_despawn
	JMP @next

@done:
	RTS
.endproc

;==========================================================================
; Mark the specified object slot as inactive.
;
; Input:
;   X - Object slot ID
;
; Output:
;   Object marked as inactive. If index is invalid carry is set, otherwise
;	no carry flag.
;
; Uses:
;   object_active
;
; Clobbers:
;   A
;
;==========================================================================
.proc object_despawn
	CPX #OBJECT_POOL_SIZE
	BCS @invalid_idx

	LDA #OBJECT_INACTIVE
	STA object_active, X

	CLC
	RTS
@invalid_idx:
	SEC
	RTS
.endproc

;==========================================================================
; Clear all arrays in the object pool.
;
; Input:
;   None
;
; Output:
;   All object pool arrays set to zero.
;
; Uses:
;   object_active
;   object_type
;   object_x
;   object_y
;
; Clobbers:
;   A, X
;
;==========================================================================
.proc objects_pool_clear
	LDX #OBJECT_POOL_SIZE - 1
	LDA #$00 ; all values reset to zeroes

@loop:
	STA object_active, X
	STA object_type, X
	STA object_x, X
	STA object_y, X
	
	DEX
	BPL @loop

	RTS
.endproc

;==========================================================================
; Set an object's X coordinate.
;
; Input:
;   A - X coordinate
;   X - Object ID (slot index)
;
; Output:
;   C - 0: Success
;	   1: Invalid Object ID
;
; Uses:
;   object_x
;
; Clobbers:
;   None
;
;==========================================================================
.proc object_set_x
	CPX #OBJECT_POOL_SIZE
	BCS @invalid_id

	STA object_x, X

	CLC
	RTS

@invalid_id:
	DEBUG_BREAK
	SEC
	RTS
.endproc

;==========================================================================
; Set an object's type.
;
; Input:
;   A - Object type index
;   X - Object ID (slot index)
;
; Output:
;   C - 0: Success
;   C - 1: Invalid Object ID or type
;
; Uses:
;   object_type
;
; Clobbers:
;   None
;
;==========================================================================
.proc object_set_type
	CPX #OBJECT_POOL_SIZE
	BCS @invalid_id

	CMP #OBJ_WIDTH_CNT
	BCS @invalid_type

	STA object_type, X

	CLC
	RTS

@invalid_type:
@invalid_id:
	DEBUG_BREAK
	SEC
	RTS
.endproc

;==========================================================================
; Set an object's Y coordinate.
;
; Input:
;   A - Y coordinate
;   X - Object ID (slot index)
;
; Output:
;   C - 0: Success
;   C - 1: Invalid Object ID
;
; Uses:
;   object_y
;
; Clobbers:
;   None
;
;==========================================================================
.proc object_set_y
	CPX #OBJECT_POOL_SIZE
	BCS @invalid_id

	STA object_y, X

	CLC
	RTS

@invalid_id:
	DEBUG_BREAK
	SEC
	RTS
.endproc

;==========================================================================
; Get an object's width from its type.
;
; Input:
;   X - Object index
;
; Output:
;   A - Object width
;   Y - Object type index
;   C - 0: Success, 1: Invalid object type
;
; Uses:
;   object_type
;   object_width_tbl
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc object_get_width
	LDA object_type, X
	CMP #OBJ_WIDTH_CNT
	BCS @invalid_type

	TAY
	LDA object_width_tbl, Y
	CLC
	RTS

@invalid_type:
	DEBUG_BREAK
	SEC
	RTS
.endproc

;==========================================================================
; Get an object's height from its type.
;
; Input:
;   X - Object index
;
; Output:
;   A - Object height
;   Y - Object type index
;   C  - 0: Success, 1: Invalid object type
;
; Uses:
;   object_type
;   object_height_tbl
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc object_get_height
	LDA object_type, X
	CMP #OBJ_HEIGHT_CNT
	BCS @invalid_type

	TAY
	LDA object_height_tbl, Y
	CLC
	RTS

@invalid_type:
	DEBUG_BREAK
	SEC
	RTS
.endproc

;==========================================================================
; Get an object's hitbox width from its type.
;
; Input:
;   X - Object slot ID
;
; Output:
;   A - Hitbox width
;   C - 0: Success, 1: Invalid object type
;
; Uses:
;   object_type
;   object_hitbox_width_tbl
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc object_get_hitbox_width
	LDA object_type, X
	CMP #OBJ_HITBOX_WIDTH_CNT
	BCS @invalid_type

	TAY
	LDA object_hitbox_width_tbl, Y
	CLC
	RTS

@invalid_type:
	DEBUG_BREAK
	SEC
	RTS
.endproc

;==========================================================================
; Get an object's hitbox height from its type.
;
; Input:
;   X - Object slot ID
;
; Output:
;   A - Hitbox height
;   C - 0: Success, 1: Invalid object type
;
; Uses:
;   object_type
;   object_hitbox_height_tbl
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc object_get_hitbox_height
	LDA object_type, X
	CMP #OBJ_HITBOX_HEIGHT_CNT
	BCS @invalid_type

	TAY
	LDA object_hitbox_height_tbl, Y
	CLC
	RTS

@invalid_type:
	DEBUG_BREAK
	SEC
	RTS
.endproc

;==========================================================================
; Draw all active supported objects in the object pool.
;
; Supports 8x8 objects and the life metasprite.
;
; Input:
;   None
;
; Output:
;   Active supported objects written to OAM.
;
; Uses:
;   object_active
;   object_type
;   object_x
;   object_y
;   object_draw_idx
;   sprite_tile_tmp
;   ptr_lo
;   ptr_hi
;   sprite_x
;
; Clobbers:
;   A, X, Y
;
;==========================================================================
.proc objects_draw
	LDX #$00

@loop:
	; Save current object slot ID.
	STX object_draw_idx

	; Check whether object is active.
	LDA object_active, X
	BEQ @next

	; Get object type.
	LDA object_type, X

	CMP #OBJECT_TYPE_TREASURE
	BEQ @treasure

	CMP #OBJECT_TYPE_LIFE
	BEQ @life

	JMP @next

@treasure:
	; Get object tile
	TAX
	LDA object_tile_tbl, X
	STA sprite_tile_tmp

	; Get object X coordinate
	LDY object_draw_idx
	LDA object_x, Y
	STA sprite_x

	; Get object Y coordinate
	LDA object_y, Y

	; Tile
	LDX sprite_tile_tmp

	; Attributes
	LDY #PALETTE_1

	; Draw sprite
	JSR sprite_draw

	JMP @next

@life:
	; Load metasprite pointer
	LDA #<object_life_metasprite_tbl
	STA ptr_lo

	LDA #>object_life_metasprite_tbl
	STA ptr_hi
	
	; Pass object coordinates
	LDY object_draw_idx
	LDA object_x, Y
	LDX object_y, Y

	JSR sprite_draw_meta

	JMP @next

@next:
	; Restore object slot ID.
	LDX object_draw_idx
	INX
	CPX #OBJECT_POOL_SIZE
	BNE @loop

@done:
	RTS
.endproc

;==========================================================================
; Check active objects against the player and dispatch collisions.
;
; Input:
;   None
;
; Output:
;   Each active object's collision is checked; collided objects are passed
;   to object_collision_handler.
;
; Uses:
;   object_active
;   object_collision_idx
;
; Clobbers:
;   A, X
;
;==========================================================================
.proc objects_collision_update
    LDX #$00

@loop:
    STX object_collision_idx
    LDA object_active, X
    BEQ @next

    JSR object_check_player_collision
    ; Restore the slot index in case collision detection clobbers X.
    LDX object_collision_idx
    BCC @next

    JSR object_collision_handler
    ; Keep the loop index stable if the handler clobbers X.
    LDX object_collision_idx

@next:
    INX
    CPX #OBJECT_POOL_SIZE
    BNE @loop

    JSR objects_projectile_collision_update
    RTS
.endproc

;==========================================================================
; Apply each object's projectile collision behavior to overlapping shots.
;
; Pass-through objects leave the projectile active so it can continue through
; bonuses or collide with a later object. Stop objects consume the projectile.
;
; Clobbers:
;   A, X, Y
;==========================================================================
.proc objects_projectile_collision_update
    LDX #$00

@projectile_loop:
    STX object_projectile_idx
    LDA projectile_active, X
    BEQ @next_projectile
    LDA projectile_x, X
    STA collision_aabb_a_x
    LDA projectile_y, X
    STA collision_aabb_a_y
    LDA projectile_width, X
    STA collision_aabb_a_width
    LDA projectile_height, X
    STA collision_aabb_a_height

    JSR object_check_projectile_collision
    BCC @next_projectile

    LDX object_projectile_idx
    LDA #PROJECTILE_INACTIVE
    STA projectile_active, X

@next_projectile:
    LDX object_projectile_idx
    INX
    CPX #MAX_PROJECTILES
    BEQ @done
    JMP @projectile_loop
@done:
    RTS
.endproc

;==========================================================================
; Check the AABB in collision_aabb_a_* against objects that stop projectiles.
;
; Pass-through objects are ignored so a projectile can continue through them
; and be checked against any later object along its path.
;
; Output:
;   C set if a stopping object overlaps the projectile.
;
; Clobbers:
;   A, X, Y
;==========================================================================
.proc object_check_projectile_collision
    LDX #$00

@object_loop:
    STX object_collision_idx
    LDA object_active, X
    BEQ @next_object

    JSR object_get_width
    BCS @next_object
    STA object_collision_sprite_size
    JSR object_get_hitbox_width
    BCS @next_object
    STA object_collision_width
    LDA object_collision_sprite_size
    SEC
    SBC object_collision_width
    LSR A
    CLC
    ADC object_x, X
    STA object_collision_x

    JSR object_get_height
    BCS @next_object
    STA object_collision_sprite_size
    JSR object_get_hitbox_height
    BCS @next_object
    STA object_collision_height
    LDA object_collision_sprite_size
    SEC
    SBC object_collision_height
    LSR A
    CLC
    ADC object_y, X
    STA object_collision_y

    LDA object_collision_x
    STA collision_aabb_b_x
    LDA object_collision_y
    STA collision_aabb_b_y
    LDA object_collision_width
    STA collision_aabb_b_width
    LDA object_collision_height
    STA collision_aabb_b_height
    JSR collision_aabb_intersects
    BCC @next_object

    LDY object_type, X
    LDA object_projectile_behavior_tbl, Y
    CMP #OBJECT_PROJECTILE_STOP
    BEQ @collision

@next_object:
    LDX object_collision_idx
    INX
    CPX #OBJECT_POOL_SIZE
    BNE @object_loop
    CLC
    RTS

@collision:
    SEC
    RTS
.endproc


;==========================================================================
; Apply the collision behavior for the object in the current slot.
;
; Input:
;   X - Object slot ID
;
; Output:
;   Applies the behavior configured for the object's type.
;
; Uses:
;   object_type
;   object_active
;   object_collision_behavior_tbl
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc object_collision_handler
    LDA object_type, X
    TAY
    LDA object_collision_behavior_tbl, Y
    CMP #OBJECT_COLLISION_DESPAWN
    BEQ @despawn

    RTS

@despawn:
    JSR object_despawn
    RTS
.endproc

;==========================================================================
; Check whether one object overlaps the player.
;
; Input:
;   X - Object slot ID
;
; Output:
;   C = 1 if the object overlaps the player.
;   C = 0 if the object does not overlap the player.
;
; Uses:
;   object_type
;   object_x
;   object_y
;   object_width_tbl
;   object_height_tbl
;   object_hitbox_width_tbl
;   object_hitbox_height_tbl
;   object_collision_width
;   object_collision_height
;   object_collision_x
;   object_collision_y
;   object_collision_sprite_size
;   player_x
;   player_y
;   collision_aabb_a_*
;   collision_aabb_b_*
;
; Clobbers:
;   A, Y
;
;==========================================================================
.proc object_check_player_collision
	; Center the hitbox within the object's visual bounds.
	JSR object_get_width
	BCS @no_collision
	STA object_collision_sprite_size

	JSR object_get_hitbox_width
	BCS @no_collision
	STA object_collision_width

	LDA object_collision_sprite_size
	SEC
	SBC object_collision_width
	LSR A
	CLC
	ADC object_x, X
	STA object_collision_x

	JSR object_get_height
	BCS @no_collision
	STA object_collision_sprite_size

	JSR object_get_hitbox_height
	BCS @no_collision
	STA object_collision_height

	LDA object_collision_sprite_size
	SEC
	SBC object_collision_height
	LSR A
	CLC
	ADC object_y, X
	STA object_collision_y

	LDA object_collision_x
	STA collision_aabb_a_x
	LDA object_collision_y
	STA collision_aabb_a_y
	LDA object_collision_width
	STA collision_aabb_a_width
	LDA object_collision_height
	STA collision_aabb_a_height
	LDA player_x
	STA collision_aabb_b_x
	LDA player_y
	STA collision_aabb_b_y
	LDA player_hitbox_width
	STA collision_aabb_b_width
	LDA player_hitbox_height
	STA collision_aabb_b_height
	JSR collision_aabb_intersects
	RTS

@no_collision:
	CLC
	RTS
.endproc
