.import oam_begin
.import sprite_clear_oam
.import player_draw
.import enemies_draw
.import objects_draw
.import projectiles_draw
.import level_draw

.export renderer_init
.export renderer_update

.segment "CODE"

;==========================================================================
; Initialize the renderer and load the current level background.
;
; Input:
;   None
;
; Output:
;   Current level map written to the PPU nametable.
;
; Uses:
;   level_draw
;
; Clobbers:
;   A, X, Y
;
;==========================================================================
.proc renderer_init
	JSR background_load_level
	RTS
.endproc

;==========================================================================
; Load the current level map into the background nametable.
;
; Input:
;   None
;
; Output:
;   Current level map written to the PPU nametable.
;
; Uses:
;   level_draw
;
; Clobbers:
;   A, X, Y
;
;==========================================================================
.proc background_load_level
	JSR level_draw
	RTS
.endproc

;==========================================================================
; Update the background when a dynamic background change is pending.
; Static backgrounds are loaded by renderer_init.
;
; Input:
;   None
;
; Output:
;   None; background updates are not implemented.
;
; Uses:
;   None
;
; Clobbers:
;   None
;
;==========================================================================
.proc background_update
	RTS
.endproc

;==========================================================================
; Rebuild the OAM shadow buffer for the current frame.
;
; Input:
;   None
;
; Output:
;   OAM shadow buffer updated.
;
; Uses:
;   oam
;   oam_cursor
;
; Clobbers:
;   A, X, Y
;
;==========================================================================
.proc sprites_update
	JSR oam_begin
	JSR sprite_clear_oam

	JSR player_draw
	JSR enemies_draw
	JSR objects_draw
	JSR projectiles_draw

	RTS
.endproc

;==========================================================================
; Update all renderer subsystems.
;
; Input:
;   None
;
; Output:
;   Background and OAM shadow buffer updated.
;
; Uses:
;   background_update
;   sprites_update
;
; Clobbers:
;   A, X, Y
;
;==========================================================================
.proc renderer_update
	JSR background_update
	JSR sprites_update
	RTS
.endproc
