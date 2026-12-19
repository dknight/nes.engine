.import player_update
.import enemies_update
.import objects_collision_update
.import projectiles_update
.import camera_update
.import level_check_exit
.import level_transition_to_target

.export game_tick

.segment "CODE"

;==========================================================================
; Update all game systems for one game tick.
;
; Input:
;   None
;
; Output:
;   All game systems updated for one game tick.
;
; Uses:
;   None
;
; Clobbers:
;   A, X, Y
;
;==========================================================================
.proc game_tick
	JSR player_update
	JSR enemies_update
	JSR projectiles_update
	JSR objects_collision_update
	JSR camera_update

	JSR level_check_exit
	BCS @exit_triggered

	RTS

@exit_triggered:
	JSR level_transition_to_target
	RTS
.endproc
