; *****************************************
; * Source Engine                         *
; *---------------------------------------*
; * File : Float FFP backend checking     *
; * Author : Frederic Cordier             *
; *****************************************
; This validation source checks the current grimoire-fpconvert.library backend.
; It uses mathffp.library through the e-Grimoire FFP wrapper functions.

  include     "coresrc/grimoire-coldStart.asm"

  grimoireStartupSequence

startHere:
  logDirectString ffpCheckStart,<"Float FFP backend checking started">

; ******************************************* Int -> FFP -> Int
  move.l      #42,d0
  grmFPUCall  grmConvertIntToFlt
  grmFPUCall  grmConvertFltToInt
  cmp.l       #42,d0
  beq         ffpRoundTripOk
  logDirectString ffpRoundTripKo,<"FFP IntToFlt/FltToInt KO">
  bra         ffpAddTest
ffpRoundTripOk:
  logDirectString ffpRoundTripOkMsg,<"FFP IntToFlt/FltToInt OK">

; ******************************************* Add
ffpAddTest:
  move.l      #10,d0
  grmFPUCall  grmConvertIntToFlt
  move.l      d0,d6
  move.l      #5,d0
  grmFPUCall  grmConvertIntToFlt
  move.l      d0,d1
  move.l      d6,d0
  grmFPUCall  grmFltAdd
  grmFPUCall  grmConvertFltToInt
  cmp.l       #15,d0
  beq         ffpAddOk
  logDirectString ffpAddKo,<"FFP Add KO">
  bra         ffpSubTest
ffpAddOk:
  logDirectString ffpAddOkMsg,<"FFP Add OK">

; ******************************************* Sub
ffpSubTest:
  move.l      #10,d0
  grmFPUCall  grmConvertIntToFlt
  move.l      d0,d6
  move.l      #5,d0
  grmFPUCall  grmConvertIntToFlt
  move.l      d0,d1
  move.l      d6,d0
  grmFPUCall  grmFltSub
  grmFPUCall  grmConvertFltToInt
  cmp.l       #5,d0
  beq         ffpSubOk
  logDirectString ffpSubKo,<"FFP Sub KO">
  bra         ffpMulTest
ffpSubOk:
  logDirectString ffpSubOkMsg,<"FFP Sub OK">

; ******************************************* Mul
ffpMulTest:
  move.l      #6,d0
  grmFPUCall  grmConvertIntToFlt
  move.l      d0,d6
  move.l      #7,d0
  grmFPUCall  grmConvertIntToFlt
  move.l      d0,d1
  move.l      d6,d0
  grmFPUCall  grmFltMul
  grmFPUCall  grmConvertFltToInt
  cmp.l       #42,d0
  beq         ffpMulOk
  logDirectString ffpMulKo,<"FFP Mul KO">
  bra         ffpDivTest
ffpMulOk:
  logDirectString ffpMulOkMsg,<"FFP Mul OK">

; ******************************************* Div
ffpDivTest:
  move.l      #21,d0
  grmFPUCall  grmConvertIntToFlt
  move.l      d0,d6
  move.l      #7,d0
  grmFPUCall  grmConvertIntToFlt
  move.l      d0,d1
  move.l      d6,d0
  grmFPUCall  grmFltDiv
  grmFPUCall  grmConvertFltToInt
  cmp.l       #3,d0
  beq         ffpDivOk
  logDirectString ffpDivKo,<"FFP Div KO">
  bra         ffpNegAbsTest
ffpDivOk:
  logDirectString ffpDivOkMsg,<"FFP Div OK">

; ******************************************* Neg + Abs
ffpNegAbsTest:
  move.l      #9,d0
  grmFPUCall  grmConvertIntToFlt
  grmFPUCall  grmFltNeg
  grmFPUCall  grmFltAbs
  grmFPUCall  grmConvertFltToInt
  cmp.l       #9,d0
  beq         ffpNegAbsOk
  logDirectString ffpNegAbsKo,<"FFP Neg/Abs KO">
  bra         ffpFloorTest
ffpNegAbsOk:
  logDirectString ffpNegAbsOkMsg,<"FFP Neg/Abs OK">

; ******************************************* StrToFlt + Floor
ffpFloorTest:
  lea.l       ffpValue12_5(pc),a0
  grmFPUCall  grmConvertStrToFlt
  grmFPUCall  grmFltFloor
  grmFPUCall  grmConvertFltToInt
  cmp.l       #12,d0
  beq         ffpFloorOk
  logDirectString ffpFloorKo,<"FFP StrToFlt/Floor KO">
  bra         ffpCeilTest
ffpFloorOk:
  logDirectString ffpFloorOkMsg,<"FFP StrToFlt/Floor OK">

; ******************************************* StrToFlt + Ceil
ffpCeilTest:
  lea.l       ffpValue12_5(pc),a0
  grmFPUCall  grmConvertStrToFlt
  grmFPUCall  grmFltCeil
  grmFPUCall  grmConvertFltToInt
  cmp.l       #13,d0
  beq         ffpCeilOk
  logDirectString ffpCeilKo,<"FFP StrToFlt/Ceil KO">
  bra         ffpCheckEnd
ffpCeilOk:
  logDirectString ffpCeilOkMsg,<"FFP StrToFlt/Ceil OK">

ffpCheckEnd:
  logDirectString ffpCheckEndMsg,<"Float FFP backend checking ended">

  grimoireLeaveEngine

ffpValue12_5:
  dc.b        "12.5",0
  EVEN
