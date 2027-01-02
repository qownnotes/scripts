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

function escapeNonAsciiJson(jsonText) {
  return String(jsonText).replace(/[\u007f-\uffff]/g, function (ch) {
    return "\\u" + ("0000" + ch.charCodeAt(0).toString(16)).slice(-4);
  });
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

function buildWindowsEnvReadCommand() {
  return [
    "$ErrorActionPreference = 'Stop'",
    "$json = (@{ home = [string]$env:USERPROFILE; appData = [string]$env:APPDATA } | ConvertTo-Json -Compress)",
    "$sb = New-Object System.Text.StringBuilder",
    "foreach ($ch in $json.ToCharArray()) { $code = [int]$ch; if ($code -gt 126) { [void]$sb.Append(('\\u{0:x4}' -f $code)) } else { [void]$sb.Append($ch) } }",
    "Write-Output $sb.ToString()",
  ].join("; ");
}

function parseWindowsEnvOutput(rawOutput) {
  var text = parseLatestDictation(rawOutput);
  if (!text) {
    return { home: "", appData: "" };
  }
  try {
    var parsed = JSON.parse(text);
    return {
      home: cleanTerm(parsed && parsed.home),
      appData: cleanTerm(parsed && parsed.appData),
    };
  } catch (e) {
    return { home: "", appData: "" };
  }
}

function parseAtomicWriteOutcome(rawOutput) {
  var text = parseLatestDictation(rawOutput);
  var lines = text ? text.split("\n") : [];
  for (var i = lines.length - 1; i >= 0; i--) {
    var line = lines[i].trim();
    if (line === "YAP_WRITE_OK") {
      return { ok: true, status: "ok", backupPath: "", detail: "" };
    }
    if (line.indexOf("YAP_WRITE_UNCHANGED:") === 0) {
      return { ok: false, status: "unchanged", backupPath: "", detail: line.slice("YAP_WRITE_UNCHANGED:".length).trim() };
    }
    if (line.indexOf("YAP_WRITE_RESTORED:") === 0) {
      return { ok: false, status: "restored", backupPath: "", detail: line.slice("YAP_WRITE_RESTORED:".length).trim() };
    }
    if (line.indexOf("YAP_WRITE_BACKUP_RETAINED:") === 0) {
      var rest = line.slice("YAP_WRITE_BACKUP_RETAINED:".length);
      var sep = rest.indexOf("|");
      var bak = sep >= 0 ? rest.slice(0, sep).trim() : rest.trim();
      var detail = sep >= 0 ? rest.slice(sep + 1).trim() : "";
      return { ok: false, status: "backup_retained", backupPath: bak, detail: detail };
    }
  }
  return { ok: false, status: "unknown", backupPath: "", detail: text };
}

function isAtomicWriteSuccess(rawOutput) {
  return parseAtomicWriteOutcome(rawOutput).ok;
}

function formatAtomicWriteErrorMessage(outcome) {
  if (!outcome || outcome.status === "unchanged") {
    return "Could not save custom-words.json. Your existing vocabulary was left unchanged.";
  }
  if (outcome.status === "restored") {
    return "Could not complete saving custom-words.json. Your original vocabulary was restored from backup.";
  }
  if (outcome.status === "backup_retained") {
    return "Could not complete saving custom-words.json and automatic restore failed. Your original vocabulary is preserved in backup file: " + (outcome.backupPath || "(see Yap folder .bak file)");
  }
  return "Could not confirm whether custom-words.json was updated. Check your Yap folder (and any .bak file) before retrying.";
}

function buildWindowsAtomicWriteCommand() {
  return [
    "$ErrorActionPreference = 'Stop'",
    "$utf8NoBom = New-Object System.Text.UTF8Encoding($false)",
    "$reader = New-Object System.IO.StreamReader([Console]::OpenStandardInput(), $utf8NoBom)",
    "$rawIn = $reader.ReadToEnd()",
    "$reader.Dispose()",
    "if ([string]::IsNullOrWhiteSpace($rawIn)) { Write-Output 'YAP_WRITE_UNCHANGED:Empty input envelope'; exit 1 }",
    "$envelope = $rawIn | ConvertFrom-Json",
    "$dest = [string]$envelope.dest",
    "$payload = [string]$envelope.json",
    "if ([string]::IsNullOrWhiteSpace($dest)) { Write-Output 'YAP_WRITE_UNCHANGED:Missing destination path'; exit 1 }",
    "if ([string]::IsNullOrWhiteSpace($payload)) { Write-Output 'YAP_WRITE_UNCHANGED:Empty JSON payload'; exit 1 }",
    "$dir = [System.IO.Path]::GetDirectoryName($dest)",
    "if (-not [string]::IsNullOrEmpty($dir) -and -not (Test-Path -LiteralPath $dir)) { [System.IO.Directory]::CreateDirectory($dir) | Out-Null }",
    "$tmp = Join-Path $dir ('.custom-words.' + [Guid]::NewGuid().ToString('N') + '.tmp')",
    "$bak = $tmp + '.bak'",
    "$failed = $tmp + '.failed'",
    "$movedOriginal = $false",
    "try {",
    "  $acl = New-Object System.Security.AccessControl.FileSecurity",
    "  $acl.SetAccessRuleProtection($true, $false)",
    "  $me = [System.Security.Principal.WindowsIdentity]::GetCurrent().User",
    "  $sys = New-Object System.Security.Principal.SecurityIdentifier([System.Security.Principal.WellKnownSidType]::LocalSystemSid, $null)",
    "  $acl.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule($me, 'FullControl', 'Allow')))",
    "  $acl.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule($sys, 'FullControl', 'Allow')))",
    "  $bytes = $utf8NoBom.GetBytes($payload)",
    "  $fs = [System.IO.File]::Create($tmp, 4096, [System.IO.FileOptions]::None, $acl)",
    "  try { $fs.Write($bytes, 0, $bytes.Length); $fs.Flush($true) } finally { $fs.Dispose() }",
    "  [System.IO.File]::SetAccessControl($tmp, $acl)",
    "  if (Test-Path -LiteralPath $dest) {",
    "    [System.IO.File]::Move($dest, $bak)",
    "    $movedOriginal = $true",
    "  }",
    "  [System.IO.File]::Move($tmp, $dest)",
    "  [System.IO.File]::SetAccessControl($dest, $acl)",
    "  if ($movedOriginal -and (Test-Path -LiteralPath $bak)) { Remove-Item -LiteralPath $bak -Force -ErrorAction SilentlyContinue }",
    "  Write-Output 'YAP_WRITE_OK'",
    "} catch {",
    "  $errMsg = $_.Exception.Message",
    "  if (-not $movedOriginal) {",
    "    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }",
    "    Write-Output ('YAP_WRITE_UNCHANGED:' + $errMsg)",
    "    exit 1",
    "  }",
    "  $restored = $false",
    "  try {",
    "    if (Test-Path -LiteralPath $dest) { [System.IO.File]::Move($dest, $failed) }",
    "    if (Test-Path -LiteralPath $bak) { [System.IO.File]::Move($bak, $dest); $restored = $true }",
    "  } catch {",
    "    $restored = $false",
    "  }",
    "  if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }",
    "  if ($restored) {",
    "    if (Test-Path -LiteralPath $failed) { Remove-Item -LiteralPath $failed -Force -ErrorAction SilentlyContinue }",
    "    Write-Output ('YAP_WRITE_RESTORED:' + $errMsg)",
    "  } else {",
    "    Write-Output ('YAP_WRITE_BACKUP_RETAINED:' + $bak + '|' + $errMsg)",
    "  }",
    "  exit 1",
    "}",
  ].join("; ");
}

function buildWriteEnvelope(wordsFile, jsonPayload) {
  return escapeNonAsciiJson(JSON.stringify({ dest: String(wordsFile), json: String(jsonPayload) }));
}
