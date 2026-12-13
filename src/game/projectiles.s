.include "projectiles.inc"
.include "game.inc"
.include "player.inc"
.include "level.inc"
.include "include/macros.inc"
.include "../core/input.inc"
.include "../gfx/gfx.inc"

.importzp controller01_pressed
.importzp player_x
.importzp player_y
.importzp player_facing
.importzp player_hitbox_width
.importzp player_hitbox_height
.importzp collision_move_x
.importzp collision_move_y
.importzp collision_move_width
.importzp collision_move_height
.importzp collision_aabb_a_x
.importzp collision_aabb_a_y
.importzp collision_aabb_a_width
.importzp collision_aabb_a_height
.importzp sprite_x
.import collision_move_check_horizontal
.import collision_move_check_vertical
.import collision_tiles_is_solid
.import object_check_projectile_collision
.import sprite_draw

.export projectiles_init
.export projectiles_update
.export projectiles_draw
.export projectile_active
.export projectile_x
.export projectile_y
.export projectile_velocity_x
.export projectile_velocity_y
.export projectile_width
.export projectile_height
.export projectile_damage

.segment "BSS"

projectile_active:      .res MAX_PROJECTILES
projectile_x:           .res MAX_PROJECTILES
projectile_y:           .res MAX_PROJECTILES
projectile_velocity_x:  .res MAX_PROJECTILES
projectile_velocity_y:  .res MAX_PROJECTILES
projectile_width:       .res MAX_PROJECTILES
projectile_height:      .res MAX_PROJECTILES
projectile_damage:      .res MAX_PROJECTILES

projectile_index:       .res 1
projectile_next_x:      .res 1
projectile_next_y:      .res 1
projectile_step_count:  .res 1
projectile_spawn_tile_x:     .res 1
projectile_spawn_tile_x_end: .res 1
projectile_spawn_tile_y:     .res 1
projectile_spawn_tile_y_end: .res 1
projectile_spawn_tile_cursor: .res 1

.segment "CODE"

;==========================================================================
; Clear all projectile pool arrays.
;
; Clobbers:
;   A, X
;==========================================================================
.proc projectiles_init
	LDX #$00
	LDA #PROJECTILE_INACTIVE

@clear_loop:
	STA projectile_active, X
	STA projectile_x, X
	STA projectile_y, X
	STA projectile_velocity_x, X
	STA projectile_velocity_y, X
	STA projectile_width, X
	STA projectile_height, X
	STA projectile_damage, X
	INX
	CPX #MAX_PROJECTILES
	BNE @clear_loop
	RTS
.endproc

;==========================================================================
; Update active projectiles and spawn a shot when A is newly pressed.
;
; Clobbers:
;   A, X, Y
;==========================================================================
.proc projectiles_update
	LDA controller01_pressed
	AND #BUTTON_A
	BEQ @update_pool
	JSR projectile_spawn

@update_pool:
	LDX #$00
@loop:
	STX projectile_index
	LDA projectile_active, X
	BEQ @next

	JSR projectile_move_horizontal
	BCS @despawn
	JSR projectile_move_vertical
	BCS @despawn
	JMP @next

@despawn:
	LDX projectile_index
	LDA #PROJECTILE_INACTIVE
	STA projectile_active, X

@next:
	LDX projectile_index
	INX
	CPX #MAX_PROJECTILES
	BNE @loop
	RTS
.endproc

;==========================================================================
; Allocate a free projectile at the edge opposite the player's facing.
;
; Output:
;   First free projectile activated; no change if the pool is full.
;
; Clobbers:
;   A, X
;==========================================================================
.proc projectile_spawn
	LDX #$00
@find_slot:
	LDA projectile_active, X
	BEQ @found
	INX
	CPX #MAX_PROJECTILES
	BNE @find_slot
	RTS

@found:
	LDA player_facing
	CMP #PLAYER_DIRECTION_UP
	BNE @not_up
	JMP @face_up
