;==========================================================================
; Define projectile constants and configuration
;==========================================================================
MAX_PROJECTILES       = 4
PROJECTILE_SPEED      = 4
PROJECTILE_WIDTH      = 8
PROJECTILE_HEIGHT     = 8
PROJECTILE_DAMAGE     = 1
PROJECTILE_TILE       = $50

PROJECTILE_ACTIVE     = 1
PROJECTILE_INACTIVE   = 0

.assert MAX_PROJECTILES > 0, error, "Projectile pool must not be empty"
.assert MAX_PROJECTILES <= $FF, error, "Projectile pool exceeds 8-bit indexing"
.assert PROJECTILE_SPEED > 0, error, "Projectile speed must be positive"

; Velocity is treated as signed 8-bit; keep it within 1..127 pixels per tick.
.assert PROJECTILE_SPEED <= 127, error, "Projectile speed exceeds signed 8-bit range"
