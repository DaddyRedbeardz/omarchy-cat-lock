// shell.qml — Native Quickshell Wayland fullscreen overlay for Catlock screensaver.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "CatSprites.js" as CatSprites

ShellRoot {
  id: root

  readonly property string home: Quickshell.env("HOME") || ""
  readonly property string themeTomlPath: home + "/.local/state/omarchy/current/theme/colors.toml"

  readonly property bool demoMode: Quickshell.env("CATLOCK_DEMO") === "1"
  readonly property bool stayMode: Quickshell.env("CATLOCK_STAY") === "1" || demoMode
  // cat-lock 3.7: CATLOCK_LOCKED_AT = epoch seconds when the keyboard was locked (aging follows real lock time)
  readonly property real lockedAt: Number(Quickshell.env("CATLOCK_LOCKED_AT") || "0") || 0
  readonly property real initialMinutes: Number(Quickshell.env("CATLOCK_MINUTES") || "0") || 0
  readonly property real speedMultiplier: Number(Quickshell.env("CATLOCK_SPEED") || "1") || 1
  readonly property string initialEffect: Quickshell.env("CATLOCK_EFFECT") || "auto"
  readonly property int autoQuitMs: parseInt(Quickshell.env("CATLOCK_AUTO_QUIT_MS") || "0", 10) || 0

  Timer {
    interval: root.autoQuitMs > 0 ? root.autoQuitMs : 1000
    running: root.autoQuitMs > 0
    repeat: false
    onTriggered: Qt.quit()
  }

  property int sharedStage: {
    var s = (Quickshell.env("CATLOCK_STAGE") || "").toLowerCase();
    if (!s) return -1;
    var n = parseInt(s, 10);
    if (!isNaN(n) && n >= 1 && n <= CatSprites.STAGES.length) return n - 1;
    for (var i = 0; i < CatSprites.STAGES.length; i++) {
      if (CatSprites.STAGES[i].id === s) return i;
    }
    return -1;
  }

  FileView {
    id: themeFile
    path: root.themeTomlPath
    watchChanges: true
    onFileChanged: reload()
  }

  ThemeLoader {
    id: activeTheme
    rawToml: themeFile.text()
  }

  Variants {
    model: Quickshell.screens
    delegate: PanelWindow {
      id: win
      required property var modelData
      screen: modelData
      color: activeTheme.darkerBg
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      // cat-lock 3.7: no keyboard focus, so the overlay never takes keys from the desktop.
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      WlrLayershell.namespace: "catlock-screensaver"

      property real shownAt: Date.now()
      property real lastX: -1
      property real lastY: -1
      property real traveled: 0

      CatlockScene {
        id: scene
        anchors.fill: parent
        theme: activeTheme
        demoMode: root.demoMode
        interactive: root.stayMode
        pinnedStage: root.sharedStage
        initialMinutes: root.initialMinutes
        speedMultiplier: root.speedMultiplier
        effectMode: root.initialEffect
        focus: true

        Keys.onPressed: function(event) {
          if (!root.stayMode) {
            Qt.quit();
            event.accepted = true;
            return;
          }
          if (event.key === Qt.Key_Escape || event.key === Qt.Key_Q) {
            Qt.quit();
          } else if (event.key === Qt.Key_Space) {
            scene.paused = !scene.paused;
          } else if (event.key === Qt.Key_E) {
            scene.cycleEffect();
          } else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_7) {
            root.sharedStage = event.key - Qt.Key_1;
          } else if (event.key === Qt.Key_0) {
            root.sharedStage = -1;
          } else if (event.key === Qt.Key_Right) {
            var cur = root.sharedStage >= 0 ? root.sharedStage : scene.stageIndex;
            root.sharedStage = (cur + 1) % CatSprites.STAGES.length;
          } else if (event.key === Qt.Key_Left) {
            var curL = root.sharedStage >= 0 ? root.sharedStage : scene.stageIndex;
            root.sharedStage = (curL + CatSprites.STAGES.length - 1) % CatSprites.STAGES.length;
          }
          event.accepted = true;
        }
      }

      // cat-lock 3.7.4: persistent hint. The screensaver takes no keyboard focus, so c-a-t still unlocks.
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.round(parent.height * 0.045)
        text: "Keyboard locked  ·  Type c-a-t to unlock"
        textFormat: Text.PlainText
        color: activeTheme.foreground
        opacity: 0.85
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: Math.max(14, Math.round(parent.height * 0.02))
        font.letterSpacing: 1.2
      }

      // cat-lock 3.7.3: pointer motion, clicks and scrolls never dismiss the screensaver.
      // The MouseArea swallows them, so a cat on the touchpad can't click anything underneath.
      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons
        cursorShape: Qt.BlankCursor
        onWheel: function(wheel) { wheel.accepted = true }
      }
    }
  }
}