@not_up:
	CMP #PLAYER_DIRECTION_DOWN
	BNE @not_down
	JMP @face_down
@not_down:
	CMP #PLAYER_DIRECTION_LEFT
	BNE @face_right
	JMP @face_left

@face_left:
	LDA player_x
	SEC
	SBC #PROJECTILE_WIDTH
	BCS @left_in_bounds
	JMP @no_slot
@left_in_bounds:
	STA projectile_x, X
	LDA player_hitbox_height
	SEC
	SBC #PROJECTILE_HEIGHT
	LSR A
	CLC
	ADC player_y
	STA projectile_y, X
	LDA #PROJECTILE_SPEED
	EOR #$FF
	CLC
	ADC #$01
	STA projectile_velocity_x, X
	LDA #$00
	STA projectile_velocity_y, X
	JMP @initialize

@face_right:
	LDA player_x
	CLC
	ADC player_hitbox_width
	BCC @right_no_overflow
	JMP @no_slot
@right_no_overflow:
	CMP #(GAME_RIGHT_EDGE - PROJECTILE_WIDTH + 1)
	BCC @right_in_bounds
	JMP @no_slot
@right_in_bounds:
	STA projectile_x, X
	LDA player_hitbox_height
	SEC
	SBC #PROJECTILE_HEIGHT
	LSR A
	CLC
	ADC player_y
	STA projectile_y, X
	LDA #PROJECTILE_SPEED
	STA projectile_velocity_x, X
	LDA #$00
	STA projectile_velocity_y, X
	JMP @initialize

@face_down:
	LDA player_y
	CLC
	ADC player_hitbox_height
	BCC @down_no_overflow
	JMP @no_slot
@down_no_overflow:
	CMP #(GAME_BOTTOM_EDGE - PROJECTILE_HEIGHT + 1)
	BCC @down_in_bounds
	JMP @no_slot
@down_in_bounds:
	STA projectile_y, X
	LDA player_hitbox_width
	SEC
	SBC #PROJECTILE_WIDTH
	LSR A
	CLC
	ADC player_x
	STA projectile_x, X
	LDA #$00
	STA projectile_velocity_x, X
	LDA #PROJECTILE_SPEED
	STA projectile_velocity_y, X
	JMP @initialize

@face_up:
	LDA player_y
	SEC
	SBC #PROJECTILE_HEIGHT
	BCS @up_no_underflow
	JMP @no_slot
@up_no_underflow:
	CMP #GAME_TOP_EDGE
	BCS @up_in_bounds
	JMP @no_slot
@up_in_bounds:
	STA projectile_y, X
	LDA player_hitbox_width
	SEC
	SBC #PROJECTILE_WIDTH
	LSR A
	CLC
	ADC player_x
	STA projectile_x, X
	LDA #$00
	STA projectile_velocity_x, X
	LDA #PROJECTILE_SPEED
	EOR #$FF
	CLC
	ADC #$01
	STA projectile_velocity_y, X

@initialize:
	LDA #PROJECTILE_WIDTH
	STA projectile_width, X
	LDA #PROJECTILE_HEIGHT
	STA projectile_height, X
	LDA #PROJECTILE_DAMAGE
	STA projectile_damage, X

	STX projectile_index
	JSR projectile_check_spawn_tiles
	BCS @no_slot

	LDX projectile_index
	LDA projectile_x, X
	STA collision_aabb_a_x
	LDA projectile_y, X
	STA collision_aabb_a_y
	LDA projectile_width, X
	STA collision_aabb_a_width
	LDA projectile_height, X
	STA collision_aabb_a_height
	JSR object_check_projectile_collision
	BCS @no_slot

	LDX projectile_index
	LDA #PROJECTILE_ACTIVE
	STA projectile_active, X
	RTS

@no_slot:
	RTS
.endproc

