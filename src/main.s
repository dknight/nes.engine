.include "include/header.inc"
.include "include/macros.inc"
.include "include/vectors.inc"
.include "core/input.inc"

.importzp controller01_pressed
.import nmi
.import irq
.import reset
.import renderer_update
.import game_tick
.import wait_frame
.import timers_update
.import input_poll

;.if DEBUG
;    .import level_transition
;    .import level_01
;    .import level_02
;    .import level_load
;.endif

.export main

.segment "CODE"

;==========================================================================
; Run the main frame loop: wait, poll input, update timers and game, then render.
;
; Input:
;   None
;
; Output:
;   Does not return; repeatedly processes game frames.
;
; Uses:
;   None
;
; Clobbers:
;   A, X, Y
;
;==========================================================================
.proc main
@loop:
	JSR wait_frame
	JSR input_poll

;	JSR debug_level_switch
	BCS @loop

	JSR timers_update
	JSR game_tick
	JSR renderer_update
	JMP @loop
.endproc

;==========================================================================
; Switch to level 02 when Select is pressed in debug builds.
;
; Input:
;   controller01_pressed
;
; Output:
;   C set when level 02 was loaded; clear otherwise.
;
; Uses:
;   controller01_pressed
;   level_02
;   level_load
;   level_transition
;
; Clobbers:
;   A, X, Y, P
;
;==========================================================================
;.if DEBUG
;.proc debug_level_switch
;	Select switches to level 02.
;	LDA controller01_pressed
;	AND #BUTTON_SELECT
;	BEQ @no_switch
;
;	LDA #<level_02
;	LDX #>level_02
;	JSR level_load
;	JSR level_transition
;
;	SEC
;	RTS
;
;@no_switch:
;	CLC
;	RTS
;.endproc
;.else
;==========================================================================
; No-op level switch handler for builds without debug level switching.
;
; Input:
;   None
;
; Output:
;   C clear.
;
; Uses:
;   None
;
; Clobbers:
;   P
;
;==========================================================================
;.proc debug_level_switch
;	CLC
;	RTS
;.endproc
;.endif
