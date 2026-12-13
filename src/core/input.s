.include "input.inc"

.exportzp controller01_state
.exportzp controller01_pressed
.export input_poll
.export input_button_pressed
.export input_button_held

.segment "ZEROPAGE"

controller01_state:   .res 1
controller01_prev:    .res 1
controller01_pressed: .res 1

.segment "CODE"

;==========================================================================
; Read the current button states from controller port 1.
;
; Input:
;   None
;
; Output:
;   controller01_state contains the current button states.
;
; Uses:
;   controller01_state
;
; Clobbers:
;   A, X
;
;==========================================================================
.proc input_poll
	LDA #$01
	STA JOYPAD1
	
	LDA #$00
	STA JOYPAD1
	
	LDX #$08
	LDA #$00
	STA controller01_state

@read_loop:
	LDA JOYPAD1
	LSR A
	ROR controller01_state
	
	DEX
	BNE @read_loop

	; Detect buttons that are pressed now but were not pressed last poll.
	LDA controller01_prev
	EOR #$FF
	AND controller01_state
	STA controller01_pressed

	; Save current button state for next poll.
	LDA controller01_state
	STA controller01_prev

	RTS
.endproc

;==========================================================================
; Check whether any button in the mask was newly pressed this poll.
;
; Input:
;   A contains a BUTTON_* mask.
;
; Output:
;   C set if any masked button was newly pressed; clear otherwise.
;
; Example:
;   LDA #BUTTON_A
;   JSR input_button_pressed
;   BCS @a_was_pressed
;
; Clobbers:
;   A, P
;
;==========================================================================
.proc input_button_pressed
	AND controller01_pressed
	BEQ @not_pressed

	SEC
	RTS

@not_pressed:
	CLC
	RTS
.endproc

;==========================================================================
; Check whether any button in the mask is currently held.
;
; Input:
;   A contains a BUTTON_* mask.
;
; Output:
;   C set if any masked button is held; clear otherwise.
;
; Example:
;   LDA #BUTTON_RIGHT
;   JSR input_button_held
;   BCS @move_right
;
; Clobbers:
;   A, P
;
;==========================================================================
.proc input_button_held
	AND controller01_state
	BEQ @not_held

	SEC
	RTS

@not_held:
	CLC
	RTS
.endproc
