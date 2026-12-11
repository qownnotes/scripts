# Changelog

## 0.3.3 - 2026-12-11

- In the customCommands, when a line starts with whitespace it is
  considered a continuation of the previous line and joined with a
  newline. This makes it easier to define multi-line commands.

## 0.3.2 - 2026-10-06

- Placeholders can now ask the user for a value to substitute. This
  makes it possible to quickly add larger pieces of text where some
  parts are dynamic.

## 0.3.1 - 2026-10-04

- `\u`_XXXX_ will complete to the Unicode character whose code point is
  given by hexadecimal _XXXX_.
- Autocompletions can now have escaped newlines `\n` and Unicode
  characters in `\u`_XXXX_ notation.

## 0.3.0 - 2026-10-02

- Reworked for simplicity, efficiency and functionality.
- Custom commands can now have actual date/time values substituted by
  using {dd}, {hh} and so on.
- Added README.md with extensive information.

## 0.2.0 - 2026-08-24

- Support quoted multi-word custom command values ([#297](https://github.com/qownnotes/scripts/issues/297)).

## 0.1.1 - 2026-08-24

- Remove the quick command's leading backslash when applying a completion ([#296](https://github.com/qownnotes/scripts/issues/296)).

## 0.1.0 - 2025-04-12

- Add abbreviated weekday names to date formatting.

## 0.0.1 - 2025-04-07

- Initial release.
