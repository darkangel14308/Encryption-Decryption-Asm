;=====================================================================
;  PROJECT  : Text Encryption and Decryption System
;  COURSE   : Computer Organization and Assembly Language (COAL) Lab
;  LANGUAGE : Intel 8086 Assembly Language (MASM/TASM style syntax)
;  SOFTWARE : EMU8086  (file type: EXE template)
;  METHOD   : Single-byte XOR symmetric encryption
;
;  HOW IT WORKS
;    Encryption : C[i] = P[i] XOR K      (P = plain text, K = key)
;    Decryption : P[i] = C[i] XOR K      (same key, same operation)
;    This works because (P XOR K) XOR K = P.
;
;  IMPORTANT
;    Single-byte XOR is an EDUCATIONAL technique only. It can be broken
;    by trying all 256 possible keys, so it must never be used to
;    protect real sensitive information.
;
;  PROCEDURES
;    DISPLAY_MENU, READ_CHOICE, INPUT_MESSAGE, INPUT_KEY,
;    ENCRYPT_MESSAGE, DECRYPT_MESSAGE, VERIFY_MESSAGE, DISPLAY_RESULTS,
;    CLEAR_DATA, WIPE_ALL, RESET_RESULTS, PRINT_HEX, PRINT_NIBBLE,
;    PRINT_HEX_BUFFER, PRINT_BUFFER, PRINT_NUM, PRINT_STR, PRINT_CHAR,
;    PRINT_YESNO, PRINT_STATUS, PRINT_VERIFY, NEWLINE, NEW_INDENT_LINE,
;    FILL_ZERO, READ_YES_NO, WAIT_KEY, SHOW_HEADER, CLEAR_SCREEN
;=====================================================================

.MODEL SMALL
.STACK 100h

;--------------------------- CONSTANTS -------------------------------
CR          EQU 0Dh             ; carriage return
LF          EQU 0Ah             ; line feed

;=====================================================================
;                           DATA SEGMENT
;=====================================================================
.DATA

;------------------------ screen text --------------------------------
banner  DB '+============================================================+',CR,LF
        DB '|          TEXT ENCRYPTION AND DECRYPTION SYSTEM             |',CR,LF
        DB '|       XOR Symmetric Cipher  -  Intel 8086 / EMU8086        |',CR,LF
        DB '+============================================================+',CR,LF,'$'

menuTxt DB '|                        MAIN  MENU                          |',CR,LF
        DB '+------------------------------------------------------------+',CR,LF
        DB '|     [1]  Enter Secret Message                              |',CR,LF
        DB '|     [2]  Set Encryption Key                                |',CR,LF
        DB '|     [3]  Encrypt Message                                   |',CR,LF
        DB '|     [4]  Decrypt Message                                   |',CR,LF
        DB '|     [5]  Display All Results                               |',CR,LF
        DB '|     [6]  Clear Data                                        |',CR,LF
        DB '|     [7]  Exit Program                                      |',CR,LF
        DB '+------------------------------------------------------------+',CR,LF,'$'

lineBorder DB '+------------------------------------------------------------+',CR,LF,'$'
menuPrompt DB CR,LF,'  Enter your choice (1-7): $'

; status line shown under the menu
stMsg   DB '  Status ->  Message: $'
stKey   DB 'Key: $'
stEnc   DB 'Encrypted: $'
stDec   DB 'Decrypted: $'
strYes  DB 'YES   $'
strNo   DB 'NO    $'

; section headers (one per menu option)
hdrInput  DB '  >> OPTION 1 : ENTER SECRET MESSAGE',CR,LF
          DB '  ------------------------------------------------------------',CR,LF,CR,LF,'$'
hdrKey    DB '  >> OPTION 2 : SET ENCRYPTION KEY',CR,LF
          DB '  ------------------------------------------------------------',CR,LF,CR,LF,'$'
hdrEnc    DB '  >> OPTION 3 : ENCRYPT MESSAGE',CR,LF
          DB '  ------------------------------------------------------------',CR,LF,CR,LF,'$'
hdrDec    DB '  >> OPTION 4 : DECRYPT MESSAGE',CR,LF
          DB '  ------------------------------------------------------------',CR,LF,CR,LF,'$'
hdrReport DB '  >> OPTION 5 : DISPLAY ALL RESULTS',CR,LF
          DB '  ------------------------------------------------------------',CR,LF,CR,LF,'$'
hdrClear  DB '  >> OPTION 6 : CLEAR DATA',CR,LF
          DB '  ------------------------------------------------------------',CR,LF,CR,LF,'$'

; prompts
promptMsg    DB '  Type your message (1-100 characters) and press ENTER:',CR,LF
             DB '  > $'
promptKey    DB '  Enter ONE printable character as the secret key.',CR,LF
             DB '  Allowed: ! to ~ (letters, digits, symbols). Input is hidden.',CR,LF
             DB '  Key: $'
