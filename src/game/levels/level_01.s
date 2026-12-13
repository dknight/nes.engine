.include "objects.inc"
.include "level.inc"

;==========================================================================
; Level 01
;==========================================================================

.segment "RODATA"

.export level_01
.export level_01_objects_x
.export level_01_objects_y
.export level_01_objects_type
.export level_01_objects_type_end
.export level_01_player_start

;--------------------------------------------------------------------------
; Player start
;--------------------------------------------------------------------------

level_01_player_start:
    .byte $10, $18 ; X, Y in pixels
level_01_player_start_end:

;--------------------------------------------------------------------------
; Objects
;--------------------------------------------------------------------------

level_01_objects_x:
    .byte $20, $A0, $E8, $60, $E0
level_01_objects_x_end:

level_01_objects_y:
    .byte $40, $90, $80, $B0, $B0
level_01_objects_y_end:

level_01_objects_type:
    .byte OBJECT_TYPE_TREASURE
    .byte OBJECT_TYPE_TREASURE
    .byte OBJECT_TYPE_TREASURE
    .byte OBJECT_TYPE_TREASURE
    .byte OBJECT_TYPE_LIFE
level_01_objects_type_end:

;--------------------------------------------------------------------------
; Compile-time checks
;--------------------------------------------------------------------------

OBJ_X_COUNT   = level_01_objects_x_end - level_01_objects_x
OBJ_Y_COUNT   = level_01_objects_y_end - level_01_objects_y
OBJ_TYP_COUNT = level_01_objects_type_end - level_01_objects_type

.assert OBJ_X_COUNT <= OBJECT_POOL_SIZE, error, "Too many objects"
.assert OBJ_X_COUNT = OBJ_Y_COUNT, error, "Object coordinate count mismatch"
.assert OBJ_X_COUNT = OBJ_TYP_COUNT, error, "Object type count mismatch"

;--------------------------------------------------------------------------
; Map
;--------------------------------------------------------------------------
level_01_map:
.include "./level_01.inc"
level_01_map_end:

LEVEL_MAP_SIZE = level_01_map_end - level_01_map
.assert LEVEL_MAP_SIZE = LEVEL_MAP_WIDTH * LEVEL_MAP_HEIGHT, error, "Level map size does not match its dimensions"

;--------------------------------------------------------------------------
; Level 01 descriptor
;--------------------------------------------------------------------------

level_01:
    .word level_01_player_start
    .word level_01_objects_x
    .word level_01_objects_y
    .word level_01_objects_type
    .word level_01_map
    .byte OBJ_X_COUNT
level_01_end:

.assert (level_01_end - level_01) = LEVEL_DESCRIPTOR_SIZE, error, "Level descriptor size mismatch"
