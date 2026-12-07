import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "KeyLabels.js" as KeyLabels

// Live keystrokes in the bar. Hyprland's config (hypr/keystrokes.lua) writes each
// press to a small file while ~/.cache/omarchy-keystrokes/armed exists; this
// widget tails that file, names the combination in the bar, says what the
// shortcut does when Omarchy has it bound, and keeps the last few in a card.
BarWidget {
  id: root
  moduleName: "zhong.keys"

  readonly property string cacheDir: {
    var xdg = Quickshell.env("XDG_CACHE_HOME")
    if (xdg && xdg.length > 0) return xdg
    var home = Quickshell.env("HOME")
    return (home && home.length > 0 ? home : "/tmp") + "/.cache"
  }
  readonly property string logDir: cacheDir + "/omarchy-keystrokes"
  readonly property string logPath: logDir + "/events"
  readonly property string armedPath: logDir + "/armed"
  readonly property string bindsPath: logDir + "/binds.txt"

  readonly property int maxChips: Math.max(1, Math.min(10, Math.round(Number(setting("maxChips", 5)))))
  // The bar names the function of a known shortcut rather than only its keys.
  readonly property bool barShowsFunction: setting("barShowsFunction", true) !== false
  // A key stays in the bar for a moment; the open card keeps a longer trail so
  // a demo can build up a sequence.
  readonly property int holdMs: popupOpen ? 9000 : 2400

  property bool armed: true
  property bool popupOpen: false
  // Newest first: [{ id, keys, text, desc, at }]
  property var chips: []
  // "SUPER+SHIFT|RETURN" → "浏览器", from omarchy menu keybindings --print
  property var bindings: ({})
  property int nextId: 0
  property int seenLines: 0
  property bool primed: false
  property string lastCombo: ""
  property double lastComboAt: 0

  readonly property var latest: chips.length > 0 ? chips[0] : null
  readonly property string barLabel: {
    if (!armed || !latest) return "\u{F030C}"
    if (barShowsFunction && latest.desc) return latest.desc
    return latest.text
  }

  function close() { popupOpen = false }

  function setArmed(on) {
    armed = on
    armer.command = on
      ? ["sh", "-c", "mkdir -p \"$1\" && touch \"$1/armed\" \"$1/events\"", "sh", logDir]
      : ["sh", "-c", "rm -f \"$1\" \"$2\"", "sh", armedPath, logPath]
    armer.running = false
    armer.running = true
    if (!on) {
      chips = []
      primed = false
      seenLines = 0
    }
  }

  // Omarchy prints its bindings one per line, "SUPER SHIFT + RETURN → 浏览器".
  // Modifiers and keys are canonicalised on both sides, so Omarchy's
  // space-separated mod list, a "+"-separated one, and our press order all
  // compare equal.
  function keyToken(value) {
    var key = String(value).trim().toUpperCase()
    var aliases = {
      "ENTER": "RETURN", "ESC": "ESCAPE", "DEL": "DELETE", "PGUP": "PAGE_UP",
      "PGDN": "PAGE_DOWN", "←": "LEFT", "→": "RIGHT", "↑": "UP", "↓": "DOWN",
      "INS": "INSERT", "PRTSC": "PRINT", " ": "SPACE"
    }
    return aliases[key] || key
  }

  function modsToken(mods) {
    var order = ["SUPER", "CTRL", "ALT", "SHIFT"]
    var seen = []
    for (var i = 0; i < mods.length; i++) seen.push(String(mods[i]).toUpperCase())
    var out = []
    for (var j = 0; j < order.length; j++) {
      if (seen.indexOf(order[j]) !== -1) out.push(order[j])
    }
    return out.join("+")
  }

  function ingestBinds(text) {
    var map = Object.create(null)
    var lines = String(text).split("\n")
    for (var li = 0; li < lines.length; li++) {
      var arrow = lines[li].indexOf("→")
      if (arrow < 0) continue
      var description = lines[li].slice(arrow + 1).trim()
      if (!description) continue
      var combos = lines[li].slice(0, arrow).split("/")
      for (var ci = 0; ci < combos.length; ci++) {
        var plus = combos[ci].lastIndexOf("+")
        if (plus < 0) continue
        var mods = combos[ci].slice(0, plus).trim().split(/[\s+]+/)
        var kept = []
        for (var mi = 0; mi < mods.length; mi++) if (mods[mi].length > 0) kept.push(mods[mi])
        map[modsToken(kept) + "|" + keyToken(combos[ci].slice(plus + 1))] = description
      }
    }
    bindings = map
  }

  function describe(mods, label) {
    var bare = ["Shift", "Ctrl", "Alt", "Super", "Caps", "Num"].indexOf(label) !== -1
    return bindings[modsToken(bare ? [] : mods) + "|" + keyToken(label)] || ""
  }

  function ingest(text) {
    var lines = String(text).split("\n")
    var count = lines.length
    if (count > 0 && lines[count - 1] === "") count -= 1
    if (count < seenLines) {                 // Hyprland rotated the file
      seenLines = 0
      primed = false
    }
    if (!primed) {                           // existing lines are history, not news
      seenLines = count
      primed = true
      return
    }
    for (var i = seenLines; i < count; i++) takeLine(lines[i])
    seenLines = count
  }

  function takeLine(line) {
    var parts = String(line).trim().split(" ")
    if (parts.length < 2) return
    var keycode = parseInt(parts[0], 10)
    var state = parseInt(parts[1], 10)
    if (!isFinite(keycode) || !isFinite(state)) return
    if (state === 2) return                          // typematic repeat
    var mods = parts.length > 2 && parts[2] !== "" ? parts[2].split("+") : []

    var shift = mods.indexOf("SHIFT") !== -1
    var label = KeyLabels.labelFor(keycode, shift)
    var MOD_LABEL = { "SUPER": "Super", "CTRL": "Ctrl", "ALT": "Alt", "SHIFT": "Shift" }
    var keys = []
    // A modifier pressed on its own reads as itself, not "Shift + Shift".
    var bare = ["Shift", "Ctrl", "Alt", "Super", "Caps", "Num"].indexOf(label) !== -1
    if (!bare) {
      for (var i = 0; i < mods.length; i++) {
        if (MOD_LABEL[mods[i]]) keys.push(MOD_LABEL[mods[i]])
      }
    }
    keys.push(label)
    var combo = keys.join(" + ")

    var now = Date.now()
    if (combo === lastCombo && now - lastComboAt < 350) return
    lastCombo = combo
    lastComboAt = now

    var chip = {
      "id": nextId++,
      "keys": keys,
      "text": combo,
      "desc": describe(mods, label),
      "at": now
    }
    var list = [chip]
    for (var j = 0; j < chips.length && list.length < maxChips; j++) list.push(chips[j])
    chips = list
  }

  function prune() {
    if (chips.length === 0) return
    var now = Date.now()
    var kept = []
    for (var i = 0; i < chips.length; i++) {
      if (now - chips[i].at < holdMs) kept.push(chips[i])
    }
    if (kept.length !== chips.length) chips = kept
  }

  Component.onCompleted: setArmed(armed)
  // The marker stays across plugin reloads: tearing it down on destruction
  // raced the replacement widget and left the display armed off.

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  FileView {
    id: logFile
    path: root.logPath
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.ingest(text())
    onTextChanged: root.ingest(text())
  }

  FileView {
    id: bindsFile
    path: root.bindsPath
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      var init = bindsFile.text()
      if (init.length > 0) root.ingestBinds(init)
    }
    onTextChanged: {
      var raw = bindsFile.text()
      if (raw.length > 0) root.ingestBinds(raw)
    }
  }

  Process { id: armer }

  Timer {
    interval: 200
    repeat: true
    running: root.chips.length > 0
    onTriggered: root.prune()
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.barLabel
    dimmed: !root.armed
    tooltipText: root.armed ? strings.t("tooltip.on") : strings.t("tooltip.off")
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) root.setArmed(!root.armed)
      else if (mouseButton === Qt.MiddleButton) root.chips = []
      else root.popupOpen = !root.popupOpen
    }
  }

  PopupCard {
    id: card
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: card.fittedContentWidth(Style.space(340))
    contentHeight: card.fittedContentHeight(content.implicitHeight)

    KeyCard {
      id: content
      width: parent.width
      chips: root.chips
      armed: root.armed
    }
  }
}
