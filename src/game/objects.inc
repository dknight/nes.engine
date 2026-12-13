OBJECT_POOL_SIZE = 8
OBJECT_ACTIVE    = 1
OBJECT_INACTIVE  = 0

;==========================================================================
; Define objects constants and configurations
;==========================================================================

; Object types, indices must match object dimension tables.
;
; Type ID   Width   Height
; 0         8       8
; 1         16      16
; 2         16      24
; 3         24      16
; 4         24      24
; 5         32      16
; 6         32      24
; 7         32      24
; etc.
OBJECT_TYPE_TREASURE = 0
OBJECT_TYPE_LIFE     = 1

; Object collision types
OBJECT_COLLISION_NONE     = 0
OBJECT_COLLISION_DESPAWN  = 1
OBJECT_COLLISION_SOLID    = 2
OBJECT_COLLISION_DAMAGE   = 3
OBJECT_COLLISION_INTERACT = 4
OBJECT_COLLISION_TRIGGER  = 5

; Projectile response on contact with an object.
OBJECT_PROJECTILE_PASS = 0
OBJECT_PROJECTILE_STOP = 1

;==========================================================================
; Object indexes in CHR
;==========================================================================

TILE_TREASURE = $34
TILE_LIFE     = $42
