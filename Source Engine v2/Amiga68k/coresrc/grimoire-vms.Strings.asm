; **********************************************************
; * Method Name : SetString                                *
; *--------------------------------------------------------*
; * Usage :                                                *
; *   SetString VarName
; *   SetString VarName,VALUE
; *
; *--------------------------------------------------------*
; * Description :                                          *
; *   Create a mutable String variable backed by an exact  *
; *   sized AllocVec buffer. The VMS pointer targets the   *
; *   characters; a private Length/Capacity header is kept *
; *   immediately before them.                            *
; *--------------------------------------------------------*
; * Version : 1.1                                          *
; * Last update date : 2026.10.20                          *
; **********************************************************
SetString     MACRO
  ; *************************************************************************************************************************
  ; ******** 1. We must handle the setup of the variable itself. It's the definition of the variable that depend on the location
  ; This part is processed in the 1st compilation pass.
  ; **** 1.1 We check if we are inside a procedure. In which case we create a local variable.
  IFEQ  inProcedure-8
proc\<$inProcName>\1           equ varProc\<$inProcName>Count ; 4 bytes = data/pointer itself + 2 bytes = data type identifier
varProc\<$inProcName>Count     SET varProc\<$inProcName>Count+6
proc\<$inProcName>\1_Label:
    loadLocalDatas a4
    move.w            #TypeStr,proc\<$inProcName>\1+4(a4) ; Setup the Local variable as mutable String buffer
    IFEQ NARG-2
      lea             proc\<$inProcName>\1_Data(pc),a0
      bsr             vmsCloneStringBuffer
    ELSEIF
      moveq           #1,d0
      bsr             vmsAllocateStringBuffer
    ENDC
    tst.l             d0
    bne.s             proc\<$inProcName>\1_BufferReady
    CastErrorID       NotEnoughFreeMemory
proc\<$inProcName>\1_BufferReady:
    move.l            d0,proc\<$inProcName>\1(a4)
  ; **** 1.2 If a 2nd argument is set, we try to detect it and use it, otherwise we let the variable to its default value
    IFEQ NARG-2                                          ; If VALUE is set, we must affect it to the variable itself
      bra             proc\<$inProcName>\1_Continue
proc\<$inProcName>\1_Data:
      dc.b            \2,10,0
      even
proc\<$inProcName>\1_Continue:
    ENDC                                                 ; End of value inserting.
  ELSEIF
    ; **** 2.0 We check if the global variable was already defined (or not)
gl\1           equ varCount                              ;         Define the variable position in the structure
varCount       SET varCount+6                            ;         Increase the structure size by 6 bytes (Variable.l, VariableType.w )
gl\1lbl:                                                 ;         Create Label
    loadGlobalDatas a3                                   ;         Load global datas into A3 so all data can be allocated at creation
    move.w          #TypeStr,gl\1+4(a3)                  ;         Setup the Global variable as mutable String buffer
    IFEQ NARG-2
      lea             gl\1lbl_Data(pc),a0
      bsr             vmsCloneStringBuffer
    ELSEIF
      moveq           #1,d0
      bsr             vmsAllocateStringBuffer
    ENDC
    tst.l             d0
    bne.s             gl\1lbl_BufferReady
    CastErrorID       NotEnoughFreeMemory
gl\1lbl_BufferReady:
    move.l            d0,gl\1(a3)

    ; **** 2.1 If a 2nd argument is set, we try to detect it and use it, otherwise we let the variable to its default value
    IFEQ NARG-2                                          ; If VALUE is set, we must affect it to the variable itself
      bra             gl\1lbl_Continue
gl\1lbl_Data:
      dc.b            \2,10,0
      even
gl\1lbl_Continue:
    ENDC                                                 ; End of value inserting.
  ENDC
 ENDM

AsString      MACRO
  IFEQ NARG-1
    SetString \1
  ELSEIF
    IFEQ  NARG-2
      SetString \1,\2
    ENDC
  ENDC
        ENDM


; **********************************************************
; * Method Name : releaseVmsStringBuffers                  *
; *--------------------------------------------------------*
; * Usage :                                                *
; *   releaseVmsStringBuffers BufferPointer,BufferSize     *
; *                                                        *
; *--------------------------------------------------------*
; * Description :                                          *
; *   Release every mutable String buffer found in a VMS   *
; *   variables buffer. Static strings are dc.b pointers   *
; *   and must not be released.                            *
; *--------------------------------------------------------*
; * Version : 1.0                                          *
; * Last update date : 2026.05.18                          *
; **********************************************************
releaseVmsStringBuffers MACRO
  IFGT \2
vmsStringReleaseCount SET vmsStringReleaseCount+1
    move.l          \1,a2
    move.w          #(\2/6)-1,d7
rvmsStr\<$vmsStringReleaseCount>Loop:
    cmp.w           #TypeStr,4(a2)
    bne.s           rvmsStr\<$vmsStringReleaseCount>Next
    move.l          (a2),a1
    cmpa.l          #0,a1
    beq.s           rvmsStr\<$vmsStringReleaseCount>Clear
    bsr             vmsFreeStringBuffer
rvmsStr\<$vmsStringReleaseCount>Clear:
    move.l          #0,(a2)
rvmsStr\<$vmsStringReleaseCount>Next:
    add.l           #6,a2
    dbra            d7,rvmsStr\<$vmsStringReleaseCount>Loop
  ENDC
                ENDM