promptReveal DB '  Show the secret key in this report? (Y/N): $'
promptClear  DB '  Erase the message, key and all results? (Y/N): $'

; success / information messages
okMsg       DB '  [OK] Message stored successfully. Length: $'
okKey       DB CR,LF,'  [OK] Secret key stored successfully (kept hidden).',CR,LF,'$'
okEnc       DB '  [OK] Message encrypted successfully.',CR,LF,CR,LF,'$'
okDec       DB '  [OK] Message decrypted successfully.',CR,LF,CR,LF,'$'
okClear     DB CR,LF,'  [OK] All buffers, the key and all status flags were cleared.',CR,LF,'$'
infoCancel  DB CR,LF,'  [INFO] Clear cancelled. No data was changed.',CR,LF,'$'
noteReset   DB '  [NOTE] Old encryption/decryption results were discarded',CR,LF
            DB '         because the input changed. Please encrypt again.',CR,LF,'$'

; error messages
errChoice     DB CR,LF,CR,LF,'  [ERROR] Invalid choice! Please press a number from 1 to 7.',CR,LF,'$'
errEmpty      DB '  [ERROR] Empty message rejected. Type at least 1 character.',CR,LF,'$'
errKeyEmpty   DB CR,LF,'  [ERROR] No key entered. The key was not changed.',CR,LF,'$'
errKeyInvalid DB CR,LF,'  [ERROR] Invalid key! Use one visible character (! to ~).',CR,LF
              DB '          Space, ENTER-only, control and arrow keys are rejected.',CR,LF,'$'
errNoMsg      DB '  [ERROR] No message found. Please choose option 1 first.',CR,LF,'$'
errNoKey      DB '  [ERROR] Encryption key is missing. Please choose option 2 first.',CR,LF,'$'
errNoEnc      DB '  [ERROR] Message is not encrypted yet. Choose option 3 first.',CR,LF,'$'

; report labels (all 28 characters wide so values line up)
lblOrig   DB '  Original Message        : $'
lblKey    DB '  Encryption Key          : $'
lblEnc    DB '  Encrypted Message (HEX) : $'
lblDec    DB '  Decrypted Message       : $'
lblLen    DB '  Message Length          : $'
lblEncSt  DB '  Encryption Status       : $'
lblDecSt  DB '  Decryption Status       : $'
lblVer    DB '  Verification            : $'

; report values
strSuccess   DB 'SUCCESS$'
strNotDone   DB 'NOT PERFORMED$'
strRecovered DB 'ORIGINAL MESSAGE RECOVERED$'
strMismatch  DB 'MISMATCH - DECRYPTION FAILED$'
strNotVer    DB 'NOT VERIFIED (decrypt first)$'
strPending   DB '(not decrypted yet - choose option 4)$'
strHidden    DB '* (hidden)$'
strAscii     DB '   (ASCII $'
strHexEnd    DB 'h)$'
strChars     DB ' characters$'

pressKey DB CR,LF,'  Press any key to return to the main menu...$'

exitMsg DB '+============================================================+',CR,LF
        DB '|     Thank you for using the Text Encryption System!        |',CR,LF
        DB '|     All message, key and result buffers were wiped.        |',CR,LF
        DB '|                                                            |',CR,LF
        DB '|  NOTE: Single-byte XOR is an EDUCATIONAL cipher only. It   |',CR,LF
        DB '|  must NOT be used to protect real sensitive information.   |',CR,LF
        DB '+============================================================+',CR,LF
        DB '          COAL Lab Project  -  Intel 8086 Assembly',CR,LF,'$'

;------------------------ data buffers -------------------------------
; Buffer for DOS function 0Ah (buffered keyboard input).
; Byte 0 = maximum characters DOS may store (100 chars + ENTER = 101)
; Byte 1 = number of characters actually typed (filled by DOS)
; Byte 2.. = the characters themselves
inBufMax  DB 101
inBufLen  DB 0
inBufData DB 101 DUP(0)

origMsg   DB 100 DUP(0)         ; original (plain) message
encMsg    DB 100 DUP(0)         ; encrypted bytes (cipher text)
decMsg    DB 100 DUP(0)         ; decrypted message

msgLen    DW 0                  ; number of characters in the message
keyChar   DB 0                  ; the secret key (one byte)

;------------------------ status flags -------------------------------
msgFlag   DB 0                  ; 1 = message entered
keyFlag   DB 0                  ; 1 = key entered
encFlag   DB 0                  ; 1 = current message is encrypted
decFlag   DB 0                  ; 1 = current cipher text is decrypted
verFlag   DB 0                  ; 0 = not checked, 1 = match, 2 = mismatch

;=====================================================================
;                           CODE SEGMENT
;=====================================================================
.CODE

;---------------------------------------------------------------------
; MAIN : program entry point and menu loop
;---------------------------------------------------------------------
MAIN PROC
        MOV  AX, @DATA              ; initialise data segment register
        MOV  DS, AX

