# Text Encryption and Decryption System
### Using XOR-Based Symmetric Encryption in Intel 8086 Assembly Language

| | |
|---|---|
| **Course** | Computer Organization and Assembly Language (COAL) Lab |
| **Language** | Intel 8086 Assembly (MASM/TASM-style syntax) |
| **Software** | EMU8086 – Microprocessor Emulator |
| **Algorithm** | Single-byte XOR symmetric encryption |
| **Difficulty** | Medium |
| **Source file** | `XORCRYPT.asm` |
| **Student name(s)** | ______________________ |
| **Roll number(s)** | ______________________ |
| **Instructor** | ______________________ |
| **Submission date** | ______________________ |

---

## Table of Contents

1. Abstract
2. Introduction
3. Objectives
4. Tools and Requirements
5. Installation and Execution Instructions
6. Project Architecture and Workflow
7. Encryption and Decryption Algorithm
8. Program Flowchart
9. Register Usage Table
10. Memory Organization Table
11. DOS and BIOS Interrupts Used
12. Implementation Highlights
13. Manual Dry Run
14. Testing and Quality Assurance
15. Common Errors and Troubleshooting
16. Limitations and Future Enhancements
17. Conclusion
18. References
- Appendix A – Twenty Viva Questions with Short Answers
- Appendix B – Three-Minute Demonstration Script
- Appendix C – Sample Program Output

---

## 1. Abstract

This project is a menu-driven text encryption and decryption system written entirely in Intel 8086 assembly language for the EMU8086 emulator. The user types a secret message of up to 100 characters and chooses a one-character secret key. The program encrypts the message by XOR-ing every character with the key. It stores the cipher text in a separate buffer and shows it in hexadecimal. It can then decrypt the cipher text with the same key and check, byte by byte, that the result matches the original message.

The program shows the core ideas of the COAL course in one place:
- registers, memory buffers and addressing modes
- loops, conditional jumps and procedures
- stack operations
- ASCII-to-hexadecimal conversion
- keyboard and screen input/output through DOS interrupts (`INT 21h`)

It also handles every invalid operation a user can try, such as encrypting before entering a message, without crashing.

## 2. Introduction

Encryption turns readable data (**plain text**) into an unreadable form (**cipher text**) so that only someone with the **key** can read it again. In **symmetric** encryption the same key is used to encrypt and to decrypt.

The XOR (exclusive-OR) operation is the basic building block of many real ciphers, and it suits an 8086 lab project well:

- The 8086 has a single `XOR` instruction that works on bytes in one step.
- XOR is its own inverse: `(P XOR K) XOR K = P`, so one routine does both jobs.
- Every bit of every step can be traced by hand during a dry run or a viva.

The project follows the original proposal: XOR-based symmetric encryption, an interactive console menu, separate buffers for original, encrypted and decrypted data, hexadecimal display, and a verification step.

## 3. Objectives

1. Implement XOR encryption and decryption of a text message in pure 8086 assembly.
2. Use DOS `INT 21h` services for all keyboard input and screen output.
3. Use the general-purpose registers (AX, BX, CX, DX) and the index registers (SI, DI) for their typical roles.
4. Organize the code into reusable procedures (`CALL`/`RET`) that preserve registers with `PUSH`/`POP`.
5. Convert binary bytes into readable hexadecimal text.
6. Validate all input and guard every operation with status flags.
7. Produce a clean, professional console interface.

## 4. Tools and Requirements

| Item | Requirement |
|------|-------------|
| Operating system | Windows 7/8/10/11. On Linux/macOS, run EMU8086 under Wine |
| Emulator | EMU8086 (version 4.08 is the common lab version) |
| Assembler syntax | MASM/TASM style, assembled by EMU8086's built-in assembler |
| Program type | `.EXE` (small memory model: one code segment and one data segment) |
| Hardware model | Intel 8086, real mode, 16-bit registers |
| External libraries | None. No `emu8086.inc` macros are used |

## 5. Installation and Execution Instructions

### 5.1 Installing EMU8086
1. Download the EMU8086 installer from the official EMU8086 website, or use the copy your lab provides.
2. Run the installer and accept the default folder (normally `C:\emu8086`).
3. Start **EMU8086** from the Start menu. If a "welcome/quick start" window appears, close it.

### 5.2 Opening and compiling the project
1. Copy `XORCRYPT.asm` to a short path without spaces, for example `C:\emu8086\MySource\XORCRYPT.asm`.
2. In EMU8086 click **Open** and select the file. The source opens in the editor with syntax colors.
3. Click **Compile** (or press **F5** to compile and emulate in one step).
4. When asked, save the executable as `XORCRYPT.exe`.
5. The assembler status window should report **0 errors**. Close it.

