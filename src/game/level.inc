;==========================================================================
; Level tiles indexes in CHR
;==========================================================================
TILE_UNUSED = $01
TILE_FLOOR  = $90
TILE_WALL   = $92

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
LEVEL_OBJECT_COUNT  = 10 ; Object count

LEVEL_DESCRIPTOR_SIZE = 11
