#!/usr/bin/env python3
"""Trim whitespace in a Beancount file without changing its data.

Read Beancount from stdin, and write it to stdout with
- trailing spaces and tabs removed, except where the line ends inside a string,
- blank lines removed at the beginning and at the end,
- exactly one newline at the end.

The scanner follows the lexer of Beancount:
https://github.com/beancount/beancount/blob/master/beancount/parser/lexer.l

- Whitespace outside strings produces no token ([ \\t\\r]+ { }),
  and a whitespace-only line produces no INDENT (^[ \\t]+/[^ \\t\\r\\n]).
  So removing it does not change what the parser sees.
- A string is \\"([^\\\\\\"]|\\\\.)*\\". It may span lines.
  A backslash escapes the next character, but not a newline,
  because . does not match a newline in flex.
- Outside a string, ;.* is a comment.
- A line is ignored if it starts with one of * : # ! & ? %
  followed by another character on the same line (^[\\*\\:\\#]/. and ^{FLAGS}/.).
  Since flex prefers the longest match, a # followed by a tag character
  is lexed as a tag (#[A-Za-z0-9\\-_/.]+) instead.

Input that the lexer would reject in a way that matters here
(a file ending inside a string, a backslash before a newline inside a string,
a carriage return) is reported as an error instead of being guessed at.
"""

import re
import sys

IGNORED_LINE = re.compile(r"[*:!&?%].|#[^A-Za-z0-9\-_/.]")


def trim(text: str) -> str:
    # Checked upfront: `in` scans in C, which is much cheaper than a per-character
    # check in Python, and the loop below skips comments and ignored lines.
    if "\r" in text:
        raise ValueError("Carriage returns are not supported")
    out_lines = []
    in_string = False
    for lineno, line in enumerate(text.split("\n"), start=1):
        if not in_string and IGNORED_LINE.match(line):
            # The whole line is ignored by Beancount, so quotes in it do not count.
            out_lines.append(line.rstrip(" \t"))
            continue
        escaped = False
        for char in line:
            if in_string:
                if escaped:
                    escaped = False
                elif char == "\\":
                    escaped = True
                elif char == '"':
                    in_string = False
            elif char == ";":
                # A comment runs to the end of the line.
                break
            elif char == '"':
                in_string = True
        if escaped:
            raise ValueError(
                f"Line {lineno}: a backslash before a newline inside a string"
            )
        # Whitespace at the end of a line inside a string is part of the string.
        out_lines.append(line if in_string else line.rstrip(" \t"))
    if in_string:
        raise ValueError("The input ends inside a string")
    while out_lines and out_lines[0] == "":
        out_lines.pop(0)
    while out_lines and out_lines[-1] == "":
        out_lines.pop()
    return "\n".join(out_lines) + "\n" if out_lines else ""


def main() -> int:
    text = sys.stdin.read()
    try:
        result = trim(text)
    except ValueError as error:
        print(f"bean-trim: {error}", file=sys.stderr)
        return 1
    sys.stdout.write(result)
    return 0


if __name__ == "__main__":
    sys.exit(main())
