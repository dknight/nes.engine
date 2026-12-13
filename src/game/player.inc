;==========================================================================
; Define player constants and configurations
;==========================================================================
; If player speed is more than 8, there is possibiliy of "tunneling effect"
; when player can go through thin obstacle.
PLAYER_SPEED            = 1

.assert PLAYER_SPEED > 0, error, "Player speed must be positive"
.assert PLAYER_SPEED <= 8, error, "Player speed must be within bounds of 8"

; Visual dimensions are for drawing; hitbox dimensions are used for physics.
PLAYER_WIDTH            = 16
PLAYER_HEIGHT           = 16
PLAYER_HITBOX_WIDTH     = 15
PLAYER_HITBOX_HEIGHT    = 15
PLAYER_MIN_X            = GAME_LEFT_EDGE
PLAYER_MAX_X            = GAME_RIGHT_EDGE - PLAYER_HITBOX_WIDTH
PLAYER_MIN_Y            = GAME_TOP_EDGE
PLAYER_MAX_Y            = GAME_BOTTOM_EDGE - PLAYER_HITBOX_HEIGHT
PLAYER_DIAGONAL_ENABLED = 1

; When moving diagonally, player_facing follows the vertical axis.
PLAYER_DIRECTION_UP     = 0
PLAYER_DIRECTION_DOWN   = 1
PLAYER_DIRECTION_LEFT   = 2
PLAYER_DIRECTION_RIGHT  = 3

; Player coordinates are comming fomr level, or can be hardcoded directly like this.
PLAYER_INIT_X           = 80 ; x-coord in pixels
PLAYER_INIT_Y           = 64 ; y-coord in pixels
