// ThemeLoader.qml — Parses Omarchy's colors.toml text into a clean palette object.
import QtQuick

QtObject {
  id: loader

  property string rawToml: ""

  // Sensible fallback (Omarchy dark palette) if no theme file is available.
  property color background: "#140c08"
  property color bg: "#2c1a12"
  property color darkerBg: "#0b0705"
  property color foreground: "#f9cd71"
  property color lightFg: "#ffef93"
  property color brightFg: "#fff4b8"
  property color darkFg: "#ce853b"
  property color muted: "#6e442a"
  property color accent: "#45b193"
  property color red: "#e75057"
  property color brightRed: "#dc7e69"
  property color yellow: "#ffa63e"
  property color orange: "#fa8601"
  property color green: "#a8bb0a"
  property color brightGreen: "#d8f960"
  property color cyan: "#8af3d1"
  property color blue: "#45b193"
  property color magenta: "#a873dc"
  property color brightMagenta: "#eda9ff"

  function parseToml(txt) {
    if (!txt || txt.length === 0) return;
    var map = {};
    var lines = txt.split(/\r?\n/);
    for (var i = 0; i < lines.length; i++) {
      var line = lines[i].trim();
      if (!line || line.charAt(0) === "#") continue;
      var m = line.match(/^([A-Za-z0-9_]+)\s*=\s*"([^"]+)"/);
      if (m) map[m[1]] = m[2];
    }
    function pick(keys, fallback) {
      for (var k = 0; k < keys.length; k++) {
        var v = map[keys[k]];
        if (v && /^#[0-9A-Fa-f]{6,8}$/.test(v)) return v;
      }
      return fallback;
    }
    bg = pick(["bg", "background", "color0"], "#2c1a12");
    background = pick(["darker_bg", "dark_bg", "background", "bg"], "#140c08");
    darkerBg = Qt.darker(pick(["darker_bg", "dark_bg", "background"], "#140c08"), 1.6);
    foreground = pick(["foreground", "fg", "color7"], "#f9cd71");
    lightFg = pick(["light_fg", "bright_fg", "color15", "fg"], "#ffef93");
    brightFg = pick(["bright_fg", "light_fg", "color15", "fg"], "#fff4b8");
    darkFg = pick(["dark_fg", "color14", "muted"], "#ce853b");
    muted = pick(["muted", "color8", "selection"], "#6e442a");
    accent = pick(["accent", "active_border_color", "cyan", "blue"], "#45b193");
    red = pick(["red", "color1"], "#e75057");
    brightRed = pick(["bright_red", "color9", "red"], "#dc7e69");
    yellow = pick(["yellow", "bright_yellow", "color11", "color3"], "#ffa63e");
    orange = pick(["orange", "yellow", "color3"], "#fa8601");
    green = pick(["green", "color2"], "#a8bb0a");
    brightGreen = pick(["bright_green", "color10", "green"], "#d8f960");
    cyan = pick(["cyan", "bright_blue", "color12", "accent"], "#8af3d1");
    blue = pick(["blue", "accent", "color4"], "#45b193");
    magenta = pick(["magenta", "color5"], "#a873dc");
    brightMagenta = pick(["bright_magenta", "color13", "magenta"], "#eda9ff");
  }

  onRawTomlChanged: parseToml(rawToml)

  // Optional fallback load via XHR when running in qml6 with QML_XHR_ALLOW_FILE_READ=1
  function loadFromPath(path) {
    try {
      var xhr = new XMLHttpRequest();
      xhr.open("GET", "file://" + path, false);
      xhr.send();
      if ((xhr.status === 200 || xhr.status === 0) && xhr.responseText) {
        rawToml = xhr.responseText;
        return true;
      }
    } catch (e) {}
    return false;
  }
}