MAIN_LOOP:
        CALL CLEAR_SCREEN
        CALL DISPLAY_MENU
        CALL READ_CHOICE            ; AL = key the user pressed

        CMP  AL, '1'
        JNE  CHECK_2
        CALL INPUT_MESSAGE
        JMP  BACK_TO_MENU
CHECK_2:
        CMP  AL, '2'
        JNE  CHECK_3
        CALL INPUT_KEY
        JMP  BACK_TO_MENU
CHECK_3:
        CMP  AL, '3'
        JNE  CHECK_4
        CALL ENCRYPT_MESSAGE
        JMP  BACK_TO_MENU
CHECK_4:
        CMP  AL, '4'
        JNE  CHECK_5
        CALL DECRYPT_MESSAGE
        JMP  BACK_TO_MENU
CHECK_5:
        CMP  AL, '5'
        JNE  CHECK_6
        CALL DISPLAY_RESULTS
        JMP  BACK_TO_MENU
CHECK_6:
        CMP  AL, '6'
        JNE  CHECK_7
        CALL CLEAR_DATA
        JMP  BACK_TO_MENU
CHECK_7:
        CMP  AL, '7'
        JNE  INVALID_CHOICE
        JMP  EXIT_PROGRAM           ; unconditional jump has no range limit

INVALID_CHOICE:
        LEA  DX, errChoice
        CALL PRINT_STR

BACK_TO_MENU:
        CALL WAIT_KEY               ; pause so the user can read output
        JMP  MAIN_LOOP              ; menu stays active until option 7

EXIT_PROGRAM:
        CALL WIPE_ALL               ; erase message and key from memory
        CALL CLEAR_SCREEN
        LEA  DX, exitMsg
        CALL PRINT_STR
        MOV  AX, 4C00h              ; DOS: terminate with return code 0
        INT  21h
MAIN ENDP

;=====================================================================
;                       MENU AND INPUT PROCEDURES
;=====================================================================

;---------------------------------------------------------------------
; DISPLAY_MENU : prints banner, menu, status line and prompt
;---------------------------------------------------------------------
DISPLAY_MENU PROC
        PUSH DX
        LEA  DX, banner
        CALL PRINT_STR
        LEA  DX, menuTxt
        CALL PRINT_STR
        CALL PRINT_STATUS
        LEA  DX, lineBorder
        CALL PRINT_STR
        LEA  DX, menuPrompt
        CALL PRINT_STR
        POP  DX
        RET
DISPLAY_MENU ENDP

;---------------------------------------------------------------------
; PRINT_STATUS : shows which steps have been completed
;---------------------------------------------------------------------
PRINT_STATUS PROC
        PUSH AX
        PUSH DX
        LEA  DX, stMsg
        CALL PRINT_STR
        MOV  AL, msgFlag
        CALL PRINT_YESNO
        LEA  DX, stKey
        CALL PRINT_STR
        MOV  AL, keyFlag
        CALL PRINT_YESNO
        LEA  DX, stEnc
        CALL PRINT_STR
        MOV  AL, encFlag
        CALL PRINT_YESNO
        LEA  DX, stDec
        CALL PRINT_STR
        MOV  AL, decFlag
        CALL PRINT_YESNO
        CALL NEWLINE
        POP  DX
        POP  AX
        RET
PRINT_STATUS ENDP

;---------------------------------------------------------------------
; PRINT_YESNO : prints "YES" if AL <> 0, otherwise "NO"
;---------------------------------------------------------------------
PRINT_YESNO PROC
        PUSH DX
        CMP  AL, 0
        JE   PY_NO
        LEA  DX, strYes
        JMP  PY_OUT
PY_NO:
        LEA  DX, strNo
PY_OUT:
        CALL PRINT_STR
        POP  DX
        RET
PRINT_YESNO ENDP

;---------------------------------------------------------------------
; READ_CHOICE : reads one key (no ENTER needed) and echoes it
; Output      : AL = character pressed ('?' for special keys)
;---------------------------------------------------------------------
READ_CHOICE PROC
        PUSH DX
        MOV  AH, 07h                ; DOS: read key, no echo
        INT  21h
        CMP  AL, 0                  ; arrow / function keys send 0 first
        JNE  RC_ECHO
        MOV  AH, 07h                ; read and discard the scan code
        INT  21h
        MOV  AL, '?'                ; treat special key as invalid
RC_ECHO:
        CMP  AL, 20h                ; do not echo control characters
        JB   RC_DONE
        MOV  DL, AL
        CALL PRINT_CHAR
RC_DONE:
        POP  DX
        RET
READ_CHOICE ENDP

