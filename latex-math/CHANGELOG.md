# Changelog

## 0.0.9 - 2026-12-04

- Note that QOwnNotes 26.12.2 renders inline and display LaTeX math offline in the note preview, so this script is no longer needed for standard formulas ([#529](https://github.com/pbek/QOwnNotes/issues/529)).

## 0.0.8 - 2026-08-24

- Launch KLatexFormula directly with cross-platform argument handling and report rendering failures without repeatedly regenerating the preview ([#253](https://github.com/qownnotes/scripts/issues/253)).

## 0.0.7 - 2026-07-30

- Replace the deprecated `Qt.btoa` call with UTF-8-safe Base64 encoding.

## 0.0.6 - 2021-05-19

- Improve Windows support for KLatexFormula execution and local image URLs ([#129](https://github.com/qownnotes/scripts/pull/129)).

## 0.0.5 - 2020-08-02

- Store generated images in the script cache directory ([#103](https://github.com/qownnotes/scripts/pull/103)).

## 0.0.4 - 2020-05-31

- Update formula detection for the current HTML rendering hook ([#99](https://github.com/qownnotes/scripts/pull/99)).

## 0.0.3 - 2020-05-10

- Improve formula rendering and configuration ([#95](https://github.com/qownnotes/scripts/pull/95)).

## 0.0.2 - 2020-05-05

- Initial release ([#93](https://github.com/qownnotes/scripts/pull/93)).
