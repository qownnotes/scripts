.pragma library

var MAX_WORD_LENGTH = 80;
var MAX_DECLINED = 2000;

function cleanTerm(value) {
  if (value === null || value === undefined) {
    return "";
  }
  return String(value).replace(/\s+/g, " ").trim();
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

function mergeCustomWords(rawJson, terms) {
  var words = [];
  var declined = [];
  if (rawJson && cleanTerm(rawJson) !== "") {
    var parsed = JSON.parse(rawJson);
    if (parsed && Array.isArray(parsed.words)) {
      for (var i = 0; i < parsed.words.length; i++) {
        var item = parsed.words[i];
        if (
          item &&
          typeof item.word === "string" &&
          Array.isArray(item.heard)
        ) {
          var heard = [];
          for (var h = 0; h < item.heard.length; h++) {
            if (typeof item.heard[h] === "string") {
              heard.push(item.heard[h]);
            }
          }
          words.push({ word: item.word, heard: heard });
        }
      }
    }
    if (parsed && Array.isArray(parsed.declined)) {
      for (var d = 0; d < parsed.declined.length; d++) {
        var dec = parsed.declined[d];
        if (
          dec &&
          typeof dec.word === "string" &&
          typeof dec.heard === "string"
        ) {
          declined.push({ word: dec.word, heard: dec.heard });
        }
      }
      if (declined.length > MAX_DECLINED) {
        declined = declined.slice(declined.length - MAX_DECLINED);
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
    var key = term.toLowerCase();
    if (existing[key]) {
      skipped.push(term);
      continue;
    }
    existing[key] = true;
    words.push({ word: term, heard: [] });
    added.push(term);
  }

  return {
    json: JSON.stringify({ words: words, declined: declined }) + "\n",
    added: added,
    skipped: skipped,
    total: words.length,
  };
}

function candidateDataDirs(platform, homeDir, appDataDir) {
  var home = cleanTerm(homeDir).replace(/[\\/]+$/, "");
  var appData = cleanTerm(appDataDir).replace(/[\\/]+$/, "");
  if (platform === "macos") {
    if (!home) {
      return [];
    }
    return [
      home + "/Library/Application Support/Yap",
      home +
        "/Library/Containers/cc.yapapp.mac/Data/Library/Application Support/Yap",
    ];
  }
  if (platform === "windows") {
    var base = appData || (home ? home + "\\AppData\\Roaming" : "");
    return base ? [base + "\\Yap"] : [];
  }
  return home ? [home + "/.config/Yap"] : [];
}

function parseLatestDictation(rawOutput) {
  if (rawOutput === null || rawOutput === undefined) {
    return "";
  }
  return String(rawOutput).replace(/\r\n/g, "\n").trim();
}
