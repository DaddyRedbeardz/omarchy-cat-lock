import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Cat lock: a bar button that locks the laptop's built-in keyboard so cats can't type.
// Left click: lock / unlock.   Right click: style dropdown (12 cats + 3 more friends, outline Off / White / Black).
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

  // Icon visibility: "always" (default) or "locked" (only while the keyboard is locked, the way
  // Omarchy's own indicators only show while they are on). While its menu is open the icon stays put.
  readonly property string visibilityMode: String(visibilityFile.text || "").trim().toLowerCase() === "locked" ? "locked" : "always"
  readonly property bool shown: visibilityMode !== "locked" || locked || menuOpen
  readonly property string lockShortcut: "Super + Alt + C"
  readonly property string outlineSource: iconDir + style + "-outline-" + (outlineMode === "black" ? "dark" : "light") + ".png"

  visible: shown
  implicitWidth: shown ? button.implicitWidth : 0
  implicitHeight: shown ? button.implicitHeight : 0

  function toggle() { toggleProc.running = true }
  function pickStyle() { root.menuOpen = !root.menuOpen }   // right click: dropdown under the cat
  function close() { root.menuOpen = false }                  // PopupCard calls this on outside click

  property bool menuOpen: false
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
    onTriggered: { stateFile.reread(); styleFile.reread(); outlineFile.reread(); visibilityFile.reread() }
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
        text: "Cat style"
        color: Commons.Color.popups.text
        opacity: 0.7
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        font.bold: true
      }

      Repeater {
        model: root.styleRows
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

      Text {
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
        model: root.friendRows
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

      // Outline: one row, [icon column] "Outline" .... [ Off | White | Black ]
      Item {
        id: outlineRow
        width: parent.width
        height: Style.spacing.popupRowHeight + Style.space(10)

        Item {
          id: outlineIconSlot
          anchors.left: parent.left
          anchors.leftMargin: Style.spacing.controlPaddingX
          anchors.verticalCenter: parent.verticalCenter
          width: Style.space(22)
          height: width
          CatThumb {
            anchors.fill: parent
            styleId: root.style
            outlineMode: root.outlineMode
          }
        }
        Text {
          anchors.left: outlineIconSlot.right
          anchors.leftMargin: Style.space(10)
          anchors.right: segRow.left
          anchors.rightMargin: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          elide: Text.ElideRight
          textFormat: Text.PlainText
          text: "Outline"
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.body
        }

        Row {
          id: segRow
          anchors.right: parent.right
          anchors.rightMargin: Style.spacing.controlPaddingX
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(3)
          Repeater {
            model: [{id: "off", label: "Off"}, {id: "white", label: "White"}, {id: "black", label: "Black"}]
            delegate: Rectangle {
              id: seg
              required property var modelData
              readonly property bool on: root.outlineMode === modelData.id
              width: segText.implicitWidth + Style.space(18)
              height: Style.spacing.popupRowHeight - Style.space(2)
              radius: Style.cornerRadius
              color: on ? Commons.Color.accent : (segMouse.containsMouse ? Style.hoverFill : "transparent")
              border.width: 1
              border.color: on ? Commons.Color.accent : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.35)
              Text {
                id: segText
                anchors.centerIn: parent
                textFormat: Text.PlainText
                text: seg.modelData.label
                color: seg.on ? Commons.Color.background : Commons.Color.popups.text
                font.family: Style.font.family
                font.pixelSize: Style.font.body
              }
              MouseArea {
                id: segMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.setOutline(seg.modelData.id)
              }
            }
          }
        }
      }

      Rectangle {
        width: parent.width
        height: 1
        color: Commons.Color.popups.text
        opacity: 0.18
      }

      Text {
        width: parent.width
        leftPadding: Style.spacing.controlPaddingX
        topPadding: Style.space(6)
        bottomPadding: Style.space(4)
        textFormat: Text.PlainText
        text: "Icon"
        color: Commons.Color.popups.text
        opacity: 0.7
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        font.bold: true
      }

      Repeater {
        model: [{id: "always", label: "Always show"}, {id: "locked", label: "Only when locked"}]
        delegate: StyleRow {
          required property var modelData
          label: modelData.label
          showThumb: false
          checked: root.visibilityMode === modelData.id
          onTriggered: root.setVisibility(modelData.id)
        }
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
}