;==========================================================================
; Check that every tile covered by the new projectile is passable.
;
; Input:
;   projectile_index identifies the unactivated projectile slot.
;
; Output:
;   C set if any covered tile is solid.
;
; Clobbers:
;   A, X, Y
;==========================================================================
.proc projectile_check_spawn_tiles
	LDX projectile_index
	LDA projectile_x, X
	macro_pixel_to_tile
	STA projectile_spawn_tile_x

	LDA projectile_x, X
	CLC
	ADC projectile_width, X
	SEC
	SBC #$01
	macro_pixel_to_tile
	STA projectile_spawn_tile_x_end

	LDA projectile_y, X
	macro_pixel_to_tile
	STA projectile_spawn_tile_y

	LDA projectile_y, X
	CLC
	ADC projectile_height, X
	SEC
	SBC #$01
	macro_pixel_to_tile
	STA projectile_spawn_tile_y_end

@check_row:
	LDA projectile_spawn_tile_x
	STA projectile_spawn_tile_cursor

@check_column:
	LDA projectile_spawn_tile_cursor
	LDY projectile_spawn_tile_y
	JSR collision_tiles_is_solid
	BCS @blocked

	LDA projectile_spawn_tile_cursor
	CMP projectile_spawn_tile_x_end
	BEQ @next_row
	INC projectile_spawn_tile_cursor
	JMP @check_column

@next_row:
	LDA projectile_spawn_tile_y
	CMP projectile_spawn_tile_y_end
	BEQ @clear
	INC projectile_spawn_tile_y
	JMP @check_row

@blocked:
	SEC
	RTS
@clear:
	CLC
	RTS
.endproc

;==========================================================================
; Move the current projectile horizontally, despawning it on tile collision
; or when it leaves the playable area. Check one pixel at a time so the
; projectile cannot tunnel through a one-tile wall.
;
; Input:
;   projectile_index
;
; Output:
;   C set when a tile or blocking object stops the projectile.
;
; Clobbers:
;   A, Y
;==========================================================================
.proc projectile_move_horizontal
	LDX projectile_index
	LDA projectile_velocity_x, X
	BEQ @no_movement
	BMI @move_left

	STA projectile_step_count

@move_right_step:
	LDX projectile_index
	LDA projectile_x, X
	CLC
	ADC #$01
	BCS @blocked
	STA projectile_next_x
	CMP #(GAME_RIGHT_EDGE - PROJECTILE_WIDTH + 1)
	BCS @blocked
	JSR projectile_check_horizontal_step
	BCS @blocked
	LDX projectile_index
	LDA projectile_next_x
	STA projectile_x, X
	DEC projectile_step_count
	BNE @move_right_step
	CLC
	RTS

@move_left:
	LDA projectile_velocity_x, X
	EOR #$FF
	CLC
	ADC #$01
	STA projectile_step_count

@move_left_step:
	LDX projectile_index
	LDA projectile_x, X
	SEC
	SBC #$01
	BCC @blocked
	STA projectile_next_x
	CMP #GAME_LEFT_EDGE
	BCC @blocked
	JSR projectile_check_horizontal_step
	BCS @blocked
	LDX projectile_index
	LDA projectile_next_x
	STA projectile_x, X
	DEC projectile_step_count
	BNE @move_left_step
	CLC
	RTS

@no_movement:
	CLC
	RTS
@blocked:
	SEC
	RTS
.endproc

