# Changelog

## 1.0.0 - 2026-12-30

- Initial release for Windows:
  - Atomically sync selected text or note titles and tags into Yap's local `custom-words.json` (preserving unknown fields and all `declined` entries, aborting on unreadable/malformed existing files, and writing via a unique temp file with user-only ACLs before atomic replacement).
  - Insert the latest local Yap dictation from `history.sqlite` (requires `sqlite3.exe` on your Windows `PATH`).
  - Open a configurable external audio transcriber URL in your browser (default `https://yapapp.cc/audio-to-text`, which downloads its speech model once and logs basic usage events as documented on that page).
