.include "../core/constants.inc"

.import dma_transfer

.exportzp frame_ready
.exportzp vblank_counter
.export nmi
.export irq

;==========================================================================
; NMI related related memory reservation
;==========================================================================
.segment "ZEROPAGE"

frame_ready:        .res 1
vblank_counter:     .res 1

.segment "CODE"

;==========================================================================
; Handle VBlank by transferring OAM, signaling a frame, and resetting scroll.
;
; Input:
;   None
;
; Output:
;   frame_ready set; PPU scroll reset.
;
; Uses:
;   frame_ready
;
; Clobbers:
;   None (A, X, and Y are preserved; RTI restores processor status.)
;
;==========================================================================
.proc nmi
	; Save registers
	PHA
	TXA
	PHA
	TYA
	PHA
	
	JSR dma_transfer

	; Frame ready to process/update.
	; It is better than `INC frame_ready` in case of lag.
	LDA #$01
	STA frame_ready
	
	; Reset scroll
	LDA PPU_STATUS
	LDA #$00
	STA PPU_SCROLL ; two values X and Y
	STA PPU_SCROLL
	
	; Restore registers
	PLA
	TAY
	PLA
	TAX
	PLA
	
	RTI
.endproc

;==========================================================================
; IRQ Clock Interrupt Routine
;==========================================================================
irq:
	RTI
