// CatlockScene.qml — Omarchy-matching Catlock screensaver scene.
// Renders the "catlock" Unicode block-art wordmark with ttfx-inspired effects
// and a crisp pixel-art cat that ages from Tiny Kitten to Ancient Wise Cat.
import QtQuick
import "CatSprites.js" as CatSprites

Rectangle {
  id: root

  property ThemeLoader theme: ThemeLoader {}
  property bool animate: true
  property bool demoMode: false
  property bool interactive: false
  property bool paused: false
  property int pinnedStage: -1          // -1 = auto by minutes, 0..6 = pinned
  property real initialMinutes: 0
  property real speedMultiplier: 1.0
  property string effectMode: "auto"    // auto | beams | waves | rain | decrypt | colorshift
  property string statusLabel: "catlock  ·  paw-guard screensaver"
  property string monoFont: "JetBrainsMono Nerd Font"

  // Internal timeline state
  property real elapsedSeconds: 0
  property real effectClock: 0
  property real effectStartedAt: 0
  property int autoEffectIndex: 0
  readonly property var effectsList: ["beams", "waves", "rain", "decrypt", "colorshift"]
  readonly property string activeEffect: effectMode === "auto" ? effectsList[autoEffectIndex % effectsList.length] : effectMode

  // In demoMode, each stage lasts ~4.8 seconds (33.6s full lifetime loop)
  readonly property real demoStageDuration: 4.8
  readonly property real effectiveMinutes: {
    if (pinnedStage >= 0 && pinnedStage < CatSprites.STAGES.length) {
      return CatSprites.STAGES[pinnedStage].minMinutes;
    }
    if (demoMode) {
      var total = CatSprites.STAGES.length * demoStageDuration;
      var t = (elapsedSeconds % total) / demoStageDuration;
      var idx = Math.min(CatSprites.STAGES.length - 1, Math.floor(t));
      var nextMin = idx + 1 < CatSprites.STAGES.length ? CatSprites.STAGES[idx + 1].minMinutes : 600;
      var curMin = CatSprites.STAGES[idx].minMinutes;
      var frac = t - idx;
      return curMin + frac * (nextMin - curMin);
    }
    return initialMinutes + (elapsedSeconds / 60.0) * speedMultiplier;
  }

  readonly property int stageIndex: pinnedStage >= 0
    ? Math.max(0, Math.min(CatSprites.STAGES.length - 1, pinnedStage))
    : CatSprites.stageForMinutes(effectiveMinutes)
  readonly property var currentStage: CatSprites.STAGES[stageIndex]

  property int lastStageIndex: -1
  property real milestoneFlash: 0.0
  onStageIndexChanged: {
    if (lastStageIndex >= 0 && stageIndex !== lastStageIndex) {
      milestoneFlash = 1.0;
    }
    lastStageIndex = stageIndex;
    catCanvas.requestPaint();
  }

  // Subtle blink & sway state
  property int catFrame: 0
  property real breathPhase: 0

  color: theme.darkerBg

  // Soft radial theme glow behind center (calm, OLED-friendly)
  Canvas {
    id: bgGlow
    anchors.fill: parent
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    Component.onCompleted: requestPaint()
    Connections {
      target: root.theme
      function onAccentChanged() { bgGlow.requestPaint() }
      function onDarkerBgChanged() { bgGlow.requestPaint() }
    }
    onPaint: {
      var ctx = getContext("2d");
      ctx.clearRect(0, 0, width, height);
      var cx = width * 0.5;
      var cy = height * 0.5;
      var r = Math.max(10, Math.min(width, height) * 0.52);
      var grad = ctx.createRadialGradient(cx, cy, 0, cx, cy, r);
      grad.addColorStop(0.0, Qt.rgba(root.theme.accent.r, root.theme.accent.g, root.theme.accent.b, 0.11));
      grad.addColorStop(0.45, Qt.rgba(root.theme.bg.r, root.theme.bg.g, root.theme.bg.b, 0.08));
      grad.addColorStop(1.0, "transparent");
      ctx.fillStyle = grad;
      ctx.fillRect(0, 0, width, height);
    }
  }

  // Deterministic pseudo-random helper for ttfx-style cell offsets
  function hash01(a, b) {
    var n = Math.sin(a * 127.1 + b * 311.7) * 43758.5453;
    return n - Math.floor(n);
  }

  function mixColor(c1, c2, t) {
    t = Math.max(0, Math.min(1, t));
    return Qt.rgba(
      c1.r + (c2.r - c1.r) * t,
      c1.g + (c2.g - c1.g) * t,
      c1.b + (c2.b - c1.b) * t,
      c1.a + (c2.a - c1.a) * t
    );
  }

  function formatAge(mins) {
    var m = Math.floor(mins);
    if (m < 60) return m + "m";
    var h = Math.floor(m / 60);
    var rem = m % 60;
    return h + "h " + (rem < 10 ? "0" : "") + rem + "m";
  }

  function cycleEffect() {
    if (effectMode === "auto") {
      autoEffectIndex = (autoEffectIndex + 1) % effectsList.length;
    } else {
      var cur = effectsList.indexOf(effectMode);
      effectMode = effectsList[(cur + 1) % effectsList.length];
    }
    effectStartedAt = effectClock;
    wordmarkCanvas.requestPaint();
  }

  function jumpStage(idx) {
    idx = Math.max(0, Math.min(CatSprites.STAGES.length - 1, idx));
    pinnedStage = idx;
    catCanvas.requestPaint();
  }

  // Main animation tick (~30 fps)
  Timer {
    id: animTimer
    interval: 33
    running: root.animate
    repeat: true
    onTriggered: {
      var dt = 0.033;
      if (!root.paused) {
        root.elapsedSeconds += dt;
      }
      root.effectClock += dt;
      root.breathPhase += dt * 1.4;
      if (root.milestoneFlash > 0) {
        root.milestoneFlash = Math.max(0, root.milestoneFlash - dt * 1.1);
      }

      // Auto-cycle ttfx-style effect every 11 seconds
      if (root.effectMode === "auto" && (root.effectClock - root.effectStartedAt) >= 11.0) {
        root.autoEffectIndex = (root.autoEffectIndex + 1) % root.effectsList.length;
        root.effectStartedAt = root.effectClock;
      }

      // Calm blink + tail wag cadence: mostly frame 0, brief blink/sway to frame 1
      var cycle = root.effectClock % 4.6;
      var nextFrame = (cycle > 4.25 || (cycle > 1.8 && cycle < 2.35 && root.stageIndex >= 5)) ? 1 : 0;
      if (nextFrame !== root.catFrame) {
        root.catFrame = nextFrame;
        catCanvas.requestPaint();
      } else if (root.stageIndex === 6 || root.milestoneFlash > 0) {
        // Ancient spirit motes & stage-up sparkles gently shimmer
        catCanvas.requestPaint();
      }

      wordmarkCanvas.requestPaint();
    }
  }

  Column {
    id: centerStack
    anchors.centerIn: parent
    spacing: Math.max(18, Math.round(root.height * 0.035))

    // 1. Omarchy-style "catlock" block-art wordmark with ttfx-inspired effects
    Canvas {
      id: wordmarkCanvas
      readonly property var lines: CatSprites.WORDMARK
      readonly property int cols: lines[0].length
      readonly property int rows: lines.length
      readonly property real cellW: Math.max(4, Math.floor(Math.min(root.width * 0.74 / cols, root.height * 0.22 / (rows * 2.0))))
      readonly property real cellH: Math.round(cellW * 2.05)

      width: cols * cellW
      height: rows * cellH
      anchors.horizontalCenter: parent.horizontalCenter

      onWidthChanged: requestPaint()
      onHeightChanged: requestPaint()
      Component.onCompleted: requestPaint()

      onPaint: {
        var ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);

        var cw = cellW;
        var ch = cellH;
        var t = root.effectClock;
        var localT = t - root.effectStartedAt;
        var eff = root.activeEffect;

        var cFg = root.theme.foreground;
        var cBright = root.theme.brightFg;
        var cAccent = root.theme.accent;
        var cCyan = root.theme.cyan;
        var cYellow = root.theme.yellow;
        var cMagenta = root.theme.magenta;
        var cGreen = root.theme.brightGreen;
        var cMuted = root.theme.muted;

        var scrambleGlyphs = ["░", "▒", "▓", "▄", "▀", "·"];

        for (var r = 0; r < rows; r++) {
          var line = lines[r];
          for (var c = 0; c < cols; c++) {
            var glyph = line.charAt(c);
            if (glyph === " ") continue;

            var nx = c / cols;
            var ny = r / rows;
            var cellColor = cFg;
            var drawGlyph = glyph;
            var alpha = 1.0;

            if (eff === "beams") {
              // Sweeping diagonal + vertical light beams like ttfx beams
              var beam1 = ((nx * 0.85 + ny * 0.35) - ((t * 0.38) % 1.8) + 0.35);
              var d1 = Math.abs(beam1);
              var beam2 = ((1.0 - nx) * 0.75 + ny * 0.25) - (((t + 2.2) * 0.28) % 1.8) + 0.35;
              var d2 = Math.abs(beam2);
              var glow = Math.max(0, 1.0 - Math.min(d1, d2) * 9.0);
              if (glow > 0.65) {
                cellColor = root.mixColor(cAccent, cBright, (glow - 0.65) / 0.35);
              } else if (glow > 0.05) {
                cellColor = root.mixColor(cFg, cCyan, glow / 0.65);
              } else {
                cellColor = root.mixColor(cFg, cAccent, 0.12 + 0.08 * Math.sin(t * 0.9 + nx * 4.0));
              }
            } else if (eff === "waves") {
              // Smooth Omarchy palette wave rolling across letters
              var w = 0.5 + 0.5 * Math.sin(nx * 6.5 - t * 2.1 + ny * 1.4);
              var w2 = 0.5 + 0.5 * Math.cos(nx * 3.8 + t * 1.3);
              if (w > 0.66) {
                cellColor = root.mixColor(cAccent, cCyan, (w - 0.66) / 0.34);
              } else if (w > 0.33) {
                cellColor = root.mixColor(cFg, cAccent, (w - 0.33) / 0.33);
              } else {
                cellColor = root.mixColor(cYellow, cFg, w / 0.33);
              }
              cellColor = root.mixColor(cellColor, cBright, w2 * 0.22);
            } else if (eff === "rain") {
              // Gentle matrix/rain glints settling into the wordmark
              var colSeed = root.hash01(c, 13.7);
              var dropY = ((t * (0.65 + colSeed * 0.55) + colSeed * 4.0) % 2.4) - 0.4;
              var dist = ny - dropY;
              if (localT < 1.3) {
                var revealY = localT * 1.15 - colSeed * 0.35;
                if (ny > revealY) continue;
                if (ny > revealY - 0.16) {
                  drawGlyph = scrambleGlyphs[Math.floor((c + r + t * 18) % 3)];
                  cellColor = cGreen;
                }
              }
              if (dist >= -0.22 && dist <= 0.06) {
                var head = 1.0 - Math.abs(dist) / 0.22;
                cellColor = root.mixColor(cAccent, cBright, head);
              } else {
                cellColor = root.mixColor(cFg, cGreen, 0.14 * Math.sin(t + colSeed * 6.28) + 0.14);
              }
            } else if (eff === "decrypt") {
              // Subtle decrypt wave sweeping left-to-right
              var waveX = (t * 0.32) % 1.6 - 0.25;
              var band = Math.abs(nx - waveX);
              var cellRand = root.hash01(c, r);
              if (localT < 1.4) {
                var threshold = localT / 1.35;
                if (cellRand > threshold) {
                  drawGlyph = scrambleGlyphs[Math.floor((t * 14 + c + r) % scrambleGlyphs.length)];
                  cellColor = root.mixColor(cMuted, cAccent, 0.7);
                } else if (cellRand > threshold - 0.12) {
                  cellColor = cBright;
                }
              } else if (band < 0.075 && cellRand > 0.35) {
                drawGlyph = scrambleGlyphs[Math.floor((t * 16 + c * 3 + r) % 4)];
                cellColor = root.mixColor(cAccent, cCyan, 0.6);
              } else if (band < 0.16) {
                cellColor = root.mixColor(cFg, cCyan, 1.0 - band / 0.16);
              }
            } else {
              // colorshift: calm ambient gradient drift
              var s = 0.5 + 0.5 * Math.sin((nx * 2.6 + ny * 1.4) - t * 0.9);
              var s2 = 0.5 + 0.5 * Math.cos((nx * 1.8 - ny * 1.2) + t * 0.6);
              var baseMix = root.mixColor(cFg, cAccent, s * 0.65);
              cellColor = root.mixColor(baseMix, cMagenta, s2 * 0.28);
            }

            ctx.globalAlpha = alpha;
            ctx.fillStyle = cellColor;

            var px = c * cw;
            var py = r * ch;
            if (drawGlyph === "█") {
              ctx.fillRect(px, py, Math.ceil(cw), Math.ceil(ch));
            } else if (drawGlyph === "▀") {
              ctx.fillRect(px, py, Math.ceil(cw), Math.ceil(ch * 0.52));
            } else if (drawGlyph === "▄") {
              var half = Math.floor(ch * 0.5);
              ctx.fillRect(px, py + half, Math.ceil(cw), Math.ceil(ch - half));
            } else {
              ctx.font = Math.max(8, Math.round(ch * 0.88)) + "px '" + root.monoFont + "', monospace";
              ctx.textBaseline = "top";
              ctx.fillText(drawGlyph, px, py);
            }
          }
        }
        ctx.globalAlpha = 1.0;
      }
    }

    // 2. Small Pixely Aging Cat (crisp integer-pixel grid)
    Item {
      id: catStageBox
      readonly property int gridW: 28
      readonly property int gridH: 24
      readonly property int pxSize: Math.max(4, Math.floor(Math.min(root.width * 0.24 / gridW, root.height * 0.26 / gridH)))
      width: gridW * pxSize
      height: gridH * pxSize
      anchors.horizontalCenter: parent.horizontalCenter

      Canvas {
        id: catCanvas
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        Component.onCompleted: requestPaint()

        onPaint: {
          var ctx = getContext("2d");
          ctx.clearRect(0, 0, width, height);

          var st = root.currentStage;
          var frame = st.frames[root.catFrame % st.frames.length];
          var ps = catStageBox.pxSize;
          var th = root.theme;

          // Coat ages gracefully from warm theme color -> silver-gray -> ethereal ancient sage
          var fur = th.foreground;
          var shade = th.darkFg;
          var hilight = th.brightFg;
          var eye = th.cyan;
          var innerEar = th.brightRed;
          var whiskers = th.lightFg;
          var beardLight = Qt.rgba(0.94, 0.92, 0.88, 1.0);
          var beardDark = Qt.rgba(0.62, 0.60, 0.56, 1.0);
          var gold = th.yellow;
          var aura = th.cyan;

          if (st.id === "elder") {
            fur = root.mixColor(th.foreground, Qt.rgba(0.78, 0.76, 0.72, 1), 0.55);
            shade = root.mixColor(th.darkFg, Qt.rgba(0.50, 0.48, 0.45, 1), 0.55);
            whiskers = beardLight;
          } else if (st.id === "legendary") {
            fur = root.mixColor(th.foreground, Qt.rgba(0.72, 0.71, 0.68, 1), 0.80);
            shade = root.mixColor(th.muted, Qt.rgba(0.42, 0.41, 0.39, 1), 0.75);
            hilight = beardLight;
            whiskers = beardLight;
          } else if (st.id === "ancient") {
            fur = root.mixColor(th.cyan, Qt.rgba(0.68, 0.75, 0.74, 1), 0.72);
            shade = root.mixColor(th.accent, Qt.rgba(0.35, 0.44, 0.43, 1), 0.70);
            hilight = Qt.rgba(0.88, 0.96, 0.94, 1);
            whiskers = hilight;
            eye = th.brightFg;
            var pulse = 0.65 + 0.35 * Math.sin(root.effectClock * 2.2);
            aura = Qt.rgba(th.cyan.r, th.cyan.g, th.cyan.b, pulse);
          }

          var palette = {
            "#": fur,
            "s": shade,
            "h": hilight,
            "i": innerEar,
            "e": eye,
            "p": th.darkerBg,
            "w": whiskers,
            "b": beardLight,
            "d": beardDark,
            "g": gold,
            "a": aura
          };

          // Subtle 1px breathing drift for ancient/legendary halo or body
          var bobY = (root.stageIndex === 6) ? Math.round(Math.sin(root.breathPhase) * 0.6) : 0;

          for (var y = 0; y < frame.length; y++) {
            var row = frame[y];
            for (var x = 0; x < row.length; x++) {
              var ch = row.charAt(x);
              if (ch === ".") continue;
              var col = palette[ch];
              if (!col) continue;
              // Gently float spirit motes ('a') in ancient stage
              var dy = (ch === "a" && y < 14) ? bobY : 0;
              ctx.fillStyle = col;
              ctx.fillRect(x * ps, y * ps + dy, ps, ps);
            }
          }

          // Milestone sparkle ring when aging up to a new stage
          if (root.milestoneFlash > 0.02) {
            ctx.globalAlpha = root.milestoneFlash * 0.85;
            ctx.fillStyle = th.yellow;
            var sparks = [[3,6],[24,6],[2,15],[25,15],[8,2],[19,2],[13,0]];
            for (var k = 0; k < sparks.length; k++) {
              var sx = sparks[k][0] * ps;
              var sy = (sparks[k][1] - Math.round((1.0 - root.milestoneFlash) * 2)) * ps;
              ctx.fillRect(sx, sy, ps, ps);
            }
            ctx.globalAlpha = 1.0;
          }
        }
      }
    }

    // 3. Minimal Omarchy-style Life Stage & Age Indicator
    Column {
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: 8

      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.currentStage.title.toLowerCase() + "  ·  " + root.formatAge(root.effectiveMinutes)
        textFormat: Text.PlainText
        color: root.theme.foreground
        opacity: 0.82
        font.family: root.monoFont
        font.pixelSize: Math.max(12, Math.round(root.height * 0.017))
        font.letterSpacing: 1.2
      }

      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.currentStage.subtitle
        textFormat: Text.PlainText
        color: root.theme.lightFg
        opacity: 0.48
        font.family: root.monoFont
        font.pixelSize: Math.max(10, Math.round(root.height * 0.013))
      }

      // 7 crisp pixel pips showing progress through the cat's life
      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 6
        topPadding: 4
        Repeater {
          model: CatSprites.STAGES.length
          delegate: Rectangle {
            required property int index
            width: index === root.stageIndex ? 14 : 6
            height: 6
            radius: 0
            color: index <= root.stageIndex ? root.theme.accent : root.theme.muted
            opacity: index === root.stageIndex ? 0.95 : (index < root.stageIndex ? 0.55 : 0.3)
            Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
          }
        }
      }
    }
  }

  // Subtle corner status / demo hint
  Text {
    anchors.left: parent.left
    anchors.bottom: parent.bottom
    anchors.margins: 22
    text: root.statusLabel
    textFormat: Text.PlainText
    color: root.theme.muted
    opacity: 0.72
    font.family: root.monoFont
    font.pixelSize: 11
  }

  Text {
    visible: root.interactive || root.demoMode
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.margins: 22
    text: "[1-7] stage  ·  [e] effect (" + root.activeEffect + ")  ·  [space] " + (root.paused ? "resume" : "pause") + "  ·  [esc] quit"
    textFormat: Text.PlainText
    color: root.theme.muted
    opacity: 0.78
    font.family: root.monoFont
    font.pixelSize: 11
  }
}
