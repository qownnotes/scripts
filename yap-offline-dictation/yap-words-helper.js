.pragma library

var MAX_WORD_LENGTH = 80;

function cleanTerm(value) {
  if (value === null || value === undefined) {
    return "";
  }
  return String(value).replace(/\s+/g, " ").trim();
}

function isPlainObject(value) {
  return value !== null && typeof value === "object" && !Array.isArray(value);
}

function extractTermsFromNote(noteName, tagNames, selectedText) {
  var out = [];
  var seen = {};
  function pushTerm(raw) {
    var term = cleanTerm(raw);
    if (!term || term.length > MAX_WORD_LENGTH) {
      return;
    }
    var key = term.toLowerCase();
    if (seen[key]) {
      return;
    }
    seen[key] = true;
    out.push(term);
  }

  var sel = cleanTerm(selectedText);
  if (sel) {
    var parts = String(selectedText).split(/[\r\n,;]+/);
    for (var i = 0; i < parts.length; i++) {
      pushTerm(parts[i]);
    }
    return out;
  }

  pushTerm(noteName);
  if (tagNames && tagNames.length) {
    for (var j = 0; j < tagNames.length; j++) {
      pushTerm(tagNames[j]);
    }
  }
  return out;
}

/**
 * Safely merges new terms into an existing custom-words.json payload.
 * - If fileExists is true and rawJson is empty, unreadable, or invalid JSON, throws an Error so the caller aborts without overwriting.
 * - Preserves all unrecognized top-level fields, all existing word entries (and their extra properties), and all declined entries without truncation.
 */
function mergeCustomWords(rawJson, terms, fileExists) {
  var store = {};
  var words = [];
  var declined = [];
  var hasExistingFile = Boolean(fileExists);
  var trimmed = rawJson === null || rawJson === undefined ? "" : String(rawJson).trim();

  if (hasExistingFile && trimmed === "") {
    throw new Error("Existing custom-words.json could not be read or is empty; aborting to prevent data loss.");
  }

  if (trimmed !== "") {
    var parsed;
    try {
      parsed = JSON.parse(trimmed);
    } catch (e) {
      throw new Error("Existing custom-words.json contains invalid JSON (" + e + "); aborting to prevent data loss.");
    }
    if (!isPlainObject(parsed)) {
      throw new Error("Existing custom-words.json must contain a JSON object; aborting to prevent data loss.");
    }

    var topKeys = Object.keys(parsed);
    for (var k = 0; k < topKeys.length; k++) {
      var keyName = topKeys[k];
      store[keyName] = parsed[keyName];
    }

    if (parsed.words !== undefined) {
      if (!Array.isArray(parsed.words)) {
        throw new Error("Existing custom-words.json has a non-array 'words' field; aborting to prevent data loss.");
      }
      for (var i = 0; i < parsed.words.length; i++) {
        var item = parsed.words[i];
        if (!isPlainObject(item) || typeof item.word !== "string") {
          throw new Error("Existing custom-words.json has an invalid entry in 'words' at index " + i + "; aborting to prevent data loss.");
        }
        words.push(item);
      }
    }

    if (parsed.declined !== undefined) {
      if (!Array.isArray(parsed.declined)) {
        throw new Error("Existing custom-words.json has a non-array 'declined' field; aborting to prevent data loss.");
      }
      for (var d = 0; d < parsed.declined.length; d++) {
        declined.push(parsed.declined[d]);
      }
    }
  }

  var existing = {};
  for (var e = 0; e < words.length; e++) {
    existing[words[e].word.toLowerCase()] = true;
  }

  var added = [];
  var skipped = [];
  for (var t = 0; t < terms.length; t++) {
    var term = cleanTerm(terms[t]);
    if (!term || term.length > MAX_WORD_LENGTH) {
      skipped.push(term || "");
      continue;
    }
    var lower = term.toLowerCase();
    if (existing[lower]) {
      skipped.push(term);
      continue;
    }
    existing[lower] = true;
    words.push({ word: term, heard: [] });
    added.push(term);
  }

  store.words = words;
  store.declined = declined;

  return {
    json: JSON.stringify(store) + "\n",
    added: added,
    skipped: skipped,
    total: words.length,
    declinedTotal: declined.length,
  };
}

