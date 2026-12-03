function importItem(item, parentPath, api, createFolder) {
  if (!item || (item.type !== "note" && item.type !== "folder")) {
    api.log("Skipping an unrecognized Vivaldi notes entry");
    return;
  }

  // The empty path is only used when the import starts at the note-folder root.
  if (parentPath !== "" && !api.jumpToNoteSubFolder(parentPath)) {
    api.log(
      "Could not open subfolder '" +
        parentPath +
        "'; skipping its import entry",
    );
    return;
  }

  if (item.type === "note") {
    api.createNote(noteMarkdown(item));
    return;
  }

  var name = item.subject;
  if (
    typeof name !== "string" ||
    name.trim() === "" ||
    name === "." ||
    name === ".." ||
    /[/\\\x00]/.test(name)
  ) {
    api.log("Skipping a Vivaldi folder with an invalid name");
    return;
  }

  var path = parentPath === "" ? name : parentPath + "/" + name;
  if (!createFolder(name)) {
    api.log("Could not create subfolder '" + path + "'; skipping that branch");
    return;
  }

  var children = Array.isArray(item.children) ? item.children : [];
  for (var i = 0; i < children.length; i++) {
    importItem(children[i], path, api, createFolder);
  }
}

function noteMarkdown(item) {
  var content = typeof item.content === "string" ? item.content : "";
  var subject = item.subject;
  if (typeof subject !== "string" || subject.trim() === "") {
    var heading = content.match(/^[ \t]*(\S[^\r\n]*)/m);
    subject = heading ? heading[1].trim() : "Untitled";
    if (heading && !/[\r\n]/.test(content)) {
      subject = subject.substring(0, 50).trim();
    }
  }

  var attachments = "";
  if (item.attachments) {
    attachments = "\n\n# Attachments\n";
    for (var idx in item.attachments) {
      attachments +=
        "\n![attachment" + idx + "](" + item.attachments[idx].content + ")\n";
    }
  }

  return subject + "\n===\n" + content + attachments;
}