;==========================================================================
; Check one horizontal pixel step against the tile map and blocking objects.
;
; Input:
;   projectile_next_x, projectile_index
;
; Output:
;   C set if a solid tile or blocking object overlaps this step.
;
; Clobbers:
;   A, Y
;==========================================================================
.proc projectile_check_horizontal_step
	LDX projectile_index
	LDA projectile_x, X
	STA collision_move_x
	LDA projectile_y, X
	STA collision_move_y
	LDA projectile_width, X
	STA collision_move_width
	LDA projectile_height, X
	STA collision_move_height
	LDA projectile_next_x
	JSR collision_move_check_horizontal
	BCS @done

	LDX projectile_index
	LDA projectile_next_x
	STA collision_aabb_a_x
	LDA projectile_y, X
	STA collision_aabb_a_y
	LDA projectile_width, X
	STA collision_aabb_a_width
	LDA projectile_height, X
	STA collision_aabb_a_height
	JSR object_check_projectile_collision
@done:
	RTS
.endproc

;==========================================================================
; Move the current projectile vertically, despawning it on tile collision
; or when it leaves the playable area. Check one pixel at a time so the
; projectile cannot tunnel through a one-tile wall.
;
; Input:
;   projectile_index
;
; Output:
;   C set when a tile or blocking object stops the projectile.
;
; Clobbers:
;   A, Y
;==========================================================================
.proc projectile_move_vertical
	LDX projectile_index
	LDA projectile_velocity_y, X
	BEQ @no_movement
	BMI @move_up

	STA projectile_step_count

@move_down_step:
	LDX projectile_index
	LDA projectile_y, X
	CLC
	ADC #$01
	BCS @blocked
	STA projectile_next_y
	CMP #(GAME_BOTTOM_EDGE - PROJECTILE_HEIGHT + 1)
	BCS @blocked
	JSR projectile_check_vertical_step
	BCS @blocked
	LDX projectile_index
	LDA projectile_next_y
	STA projectile_y, X
	DEC projectile_step_count
	BNE @move_down_step
	CLC
	RTS

@move_up:
	LDA projectile_velocity_y, X
	EOR #$FF
	CLC
	ADC #$01
	STA projectile_step_count

@move_up_step:
	LDX projectile_index
	LDA projectile_y, X
	SEC
	SBC #$01
	BCC @blocked
	STA projectile_next_y
	CMP #GAME_TOP_EDGE
	BCC @blocked
	JSR projectile_check_vertical_step
	BCS @blocked
	LDX projectile_index
	LDA projectile_next_y
	STA projectile_y, X
	DEC projectile_step_count
	BNE @move_up_step
	CLC
	RTS

@no_movement:
	CLC
	RTS
@blocked:
	SEC
	RTS
.endproc

;==========================================================================
; Check one vertical pixel step against the tile map and blocking objects.
;
; Input:
;   projectile_next_y, projectile_index
;
; Output:
;   C set if a solid tile or blocking object overlaps this step.
;
; Clobbers:
;   A, Y
;==========================================================================
.proc projectile_check_vertical_step
	LDX projectile_index
	LDA projectile_x, X
	STA collision_move_x
	LDA projectile_y, X
	STA collision_move_y
	LDA projectile_width, X
	STA collision_move_width
	LDA projectile_height, X
	STA collision_move_height
	LDA projectile_next_y
	JSR collision_move_check_vertical
	BCS @done

	LDX projectile_index
	LDA projectile_x, X
	STA collision_aabb_a_x
	LDA projectile_next_y
	STA collision_aabb_a_y
	LDA projectile_width, X
	STA collision_aabb_a_width
	LDA projectile_height, X
	STA collision_aabb_a_height
	JSR object_check_projectile_collision
@done:
	RTS
.endproc

;==========================================================================
; Draw each active projectile as one 8x8 sprite.
;
; Clobbers:
;   A, X, Y
;==========================================================================
.proc projectiles_draw
	LDX #$00
@loop:
	LDA projectile_active, X
	BEQ @next

	STX projectile_index
	LDA projectile_x, X
	STA sprite_x
	LDA projectile_y, X
	LDX #PROJECTILE_TILE
	LDY #PALETTE_2
	JSR sprite_draw

	LDX projectile_index
@next:
	INX
	CPX #MAX_PROJECTILES
	BNE @loop
	RTS
.endproc
