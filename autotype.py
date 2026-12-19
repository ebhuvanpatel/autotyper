"""Fallback auto-typer for coding editors that block copy-paste (Ctrl+V).

Copies text from the system clipboard, waits 5 seconds so you can click inside
the target code editor, and types the code character-by-character using keyboard
events.

Emergency abort: move the mouse cursor to the top-left corner of the screen
(PyAutoGUI fail-safe) or press Ctrl+C in this terminal.
"""

from __future__ import annotations

import argparse
import sys
import time

import pyautogui
import pyperclip


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Type clipboard text character-by-character into an editor."
    )
    parser.add_argument(
        "--delay",
        type=float,
        default=5.0,
        help="Seconds to wait before typing starts (default: 5.0).",
    )
    parser.add_argument(
        "--interval",
        type=float,
        default=0.015,
        help="Delay in seconds between each character (default: 0.015).",
    )
    parser.add_argument(
        "--strip-indent",
        action="store_true",
        help=(
            "Strip leading whitespace on lines after line 1. Useful for editors "
            "whose auto-indent duplicates indentation after pressing Enter."
        ),
    )
    return parser.parse_args()


def type_text(text: str, interval: float, strip_indent: bool) -> int:
    """Type normalized text character-by-character. Returns count of skipped non-ASCII chars."""
    normalized = text.replace("\r\n", "\n").replace("\r", "\n")
    lines = normalized.split("\n")
    skipped_non_ascii = 0

    for line_idx, line in enumerate(lines):
        if strip_indent and line_idx > 0:
            line = line.lstrip(" \t")

        for ch in line:
            if ch == "\t":
                pyautogui.press("tab", _pause=False)
            elif ch.isascii() and (ch.isprintable() or ch == " "):
                pyautogui.write(ch, _pause=False)
            else:
                skipped_non_ascii += 1
                continue

            if interval > 0:
                time.sleep(interval)

        if line_idx < len(lines) - 1:
            pyautogui.press("enter", _pause=False)
            if interval > 0:
                time.sleep(interval)

    return skipped_non_ascii


def main() -> int:
    args = parse_args()
    pyautogui.FAILSAFE = True
    pyautogui.PAUSE = 0.0

    code = pyperclip.paste()
    if not code or not code.strip():
        print("[ERROR] Clipboard is empty. Copy your solution first and rerun autotype.py.")
        return 1

    if args.delay < 0 or args.interval < 0:
        print("[ERROR] --delay and --interval must be non-negative.")
        return 1

    char_count = len(code)
    line_count = code.count("\n") + 1
    print(f"Loaded {char_count} characters ({line_count} lines) from clipboard.")
    print("Click inside the code editor now!")
    print("Tip: Move mouse to the TOP-LEFT corner or press Ctrl+C here to abort.\n")

    whole_seconds = int(args.delay)
    remainder = args.delay - whole_seconds
    for remaining in range(whole_seconds, 0, -1):
        print(f"Typing starts in {remaining}...", flush=True)
        time.sleep(1)
    if remainder > 0:
        time.sleep(remainder)

    print("Typing now...", flush=True)
    try:
        skipped = type_text(code, interval=args.interval, strip_indent=args.strip_indent)
    except pyautogui.FailSafeException:
        print("\n[ABORTED] Fail-safe triggered (mouse moved to top-left corner).")
        return 130
    except KeyboardInterrupt:
        print("\n[ABORTED] Interrupted by user (Ctrl+C).")
        return 130

    if skipped:
        print(f"[WARN] Skipped {skipped} non-ASCII character(s) unsupported by PyAutoGUI.")

    print("[DONE] Finished typing. Review your code and click Submit manually.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