function candidateDataDirs(platform, homeDir, appDataDir) {
  var home = cleanTerm(homeDir).replace(/[\\/]+$/, "");
  var appData = cleanTerm(appDataDir).replace(/[\\/]+$/, "");
  if (platform === "windows") {
    var base = appData || (home ? home + "\\AppData\\Roaming" : "");
    return base ? [base + "\\Yap"] : [];
  }
  return [];
}

function parseLatestDictation(rawOutput) {
  if (rawOutput === null || rawOutput === undefined) {
    return "";
  }
  return String(rawOutput).replace(/\r\n/g, "\n").trim();
}

function isAtomicWriteSuccess(rawOutput) {
  return parseLatestDictation(rawOutput) === "YAP_WRITE_OK";
}

function buildWindowsAtomicWriteCommand() {
  return [
    "$ErrorActionPreference = 'Stop'",
    "$rawIn = [Console]::In.ReadToEnd()",
    "if ([string]::IsNullOrWhiteSpace($rawIn)) { throw 'Empty input envelope' }",
    "$envelope = $rawIn | ConvertFrom-Json",
    "$dest = [string]$envelope.dest",
    "$payload = [string]$envelope.json",
    "if ([string]::IsNullOrWhiteSpace($dest)) { throw 'Missing destination path' }",
    "if ([string]::IsNullOrWhiteSpace($payload)) { throw 'Empty JSON payload' }",
    "$dir = [System.IO.Path]::GetDirectoryName($dest)",
    "if (-not [string]::IsNullOrEmpty($dir) -and -not (Test-Path -LiteralPath $dir)) { [System.IO.Directory]::CreateDirectory($dir) | Out-Null }",
    "$tmp = Join-Path $dir ('.custom-words.' + [Guid]::NewGuid().ToString('N') + '.tmp')",
    "$bak = $tmp + '.bak'",
    "try {",
    "  $acl = New-Object System.Security.AccessControl.FileSecurity",
    "  $acl.SetAccessRuleProtection($true, $false)",
    "  $me = [System.Security.Principal.WindowsIdentity]::GetCurrent().User",
    "  $sys = New-Object System.Security.Principal.SecurityIdentifier([System.Security.Principal.WellKnownSidType]::LocalSystemSid, $null)",
    "  $acl.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule($me, 'FullControl', 'Allow')))",
    "  $acl.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule($sys, 'FullControl', 'Allow')))",
    "  $utf8NoBom = New-Object System.Text.UTF8Encoding($false)",
    "  $bytes = $utf8NoBom.GetBytes($payload)",
    "  $fs = [System.IO.File]::Create($tmp, 4096, [System.IO.FileOptions]::None, $acl)",
    "  try { $fs.Write($bytes, 0, $bytes.Length); $fs.Flush($true) } finally { $fs.Dispose() }",
    "  if (Test-Path -LiteralPath $dest) {",
    "    [System.IO.File]::Replace($tmp, $dest, $bak, $true)",
    "    if (Test-Path -LiteralPath $bak) { Remove-Item -LiteralPath $bak -Force -ErrorAction SilentlyContinue }",
    "  } else {",
    "    [System.IO.File]::Move($tmp, $dest)",
    "  }",
    "  [System.IO.File]::SetAccessControl($dest, $acl)",
    "  Write-Output 'YAP_WRITE_OK'",
    "} catch {",
    "  if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }",
    "  if (Test-Path -LiteralPath $bak) { Remove-Item -LiteralPath $bak -Force -ErrorAction SilentlyContinue }",
    "  throw",
    "}",
  ].join("; ");
}

function buildWriteEnvelope(wordsFile, jsonPayload) {
  return JSON.stringify({ dest: String(wordsFile), json: String(jsonPayload) });
}
