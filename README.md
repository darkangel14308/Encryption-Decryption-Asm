# Text Encryption and Decryption System (8086 / EMU8086)

COAL Lab project: a menu-driven console program written in Intel 8086 assembly. It encrypts and decrypts a text message with single-byte XOR.

| File | Purpose |
|------|---------|
| `XORCRYPT.asm` | Complete EMU8086-compatible source code (commented) |
| `PROJECT_REPORT.md` | Full project report: architecture, algorithm, flowchart, tables, dry run, test cases, troubleshooting, viva questions, demo script |
| `tests/` | Optional automated tests (Python 3 + NASM). These are **not** needed to run the project in EMU8086 |

## Run it in EMU8086 (quick start)

1. Open EMU8086 and click **Open**. Select `XORCRYPT.asm`.
2. Click **Compile**. The assembler should show **0 errors**. Save the output as `XORCRYPT.exe` when asked.
3. Click **Emulate**, then **Run**. The program runs in the EMU8086 *emulator screen* window.
4. Press `1` to enter a message, `2` to set a key, `3` to encrypt, `4` to decrypt, `5` to see the full report, `6` to clear everything, and `7` to exit.

Example: message `HELLO` with key `K` encrypts to `03 0E 07 07 04`.

> Single-byte XOR is an **educational** cipher. There are only 256 possible keys, so anyone can break it by trying them all. Never use it to protect real sensitive data.

## Re-running the automated tests (optional, Linux/macOS)

```bash
cd tests
```

```bash
python3 run_tests.py
```

The tests translate the source to NASM syntax with the strict `cpu 8086` setting. They assemble it and run 27 checks in a small 8086 interpreter written for this project. That interpreter is **not** EMU8086, so do the final check inside EMU8086 (see Section 11.3 of the report).