;---------------------------------------------------------------------
; INPUT_MESSAGE : reads a message (1..100 chars) into origMsg
;---------------------------------------------------------------------
INPUT_MESSAGE PROC
        PUSH AX
        PUSH BX
        PUSH CX
        PUSH DX
        PUSH SI
        PUSH DI

        LEA  DX, hdrInput
        CALL SHOW_HEADER
        LEA  DX, promptMsg
        CALL PRINT_STR

        LEA  DX, inBufMax           ; DS:DX -> input buffer
        MOV  AH, 0Ah                ; DOS: buffered keyboard input
        INT  21h                    ; DOS never stores more than 100 chars
        CALL NEWLINE

        MOV  CL, inBufLen           ; CX = number of characters typed
        MOV  CH, 0
        CMP  CX, 0
        JNE  IM_STORE
        LEA  DX, errEmpty           ; ENTER only -> reject, keep old data
        CALL PRINT_STR
        JMP  IM_EXIT

IM_STORE:
        MOV  BL, encFlag            ; remember if old results existed
        MOV  msgLen, CX
        LEA  SI, inBufData          ; source      = DOS buffer
        LEA  DI, origMsg            ; destination = original buffer
IM_COPY:
        MOV  AL, [SI]
        MOV  [DI], AL
        INC  SI
        INC  DI
        LOOP IM_COPY                ; CX = CX - 1, repeat while CX <> 0

        MOV  msgFlag, 1
        CALL RESET_RESULTS          ; new message -> old results invalid

        LEA  DX, okMsg
        CALL PRINT_STR
        MOV  AX, msgLen
        CALL PRINT_NUM
        LEA  DX, strChars
        CALL PRINT_STR
        CALL NEWLINE

        CMP  BL, 1                  ; was there an old encryption?
        JNE  IM_EXIT
        LEA  DX, noteReset
        CALL PRINT_STR

IM_EXIT:
        POP  DI
        POP  SI
        POP  DX
        POP  CX
        POP  BX
        POP  AX
        RET
INPUT_MESSAGE ENDP

;---------------------------------------------------------------------
; INPUT_KEY : reads ONE hidden printable character (21h..7Eh)
;---------------------------------------------------------------------
INPUT_KEY PROC
        PUSH AX
        PUSH BX
        PUSH DX

        LEA  DX, hdrKey
        CALL SHOW_HEADER
        LEA  DX, promptKey
        CALL PRINT_STR

        MOV  AH, 07h                ; read key WITHOUT echo (key stays secret)
        INT  21h
        CMP  AL, 0                  ; special key (arrows, F1..)?
        JNE  IK_CHECK
        MOV  AH, 07h                ; discard its scan code
        INT  21h
        JMP  IK_INVALID

IK_CHECK:
        CMP  AL, CR                 ; ENTER pressed without a key
        JE   IK_EMPTY
        CMP  AL, 21h                ; below '!' (space / control) -> invalid
        JB   IK_INVALID
        CMP  AL, 7Eh                ; above '~' -> invalid
        JA   IK_INVALID

        MOV  BL, AL                 ; BL = valid key
        MOV  BH, encFlag            ; remember if old results existed
        MOV  DL, '*'                ; show a mask character only
        CALL PRINT_CHAR

        MOV  keyChar, BL
        MOV  keyFlag, 1
        CALL RESET_RESULTS          ; new key -> old results invalid
        LEA  DX, okKey
        CALL PRINT_STR

        CMP  BH, 1
        JNE  IK_EXIT
        LEA  DX, noteReset
        CALL PRINT_STR
        JMP  IK_EXIT

IK_EMPTY:
        LEA  DX, errKeyEmpty
        CALL PRINT_STR
        JMP  IK_EXIT

IK_INVALID:
        LEA  DX, errKeyInvalid
        CALL PRINT_STR

IK_EXIT:
        POP  DX
        POP  BX
        POP  AX
        RET
INPUT_KEY ENDP

;=====================================================================
;                    ENCRYPTION / DECRYPTION PROCEDURES
;=====================================================================

;---------------------------------------------------------------------
; ENCRYPT_MESSAGE : encMsg[i] = origMsg[i] XOR keyChar
;---------------------------------------------------------------------
ENCRYPT_MESSAGE PROC
        PUSH AX
        PUSH BX
        PUSH CX
        PUSH DX
        PUSH SI
        PUSH DI

        LEA  DX, hdrEnc
        CALL SHOW_HEADER

        CMP  msgFlag, 1             ; message must exist
        JE   EM_HAVE_MSG
        LEA  DX, errNoMsg
        CALL PRINT_STR
        JMP  EM_EXIT
EM_HAVE_MSG:
        CMP  keyFlag, 1             ; key must exist
        JE   EM_START
        LEA  DX, errNoKey
        CALL PRINT_STR
        JMP  EM_EXIT

EM_START:
        LEA  SI, origMsg            ; SI -> plain text   (source)
        LEA  DI, encMsg             ; DI -> cipher text  (destination)
        MOV  CX, msgLen             ; CX = loop counter (always >= 1 here)
        MOV  BL, keyChar            ; BL = key
