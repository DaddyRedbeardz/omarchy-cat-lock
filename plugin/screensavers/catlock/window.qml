// window.qml — Windowed preview & offscreen screenshot harness for qml6.
import QtQuick
import QtQuick.Window
import "CatSprites.js" as CatSprites

Window {
  id: win
  width: 1280
  height: 760
  visible: true
  title: "Catlock Screensaver Preview"
  color: themeLoader.darkerBg

  readonly property string envThemePath: Qt.application.arguments.indexOf("--theme") >= 0
    ? Qt.application.arguments[Qt.application.arguments.indexOf("--theme") + 1]
    : "/home/redbeardz/.local/state/omarchy/current/theme/colors.toml"

  readonly property string snapOut: {
    var i = Qt.application.arguments.indexOf("--snap");
    return (i >= 0 && i + 1 < Qt.application.arguments.length) ? Qt.application.arguments[i + 1] : "";
  }

  function argVal(flag, fallback) {
    var i = Qt.application.arguments.indexOf(flag);
    return (i >= 0 && i + 1 < Qt.application.arguments.length) ? Qt.application.arguments[i + 1] : fallback;
  }

  function resolveStage(s) {
    if (!s) return -1;
    var n = parseInt(s, 10);
    if (!isNaN(n) && n >= 1 && n <= CatSprites.STAGES.length) return n - 1;
    for (var i = 0; i < CatSprites.STAGES.length; i++) {
      if (CatSprites.STAGES[i].id === s.toLowerCase()) return i;
    }
    return -1;
  }

  ThemeLoader {
    id: themeLoader
    Component.onCompleted: loadFromPath(win.envThemePath)
  }

  CatlockScene {
    id: scene
    anchors.fill: parent
    theme: themeLoader
    animate: win.snapOut === ""
    demoMode: Qt.application.arguments.indexOf("--demo") >= 0
    interactive: win.snapOut === ""
    pinnedStage: win.resolveStage(win.argVal("--stage", ""))
    initialMinutes: Number(win.argVal("--minutes", "0")) || 0
    speedMultiplier: Number(win.argVal("--speed", "1")) || 1
    effectMode: win.argVal("--effect", "waves")
    effectClock: Number(win.argVal("--clock", "1.2")) || 1.2
    focus: true

    Keys.onPressed: function(event) {
      if (event.key === Qt.Key_Escape || event.key === Qt.Key_Q) {
        Qt.quit();
      } else if (event.key === Qt.Key_Space) {
        scene.paused = !scene.paused;
      } else if (event.key === Qt.Key_E) {
        scene.cycleEffect();
      } else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_7) {
        scene.pinnedStage = event.key - Qt.Key_1;
      } else if (event.key === Qt.Key_0) {
        scene.pinnedStage = -1;
      } else if (event.key === Qt.Key_Right) {
        var cur = scene.pinnedStage >= 0 ? scene.pinnedStage : scene.stageIndex;
        scene.pinnedStage = (cur + 1) % CatSprites.STAGES.length;
      } else if (event.key === Qt.Key_Left) {
        var curL = scene.pinnedStage >= 0 ? scene.pinnedStage : scene.stageIndex;
        scene.pinnedStage = (curL + CatSprites.STAGES.length - 1) % CatSprites.STAGES.length;
      }
      event.accepted = true;
    }
  }

  Timer {
    interval: 120
    running: win.snapOut !== ""
    repeat: false
    onTriggered: {
      scene.grabToImage(function(res) {
        res.saveToFile(win.snapOut);
        Qt.quit();
      });
    }
  }
}