; **********************************************************
; * Method Name : SetStaticString                         *
; *--------------------------------------------------------*
; * Usage :                                                *
; *   SetStaticString VarName,VALUE                        *
; *                                                        *
; *--------------------------------------------------------*
; * Description :                                          *
; *   Create a read-only String variable that points       *
; *   directly to a static dc.b string. Static strings do  *
; *   not allocate a mutable memory buffer and must be     *
; *   rejected by commands that modify string contents.    *
; *--------------------------------------------------------*
; * Version : 1.0                                          *
; * Last update date : 2026.05.10                          *
; **********************************************************
SetStaticString MACRO
  IFEQ NARG-2
    IFEQ  inProcedure-8
proc\<$inProcName>\1           equ varProc\<$inProcName>Count
varProc\<$inProcName>Count     SET varProc\<$inProcName>Count+6
proc\<$inProcName>\1_Label:
      loadLocalDatas a4
      move.w          #TypeStaticStr,proc\<$inProcName>\1+4(a4)
      lea             proc\<$inProcName>\1_Data(pc),a0
      move.l          a0,proc\<$inProcName>\1(a4)
      bra             proc\<$inProcName>\1_Continue
proc\<$inProcName>\1_Data:
      dc.b            \2,10,0
      even
proc\<$inProcName>\1_Continue:
    ELSEIF
gl\1           equ varCount
varCount       SET varCount+6
gl\1lbl:
      loadGlobalDatas a3
      move.w          #TypeStaticStr,gl\1+4(a3)
      lea             gl\1lbl_Data(pc),a0
      move.l          a0,gl\1(a3)
      bra             gl\1lbl_Continue
gl\1lbl_Data:
      dc.b            \2,10,0
      even
gl\1lbl_Continue:
    ENDC
  ELSEIF
    Fail ; SetStaticString requires exactly two parameters : VarName,VALUE
  ENDC
 ENDM


; **********************************************************
; * Method Name : vmsAllocateStringBuffer                   *
; *--------------------------------------------------------*
; * Usage :                                                *
; *   d0.l = required data capacity, final zero included   *
; *   bsr vmsAllocateStringBuffer                          *
; *   d0.l = character pointer, or zero on allocation fail *
; *--------------------------------------------------------*
; * Description :                                          *
; *   Allocate an owned mutable String. The returned data  *
; *   pointer stays compatible with existing String readers*
; *   while Length.l and Capacity.l remain private.        *
; *--------------------------------------------------------*
; * Version : 1.0                                          *
; * Last update date : 2026.10.20                          *
; **********************************************************
vmsAllocateStringBuffer:
    movem.l         d1-d2/a0-a1/a6,-(sp)
    move.l          d0,d2
    add.l           #vmsStringHeaderSize,d0
    move.l          #MEMF_PUBLIC|MEMF_CLEAR,d1
    execCall        AllocVec
    tst.l           d0
    beq.s           .vmsAllocateStringEnd
    add.l           #vmsStringHeaderSize,d0
    move.l          d0,a0
    clr.l           vmsStringLengthOffset(a0)
    move.l          d2,vmsStringCapacityOffset(a0)
.vmsAllocateStringEnd:
    movem.l         (sp)+,d1-d2/a0-a1/a6
    rts


; **********************************************************
; * Method Name : vmsCloneStringBuffer                      *
; *--------------------------------------------------------*
; * Usage :                                                *
; *   a0.l = zero-terminated source String                 *
; *   bsr vmsCloneStringBuffer                             *
; *   d0.l = owned character pointer, or zero on failure   *
; *--------------------------------------------------------*
; * Description :                                          *
; *   Allocate the exact required capacity and copy a      *
; *   zero-terminated String into a new owned buffer.      *
; *--------------------------------------------------------*
; * Version : 1.0                                          *
; * Last update date : 2026.10.20                          *
; **********************************************************
vmsCloneStringBuffer:
    movem.l         d2-d3/a0-a2/a6,-(sp)
    move.l          a0,a2
    moveq           #0,d2
.vmsCloneStringMeasure:
    tst.b           (a0)+
    beq.s           .vmsCloneStringAllocate
    addq.l          #1,d2
    bra.s           .vmsCloneStringMeasure
.vmsCloneStringAllocate:
    move.l          d2,d0
    addq.l          #1,d0
    bsr             vmsAllocateStringBuffer
    tst.l           d0
    beq.s           .vmsCloneStringEnd
    move.l          d0,a1
    move.l          d2,vmsStringLengthOffset(a1)
    move.l          d2,d3
    addq.l          #1,d3
.vmsCloneStringCopy:
    move.b          (a2)+,(a1)+
    subq.l          #1,d3
    bne.s           .vmsCloneStringCopy
.vmsCloneStringEnd:
    movem.l         (sp)+,d2-d3/a0-a2/a6
    rts


; **********************************************************
; * Method Name : vmsFreeStringBuffer                       *
; *--------------------------------------------------------*
; * Usage :                                                *
; *   a1.l = owned mutable String character pointer        *
; *   bsr vmsFreeStringBuffer                              *
; *--------------------------------------------------------*
; * Description :                                          *
; *   Release an owned mutable String from its private     *
; *   allocation base. A null pointer is accepted.         *
; *--------------------------------------------------------*
; * Version : 1.0                                          *
; * Last update date : 2026.10.20                          *
; **********************************************************
vmsFreeStringBuffer:
    movem.l         d0-d1/a0-a1/a6,-(sp)
    cmp.l           #0,a1
    beq.s           .vmsFreeStringEnd
    suba.l          #vmsStringHeaderSize,a1
    execCall        FreeVec
.vmsFreeStringEnd:
    movem.l         (sp)+,d0-d1/a0-a1/a6
    rts
        