EM_LOOP:
        MOV  AL, [SI]               ; read one character
        XOR  AL, BL                 ; encrypt it
        MOV  [DI], AL               ; store encrypted byte
        INC  SI
        INC  DI
        LOOP EM_LOOP

        MOV  encFlag, 1
        MOV  decFlag, 0             ; any older decryption is now stale
        MOV  verFlag, 0

        LEA  DX, okEnc
        CALL PRINT_STR
        LEA  DX, lblEnc
        CALL PRINT_STR
        LEA  SI, encMsg
        MOV  CX, msgLen
        CALL PRINT_HEX_BUFFER       ; hex avoids unprintable characters
        CALL NEWLINE
        LEA  DX, lblLen
        CALL PRINT_STR
        MOV  AX, msgLen
        CALL PRINT_NUM
        LEA  DX, strChars
        CALL PRINT_STR
        CALL NEWLINE

EM_EXIT:
        POP  DI
        POP  SI
        POP  DX
        POP  CX
        POP  BX
        POP  AX
        RET
ENCRYPT_MESSAGE ENDP

;---------------------------------------------------------------------
; DECRYPT_MESSAGE : decMsg[i] = encMsg[i] XOR keyChar, then verify
;---------------------------------------------------------------------
DECRYPT_MESSAGE PROC
        PUSH AX
        PUSH BX
        PUSH CX
        PUSH DX
        PUSH SI
        PUSH DI

        LEA  DX, hdrDec
        CALL SHOW_HEADER

        CMP  encFlag, 1             ; cipher text must exist
        JE   DM_START
        CMP  msgFlag, 1             ; choose the most helpful error
        JE   DM_NOT_ENC
        LEA  DX, errNoMsg
        CALL PRINT_STR
        JMP  DM_EXIT
DM_NOT_ENC:
        LEA  DX, errNoEnc
        CALL PRINT_STR
        JMP  DM_EXIT

DM_START:
        LEA  SI, encMsg             ; SI -> cipher text
        LEA  DI, decMsg             ; DI -> decrypted output
        MOV  CX, msgLen
        MOV  BL, keyChar            ; same key as encryption
DM_LOOP:
        MOV  AL, [SI]
        XOR  AL, BL                 ; XOR again restores the character
        MOV  [DI], AL
        INC  SI
        INC  DI
        LOOP DM_LOOP

        MOV  decFlag, 1
        CALL VERIFY_MESSAGE         ; compare decMsg with origMsg

        LEA  DX, okDec
        CALL PRINT_STR
        LEA  DX, lblDec
        CALL PRINT_STR
        LEA  SI, decMsg
        MOV  CX, msgLen
        CALL PRINT_BUFFER
        CALL NEWLINE
        LEA  DX, lblVer
        CALL PRINT_STR
        CALL PRINT_VERIFY
        CALL NEWLINE

DM_EXIT:
        POP  DI
        POP  SI
        POP  DX
        POP  CX
        POP  BX
        POP  AX
        RET
DECRYPT_MESSAGE ENDP

;---------------------------------------------------------------------
; VERIFY_MESSAGE : compares decMsg with origMsg byte by byte
; Output         : verFlag = 1 (match) or 2 (mismatch)
;---------------------------------------------------------------------
VERIFY_MESSAGE PROC
        PUSH AX
        PUSH CX
        PUSH SI
        PUSH DI

        MOV  verFlag, 2             ; assume mismatch until proven equal
        LEA  SI, origMsg
        LEA  DI, decMsg
        MOV  CX, msgLen
        JCXZ VM_EXIT                ; nothing to compare
VM_LOOP:
        MOV  AL, [SI]
        CMP  AL, [DI]
        JNE  VM_EXIT                ; first difference -> mismatch
        INC  SI
        INC  DI
        LOOP VM_LOOP
        MOV  verFlag, 1             ; all characters equal

VM_EXIT:
        POP  DI
        POP  SI
        POP  CX
        POP  AX
        RET
VERIFY_MESSAGE ENDP

;---------------------------------------------------------------------
; PRINT_VERIFY : prints the verification result stored in verFlag
;---------------------------------------------------------------------
PRINT_VERIFY PROC
        PUSH DX
        CMP  verFlag, 1
        JNE  PV_CHK2
        LEA  DX, strRecovered
        JMP  PV_OUT
PV_CHK2:
        CMP  verFlag, 2
        JNE  PV_NONE
        LEA  DX, strMismatch
        JMP  PV_OUT
PV_NONE:
        LEA  DX, strNotVer
PV_OUT:
        CALL PRINT_STR
        POP  DX
        RET
PRINT_VERIFY ENDP

;=====================================================================
;                         REPORT PROCEDURE
;=====================================================================

