.include "objects.inc"
.include "level.inc"

;==========================================================================
; Level 01
;==========================================================================

.segment "RODATA"

.export level_01

;--------------------------------------------------------------------------
; Player start
;--------------------------------------------------------------------------

level_player_start:
    .byte $10, $18 ; X, Y in pixels
level_player_start_end:

;--------------------------------------------------------------------------
; Objects
;--------------------------------------------------------------------------

level_objects_x:
    .byte $20, $A0, $E8, $60, $E0
level_objects_x_end:

level_objects_y:
    .byte $40, $90, $80, $B0, $B0
level_objects_y_end:

level_objects_type:
    .byte OBJECT_TYPE_TREASURE
    .byte OBJECT_TYPE_TREASURE
    .byte OBJECT_TYPE_TREASURE
    .byte OBJECT_TYPE_TREASURE
    .byte OBJECT_TYPE_LIFE
level_objects_type_end:

; Conventions:
; - Coordinates are in pixels, not tiles.
; - The exit zone is defined by two corners: start (X, Y) and end (X, Y).
; - Exit detection uses the player's hitbox, not visual tiles.
level_transition:
    ; Exit zone coordinates (in pixels)
    .byte $B0, $E6 ; start X, start Y
    .byte $C0, $E8 ; end X, end Y

; Transition layout: destination ID, spawn flag, spawn X, spawn Y.
; Use TRANSITION_NO_SPAWN and placeholder coordinates for level fallback.
level_transition_destination:
    .byte LEVEL_02
    .byte TRANSITION_NO_SPAWN
    .byte $B0, $10 ; Destination player spawn X, Y
level_transition_end:

;--------------------------------------------------------------------------
; Compile-time checks >>>
;--------------------------------------------------------------------------
.assert (level_transition_end - level_transition) = TRANSITION_SIZE, error, "Invalid transition data size"

OBJ_X_COUNT   = level_objects_x_end - level_objects_x
OBJ_Y_COUNT   = level_objects_y_end - level_objects_y
OBJ_TYP_COUNT = level_objects_type_end - level_objects_type

.assert OBJ_X_COUNT <= OBJECT_POOL_SIZE, error, "Too many objects"
.assert OBJ_X_COUNT = OBJ_Y_COUNT, error, "Object coordinate count mismatch"
.assert OBJ_X_COUNT = OBJ_TYP_COUNT, error, "Object type count mismatch"
;--------------------------------------------------------------------------
; <<<
;--------------------------------------------------------------------------

;--------------------------------------------------------------------------
; Map
;--------------------------------------------------------------------------
level_map:
.include "./level_01.inc"
level_map_end:

LEVEL_MAP_SIZE = level_map_end - level_map
.assert LEVEL_MAP_SIZE = LEVEL_MAP_WIDTH * LEVEL_MAP_HEIGHT, error, "Level map size does not match its dimensions"

;--------------------------------------------------------------------------
; Level 01 descriptor
;--------------------------------------------------------------------------

level_01:
    .word level_player_start
    .word level_objects_x
    .word level_objects_y
    .word level_objects_type
    .word level_map
    .byte OBJ_X_COUNT
    ;.word $0000 ; there is no transition from level
    .word level_transition
level_01_end:

.assert (level_01_end - level_01) = LEVEL_DESCRIPTOR_SIZE, error, "Level descriptor size mismatch"
