;==========================================================================
; Level tiles indexes in CHR
;==========================================================================
TILE_UNUSED = $01
TILE_FLOOR  = $90
TILE_WALL   = $92
TILE_EXIT   = $91

;==========================================================================
; Default level map dimensions in tiles
;==========================================================================
LEVEL_MAP_WIDTH  = 32
LEVEL_MAP_HEIGHT = 30

;==========================================================================
; Level descriptor
;==========================================================================
LEVEL_PLAYER_START  = 0  ; 0-1 Player start pointer (Y)
LEVEL_OBJECTS_X     = 2  ; 2-3 Objects X pointer
LEVEL_OBJECTS_Y     = 4  ; 4-5 Objects Y pointer
LEVEL_OBJECTS_TYPE  = 6  ; 6-7 Objects type pointer
LEVEL_MAP           = 8  ; 8-9 Map pointer
LEVEL_OBJECT_COUNT  = 10 ; 10  Object count
LEVEL_EXIT_ZONE     = 11 ; 11-12 Exit zone pointer

LEVEL_DESCRIPTOR_SIZE = 13

; Transition data stores the exit rectangle, destination ID, spawn flag, and
; two spawn bytes. Use TRANSITION_NO_SPAWN to fall back to LEVEL_PLAYER_START.
TRANSITION_DESTINATION_OFFSET = 4
TRANSITION_HAS_SPAWN_OFFSET = 5
TRANSITION_SPAWN_X_OFFSET = 6
TRANSITION_SPAWN_Y_OFFSET = 7
TRANSITION_SIZE = 8
TRANSITION_NO_SPAWN = 0
TRANSITION_HAS_SPAWN = 1

;==========================================================================
; Level constants to avoid typos
;==========================================================================
LEVEL_01 = 0
LEVEL_02 = 1