;---------------------------------------------------------------------
; DISPLAY_RESULTS : prints the complete encryption report
;---------------------------------------------------------------------
DISPLAY_RESULTS PROC
        PUSH AX
        PUSH BX
        PUSH CX
        PUSH DX
        PUSH SI

        LEA  DX, hdrReport
        CALL SHOW_HEADER

        CMP  msgFlag, 1             ; nothing entered yet
        JE   DR_CHK_ENC
        LEA  DX, errNoMsg
        CALL PRINT_STR
        JMP  DR_EXIT
DR_CHK_ENC:
        CMP  encFlag, 1             ; message not processed yet
        JE   DR_ASK
        LEA  DX, errNoEnc
        CALL PRINT_STR
        JMP  DR_EXIT

DR_ASK:
        LEA  DX, promptReveal       ; key is shown only if user agrees
        CALL PRINT_STR
        CALL READ_YES_NO            ; AL = 1 for Yes
        MOV  BH, AL
        CALL NEWLINE
        CALL NEWLINE

        ; ---- original message ----
        LEA  DX, lblOrig
        CALL PRINT_STR
        LEA  SI, origMsg
        MOV  CX, msgLen
        CALL PRINT_BUFFER
        CALL NEWLINE

        ; ---- key (hidden unless revealed) ----
        LEA  DX, lblKey
        CALL PRINT_STR
        CMP  BH, 1
        JNE  DR_HIDE_KEY
        MOV  DL, keyChar
        CALL PRINT_CHAR
        LEA  DX, strAscii
        CALL PRINT_STR
        MOV  AL, keyChar
        CALL PRINT_HEX
        LEA  DX, strHexEnd
        CALL PRINT_STR
        JMP  DR_KEY_DONE
DR_HIDE_KEY:
        LEA  DX, strHidden
        CALL PRINT_STR
DR_KEY_DONE:
        CALL NEWLINE

        ; ---- encrypted bytes in hex ----
        LEA  DX, lblEnc
        CALL PRINT_STR
        LEA  SI, encMsg
        MOV  CX, msgLen
        CALL PRINT_HEX_BUFFER
        CALL NEWLINE

        ; ---- decrypted message ----
        LEA  DX, lblDec
        CALL PRINT_STR
        CMP  decFlag, 1
        JNE  DR_NO_DEC
        LEA  SI, decMsg
        MOV  CX, msgLen
        CALL PRINT_BUFFER
        JMP  DR_DEC_DONE
DR_NO_DEC:
        LEA  DX, strPending
        CALL PRINT_STR
DR_DEC_DONE:
        CALL NEWLINE

        ; ---- length ----
        LEA  DX, lblLen
        CALL PRINT_STR
        MOV  AX, msgLen
        CALL PRINT_NUM
        LEA  DX, strChars
        CALL PRINT_STR
        CALL NEWLINE

        ; ---- encryption status (always done at this point) ----
        LEA  DX, lblEncSt
        CALL PRINT_STR
        LEA  DX, strSuccess
        CALL PRINT_STR
        CALL NEWLINE

        ; ---- decryption status ----
        LEA  DX, lblDecSt
        CALL PRINT_STR
        CMP  decFlag, 1
        JNE  DR_DEC_NOT
        LEA  DX, strSuccess
        JMP  DR_DEC_ST
DR_DEC_NOT:
        LEA  DX, strNotDone
DR_DEC_ST:
        CALL PRINT_STR
        CALL NEWLINE

        ; ---- verification ----
        LEA  DX, lblVer
        CALL PRINT_STR
        CALL PRINT_VERIFY
        CALL NEWLINE

DR_EXIT:
        POP  SI
        POP  DX
        POP  CX
        POP  BX
        POP  AX
        RET
DISPLAY_RESULTS ENDP

;=====================================================================
;                       CLEAR / RESET PROCEDURES
;=====================================================================

;---------------------------------------------------------------------
; CLEAR_DATA : asks for confirmation, then wipes everything
;---------------------------------------------------------------------
CLEAR_DATA PROC
        PUSH AX
        PUSH DX

        LEA  DX, hdrClear
        CALL SHOW_HEADER
        LEA  DX, promptClear
        CALL PRINT_STR
        CALL READ_YES_NO            ; AL = 1 for Yes
        CMP  AL, 1
        JE   CD_ERASE
        LEA  DX, infoCancel
        CALL PRINT_STR
        JMP  CD_EXIT
CD_ERASE:
        CALL WIPE_ALL
        LEA  DX, okClear
        CALL PRINT_STR
CD_EXIT:
        POP  DX
        POP  AX
        RET
CLEAR_DATA ENDP

;---------------------------------------------------------------------
; WIPE_ALL : zeroes every buffer, the key, the length and all flags
;---------------------------------------------------------------------
WIPE_ALL PROC
        PUSH CX
        PUSH DI

        LEA  DI, inBufData
        MOV  CX, 101
        CALL FILL_ZERO
        LEA  DI, origMsg
        MOV  CX, 100
        CALL FILL_ZERO
        MOV  inBufLen, 0
        MOV  msgLen, 0
        MOV  keyChar, 0
        MOV  msgFlag, 0
        MOV  keyFlag, 0
        CALL RESET_RESULTS          ; clears encMsg, decMsg and flags

        POP  DI
        POP  CX
        RET