### 5.3 Running the program
1. Click **Emulate**. Two windows open: the **emulator** (registers and memory) and the **emulator screen** (the program's console).
2. Click **Run**. To slow execution down, use the speed slider.
3. Click inside the **emulator screen** window before typing, so it receives the key presses.
4. Use the menu:
   - `1` → type a message and press **ENTER**.
   - `2` → press one key (it is hidden; a `*` is shown).
   - `3` → encrypt. `4` → decrypt and verify. `5` → full report.
   - `6` → clear all data (asks Y/N). `7` → exit.
5. After each action, press any key to return to the menu.

### 5.4 Observing internals (for the viva)
- Use **Single Step** (F8) to watch `XOR AL, BL` change AL in the register window.
- Open **View → Memory** and type `DS:0F6D` to see `origMsg`, `DS:0FD1` to see `encMsg` and `DS:1035` to see `decMsg`. The offsets come from Section 10. If the source is edited, check the actual offset by selecting the variable name in the source or with **View → Variables**.
- Watch SP in the register window: it returns to the same value every time the menu reappears (no stack leak).

## 6. Project Architecture and Workflow

### 6.1 Layered structure

```
+---------------------------------------------------------------+
|                    MAIN  (menu loop / dispatcher)             |
+---------------------------------------------------------------+
| INPUT_MESSAGE | INPUT_KEY | ENCRYPT_MESSAGE | DECRYPT_MESSAGE |
| DISPLAY_RESULTS | CLEAR_DATA                 (feature layer)  |
+---------------------------------------------------------------+
| VERIFY_MESSAGE  RESET_RESULTS  WIPE_ALL  FILL_ZERO            |
| READ_CHOICE  READ_YES_NO  WAIT_KEY      (logic/input helpers) |
+---------------------------------------------------------------+
| PRINT_STR  PRINT_CHAR  PRINT_NUM  PRINT_HEX  PRINT_NIBBLE     |
| PRINT_BUFFER  PRINT_HEX_BUFFER  NEWLINE  NEW_INDENT_LINE      |
| SHOW_HEADER  CLEAR_SCREEN  DISPLAY_MENU  PRINT_STATUS         |
| PRINT_YESNO  PRINT_VERIFY                    (output layer)   |
+---------------------------------------------------------------+
|        DOS INT 21h (keyboard/screen)   BIOS INT 10h (clear)   |
+---------------------------------------------------------------+
```

### 6.2 Procedure summary

| Procedure | Input | Output / Effect |
|-----------|-------|-----------------|
| `MAIN` | – | Sets DS, runs the menu loop, exits with `4Ch` |
| `DISPLAY_MENU` | – | Prints banner, menu, status line and prompt |
| `READ_CHOICE` | keyboard | AL = key pressed (`'?'` for special keys) |
| `INPUT_MESSAGE` | keyboard | Fills `origMsg`, `msgLen`; sets `msgFlag`; rejects empty input |
| `INPUT_KEY` | keyboard | Stores a hidden key in `keyChar` (only `21h`–`7Eh` accepted) |
| `ENCRYPT_MESSAGE` | `origMsg`, `keyChar` | `encMsg[i] = origMsg[i] XOR key`; prints hex |
| `DECRYPT_MESSAGE` | `encMsg`, `keyChar` | `decMsg[i] = encMsg[i] XOR key`; calls verify |
| `VERIFY_MESSAGE` | `origMsg`, `decMsg` | `verFlag` = 1 (match) or 2 (mismatch) |
| `DISPLAY_RESULTS` | all buffers/flags | Prints the full report (key shown only if user answers Y) |
| `CLEAR_DATA` | Y/N | Calls `WIPE_ALL` after confirmation |
| `WIPE_ALL` | – | Zeroes all buffers, the key, the length and all flags |
| `RESET_RESULTS` | – | Zeroes `encMsg`/`decMsg` and enc/dec/verify flags |
| `FILL_ZERO` | DI = address, CX = count | Writes CX zero bytes |
| `PRINT_HEX` | AL = byte | Prints two hex digits |
| `PRINT_NIBBLE` | AL = 0..15 | Prints one hex digit |
| `PRINT_HEX_BUFFER` | SI, CX | Prints bytes as `XX XX …`, 16 per line |
| `PRINT_BUFFER` | SI, CX | Prints CX characters, 48 per line (safe for `$`) |
| `PRINT_NUM` | AX | Prints AX in decimal |
| `PRINT_STR` | DX = offset | Prints a `$`-terminated string |
| `PRINT_CHAR` | DL | Prints one character |
| `NEWLINE` / `NEW_INDENT_LINE` | – | CR+LF / CR+LF + 28 spaces |
| `READ_YES_NO` | keyboard | AL = 1 for Y/y, else 0 |
| `WAIT_KEY` | keyboard | "Press any key…" pause |
| `SHOW_HEADER` | DX = header | Clears screen, prints banner and section title |
| `CLEAR_SCREEN` | – | BIOS video mode 03h (clears the screen) |

### 6.3 Workflow and state control

The program keeps five one-byte status flags. Each menu option checks them before it does any work:

| Flag | Set to 1 when | Reset to 0 when |
|------|---------------|-----------------|
| `msgFlag` | a non-empty message is stored | data cleared |
| `keyFlag` | a valid key is stored | data cleared |
| `encFlag` | encryption completes | new message, new key, or clear |
| `decFlag` | decryption completes | re-encryption, new message, new key, or clear |
| `verFlag` | 1 = match, 2 = mismatch (after decrypt) | same as `decFlag` |

This is how the program detects that the **message or key changed after encryption**. Storing a new message or key calls `RESET_RESULTS`, which discards the old cipher text and prints a note asking the user to encrypt again. Decryption is then refused until the user re-encrypts. Because of this, the program can never decrypt with a key different from the one used to encrypt.

## 7. Encryption and Decryption Algorithm

### 7.1 Principle

XOR truth table:

| A | B | A XOR B |
|---|---|---------|
| 0 | 0 | 0 |
| 0 | 1 | 1 |
| 1 | 0 | 1 |
| 1 | 1 | 0 |

Key property: `X XOR K XOR K = X XOR 0 = X`. Applying the same key twice gives back the original value.

### 7.2 Encryption algorithm
```
1. If no message is stored  -> show "No message found", stop.
2. If no key is stored      -> show "Encryption key is missing", stop.
3. SI <- address of origMsg,  DI <- address of encMsg
4. CX <- msgLen,  BL <- keyChar
5. Repeat CX times:
      AL <- [SI]          ; read plain character
      AL <- AL XOR BL     ; encrypt
      [DI] <- AL          ; store cipher byte
      SI <- SI + 1,  DI <- DI + 1
6. encFlag <- 1, decFlag <- 0, verFlag <- 0
7. Print every byte of encMsg as two hexadecimal digits.
```

### 7.3 Decryption algorithm
```
1. If encFlag = 0 -> show "No message found" or "not encrypted yet", stop.
2. SI <- address of encMsg,  DI <- address of decMsg
3. CX <- msgLen,  BL <- keyChar          ; same key as encryption
4. Repeat CX times:  [DI] <- [SI] XOR BL ; SI++, DI++
5. decFlag <- 1
6. VERIFY: compare decMsg with origMsg byte by byte
      all equal  -> verFlag <- 1 ("ORIGINAL MESSAGE RECOVERED")
      difference -> verFlag <- 2 ("MISMATCH - DECRYPTION FAILED")
```

### 7.4 Byte-to-hexadecimal conversion (PRINT_HEX)
```
1. Copy byte to BL.
2. High nibble: CL <- 4, SHR AL, CL        ; AL = 0..15
3. Low nibble : AL <- BL AND 0Fh           ; AL = 0..15
4. Each nibble -> ASCII:
      if value <= 9 : char = value + 30h          ('0'..'9')
      else          : char = value + 7 + 30h      ('A'..'F')
```
`'9'` is 39h and `'A'` is 41h, so there are 7 characters between them. That gap is why 7 is added for values 10–15.

On a real 8086, a shift by more than one position must use the count in CL. `SHR AL, 4` is an 80186+ instruction. That is why the program uses `MOV CL, 4` / `SHR AL, CL`.

### 7.5 Why the encrypted text is shown in hexadecimal
XOR results can be control codes (`00h`–`1Fh`), for example `H XOR K = 03h`. Printing such bytes directly would beep (`07h`), move the cursor (`08h`, `0Ah`, `0Dh`) or show nothing at all. A `$` byte (`24h`) would also cut off DOS function 09h. Two hex digits per byte always display correctly.

### 7.6 Key validation rules
- ENTER alone → "No key entered" (the key is not changed).
- Characters `21h` (`!`) to `7Eh` (`~`) → accepted. These are all visible printable ASCII characters.
- Space (`20h`), control keys, DEL (`7Fh`), extended ASCII and arrow/function keys → rejected.

Space is technically printable, but it is rejected deliberately. The key is typed while hidden, and a visible character is easier for the user to remember and confirm.

### 7.7 Security note (important)
Single-byte XOR is an **educational technique only**:
- There are only 256 possible keys (only 94 in this program), so a brute-force search is instant.
- Equal plain characters give equal cipher bytes (`HELLO` → `.. 07 07 ..`), which leaks patterns.
- If an attacker knows one plain character and its cipher byte, they get the key: `K = P XOR C`.

Real systems use vetted algorithms such as AES with long random keys. This project must **not** be used to protect real sensitive information.

## 8. Program Flowchart

### 8.1 Main program

```
                 +-------------+
                 |    START    |
                 +------+------+
                        |
               +--------v---------+
               | MOV AX,@DATA     |
               | MOV DS,AX        |
               +--------+---------+
                        |
     +----------------->+
     |         +--------v---------+
     |         | Clear screen     |
     |         | Show menu+status |
     |         +--------+---------+
     |                  |
     |         +--------v---------+
     |         | Read choice (AL) |
     |         +--------+---------+
     |                  |
     |      +-----------+-----------+------ ... ------+-----------+
     |      |'1'        |'2'        |'3' '4' '5' '6'  |'7'        | other
     |  +---v----+  +---v----+  +---v---------------+ |       +---v-------+
     |  | INPUT_ |  | INPUT_ |  | ENCRYPT / DECRYPT | |       | "Invalid  |
     |  | MESSAGE|  | KEY    |  | DISPLAY / CLEAR   | |       |  choice"  |
     |  +---+----+  +---+----+  +---+---------------+ |       +---+-------+
     |      |           |           |                 |           |
     |      +-----------+-----------+-----------------)-----------+
     |                  |                             |
     |         +--------v---------+          +--------v---------+
     |         | WAIT_KEY (pause) |          | WIPE_ALL buffers |
     |         +--------+---------+          | Exit message     |
     |                  |                    | INT 21h, AH=4Ch  |
     +------------------+                    +--------+---------+
                                                      |
                                                  +---v---+
                                                  |  END  |
                                                  +-------+
```

### 8.2 ENCRYPT_MESSAGE (DECRYPT_MESSAGE has the same loop with encMsg → decMsg)

```
        +-------------------+
        | ENCRYPT_MESSAGE   |
        +---------+---------+
                  |
           /------v------\   No    +--------------------+
          < msgFlag = 1 ? >------->| "No message found" |---+
           \------+------/         +--------------------+   |
                  | Yes                                     |
           /------v------\   No    +--------------------+   |
          < keyFlag = 1 ? >------->| "Key is missing"   |---+
           \------+------/         +--------------------+   |
                  | Yes                                     |
      +-----------v-------------+                           |
      | SI<-origMsg DI<-encMsg  |                           |
      | CX<-msgLen  BL<-keyChar |                           |
      +-----------+-------------+                           |
                  |                                         |
      +---------->+                                         |
      |  +--------v--------+                                |
      |  | AL <- [SI]      |                                |
      |  | AL <- AL XOR BL |                                |
      |  | [DI] <- AL      |                                |
      |  | SI++  DI++      |                                |
      |  +--------+--------+                                |
      |           |                                         |
      |    /------v------\                                  |
      +---< LOOP: CX-1≠0? >                                 |
       Yes \------+------/                                  |
                  | No                                      |
      +-----------v-------------+                           |
      | encFlag<-1, decFlag<-0  |                           |
      | Print encMsg in HEX     |                           |
      +-----------+-------------+                           |
                  |<----------------------------------------+
              +---v---+
              |  RET  |
              +-------+
```

### 8.3 Mermaid version (renders on GitHub / Markdown viewers)

```mermaid
flowchart TD
    A([Start]) --> B[Init DS]
    B --> C[Clear screen, show menu]
    C --> D{Choice?}
    D -- 1 --> E[INPUT_MESSAGE]
    D -- 2 --> F[INPUT_KEY]
    D -- 3 --> G{msg and key set?}
    G -- no --> X[Show error]
    G -- yes --> G2[XOR each byte -> encMsg, print HEX]
    D -- 4 --> H{encrypted?}
    H -- no --> X
    H -- yes --> H2[XOR each byte -> decMsg] --> H3[VERIFY_MESSAGE]
    D -- 5 --> I{encrypted?}
    I -- no --> X
    I -- yes --> I2[Print full report]
    D -- 6 --> J{Confirm Y?}
    J -- yes --> J2[WIPE_ALL]
    J -- no --> J3[Cancelled]
    D -- 7 --> K[WIPE_ALL, exit message, INT 21h/4Ch] --> Z([End])
    D -- other --> X
    E & F & G2 & H3 & I2 & J2 & J3 & X --> W[WAIT_KEY] --> C
```

## 9. Register Usage Table

| Register | Main role(s) in this program | Example |
|----------|------------------------------|---------|
| **AX** | AH = DOS/BIOS function number; AL = character read, byte being encrypted, nibble being converted, Yes/No result; AX = number to print in `PRINT_NUM`, quotient after `DIV` | `MOV AH,09h` / `XOR AL,BL` |
| **BX** | BL = encryption key inside the XOR loops; BL = items-per-line counter in print routines; BL/BH = saved old `encFlag` or "reveal key" answer; BX = 10 (divisor) in `PRINT_NUM` | `MOV BL, keyChar` |
| **CX** | Loop counter for `LOOP` (message length, buffer size, digits, spaces); CL = shift count (4) in `PRINT_HEX` | `MOV CX, msgLen` / `MOV CL,4` |
| **DX** | DX = offset of a `$`-string for `INT 21h/09h` and of the input buffer for `0Ah`; DL = character to print with `02h`; DX = remainder after `DIV` | `LEA DX, banner` |
| **SI** | Source index: points to the byte being read (origMsg, encMsg, decMsg, input buffer) | `MOV AL,[SI]` |
| **DI** | Destination index: points to the byte being written (encMsg, decMsg, origMsg) or cleared | `MOV [DI],AL` |
| **SP** | Stack pointer. Changed by `PUSH`, `POP`, `CALL` and `RET`; balanced in every procedure | – |
| **DS** | Data segment. Loaded once with `@DATA` so variables can be addressed | `MOV DS,AX` |
| **CS / IP** | Code segment and instruction pointer (managed by the CPU, `CALL`, `RET` and jumps) | – |
| **FLAGS** | ZF, CF, SF, OF are set by `CMP` / `XOR` / `DEC` and tested by `JE`, `JNE`, `JB`, `JA`, `JBE`; `LOOP` and `JCXZ` test CX directly | `CMP AL,'1'` / `JNE` |

**Register preservation:** every procedure saves the registers it changes with `PUSH` at entry and restores them with `POP` in the reverse order before `RET`. The only exceptions are the documented return values (AL from `READ_CHOICE` and `READ_YES_NO`). The automated tests check that SP is exactly the same (`FFFEh` in the test build) every time control returns to the menu, over 60+ menu cycles.

## 10. Memory Organization Table

The program uses the **small** model: one code segment, one data segment (`.DATA`) and a 256-byte stack (`.STACK 100h`). Offsets below are from the start of the data segment (DS:0000). The NASM test build of the same source was used to calculate them. If EMU8086 aligns segments differently, confirm them in **View → Variables**.

| Variable | Offset (DS:) | Type / Size | Purpose |
|----------|--------------|-------------|---------|
| `banner` … `exitMsg` | 0000h – 0F05h | DB strings, 3846 bytes | All screen text (`$`-terminated) |
| `inBufMax` | 0F06h | DB, 1 byte = 101 | Max characters DOS may store (100 + ENTER) |
| `inBufLen` | 0F07h | DB, 1 byte | Characters actually typed (set by DOS) |
| `inBufData` | 0F08h | DB × 101 | Typed characters + CR (DOS input area) |
| `origMsg` | 0F6Dh | DB × 100 | Original message (plain text) |
| `encMsg` | 0FD1h | DB × 100 | Encrypted bytes (cipher text) |
| `decMsg` | 1035h | DB × 100 | Decrypted message |
| `msgLen` | 1099h | DW, 2 bytes | Message length (1–100) |
| `keyChar` | 109Bh | DB, 1 byte | Secret key |
| `msgFlag` | 109Ch | DB | 1 = message stored |
| `keyFlag` | 109Dh | DB | 1 = key stored |
| `encFlag` | 109Eh | DB | 1 = encrypted |
| `decFlag` | 109Fh | DB | 1 = decrypted |
| `verFlag` | 10A0h | DB | 0 = unchecked, 1 = match, 2 = mismatch |
| Stack | SS:0000–00FFh | 256 bytes | Return addresses and saved registers |

Code size: about 1.5 KB. Data size: about 4.2 KB.

**Overflow protection:** DOS function `0Ah` never stores more characters than `inBufMax − 1` (100). Extra key presses only make DOS beep. Every copy loop runs exactly `msgLen` (≤ 100) times, so no buffer can overflow. `FILL_ZERO` and the print routines use `JCXZ` to skip the loop when CX = 0. Without that check, `LOOP` would decrement 0 to FFFFh and run 65 536 times.

## 11. DOS and BIOS Interrupts Used

| Interrupt | AH | Name | Input | Output | Used in |
|-----------|----|------|-------|--------|---------|
| `INT 21h` | `02h` | Display character | DL = character | Character on screen | `PRINT_CHAR`, `PRINT_NIBBLE` |
| `INT 21h` | `07h` | Read key, no echo | – | AL = key (0 = extended key, read again for scan code) | `READ_CHOICE`, `INPUT_KEY`, `READ_YES_NO`, `WAIT_KEY` |
| `INT 21h` | `09h` | Display string | DS:DX → string ending in `$` | String on screen | `PRINT_STR` |
| `INT 21h` | `0Ah` | Buffered keyboard input | DS:DX → buffer `[max][len][data…]` | Buffer filled; len = count without CR | `INPUT_MESSAGE` |
| `INT 21h` | `4Ch` | Terminate program | AL = return code (0) | Control back to DOS/emulator | `MAIN` (exit) |
| `INT 10h` | `00h` | Set video mode (BIOS) | AL = 03h (80×25 color text) | Screen cleared, cursor home | `CLEAR_SCREEN` |

Notes:
- **Why `07h` instead of `01h` for the menu and key?** `07h` does not echo. The key stays secret, and the program decides what to echo (the menu digit, or `*` for the key). It also ignores Ctrl+C, so the program cannot be stopped by accident.
- **Why the message is printed with `02h` instead of `09h`:** a user's message may contain `$`, and `09h` would stop printing there. Printing one character at a time with a length counter avoids this.
- `INT 10h` is a BIOS service, not DOS. It is used only to clear the screen. All keyboard input and text output go through `INT 21h` as required.

## 12. Implementation Highlights

**Core encryption loop** (`ENCRYPT_MESSAGE`):
```asm
        LEA  SI, origMsg            ; SI -> plain text   (source)
        LEA  DI, encMsg             ; DI -> cipher text  (destination)
        MOV  CX, msgLen             ; CX = loop counter
        MOV  BL, keyChar            ; BL = key
EM_LOOP:
        MOV  AL, [SI]               ; read one character
        XOR  AL, BL                 ; encrypt it
        MOV  [DI], AL               ; store encrypted byte
        INC  SI
        INC  DI
        LOOP EM_LOOP
```

**Hex conversion** (`PRINT_HEX` + `PRINT_NIBBLE`):
```asm
        MOV  BL, AL                 ; keep a copy
        MOV  CL, 4
        SHR  AL, CL                 ; high nibble
        CALL PRINT_NIBBLE
        MOV  AL, BL
        AND  AL, 0Fh                ; low nibble
        CALL PRINT_NIBBLE
; PRINT_NIBBLE:
        CMP  AL, 9
        JBE  PN_DIGIT
        ADD  AL, 7
PN_DIGIT:
        ADD  AL, '0'
```

**Decimal printing with the stack** (`PRINT_NUM`): repeated `DIV` by 10 pushes the digits, then `POP`s print them in the correct order. The number of PUSHes equals the number of POPs (CX counts them), so the stack stays balanced.

**Conditional-jump range:** on the 8086, every conditional jump (`JE`, `JNE`, `JB`, …) can only reach −128…+127 bytes. The code is laid out so that each conditional jump targets a nearby label. Long distances use the pattern `JNE next` + `JMP far_label`, for example `CMP AL,'7' / JNE INVALID_CHOICE / JMP EXIT_PROGRAM`. The automated test build forces every conditional jump to be `SHORT`, and all 39 assemble without a range error.

## 13. Manual Dry Run

**Input:** message `HELLO`, key `K`.
`K` = 4Bh = `0100 1011`. `origMsg` is at DS:0F6Dh and `encMsg` at DS:0FD1h.

### 13.1 Encryption (bit level)

| i | Char | ASCII (hex) | Binary | XOR key `0100 1011` | Result (binary) | Cipher (hex) |
|---|------|-------------|--------|---------------------|-----------------|--------------|
| 0 | H | 48 | 0100 1000 | 0100 1011 | 0000 0011 | **03** |
| 1 | E | 45 | 0100 0101 | 0100 1011 | 0000 1110 | **0E** |
| 2 | L | 4C | 0100 1100 | 0100 1011 | 0000 0111 | **07** |
| 3 | L | 4C | 0100 1100 | 0100 1011 | 0000 0111 | **07** |
| 4 | O | 4F | 0100 1111 | 0100 1011 | 0000 0100 | **04** |

### 13.2 Register trace of `EM_LOOP`

| Iteration | CX before | SI | DI | AL after `MOV AL,[SI]` | AL after `XOR AL,BL` | CX after `LOOP` | Jump back? |
|-----------|-----------|----|----|------|------|---|-----|
| 1 | 5 | 0F6D | 0FD1 | 48h | 03h | 4 | Yes |
| 2 | 4 | 0F6E | 0FD2 | 45h | 0Eh | 3 | Yes |
| 3 | 3 | 0F6F | 0FD3 | 4Ch | 07h | 2 | Yes |
| 4 | 2 | 0F70 | 0FD4 | 4Ch | 07h | 1 | Yes |
| 5 | 1 | 0F71 | 0FD5 | 4Fh | 04h | 0 | **No – exit loop** |

Memory after encryption: `encMsg = 03 0E 07 07 04`.

### 13.3 Decryption

| i | Cipher (hex) | Binary | XOR key | Result | Char |
|---|--------------|--------|---------|--------|------|
| 0 | 03 | 0000 0011 | 0100 1011 | 0100 1000 = 48h | H |
| 1 | 0E | 0000 1110 | 0100 1011 | 0100 0101 = 45h | E |
| 2 | 07 | 0000 0111 | 0100 1011 | 0100 1100 = 4Ch | L |
| 3 | 07 | 0000 0111 | 0100 1011 | 0100 1100 = 4Ch | L |
| 4 | 04 | 0000 0100 | 0100 1011 | 0100 1111 = 4Fh | O |

### 13.4 Verification
`VERIFY_MESSAGE` compares `origMsg[i]` with `decMsg[i]` for i = 0…4. All five compare equal (ZF = 1 each time, so `JNE` is never taken). The loop ends normally and `verFlag ← 1` → **"ORIGINAL MESSAGE RECOVERED"**.

### 13.5 Hex conversion of one byte (0Eh)

| Step | Instruction | AL | Printed |
|------|-------------|----|---------|
| 1 | `MOV BL,AL` | 0Eh (BL = 0Eh) | |
| 2 | `MOV CL,4` / `SHR AL,CL` | 00h | |
| 3 | `CMP AL,9` → `JBE` taken, `ADD AL,'0'` | 30h | `0` |
| 4 | `MOV AL,BL` / `AND AL,0Fh` | 0Eh (14) | |
| 5 | `CMP AL,9` → not ≤ 9, `ADD AL,7` | 15h | |
| 6 | `ADD AL,'0'` | 45h | `E` |

Output: `0E`.

## 14. Testing and Quality Assurance

### 14.1 How the program was verified

EMU8086 is a Windows program and was **not** available in the environment where this project was developed, so the program has **not** yet been executed inside EMU8086. Instead:

1. **Strict 8086 assembly check.** The source was translated mechanically from MASM to NASM syntax (`tests/to_nasm.py`) and assembled with NASM in `cpu 8086` mode. NASM rejects any instruction newer than the 8086 (e.g. `SHR AL,4`, `PUSHA`). Every conditional jump was forced to `SHORT`, so a jump out of the 8086's ±128-byte range would fail. Result: **0 errors**.
2. **Execution tests.** The assembled binary was run in `tests/emu8086.py`, a small 8086 interpreter written for this project. It simulates `INT 21h` functions 02h/07h/09h/0Ah/4Ch and `INT 10h`/00h, and stops with an error on any instruction it does not implement. Scripted keyboard input drove 22 scenarios (27 checks). The checks cover screen output, buffer contents in memory, the stack pointer at every menu return, writes outside the data area, and screen width. Expected cipher values were calculated independently in Python. Result: **27/27 passed**.

These tests give strong evidence that the logic is correct, but they are not EMU8086 itself. The manual checks in Section 14.3 must still be done in EMU8086.

### 14.2 Test cases

| # | Test case | Steps (menu keys) | Expected result | Automated status |
|---|-----------|-------------------|-----------------|------------------|
| 1 | Normal cycle (brief example) | 1 `HELLO`, 2 `K`, 3, 4, 5 `Y` | Hex `03 0E 07 07 04`; Decrypted `HELLO`; length 5; both statuses SUCCESS; ORIGINAL MESSAGE RECOVERED | PASS |
| 2 | Invalid menu choice | press `9`, `a`, `0`, ENTER, arrow key | "[ERROR] Invalid choice!" each time; menu returns | PASS |
| 3 | Empty message | 1, ENTER only | "Empty message rejected"; status Message: NO | PASS |
| 4 | Encrypt before message | 3 | "No message found. Please choose option 1 first." | PASS |
| 5 | Missing key | 1 `abc`, 3 | "Encryption key is missing. Please choose option 2 first." | PASS |
| 6 | Decrypt before encryption | 1 `abc`, 2 `x`, 4 | "Message is not encrypted yet. Choose option 3 first." | PASS |
| 7 | Display before processing | 5 (no data); 1 `abc`, 5 | "No message found"; then "Message is not encrypted yet" | PASS |
| 8 | Invalid keys | 2 + space / ENTER / Ctrl+A / arrow / DEL | "Invalid key!" (ENTER: "No key entered"); Key: NO | PASS |
| 9 | Message changed after encryption | 1 `HELLO`, 2 `K`, 3, 1 `WORLD`, 4 | NOTE "Old … results were discarded"; decrypt refused; Encrypted: NO | PASS |
| 10 | Key changed after encryption | …3, 2 `k`, 4, 3, 4 | Decrypt refused; re-encrypt gives `23 2E 27 27 24`; recovered | PASS |
| 11 | Maximum length | type 105 characters, key `?` | Only 100 stored (DOS beeps); hex on 7 aligned lines; recovered | PASS |
| 12 | Special characters incl. `$` | 1 `Pay $50 @ 10%! (ok)`, key `#` | `73 42 5A 03 07 16 13 03 63 03 12 13 06 02 03 0B` / `4C 48 0A`; message printed in full including `$` | PASS |
| 13 | Key equals message char | 1 `AAA`, 2 `A`, 3, 4 | Hex `00 00 00`; recovered | PASS |
| 14 | Clear data – No | …6 `N` | "Clear cancelled"; data intact | PASS |
| 15 | Clear data – Yes | …6 `Y`, 5 | All flags NO; all buffers zero; "No message found" | PASS |
| 16 | Mixed case/digits/spaces | 1 `Coal Lab 2026`, 2 `z`, 3, 4 | `39 15 1B 16 5A 36 1B 18 5A 48 4A 48 4C`; recovered; length 13 | PASS |
| 17 | Report before decryption | 1 `HI`, 2 `K`, 3, 5 `N` | Hex `03 02`; key `* (hidden)`; Decryption NOT PERFORMED; NOT VERIFIED | PASS |
| 18 | Backspace while typing | 1 `HELP` ⌫ `LO` | Stored `HELLO`, length 5 | PASS |
| 19 | Exit | …7 | Exit banner with security note; buffers and key wiped; clean `4Ch` exit | PASS |
| 20 | Stress / stack balance | 60+ menu actions then 7 | SP identical at every menu return; clean exit | PASS |
| 21 | Encrypt twice | 1 `abc`, 2 `K`, 3, 3, 4 | Recovered `abc` (encryption always starts from the original) | PASS |
| 22 | Screen width | all screens | Every program-generated line < 80 columns | PASS |

Extra expected values you can use for manual tests: `hello world` with key `5` → `5D 50 59 59 5A 15 42 5A 47 59 51`; `abc` with key `K` → `2A 29 28`.

### 14.3 Checks that require manual verification in EMU8086
1. The source compiles in EMU8086 with **0 errors** (EMU8086's assembler differs slightly from NASM/MASM).
2. `INT 10h / AX=0003h` clears the EMU8086 emulator screen.
3. The `0Ah` input line behaves as described: it beeps after 100 characters, and Backspace edits.
4. Hidden key entry: `07h` shows nothing and the program prints `*`.
5. Arrow/function keys in the emulator screen behave as "invalid" (the emulator should deliver 00h + scan code).
6. Variable offsets in **View → Variables** match Section 10 (or note the actual ones).
7. Test cases 1–19 above, typed by hand, produce the expected text.

### 14.4 Quality-assurance review checklist

| Item | Result |
|------|--------|
| Syntax errors | None (strict NASM build of the translated source; EMU8086 compile to be confirmed) |
| Unsupported 8086 instructions | None: no `SHR r,imm>1`, `PUSHA`, `MOVZX`, 32-bit registers or near `Jcc` |
| Register usage | Each procedure saves and restores what it changes; return values documented |
| Buffer overflow | Impossible: DOS limits input to 100 characters; all loops are bounded by `msgLen` ≤ 100 or fixed sizes |
| Loop termination | `LOOP` counts are always ≥ 1, or guarded by `JCXZ` |
| Stack balance | Equal PUSH/POP in every path; SP checked over 60+ cycles |
| DOS interrupt usage | Correct AH values; DS:DX set before `09h`/`0Ah`; `4Ch` for exit |
| Encryption accuracy | Matches an independent reference for all tested inputs |
| Hex conversion | Checked against a reference for every byte in the tests, including 00h–0Fh, 70h–7Fh and 4Ch. All 16 digit values were exercised. The high digit only reached 0–7 because ASCII XOR ASCII is always < 80h |
| Invalid input | Menu, message, key and Y/N inputs all validated |

## 15. Common Errors and Troubleshooting

| Problem / message | Cause | Fix |
|-------------------|-------|-----|
| Strings print garbage or nothing | DS not loaded | Keep `MOV AX,@DATA` / `MOV DS,AX` as the first lines of `MAIN` |
| Text keeps printing random characters | A string is missing its `$` terminator | Every string printed with `09h` must end with `'$'` |
| "wrong parameters" / "illegal instruction" on `SHR AL,4` | Shift count > 1 needs CL on the 8086 | `MOV CL,4` then `SHR AL,CL` |
| "relative jump out of range" | A conditional jump is more than 128 bytes from its label | Invert the condition and add an unconditional `JMP` (as in `CHECK_7`) |
| Program freezes or overwrites memory after an empty buffer | `LOOP` with CX = 0 runs 65 536 times | Guard with `JCXZ` (already done) |
| Program crashes after a `RET` | Unequal `PUSH`/`POP`, or POPs in the wrong order | POP in the reverse order of PUSH, on every exit path |
| Typing does nothing | The emulator screen window is not focused | Click inside the emulator screen window, then type |
| Program runs very slowly | Step-by-step mode or a low speed setting | Use **Run** and move the speed slider to maximum |
| Message is cut at `$` | Printing user data with `09h` | Use `PRINT_BUFFER` (char-by-char `02h`) as in this project |
| Encrypted text shows strange symbols | Printing raw cipher bytes | Display cipher text in hex (`PRINT_HEX_BUFFER`) |
| "Message is not encrypted yet" after changing the key | Expected behavior: changing key or message discards old results | Choose option 3 again |
| Decryption gives MISMATCH | Memory corruption or edited code (cannot happen in normal use) | Re-enter the data. Check that encrypt and decrypt use the same `keyChar` and `msgLen` |
| Compile error on `.MODEL` / template prompt | File opened as a COM template | Create/open as an **EXE template** or keep the `.MODEL SMALL` header unchanged |
| Box characters misaligned | Proportional font in an external console | EMU8086's screen uses a fixed-width font. Only plain ASCII (`+ - = |`) is used |

## 16. Limitations and Future Enhancements

**Limitations**
- Single-byte key: only 94 usable keys; trivially breakable (educational use only).
- The message is limited to 100 characters and stays in RAM only (no file storage).
- The cipher text is shown in hex but cannot be typed back in for decryption.

**Possible enhancements** (beyond the scope of this medium-level project)
- Multi-byte (repeating) key, e.g. `C[i] = P[i] XOR K[i mod n]`.
- Read/write messages from files with DOS file functions (`3Ch`, `3Dh`, `3Fh`, `40h`).
- Accept hex cipher text as input so the user can decrypt a value from outside the program.
- Add a simple checksum to detect tampering.

## 17. Conclusion

The project meets every requirement of the proposal. It is a complete, interactive XOR encryption/decryption system written only in 8086 instructions, using DOS interrupts for all input and output.

It demonstrates practical use of:
- the AX, BX, CX, DX, SI and DI registers
- `XOR`, `MOV`, `CMP`, `INC`, `DEC` and `LOOP`
- conditional and unconditional jumps
- `CALL`/`RET` procedures with `PUSH`/`POP` register preservation
- memory buffers and string processing
- binary-to-hexadecimal conversion

Status flags make the program robust against every invalid operation. They also detect when the message or key changes after encryption, and the verification step proves that decryption restores the original text.

Above all, the project shows why XOR is the basis of symmetric encryption, and why a single-byte XOR key is not secure enough for real use.

## 18. References

1. Intel Corporation, *iAPX 86/88 User's Manual* (8086 instruction set reference).
2. Kip R. Irvine, *Assembly Language for x86 Processors*, Pearson.
3. Ytha Yu and Charles Marut, *Assembly Language Programming and Organization of the IBM PC*, McGraw-Hill.
4. Ralf Brown's Interrupt List – `INT 21h` and `INT 10h` function reference.
5. EMU8086 built-in documentation: "8086 instruction set" and "supported interrupts".
6. William Stallings, *Cryptography and Network Security*, Pearson (symmetric ciphers and XOR).

---

## Appendix A – Twenty Viva Questions with Short Answers

1. **What is XOR encryption?** Each plain-text byte is combined with a key byte using bitwise XOR: `C = P XOR K`.
2. **Why does the same operation decrypt?** XOR is its own inverse: `(P XOR K) XOR K = P XOR 0 = P`.
3. **Why is this called symmetric encryption?** The same key is used for both encryption and decryption.
4. **Is single-byte XOR secure?** No. There are only 256 possible keys (94 in this program), so a brute-force search breaks it instantly, and repeated letters give repeated cipher bytes. It is for education only.
5. **Why is the encrypted text shown in hex?** XOR can produce non-printable bytes such as 03h, 07h (beep) or 0Dh (carriage return), and these would corrupt the display. Hex always prints correctly.
6. **How do you convert a byte to hex?** Split it into nibbles (`SHR` by 4 with CL; `AND 0Fh`). Add 30h to each nibble, plus 7 more if the nibble is above 9.
7. **Why `MOV CL,4 / SHR AL,CL` instead of `SHR AL,4`?** The 8086 allows only a count of 1 or CL. Immediate counts above 1 arrived with the 80186.
8. **What does `LOOP` do?** It decrements CX and jumps to the label if CX ≠ 0. It does not change the flags.
9. **What happens if CX = 0 before `LOOP`?** CX wraps to FFFFh and the loop runs 65 536 times. The code prevents this with `JCXZ`.
10. **Roles of SI and DI here?** SI points to the source byte (read) and DI to the destination byte (write) in the encrypt, decrypt, copy and compare loops.
11. **What does `INT 21h, AH=0Ah` do?** It reads a whole line into a buffer `[max][count][chars…]`, with Backspace editing. It never accepts more than max − 1 characters.
12. **Why `AH=07h` for the key instead of `01h`?** `07h` does not echo, so the key stays hidden (the program shows `*`). It also ignores Ctrl+C.
13. **Why print the message with `02h` and not `09h`?** `09h` stops at `$`. A message such as `Pay $50` would be cut off.
14. **Why `PUSH`/`POP` in every procedure?** So the caller's registers are not destroyed. POP must be in the reverse order of PUSH to keep the stack balanced.
15. **What do `CALL` and `RET` do to the stack?** `CALL` pushes the return address (IP) and jumps. `RET` pops it back into IP.
16. **How is "key changed after encryption" detected?** Storing a new key or message calls `RESET_RESULTS`, which clears `encFlag`. Decryption checks `encFlag` and refuses until the user re-encrypts.
17. **How does verification work?** `VERIFY_MESSAGE` compares `origMsg` and `decMsg` byte by byte with `CMP`. Any difference sets `verFlag = 2`; otherwise `verFlag = 1`.
18. **What is the range of a conditional jump on the 8086?** −128 to +127 bytes (short jump). For farther targets, invert the condition and use `JMP`.
19. **Why `MOV AX,@DATA / MOV DS,AX` in two steps?** The 8086 cannot load an immediate value directly into a segment register.
20. **What happens to the message when the program exits?** `WIPE_ALL` overwrites the message, key and result buffers with zeros before `INT 21h / 4Ch`, so the secret does not stay in memory.

## Appendix B – Three-Minute Demonstration Script

| Time | What to do | What to say |
|------|-----------|-------------|
| 0:00–0:20 | Show the compiled program running; menu visible | "This is our Text Encryption and Decryption System, written in pure 8086 assembly for EMU8086. It uses XOR-based symmetric encryption. The status line shows which steps are done." |
| 0:20–0:45 | Press `3` (error), then `1` and ENTER only (error) | "The program guards every operation. Encrypting without a message gives an error, and empty messages are rejected. Nothing crashes." |
| 0:45–1:05 | `1` → type `HELLO`, ENTER | "The message goes through DOS function 0Ah into a 100-character buffer, then is copied into its own `origMsg` buffer." |
| 1:05–1:20 | `2` → press `K` | "The key is read with function 07h, which has no echo, so only a star is shown. Only visible ASCII characters are accepted." |
| 1:20–1:45 | `3` | "Each character is XOR-ed with the key in a LOOP using SI and DI. H is 48h, K is 4Bh, and 48h XOR 4Bh is 03h, a control character. That is why we display cipher text in hexadecimal: 03 0E 07 07 04." |
| 1:45–2:05 | `4` | "Decryption runs the same XOR with the same key. The verify procedure compares every byte with the original: ORIGINAL MESSAGE RECOVERED." |
| 2:05–2:30 | `5` → `Y` | "The report shows everything: original, key, hex, decrypted text, length and all statuses. The key is shown only because I pressed Y." |
| 2:30–2:45 | `2` → press `Z`, then `4` | "If the key changes after encryption, old results are discarded and decryption is refused until we encrypt again." |
| 2:45–3:00 | `7` | "On exit, all buffers are wiped. One last point: single-byte XOR has only 256 keys, so it is an educational cipher, not real security. Thank you." |

## Appendix C – Sample Program Output

The output below was captured from the automated test run (`tests/emu8086.py`), **not** from EMU8086. The text is exactly what the program prints. Inside EMU8086 the same text appears in the emulator screen window.

**Main menu (after a full cycle):**
```
+============================================================+
|          TEXT ENCRYPTION AND DECRYPTION SYSTEM             |
|       XOR Symmetric Cipher  -  Intel 8086 / EMU8086        |
+============================================================+
|                        MAIN  MENU                          |
+------------------------------------------------------------+
|     [1]  Enter Secret Message                              |
|     [2]  Set Encryption Key                                |
|     [3]  Encrypt Message                                   |
|     [4]  Decrypt Message                                   |
|     [5]  Display All Results                               |
|     [6]  Clear Data                                        |
|     [7]  Exit Program                                      |
+------------------------------------------------------------+
  Status ->  Message: YES   Key: YES   Encrypted: YES   Decrypted: YES
+------------------------------------------------------------+

  Enter your choice (1-7):
```

**Option 3 – Encrypt:**
```
  >> OPTION 3 : ENCRYPT MESSAGE
  ------------------------------------------------------------

  [OK] Message encrypted successfully.

  Encrypted Message (HEX) : 03 0E 07 07 04
  Message Length          : 5 characters

  Press any key to return to the main menu...
```

**Option 5 – Display All Results:**
```
  >> OPTION 5 : DISPLAY ALL RESULTS
  ------------------------------------------------------------

  Show the secret key in this report? (Y/N): Y

  Original Message        : HELLO
  Encryption Key          : K   (ASCII 4Bh)
  Encrypted Message (HEX) : 03 0E 07 07 04
  Decrypted Message       : HELLO
  Message Length          : 5 characters
  Encryption Status       : SUCCESS
  Decryption Status       : SUCCESS
  Verification            : ORIGINAL MESSAGE RECOVERED

  Press any key to return to the main menu...
```

**Long message (hex wraps at 16 bytes with aligned continuation lines):**
```
  Encrypted Message (HEX) : 73 42 5A 03 07 16 13 03 63 03 12 13 06 02 03 0B
                            4C 48 0A
```

**Exit screen:**
```
+============================================================+
|     Thank you for using the Text Encryption System!        |
|     All message, key and result buffers were wiped.        |
|                                                            |
|  NOTE: Single-byte XOR is an EDUCATIONAL cipher only. It   |
|  must NOT be used to protect real sensitive information.   |
+============================================================+
          COAL Lab Project  -  Intel 8086 Assembly
```
