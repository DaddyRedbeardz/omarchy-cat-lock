import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Cat lock: a bar button that locks the laptop's built-in keyboard so cats can't type.
// Left click: lock / unlock.   Right click: short dropdown (style, quick toggles, "Cat Lock Settings…").
// The settings window holds style + outline, sounds & voices, lock wallpaper, auto-detect and icon visibility.
// The cat is dimmed while the keyboard is on and fully lit while locked.
BarWidget {
  id: root
  moduleName: "cat-lock"

  readonly property string home: Quickshell.env("HOME")
  readonly property string stateDir: home + "/.local/state/cat-lock"
  readonly property string binDir: home + "/.local/bin"
  readonly property string sig: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || ""
  readonly property var bases: ["classic", "tabby", "siamese", "persian", "gray", "black", "white", "orange", "calico", "tuxedo", "tortoiseshell", "russian-blue", "parrot", "lizard", "baby"]

  WatchedFile { id: stateFile;   path: root.stateDir + "/state.json" }
  WatchedFile { id: styleFile;   path: root.stateDir + "/style" }
  WatchedFile { id: outlineFile; path: root.stateDir + "/outline" }
  WatchedFile { id: visibilityFile; path: root.stateDir + "/visibility" }
  WatchedFile { id: soundFile; path: root.stateDir + "/sound" }
  WatchedFile { id: voiceFile; path: root.stateDir + "/voice" }
  WatchedFile { id: lockPhraseFile; path: root.stateDir + "/lockphrase" }
  WatchedFile { id: unlockPhraseFile; path: root.stateDir + "/unlockphrase" }
  WatchedFile { id: autodetectFile; path: root.stateDir + "/autodetect" }
  WatchedFile { id: sensitivityFile; path: root.stateDir + "/sensitivity" }
  WatchedFile { id: wallpaperFile; path: root.stateDir + "/wallpaper" }

  // ---- 3.6 settings (files in ~/.local/state/cat-lock, written by cat-lock-style set) ----
  function opt(file, allowed, def) {
    var v = String(file.text || "").trim().toLowerCase()
    return allowed.indexOf(v) >= 0 ? v : def
  }
  readonly property var soundIds: ["off", "hiss", "pssst", "harmonica", "tsk-tsk", "chime"]
  readonly property var soundLabels: ({"off": "Off", "hiss": "Hiss", "pssst": "Pssst", "harmonica": "Harmonica", "tsk-tsk": "Tsk tsk", "chime": "Chime"})
  readonly property var voiceIds: ["off", "ada", "cori", "robin", "sam"]
  readonly property var voiceLabels: ({"off": "Off", "ada": "Ada (US)", "cori": "Cori (UK)", "robin": "Robin (US)", "sam": "Sam (US)"})
  readonly property var lockPhraseIds: ["off", "hello-kitty", "cat-alert", "engaged", "oh-great"]
  readonly property var unlockPhraseIds: ["off", "goodbye-kitty", "disengaged", "all-clear"]
  readonly property var wallpaperIds: ["off", "aging", "nap", "night", "plain"]
  readonly property var wallpaperLabels: ({"off": "Off", "aging": "Aging cat", "nap": "Cat nap", "night": "Night sky", "plain": "Plain"})
  readonly property string category: style === "parrot" ? "bird" : (style === "lizard" ? "reptile" : (style === "baby" ? "kid" : "cat"))
  function phraseLabel(id) {
    return ({"off": "Off", "hello-kitty": "Hello kitty", "cat-alert": "Cat alert!", "engaged": "Cat lock engaged",
             "oh-great": "Oh great, it's the " + root.category + " again", "goodbye-kitty": "Goodbye kitty",
             "disengaged": "Cat lock disengaged", "all-clear": "All clear"})[id] || id
  }
  readonly property string sound: opt(soundFile, soundIds, "off")
  readonly property string voice: opt(voiceFile, voiceIds, "off")
  readonly property string lockPhrase: opt(lockPhraseFile, lockPhraseIds, "hello-kitty")
  readonly property string unlockPhrase: opt(unlockPhraseFile, unlockPhraseIds, "goodbye-kitty")
  readonly property bool autodetect: opt(autodetectFile, ["off", "on"], "off") === "on"
  readonly property string sensitivity: opt(sensitivityFile, ["low", "normal", "high"], "normal")
  readonly property string wallpaper: opt(wallpaperFile, wallpaperIds, "off")
  property string lastSound: "pssst"
  property string lastVoice: "ada"
  property string lastWallpaper: "aging"

  function rereadSettings() {
    soundFile.reread(); voiceFile.reread(); lockPhraseFile.reread(); unlockPhraseFile.reread()
    autodetectFile.reread(); sensitivityFile.reread(); wallpaperFile.reread(); styleFile.reread(); outlineFile.reread(); visibilityFile.reread()
  }
  function setKey(key, value) {
    Quickshell.execDetached([binDir + "/cat-lock-style", "set", key, value])
    settingsRereadTimer.restart()
  }
  function preview(kind, a, b) {
    var cmd = [binDir + "/cat-lock-sound", kind, a]
    if (b !== undefined) cmd.push(b)
    Quickshell.execDetached(cmd)
  }
  function runStyle(args) {
    Quickshell.execDetached([binDir + "/cat-lock-style"].concat(args))
    settingsRereadTimer.restart()
  }
  Timer { id: settingsRereadTimer; interval: 350; onTriggered: root.rereadSettings() }

  // Sounds, voice and the lock wallpaper follow the lock state, however it changed (click,
  // shortcut, c-a-t, auto-detect). "ready" skips the first read after the shell starts.
  property bool ready: false
  property real lockedSince: 0
  property bool wallDismissed: false
  property string previewLook: ""
  property real previewMinutes: 0
  property real nowMs: Date.now()
  readonly property real lockedMinutes: locked && lockedSince > 0 ? Math.max(0, (nowMs - lockedSince) / 60000) : 0
  readonly property bool wallShown: previewLook !== "" || (locked && wallpaper !== "off" && !wallDismissed)
  readonly property string wallLook: previewLook !== "" ? previewLook : wallpaper
  readonly property real wallMinutes: previewLook !== "" ? previewMinutes : lockedMinutes
  onLockedChanged: {
    if (locked) { lockedSince = Date.now(); wallDismissed = false }
    if (ready) Quickshell.execDetached([binDir + "/cat-lock-sound", locked ? "lock" : "unlock"])
  }
  Timer { interval: 20000; running: root.wallShown; repeat: true; onTriggered: root.nowMs = Date.now() }
  Timer { id: previewTimer; interval: 8000; onTriggered: root.previewLook = "" }
  Component.onCompleted: {
    if (locked) lockedSince = Date.now()
    readyTimer.start()
    Quickshell.execDetached([binDir + "/cat-lock-style", "autodetect", "apply"])
  }
  Timer { id: readyTimer; interval: 1500; onTriggered: root.ready = true }
  property bool settingsOpen: false

  readonly property var state: {
    try { return JSON.parse(stateFile.text) } catch (e) { return ({}) }
  }
  readonly property bool locked: state.locked === true && state.sig === sig

  // One version per cat. Old saved names like "gray-light" / "tabby-dark" map to the plain cat.
  readonly property string style: {
    var s = String(styleFile.text || "").trim().toLowerCase().replace(/-(light|dark)$/, "")
    return bases.indexOf(s) >= 0 ? s : "classic"
  }
  // Outline choice: "off", "white" or "black". The old value "on" means the outline that reads
  // best on this (dark olive) bar, which is white.
  readonly property string outlineMode: {
    var o = String(outlineFile.text || "").trim().toLowerCase()
    if (o === "on") return "white"
    return (o === "white" || o === "black") ? o : "off"
  }
  readonly property bool outlineOn: outlineMode !== "off"

  // Icon visibility: "always" (default) or "hover" ("Hide until hover"). In hover mode the cat
  // behaves like Omarchy's inactive indicators: while unlocked it takes no room and appears
  // (dimmed) when you hover the bar's indicator area, together with the other hidden icons; while
  // locked it stays on the bar. It uses the stock omarchy.indicators reveal: hovering the cat keeps
  // that group open (setIndicatorItemHovered), and the cat shows whenever the group is revealed.
  // The old saved value "locked" means the same as "hover".
  readonly property string visibilityMode: {
    var v = String(visibilityFile.text || "").trim().toLowerCase()
    return (v === "hover" || v === "locked") ? "hover" : "always"
  }
  readonly property bool hoverMode: visibilityMode === "hover"
  // The stock indicators widget on this bar, whose hover reveal we join. Third-party widgets get
  // no handle on other widgets, so we look for it next to us in the bar's item tree; if it isn't
  // there (not on the bar, or a future shell lays things out differently) the cat's own hover zone
  // still reveals it.
  property var indicatorsHost: null
  function findIndicatorsIn(item, depth) {
    if (!item || depth < 0) return null
    // A bar slot exposes the widget it holds as activeItem.
    var w = item.activeItem
    if (w && w !== root && w.moduleName === "omarchy.indicators" && typeof w.setIndicatorItemHovered === "function") return w
    var kids = item.children || []
    for (var i = 0; i < kids.length; i++) {
      var found = findIndicatorsIn(kids[i], depth - 1)
      if (found) return found
    }
    return null
  }
  function findIndicators() {
    var p = root.parent
    for (var up = 0; p && up < 9; up++, p = p.parent) {
      var found = findIndicatorsIn(p, 3)
      if (found) return found
    }
    return null
  }
  Timer {
    interval: 1500; running: true; repeat: true
    triggeredOnStart: true
    onTriggered: {
      var h = root.findIndicators()
      if (h !== root.indicatorsHost) root.indicatorsHost = h
    }
  }
  property var hoverItems: []
  property bool localRevealHeld: false
  readonly property bool revealed: localRevealHeld || (!!indicatorsHost && indicatorsHost.revealInactiveIndicators === true)
  readonly property bool shown: !hoverMode || locked || menuOpen || revealed
  // Same contract as Indicators.setIndicatorItemHovered: the cat's button and its hover zone report
  // here; we pass it on to the indicators so hovering the cat keeps the whole group revealed.
  function setIndicatorItemHovered(hovered, item) {
    var items = hoverItems.filter(function(h) { return h !== item })
    if (hovered) items.push(item)
    hoverItems = items
    if (indicatorsHost) indicatorsHost.setIndicatorItemHovered(hovered, item)
    if (items.length > 0) { revealHoldTimer.stop(); localRevealHeld = true }
    else revealHoldTimer.restart()
  }
  Timer {
    id: revealHoldTimer
    interval: 120   // the stock indicators hold their reveal this long after the pointer leaves
    onTriggered: if (root.hoverItems.length === 0) root.localRevealHeld = false
  }
  readonly property string lockShortcut: "Super + Alt + C"
  readonly property string outlineSource: iconDir + style + "-outline-" + (outlineMode === "black" ? "dark" : "light") + ".png"

  // Hidden, the cat takes no room (like the stock inactive indicators) but stays in the bar, so its
  // hover zone below still works.
  implicitWidth: shown ? button.implicitWidth : 0
  implicitHeight: button.implicitHeight
  clip: false

  // Where the hidden cat would show: hovering here reveals it (and the stock hidden indicators).
  // Like the stock zone it reaches past the widget while hidden, and keeps half that reach once
  // revealed so the re-centering bar doesn't pull it out from under the pointer.
  Item {
    id: hoverZone
    z: -1
    visible: root.hoverMode
    readonly property real reach: button.implicitWidth * (root.shown ? 0.5 : 1)
    x: -reach
    y: 0
    width: root.implicitWidth + 2 * reach
    height: root.implicitHeight
    HoverHandler {
      onHoveredChanged: root.setIndicatorItemHovered(hovered, hoverZone)
    }
  }

  function toggle() { toggleProc.running = true }
  function pickStyle() { root.menuOpen = !root.menuOpen }   // right click: dropdown under the cat
  function close() { root.menuOpen = false }                  // PopupCard calls this on outside click

  property bool menuOpen: false
  property bool styleExpanded: false
  property string pendingStyle: ""

  readonly property var styleRows: [
    {id: "classic", label: "Classic"}, {id: "tabby", label: "Tabby"}, {id: "siamese", label: "Siamese"},
    {id: "persian", label: "Persian"}, {id: "gray", label: "Gray"}, {id: "black", label: "Black"},
    {id: "white", label: "White"}, {id: "orange", label: "Orange"}, {id: "calico", label: "Calico"},
    {id: "tuxedo", label: "Tuxedo"}, {id: "tortoiseshell", label: "Tortoiseshell"}, {id: "russian-blue", label: "Russian Blue"}
  ]
  // Not cats, but friends of the cats. One version each, same Off / White / Black outline.
  readonly property var friendRows: [
    {id: "parrot", label: "Parrot"}, {id: "lizard", label: "Lizard"}, {id: "baby", label: "Baby"}
  ]

  function choose(id) {
    styleProc.command = [binDir + "/cat-lock-style", id]
    styleProc.running = true
  }
  function setVisibility(mode) {
    visibilityProc.command = [binDir + "/cat-lock-style", "visibility", mode]
    visibilityProc.running = true
    root.menuOpen = false
  }
  function setOutline(mode) {
    outlineProc.command = [binDir + "/cat-lock-style", "outline", mode]
    outlineProc.running = true
  }

  ShellIpc {
    target: "cat-lock"
    function toggle(): void { root.broadcast("toggle") }
    function menu(): void { root.menuOpen = !root.menuOpen }   // open/close the style dropdown (for keybindings / testing)
    function settings(): void { root.settingsOpen = true }
    // Show a lock wallpaper for 8 s without locking: look = aging|nap|night|plain, minutes = pretend lock time.
    function wallpaperPreview(look: string, minutes: string): void {
      root.previewMinutes = Number(minutes) || 0; root.previewLook = look; previewTimer.restart()
    }
    function wallpaperPreviewClose(): void { root.previewLook = "" }
  }

  Process {
    id: toggleProc
    command: [root.binDir + "/cat-lock", "toggle"]
    onExited: stateFile.reread()
  }
  Process {
    id: styleProc
    command: [root.binDir + "/cat-lock-style", "status"]
    onExited: { styleFile.reread(); outlineFile.reread() }
  }
  Process {
    id: visibilityProc
    command: [root.binDir + "/cat-lock-style", "visibility", "status"]
    onExited: visibilityFile.reread()
  }
  Process {
    id: outlineProc
    command: [root.binDir + "/cat-lock-style", "outline", "status"]
    onExited: outlineFile.reread()
  }

  Timer {
    interval: 10000
    running: true
    repeat: true
    onTriggered: { stateFile.reread(); root.rereadSettings() }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: " "
    slotSize: Style.bar.statusSlot
    horizontalMargin: 5
    verticalPadding: 5
    keepSpace: true
    concealed: !root.shown
    maintainIndicatorReveal: root.hoverMode
    revealHost: root
    dimmed: !root.locked
    useActiveColor: false
    tooltipText: (root.locked ? "Cat lock: on (click to unlock)" : "Cat lock: off (click to lock)") + "  ·  right-click: cat style"
    onPressed: function(buttonCode) {
      if (buttonCode === Qt.RightButton) root.pickStyle()
      else if (buttonCode === Qt.LeftButton) root.toggle()
    }

    Item {
      id: catBox
      anchors.centerIn: parent
      width: Style.bar.iconSize
      height: width
      scale: button.pressScale

      Image {
        anchors.fill: parent
        source: root.outlineSource
        visible: root.outlineOn
        smooth: true
        mipmap: true
        sourceSize: Qt.size(192, 192)
      }

      // Classic: white silhouette tinted to the bar's foreground colour.
      Image { id: classicImg; source: root.iconDir + "classic.png"; anchors.fill: parent; visible: false; smooth: true; mipmap: true; sourceSize: Qt.size(192, 192) }
      MultiEffect {
        anchors.fill: parent
        source: classicImg
        visible: root.style === "classic"
        colorization: 1.0
        colorizationColor: button.foreground
      }
      // Coloured styles keep their own colours.
      Image {
        anchors.fill: parent
        source: root.iconDir + root.style + ".png"
        visible: root.style !== "classic"
        smooth: true
        mipmap: true
        sourceSize: Qt.size(192, 192)
      }
    }
  }

  readonly property string iconDir: Qt.resolvedUrl("icons/")

  // ---- right-click style dropdown: same PopupCard as the watts / RAM meters, anchored under the cat,
  // no full-screen dimming. Each row: [fixed icon column] name ............ ✓
  component CatThumb: Item {
    property string styleId: "classic"
    property string outlineMode: "off"     // off | white | black

    Image {
      anchors.fill: parent
      source: root.iconDir + styleId + "-outline-" + (outlineMode === "black" ? "dark" : "light") + ".png"
      visible: outlineMode !== "off"
      smooth: true; mipmap: true
      sourceSize: Qt.size(96, 96)
    }
    Image {
      id: thumbClassic
      source: root.iconDir + "classic.png"
      anchors.fill: parent
      visible: false
      smooth: true; mipmap: true
      sourceSize: Qt.size(96, 96)
    }
    MultiEffect {
      anchors.fill: parent
      source: thumbClassic
      visible: styleId === "classic"
      colorization: 1.0
      colorizationColor: Commons.Color.popups.text
    }
    Image {
      anchors.fill: parent
      source: root.iconDir + styleId + ".png"
      visible: styleId !== "classic"
      smooth: true; mipmap: true
      sourceSize: Qt.size(96, 96)
    }
  }

  component StyleRow: Rectangle {
    id: row
    property string label: ""
    property string styleId: "classic"
    property string outlineMode: "off"
    property bool checked: false
    property bool showThumb: true      // false: a plain text row (keeps the same left column)
    signal triggered()
    readonly property bool hovered: rowMouse.containsMouse

    width: parent ? parent.width : 0
    height: Style.spacing.popupRowHeight + Style.space(4)
    radius: Style.cornerRadius
    color: hovered ? Style.hoverFill : "transparent"

    // Fixed-width icon column on the left: every row lines up.
    Item {
      id: iconSlot
      anchors.left: parent.left
      anchors.leftMargin: Style.spacing.controlPaddingX
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(22)
      height: width
      CatThumb {
        anchors.fill: parent
        visible: row.showThumb
        styleId: row.styleId
        outlineMode: row.outlineMode
      }
    }
    Text {
      anchors.left: iconSlot.right
      anchors.leftMargin: Style.space(10)
      anchors.right: parent.right
      anchors.rightMargin: Style.spacing.controlPaddingX + Style.space(18)
      anchors.verticalCenter: parent.verticalCenter
      elide: Text.ElideRight
      textFormat: Text.PlainText
      text: row.label
      color: Commons.Color.popups.text
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }
    Text {
      visible: row.checked
      anchors.verticalCenter: parent.verticalCenter
      anchors.right: parent.right
      anchors.rightMargin: Style.spacing.controlPaddingX
      textFormat: Text.PlainText
      text: "✓"
      color: Commons.Color.accent
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }
    MouseArea {
      id: rowMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: row.triggered()
    }
  }

  PopupCard {
    id: stylePopup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.menuOpen
    contentWidth: stylePopup.fittedContentWidth(Style.space(340))
    contentHeight: stylePopup.fittedContentHeight(menuColumn.implicitHeight)

    Column {
      id: menuColumn
      width: parent.width
      spacing: 0

      Text {
        width: parent.width
        leftPadding: Style.spacing.controlPaddingX
        bottomPadding: Style.space(4)
        textFormat: Text.PlainText
        text: "Style"
        color: Commons.Color.popups.text
        opacity: 0.7
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        font.bold: true
      }

      StyleRow {
        label: (root.styleExpanded ? "▾  " : "▸  ") + (root.styleRows.concat(root.friendRows).filter(function(r) { return r.id === root.style })[0] || {label: "Classic"}).label
        styleId: root.style
        outlineMode: root.outlineMode
        checked: false
        onTriggered: root.styleExpanded = !root.styleExpanded
      }

      Repeater {
        model: root.styleExpanded ? root.styleRows : []
        delegate: StyleRow {
          required property var modelData
          label: modelData.label
          styleId: modelData.id
          outlineMode: root.outlineMode
          checked: root.style === modelData.id
          onTriggered: root.choose(modelData.id)
        }
      }

      Rectangle {
        visible: root.styleExpanded
        width: parent.width
        height: 1
        color: Commons.Color.popups.text
        opacity: 0.18
      }

      Text {
        visible: root.styleExpanded
        width: parent.width
        leftPadding: Style.spacing.controlPaddingX
        topPadding: Style.space(6)
        bottomPadding: Style.space(4)
        textFormat: Text.PlainText
        text: "More button pressin' friends"
        color: Commons.Color.popups.text
        opacity: 0.7
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        font.bold: true
      }

      Repeater {
        model: root.styleExpanded ? root.friendRows : []
        delegate: StyleRow {
          required property var modelData
          label: modelData.label
          styleId: modelData.id
          outlineMode: root.outlineMode
          checked: root.style === modelData.id
          onTriggered: root.choose(modelData.id)
        }
      }

      Rectangle {
        width: parent.width
        height: 1
        color: Commons.Color.popups.text
        opacity: 0.18
      }

      StyleRow {
        label: "Auto-detect paws"
        showThumb: false
        checked: root.autodetect
        onTriggered: root.setKey("autodetect", root.autodetect ? "off" : "on")
      }
      StyleRow {
        label: "Sounds & voice"
        showThumb: false
        checked: root.sound !== "off" || root.voice !== "off"
        onTriggered: {
          if (checked) {
            if (root.sound !== "off") root.lastSound = root.sound
            if (root.voice !== "off") root.lastVoice = root.voice
            root.setKey("sound", "off"); root.setKey("voice", "off")
          } else {
            root.setKey("sound", root.lastSound); root.setKey("voice", root.lastVoice)
          }
        }
      }
      StyleRow {
        label: "Lock wallpaper"
        showThumb: false
        checked: root.wallpaper !== "off"
        onTriggered: {
          if (checked) { root.lastWallpaper = root.wallpaper; root.setKey("wallpaper", "off") }
          else root.setKey("wallpaper", root.lastWallpaper)
        }
      }

      Rectangle {
        width: parent.width
        height: 1
        color: Commons.Color.popups.text
        opacity: 0.18
      }

      StyleRow {
        label: "Cat Lock Settings…"
        showThumb: false
        onTriggered: { root.menuOpen = false; root.settingsOpen = true }
      }

      Text {
        width: parent.width
        leftPadding: Style.spacing.controlPaddingX
        topPadding: Style.space(4)
        bottomPadding: Style.space(4)
        textFormat: Text.PlainText
        text: "Lock: " + root.lockShortcut
        color: Commons.Color.popups.text
        opacity: 0.7
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }
    }
  }

  // ======================= 3.6: settings window, lock wallpaper =======================
  component SectionTitle: Text {
    textFormat: Text.PlainText
    color: Commons.Color.foreground
    font.family: Style.font.family
    font.pixelSize: Style.font.subtitle
    font.bold: true
    topPadding: 10
  }
  component Caption: Text {
    textFormat: Text.PlainText
    color: Commons.Color.foreground
    opacity: 0.65
    wrapMode: Text.WordWrap
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }
  component Chip: Rectangle {
    id: chip
    property string label: ""
    property bool on: false
    signal clicked()
    implicitWidth: chipText.implicitWidth + 26
    implicitHeight: chipText.implicitHeight + 14
    radius: 6
    color: on ? Commons.Color.accent : (chipMouse.containsMouse ? Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.10) : "transparent")
    border.width: 1
    border.color: on ? Commons.Color.accent : Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.35)
    Text {
      id: chipText
      anchors.centerIn: parent
      text: chip.label
      textFormat: Text.PlainText
      color: chip.on ? Commons.Color.background : Commons.Color.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
    }
    MouseArea { id: chipMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: chip.clicked() }
  }
  component ChipRow: Flow { width: parent ? parent.width : 400; spacing: 8 }

  // One lock wallpaper, drawn at any size (full screen, or a small preview tile). Calm on purpose:
  // no flashing, nothing fast; at most a very slow "breathing" that a cat won't chase.
  component WallpaperArt: Rectangle {
    id: art
    property string look: "aging"
    property real minutes: 0
    property bool animate: true
    readonly property real u: Math.min(width, height)
    readonly property string stage: minutes >= 480 ? "ancient" : (minutes >= 120 ? "legendary" : (minutes >= 30 ? "chonky" : (minutes >= 5 ? "cat" : "kitten")))
    readonly property var stageNames: ({"kitten": "Kitten", "cat": "Cat", "chonky": "Chonky cat", "legendary": "Legendary old cat", "ancient": "Ancient wise cat"})
    readonly property real catSize: look === "aging" ? u * ({"kitten": 0.14, "cat": 0.20, "chonky": 0.22, "legendary": 0.23, "ancient": 0.23})[stage]
                                                     : (look === "night" ? u * 0.16 : u * 0.20)
    color: Commons.Color.background
    clip: true

    // Night sky: a still moon and a few fixed stars (no twinkling).
    Item {
      anchors.fill: parent
      visible: art.look === "night"
      Rectangle { x: art.width * 0.68; y: art.height * 0.16; width: art.u * 0.10; height: width; radius: width / 2; color: Commons.Color.foreground; opacity: 0.85 }
      Rectangle { x: art.width * 0.68 + art.u * 0.03; y: art.height * 0.16 - art.u * 0.012; width: art.u * 0.10; height: width; radius: width / 2; color: art.color }
      Repeater {
        model: [[0.12,0.18],[0.22,0.32],[0.35,0.12],[0.48,0.26],[0.58,0.08],[0.82,0.36],[0.9,0.12],[0.08,0.44],[0.42,0.40],[0.75,0.52],[0.28,0.55],[0.62,0.45]]
        delegate: Rectangle {
          required property var modelData
          x: art.width * modelData[0]; y: art.height * modelData[1]
          width: Math.max(2, art.u * 0.005); height: width; radius: width / 2
          color: Commons.Color.foreground; opacity: 0.5
        }
      }
    }

    Item {
      id: catHolder
      width: art.catSize
      height: art.catSize
      anchors.horizontalCenter: parent.horizontalCenter
      y: art.look === "night" ? art.height * 0.70 - height : art.height * 0.47 - height / 2
      transform: Scale { origin.x: catHolder.width / 2; origin.y: catHolder.height; xScale: art.look === "aging" && (art.stage === "chonky" || art.stage === "legendary" || art.stage === "ancient") ? 1.35 : 1 }
      opacity: art.look === "aging" && art.stage === "ancient" ? 0.85 : 1

      SequentialAnimation on scale {
        running: art.animate && art.visible
        loops: Animation.Infinite
        NumberAnimation { from: 1.0; to: 1.025; duration: 3500; easing.type: Easing.InOutSine }
        NumberAnimation { from: 1.025; to: 1.0; duration: 3500; easing.type: Easing.InOutSine }
      }
      CatThumb {
        anchors.fill: parent
        styleId: root.style
        outlineMode: "off"
        layer.enabled: art.look === "aging" && (art.stage === "legendary" || art.stage === "ancient")
        layer.effect: MultiEffect { saturation: -0.95; brightness: -0.18 }
      }
      // The gray beard of a legendary old cat, under the chin.
      Canvas {
        visible: art.look === "aging" && (art.stage === "legendary" || art.stage === "ancient")
        x: parent.width * 0.60; y: parent.height * 0.25
        width: parent.width * 0.30; height: parent.height * 0.34
        onPaint: {
          var c = getContext("2d"); c.reset()
          c.fillStyle = "#eeeae2"; c.strokeStyle = "#5a5650"; c.lineWidth = Math.max(1, width * 0.04)
          c.beginPath(); c.moveTo(0, 0); c.lineTo(width, 0)
          c.quadraticCurveTo(width * 0.85, height * 0.6, width * 0.55, height)
          c.lineTo(width * 0.45, height * 0.72); c.lineTo(width * 0.32, height * 0.95)
          c.quadraticCurveTo(width * 0.1, height * 0.5, 0, 0); c.fill(); c.stroke()
        }
        onWidthChanged: requestPaint()
        onVisibleChanged: requestPaint()
      }
    }
    // Cat nap: a slow, soft "z z z".
    Text {
      visible: art.look === "nap"
      x: catHolder.x + catHolder.width * 0.85; y: catHolder.y - art.u * 0.05
      text: "z z z"
      color: Commons.Color.foreground
      font.family: Style.font.family
      font.pixelSize: Math.max(8, art.u * 0.035)
      SequentialAnimation on opacity {
        running: art.animate && art.visible && art.look === "nap"
        loops: Animation.Infinite
        NumberAnimation { from: 0.25; to: 0.7; duration: 4000; easing.type: Easing.InOutSine }
        NumberAnimation { from: 0.7; to: 0.25; duration: 4000; easing.type: Easing.InOutSine }
      }
    }
    Column {
      anchors.horizontalCenter: parent.horizontalCenter
      y: catHolder.y + catHolder.height + art.u * 0.04
      spacing: art.u * 0.012
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: art.look === "aging" ? art.stageNames[art.stage] : "Keyboard locked"
        color: Commons.Color.foreground; opacity: 0.8
        font.family: Style.font.family; font.pixelSize: Math.max(7, art.u * 0.026)
      }
      Text {
        visible: art.u > 200
        anchors.horizontalCenter: parent.horizontalCenter
        text: art.look === "aging" ? ("locked " + (art.minutes < 60 ? Math.floor(art.minutes) + " min" : Math.floor(art.minutes / 60) + " h " + Math.floor(art.minutes % 60) + " min") + "  ·  type c-a-t to unlock") : "type c-a-t or click the cat to unlock"
        color: Commons.Color.foreground; opacity: 0.45
        font.family: Style.font.family; font.pixelSize: Math.max(6, art.u * 0.018)
      }
    }
  }

  // The lock wallpaper itself: one overlay per screen while locked (or while previewing). The
  // keyboard is locked, so it takes no keyboard focus. Moving the touchpad or clicking hides it;
  // the keyboard stays locked, and unlocking (c-a-t or the cat icon) still works as always.
  Variants {
    model: Quickshell.screens
    delegate: PanelWindow {
      id: wallWin
      required property var modelData
      screen: modelData
      visible: root.wallShown
      color: Commons.Color.background
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      WlrLayershell.namespace: "cat-lock-wallpaper"
      property real shownAt: 0
      property point firstPos: Qt.point(-1, -1)
      onVisibleChanged: { shownAt = Date.now(); firstPos = Qt.point(-1, -1) }
      WallpaperArt {
        anchors.fill: parent
        look: root.wallLook
        minutes: root.wallMinutes
      }
      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        function dismiss() { root.previewLook = ""; root.wallDismissed = true }
        onPositionChanged: function(mouse) {
          if (Date.now() - wallWin.shownAt < 800) return
          if (wallWin.firstPos.x < 0) { wallWin.firstPos = Qt.point(mouse.x, mouse.y); return }
          if (Math.abs(mouse.x - wallWin.firstPos.x) + Math.abs(mouse.y - wallWin.firstPos.y) > 12) dismiss()
        }
        onClicked: dismiss()
      }
    }
  }

  // The settings window: a normal floating window (no dimming), in the theme's colors.
  FloatingWindow {
    id: settingsWindow
    title: "Cat Lock Settings"
    visible: root.settingsOpen
    implicitWidth: 760
    implicitHeight: 720
    color: Commons.Color.background
    onVisibleChanged: if (!visible) root.settingsOpen = false

    Flickable {
      anchors.fill: parent
      contentHeight: settingsColumn.implicitHeight + 48
      clip: true
      Column {
        id: settingsColumn
        x: 28; y: 20
        width: settingsWindow.width - 56
        spacing: 10

        Text {
          text: "Cat Lock Settings"
          color: Commons.Color.foreground
          font.family: Style.font.family; font.pixelSize: Style.font.title; font.bold: true
        }
        Caption { width: parent.width; text: "Left-click the cat (or press " + root.lockShortcut + ") to lock. Type c-a-t or click the cat to unlock." }

        SectionTitle { text: "Style" }
        Flow {
          width: parent.width; spacing: 8
          Repeater {
            model: root.styleRows.concat(root.friendRows)
            delegate: Rectangle {
              id: tile
              required property var modelData
              width: 96; height: 92; radius: 8
              color: tileMouse.containsMouse ? Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.08) : "transparent"
              border.width: root.style === modelData.id ? 2 : 1
              border.color: root.style === modelData.id ? Commons.Color.accent : Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.2)
              CatThumb { width: 44; height: 44; anchors.horizontalCenter: parent.horizontalCenter; y: 12; styleId: tile.modelData.id; outlineMode: root.outlineMode }
              Text { anchors.horizontalCenter: parent.horizontalCenter; y: 64; text: tile.modelData.label; color: Commons.Color.foreground; font.family: Style.font.family; font.pixelSize: Style.font.caption }
              MouseArea { id: tileMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { root.runStyle([tile.modelData.id]) } }
            }
          }
        }
        Caption { text: "Outline" }
        ChipRow {
          Repeater {
            model: [{id: "off", label: "Off"}, {id: "white", label: "White"}, {id: "black", label: "Black"}]
            delegate: Chip { required property var modelData; label: modelData.label; on: root.outlineMode === modelData.id; onClicked: root.runStyle(["outline", modelData.id]) }
          }
        }

        SectionTitle { text: "Sounds & voices" }
        Caption { width: parent.width; text: "A short sound when a cat is caught or the keyboard locks, and a voice for locking and unlocking. Click one to pick it and hear it. Plays through your normal speakers at a moderate level." }
        Caption { text: "Shoo sound" }
        ChipRow {
          Repeater {
            model: root.soundIds
            delegate: Chip { required property var modelData; label: root.soundLabels[modelData]; on: root.sound === modelData
              onClicked: { root.setKey("sound", modelData); root.preview("preview-sound", modelData) } }
          }
        }
        Caption { text: "Voice" }
        ChipRow {
          Repeater {
            model: root.voiceIds
            delegate: Chip { required property var modelData; label: root.voiceLabels[modelData]; on: root.voice === modelData
              onClicked: { root.setKey("voice", modelData); root.preview("preview-voice", modelData) } }
          }
        }
        Caption { text: "When it locks" }
        ChipRow {
          Repeater {
            model: root.lockPhraseIds
            delegate: Chip { required property var modelData; label: root.phraseLabel(modelData); on: root.lockPhrase === modelData
              onClicked: { root.setKey("lockphrase", modelData); root.preview("preview-phrase", "lock", modelData) } }
          }
        }
        Caption { text: "When it unlocks" }
        ChipRow {
          Repeater {
            model: root.unlockPhraseIds
            delegate: Chip { required property var modelData; label: root.phraseLabel(modelData); on: root.unlockPhrase === modelData
              onClicked: { root.setKey("unlockphrase", modelData); root.preview("preview-phrase", "unlock", modelData) } }
          }
        }

        SectionTitle { text: "Lock wallpaper" }
        Caption { width: parent.width; text: "A calm screen while the keyboard is locked. Touch the touchpad or click to hide it (the keyboard stays locked)." }
        Flow {
          width: parent.width; spacing: 10
          Repeater {
            model: root.wallpaperIds
            delegate: Column {
              id: wp
              required property var modelData
              spacing: 4
              Rectangle {
                width: 128; height: 80; radius: 6
                color: "transparent"
                border.width: root.wallpaper === wp.modelData ? 2 : 1
                border.color: root.wallpaper === wp.modelData ? Commons.Color.accent : Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.25)
                WallpaperArt {
                  visible: wp.modelData !== "off"
                  anchors.fill: parent; anchors.margins: 2
                  look: wp.modelData; minutes: 150; animate: false
                }
                Text { visible: wp.modelData === "off"; anchors.centerIn: parent; text: "Off"; color: Commons.Color.foreground; opacity: 0.6; font.family: Style.font.family; font.pixelSize: Style.font.bodySmall }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.setKey("wallpaper", wp.modelData) }
              }
              Text { text: root.wallpaperLabels[wp.modelData]; color: Commons.Color.foreground; font.family: Style.font.family; font.pixelSize: Style.font.caption }
            }
          }
        }
        Caption { width: parent.width; text: "Aging cat grows while the keyboard stays locked: kitten, then cat (5 min), chonky (30 min), legendary old cat with a gray beard (2 h) and ancient wise cat (8 h). Preview full screen for 8 s:" }
        ChipRow {
          Repeater {
            model: [{l: "Kitten", m: 0}, {l: "Cat", m: 6}, {l: "Chonky", m: 40}, {l: "Legendary", m: 150}, {l: "Ancient", m: 500}]
            delegate: Chip { required property var modelData; label: modelData.l
              onClicked: { root.previewMinutes = modelData.m; root.previewLook = root.wallpaper === "off" ? "aging" : root.wallpaper; previewTimer.restart() } }
          }
        }

        SectionTitle { text: "Auto-detect" }
        Caption { width: parent.width; text: "Locks by itself when it sees a paw on the keys (several keys mashed or held at once). Normal typing, gaming and shortcuts don't trigger it. Key presses are only checked in memory, never saved." }
        ChipRow {
          Chip { label: "Off"; on: !root.autodetect; onClicked: root.setKey("autodetect", "off") }
          Chip { label: "On"; on: root.autodetect; onClicked: root.setKey("autodetect", "on") }
        }
        Caption { text: "Sensitivity" }
        ChipRow {
          Repeater {
            model: [{id: "low", label: "Low"}, {id: "normal", label: "Normal"}, {id: "high", label: "High"}]
            delegate: Chip { required property var modelData; label: modelData.label; on: root.sensitivity === modelData.id; onClicked: root.setKey("sensitivity", modelData.id) }
          }
        }

        SectionTitle { text: "Icon visibility" }
        ChipRow {
          Chip { label: "Always show"; on: root.visibilityMode === "always"; onClicked: root.runStyle(["visibility", "always"]) }
          Chip { label: "Hide until hover"; on: root.visibilityMode === "hover"; onClicked: root.runStyle(["visibility", "hover"]) }
        }
        Caption { width: parent.width; text: "Hide until hover: the cat tucks away with Omarchy's other hidden icons and appears when you hover them. While locked it always shows. Lock: " + root.lockShortcut }
      }
    }
  }
}