WIPE_ALL ENDP

;---------------------------------------------------------------------
; RESET_RESULTS : discards cipher text, decrypted text and status
;---------------------------------------------------------------------
RESET_RESULTS PROC
        PUSH CX
        PUSH DI

        MOV  encFlag, 0
        MOV  decFlag, 0
        MOV  verFlag, 0
        LEA  DI, encMsg
        MOV  CX, 100
        CALL FILL_ZERO
        LEA  DI, decMsg
        MOV  CX, 100
        CALL FILL_ZERO

        POP  DI
        POP  CX
        RET
RESET_RESULTS ENDP

;---------------------------------------------------------------------
; FILL_ZERO : writes CX zero bytes starting at DS:DI
;---------------------------------------------------------------------
FILL_ZERO PROC
        PUSH AX
        PUSH CX
        PUSH DI
        JCXZ FZ_EXIT                ; CX = 0 would make LOOP run 65536 times
        MOV  AL, 0
FZ_LOOP:
        MOV  [DI], AL
        INC  DI
        LOOP FZ_LOOP
FZ_EXIT:
        POP  DI
        POP  CX
        POP  AX
        RET
FILL_ZERO ENDP

;=====================================================================
;                       OUTPUT HELPER PROCEDURES
;=====================================================================

;---------------------------------------------------------------------
; PRINT_HEX : prints the byte in AL as two hexadecimal digits
;             Example: AL = 3Ch  ->  prints "3C"
;---------------------------------------------------------------------
PRINT_HEX PROC
        PUSH AX
        PUSH BX
        PUSH CX

        MOV  BL, AL                 ; keep a copy of the byte
        MOV  CL, 4                  ; 8086: shift count > 1 must be in CL
        SHR  AL, CL                 ; AL = high nibble (0..15)
        CALL PRINT_NIBBLE
        MOV  AL, BL
        AND  AL, 0Fh                ; AL = low nibble (0..15)
        CALL PRINT_NIBBLE

        POP  CX
        POP  BX
        POP  AX
        RET
PRINT_HEX ENDP

;---------------------------------------------------------------------
; PRINT_NIBBLE : prints AL (0..15) as one hex digit '0'..'9','A'..'F'
;---------------------------------------------------------------------
PRINT_NIBBLE PROC
        PUSH AX
        PUSH DX
        CMP  AL, 9
        JBE  PN_DIGIT
        ADD  AL, 7                  ; 10..15 -> 'A'..'F' after adding '0'
PN_DIGIT:
        ADD  AL, '0'                ; convert value to ASCII
        MOV  DL, AL
        MOV  AH, 02h                ; DOS: print character in DL
        INT  21h
        POP  DX
        POP  AX
        RET
PRINT_NIBBLE ENDP

;---------------------------------------------------------------------
; PRINT_HEX_BUFFER : prints CX bytes at DS:SI as "XX XX XX ..."
;                    16 bytes per line, continuation lines aligned
;---------------------------------------------------------------------
PRINT_HEX_BUFFER PROC
        PUSH AX
        PUSH BX
        PUSH CX
        PUSH DX
        PUSH SI

        JCXZ PHB_EXIT
        MOV  BL, 0                  ; BL = bytes printed on this line
PHB_LOOP:
        CMP  BL, 16
        JNE  PHB_PUT
        CALL NEW_INDENT_LINE
        MOV  BL, 0
PHB_PUT:
        MOV  AL, [SI]
        CALL PRINT_HEX
        MOV  DL, ' '
        CALL PRINT_CHAR
        INC  SI
        INC  BL
        LOOP PHB_LOOP

PHB_EXIT:
        POP  SI
        POP  DX
        POP  CX
        POP  BX
        POP  AX
        RET
PRINT_HEX_BUFFER ENDP

;---------------------------------------------------------------------
; PRINT_BUFFER : prints CX characters at DS:SI (48 per line).
;   Characters are printed one by one with INT 21h/02h, so a '$'
;   inside the user's message is displayed correctly.
;---------------------------------------------------------------------
PRINT_BUFFER PROC
        PUSH AX
        PUSH BX
        PUSH CX
        PUSH DX
        PUSH SI

        JCXZ PB_EXIT
        MOV  BL, 0                  ; BL = characters on this line
PB_LOOP:
        CMP  BL, 48
        JNE  PB_PUT
        CALL NEW_INDENT_LINE
        MOV  BL, 0
PB_PUT:
        MOV  DL, [SI]
        CALL PRINT_CHAR
        INC  SI
        INC  BL
        LOOP PB_LOOP

