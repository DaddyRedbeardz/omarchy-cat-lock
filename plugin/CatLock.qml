import QtQuick
import QtQuick.Effects
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Cat lock: a bar button that locks the laptop's built-in keyboard so cats can't type.
// Left click: lock / unlock.   Right click: short dropdown (style, quick toggles, "Cat Lock Settings…").
// The settings window holds style + outline, sounds & voices, screensaver while locked, auto-detect and icon visibility.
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
  WatchedFile { id: screensaverFile; path: root.stateDir + "/screensaver" }

  // ---- 3.6 settings (files in ~/.local/state/cat-lock, written by cat-lock-style set) ----
  function opt(file, allowed, def) {
    var v = String(file.text || "").trim().toLowerCase()
    if (v === "hiss") v = "off"   // 3.7.2: Hiss was removed
    return allowed.indexOf(v) >= 0 ? v : def
  }
  readonly property var soundIds: ["off", "pssst", "harmonica", "tsk-tsk", "chime"]
  readonly property var soundLabels: ({"off": "Off", "pssst": "Pssst", "harmonica": "Harmonica", "tsk-tsk": "Tsk tsk", "chime": "Chime"})
  readonly property var voiceIds: ["off", "ada", "cori", "robin", "sam"]
  readonly property var voiceLabels: ({"off": "Off", "ada": "Ada (US)", "cori": "Cori (UK)", "robin": "Robin (US)", "sam": "Sam (US)"})
  readonly property var lockPhraseIds: ["off", "hello-kitty", "cat-alert", "engaged", "oh-great"]
  readonly property var unlockPhraseIds: ["off", "goodbye-kitty", "disengaged", "all-clear"]
  readonly property string category: style === "parrot" ? "bird" : (style === "lizard" ? "reptile" : (style === "baby" ? "kid" : "cat"))
  function phraseLabel(id) {
    return ({"off": "Off", "hello-kitty": "Hello kitty", "cat-alert": "Cat alert!", "engaged": "Cat lock engaged",
             "oh-great": "Oh great, it's the " + root.category + " again", "goodbye-kitty": "Goodbye kitty",
             "disengaged": "Cat lock disengaged", "all-clear": "All clear"})[id] || id
  }
  readonly property string sound: opt(soundFile, soundIds, "off")
  readonly property string voice: opt(voiceFile, voiceIds, "off")
  readonly property string lockPhrase: opt(lockPhraseFile, lockPhraseIds, "off")
  readonly property string unlockPhrase: opt(unlockPhraseFile, unlockPhraseIds, "off")
  readonly property bool autodetect: opt(autodetectFile, ["off", "on"], "off") === "on"
  readonly property string sensitivity: opt(sensitivityFile, ["low", "normal", "high"], "normal")
  readonly property bool screensaverOn: opt(screensaverFile, ["off", "on"], "off") === "on"
  property string lastSound: "pssst"
  property string lastVoice: "ada"

  function rereadSettings() {
    soundFile.reread(); voiceFile.reread(); lockPhraseFile.reread(); unlockPhraseFile.reread()
    autodetectFile.reread(); sensitivityFile.reread(); screensaverFile.reread(); styleFile.reread(); outlineFile.reread(); visibilityFile.reread()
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

  // Sounds and voice follow the lock state, however it changed (click, shortcut, c-a-t, auto-detect).
  // "ready" skips the first read after the shell starts. The screensaver watcher follows the lock itself.
  property bool ready: false
  onLockedChanged: {
    if (ready) Quickshell.execDetached([binDir + "/cat-lock-sound", locked ? "lock" : "unlock"])
  }
  Component.onCompleted: {
    readyTimer.start()
    Quickshell.execDetached([binDir + "/cat-lock-screensaver", "watch"])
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
    tooltipText: (root.locked ? (root.screensaverOn ? "Cat lock: on (type c-a-t to unlock)" : "Cat lock: on (click to unlock)") : "Cat lock: off (click to lock)") + "  ·  right-click: cat style"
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
        label: "Screensaver while locked"
        showThumb: false
        checked: root.screensaverOn
        onTriggered: root.setKey("screensaver", root.screensaverOn ? "off" : "on")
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

  // ======================= 3.6: settings window, screensaver =======================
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
  // Themed dropdown (combo box) for the Sounds & voices section. Uses Qt's Popup so the
  // open list floats above the scrolling content instead of being clipped by it.
  component DropDown: Item {
    id: dd
    property var ids: []
    property var labels: []          // same order as ids
    property string current: ""
    readonly property bool opened: popup.opened
    signal picked(string id)
    readonly property int currentIndex: Math.max(0, ids.indexOf(current))
    width: 340
    height: box.implicitHeight

    Rectangle {
      id: box
      width: dd.width
      implicitHeight: boxText.implicitHeight + 16
      radius: 6
      color: boxMouse.containsMouse || dd.opened ? Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.10) : "transparent"
      border.width: 1
      border.color: dd.opened ? Commons.Color.accent : Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.35)
      Text {
        id: boxText
        anchors.verticalCenter: parent.verticalCenter
        x: 12
        width: parent.width - 40
        elide: Text.ElideRight
        text: dd.labels[dd.currentIndex] || ""
        textFormat: Text.PlainText
        color: Commons.Color.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
      Text {
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: 12
        text: dd.opened ? "▴" : "▾"
        color: Commons.Color.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
      MouseArea { id: boxMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        onClicked: popup.opened ? popup.close() : popup.open() }
    }

    Popup {
      id: popup
      y: box.height + 4
      width: dd.width
      padding: 4
      closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
      background: Rectangle {
        radius: 6
        color: Commons.Color.background
        border.width: 1
        border.color: Commons.Color.accent
      }
      contentItem: Column {
        Repeater {
          model: dd.ids
          delegate: Rectangle {
            id: opt
            required property string modelData
            required property int index
            width: dd.width - 8
            height: optText.implicitHeight + 12
            radius: 4
            color: optMouse.containsMouse ? Qt.rgba(Commons.Color.accent.r, Commons.Color.accent.g, Commons.Color.accent.b, 0.25)
                   : (opt.modelData === dd.current ? Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.08) : "transparent")
            Text {
              id: optText
              anchors.verticalCenter: parent.verticalCenter
              x: 10
              text: (opt.modelData === dd.current ? "✓  " : "    ") + (dd.labels[opt.index] || opt.modelData)
              textFormat: Text.PlainText
              color: Commons.Color.foreground
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
            }
            MouseArea {
              id: optMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
              onClicked: { popup.close(); dd.picked(opt.modelData) }
            }
          }
        }
      }
    }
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

        Row {
          spacing: 12
          Image {
            source: Qt.resolvedUrl("icons/catlock-logo.svg")
            sourceSize: Qt.size(64, 64)
            width: 32; height: 32
            smooth: true; mipmap: true
            anchors.verticalCenter: parent.verticalCenter
          }
          Text {
            text: "Cat Lock Settings"
            color: Commons.Color.foreground
            anchors.verticalCenter: parent.verticalCenter
            font.family: Style.font.family; font.pixelSize: Style.font.title; font.bold: true
          }
        }
        Caption { width: parent.width; text: "Left-click the cat (or press " + root.lockShortcut + ") to lock. Type c-a-t or click the cat to unlock. While the Catlock screensaver is on, the only way to unlock is typing c-a-t." }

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
        Caption { width: parent.width; text: "A short sound when a cat is caught or the keyboard locks, and a voice for locking and unlocking. Pick one from the list to choose it and hear it (Off plays nothing). Plays through your normal speakers at a moderate level." }
        Caption { text: "Alert sound" }
        DropDown {
          ids: root.soundIds
          labels: root.soundIds.map(function(id) { return root.soundLabels[id] })
          current: root.sound
          onPicked: function(id) { root.setKey("sound", id); root.preview("preview-sound", id) }
        }
        Caption { text: "Voice" }
        DropDown {
          ids: root.voiceIds
          labels: root.voiceIds.map(function(id) { return root.voiceLabels[id] })
          current: root.voice
          onPicked: function(id) { root.setKey("voice", id); root.preview("preview-voice", id) }
        }
        Caption { text: "When it locks" }
        DropDown {
          ids: root.lockPhraseIds
          labels: root.lockPhraseIds.map(function(id) { return root.phraseLabel(id) })
          current: root.lockPhrase
          onPicked: function(id) { root.setKey("lockphrase", id); root.preview("preview-phrase", "lock", id) }
        }
        Caption { text: "When it unlocks" }
        DropDown {
          ids: root.unlockPhraseIds
          labels: root.unlockPhraseIds.map(function(id) { return root.phraseLabel(id) })
          current: root.unlockPhrase
          onPicked: function(id) { root.setKey("unlockphrase", id); root.preview("preview-phrase", "unlock", id) }
        }

        SectionTitle { text: "Screensaver while locked" }
        Caption { width: parent.width; text: "Shows the Catlock screensaver while the keyboard is locked: a \"catlock\" wordmark and a small pixel cat that grows older the longer the lock lasts. It stays up the whole time the keyboard is locked. While the Catlock screensaver is on, the only way to unlock is typing c-a-t: the touchpad and clicks do nothing, and the cat icon can't be reached under the screensaver." }
        ChipRow {
          Chip { label: "Off"; on: !root.screensaverOn; onClicked: root.setKey("screensaver", "off") }
          Chip { label: "On"; on: root.screensaverOn; onClicked: root.setKey("screensaver", "on") }
        }

        SectionTitle { text: "Auto-detect" }
        Caption { width: parent.width; text: "Locks by itself when a cat steps on one key and holds it for about 2 seconds (1.5 s on High, 3 s on Low), or mashes or sits on several keys at once. Keys people hold on purpose, like Space, Enter, Backspace, the arrows and modifiers, don't count, and detection pauses while a window is fullscreen (games). Normal typing and shortcuts don't trigger it. Key presses are only checked in memory, never saved." }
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