PB_EXIT:
        POP  SI
        POP  DX
        POP  CX
        POP  BX
        POP  AX
        RET
PRINT_BUFFER ENDP

;---------------------------------------------------------------------
; PRINT_NUM : prints the unsigned number in AX in decimal
;             (digits are pushed on the stack, then popped in order)
;---------------------------------------------------------------------
PRINT_NUM PROC
        PUSH AX
        PUSH BX
        PUSH CX
        PUSH DX

        MOV  BX, 10
        MOV  CX, 0                  ; CX = digit counter
PNUM_DIV:
        MOV  DX, 0                  ; DX:AX / BX
        DIV  BX                     ; AX = quotient, DX = remainder
        PUSH DX                     ; save digit
        INC  CX
        CMP  AX, 0
        JNE  PNUM_DIV
PNUM_OUT:
        POP  DX                     ; digits come back in correct order
        ADD  DL, '0'
        CALL PRINT_CHAR
        LOOP PNUM_OUT

        POP  DX
        POP  CX
        POP  BX
        POP  AX
        RET
PRINT_NUM ENDP

;---------------------------------------------------------------------
; PRINT_STR : prints a '$'-terminated string at DS:DX
;---------------------------------------------------------------------
PRINT_STR PROC
        PUSH AX
        MOV  AH, 09h                ; DOS: print string
        INT  21h
        POP  AX
        RET
PRINT_STR ENDP

;---------------------------------------------------------------------
; PRINT_CHAR : prints the character in DL
;---------------------------------------------------------------------
PRINT_CHAR PROC
        PUSH AX
        MOV  AH, 02h                ; DOS: print character
        INT  21h
        POP  AX
        RET
PRINT_CHAR ENDP

;---------------------------------------------------------------------
; NEWLINE : moves the cursor to the start of the next line
;---------------------------------------------------------------------
NEWLINE PROC
        PUSH DX
        MOV  DL, CR
        CALL PRINT_CHAR
        MOV  DL, LF
        CALL PRINT_CHAR
        POP  DX
        RET
NEWLINE ENDP

;---------------------------------------------------------------------
; NEW_INDENT_LINE : new line + 28 spaces (aligns with report values)
;---------------------------------------------------------------------
NEW_INDENT_LINE PROC
        PUSH CX
        PUSH DX
        CALL NEWLINE
        MOV  CX, 28
        MOV  DL, ' '
NIL_LOOP:
        CALL PRINT_CHAR
        LOOP NIL_LOOP
        POP  DX
        POP  CX
        RET
NEW_INDENT_LINE ENDP

;---------------------------------------------------------------------
; READ_YES_NO : reads one key and echoes it
; Output      : AL = 1 if 'Y' or 'y', otherwise AL = 0
;---------------------------------------------------------------------
READ_YES_NO PROC
        PUSH DX
        MOV  AH, 07h
        INT  21h
        CMP  AL, 0                  ; special key -> discard scan code
        JNE  YN_ECHO
        MOV  AH, 07h
        INT  21h
        MOV  AL, 'N'
YN_ECHO:
        CMP  AL, 20h                ; echo printable keys only
        JB   YN_TEST
        MOV  DL, AL
        CALL PRINT_CHAR
YN_TEST:
        CMP  AL, 'Y'
        JE   YN_YES
        CMP  AL, 'y'
        JE   YN_YES
        MOV  AL, 0
        JMP  YN_EXIT
YN_YES:
        MOV  AL, 1
YN_EXIT:
        POP  DX
        RET
READ_YES_NO ENDP

;---------------------------------------------------------------------
; WAIT_KEY : "Press any key..." pause
;---------------------------------------------------------------------
WAIT_KEY PROC
        PUSH AX
        PUSH DX
        LEA  DX, pressKey
        CALL PRINT_STR
        MOV  AH, 07h
        INT  21h
        CMP  AL, 0                  ; special key -> read its scan code
        JNE  WK_EXIT
        MOV  AH, 07h
        INT  21h
WK_EXIT:
        POP  DX
        POP  AX
        RET
WAIT_KEY ENDP

;---------------------------------------------------------------------
; SHOW_HEADER : clears screen, prints banner and the header at DS:DX
;---------------------------------------------------------------------
SHOW_HEADER PROC
        PUSH DX
        CALL CLEAR_SCREEN
        LEA  DX, banner
        CALL PRINT_STR
        POP  DX                     ; DX -> section header again
        CALL PRINT_STR
        RET
SHOW_HEADER ENDP

;---------------------------------------------------------------------
; CLEAR_SCREEN : BIOS INT 10h, set 80x25 text mode (clears screen)
;---------------------------------------------------------------------
CLEAR_SCREEN PROC
        PUSH AX
        MOV  AX, 0003h              ; AH = 00h set mode, AL = 03h text
        INT  10h
        POP  AX
        RET
CLEAR_SCREEN ENDP

END MAIN
