import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

CursorSurface {
  id: root

  property var panel: null
  property string moduleDir: ""
  readonly property string moduleId: "so.omacenter.theme"

  property string currentTheme: "Omarchy"
  property string pendingThemeName: ""

  function sanitizeThemeName(raw) {
    var s = String(raw || "").trim()
    if (s.length === 0 || s.length > 64) return ""
    if (s.indexOf("..") !== -1 || s.indexOf("/") !== -1 || s.indexOf("\\") !== -1) return ""
    return /^[A-Za-z0-9._ -]+$/.test(s) ? s : ""
  }

  function updateTheme(raw) {
    var t = sanitizeThemeName(raw)
    if (t) root.currentTheme = t
  }

  function applyThemeChoice(raw) {
    var choice = String(raw || "").trim()
    if (!choice) return
    var baseName = choice.split("/").pop()
    var themeName = sanitizeThemeName(baseName.split(".")[0])
    if (themeName) {
      root.pendingThemeName = themeName
      setThemeProc.running = true
    }
  }

  // Background process to check active theme name
  Process {
    id: themeProc
    command: ["omarchy-theme-current"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var result = String(text || "").trim()
        root.updateTheme(result || "Omarchy")
      }
    }
  }

  // Get theme choice from switcher
  Process {
    id: getThemeChoiceProc
    command: ["omarchy-theme-switcher"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.applyThemeChoice(text)
    }
  }

  // Set the selected theme
  Process {
    id: setThemeProc
    command: ["omarchy-theme-set", root.pendingThemeName]
    stdout: StdioCollector { waitForEnd: true }
  }

  Timer {
    interval: 4000
    running: root.panel ? root.panel.opened : false
    repeat: true
    triggeredOnStart: true
    onTriggered: {
      if (!themeProc.running) themeProc.running = true
    }
  }

  hasCursor: false
  radius: Style.space(14)
  color: Util.alpha(panel ? panel.fg : Commons.Color.foreground, mouseArea.containsMouse ? 0.12 : 0.055)
  border.width: mouseArea.containsMouse ? Math.max(1, Style.normalBorderWidth) : 0
  border.color: Util.alpha(panel ? panel.fg : Commons.Color.foreground, 0.4)
  Behavior on color { ColorAnimation { duration: Style.duration(120) } }
  scale: mouseArea.pressed ? 0.97 : 1.0
  Behavior on scale { NumberAnimation { duration: Style.duration(140); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
  implicitHeight: Style.space(58)

  MouseArea {
    id: mouseArea
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: {
      if (root.panel && typeof root.panel.close === "function") {
        root.panel.close()
      }
      getThemeChoiceProc.running = true
    }
  }

  Row {
    anchors.fill: parent
    anchors.margins: Style.space(10)
    spacing: Style.space(10)

    Rectangle {
      width: Style.space(34)
      height: width
      radius: width / 2
      anchors.verticalCenter: parent.verticalCenter
      color: Util.alpha(root.panel ? root.panel.fg : Commons.Color.foreground, 0.13)

      Text {
        textFormat: Text.PlainText
        anchors.centerIn: parent
        text: "󰔎"
        color: root.panel ? root.panel.fg : Commons.Color.foreground
        font.family: root.panel && root.panel.bar ? root.panel.bar.fontFamily : Style.font.family
        font.pixelSize: Style.font.icon
      }
    }

    Column {
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(2)
      width: parent.width - Style.space(54)

      Text {
        textFormat: Text.PlainText
        text: "Theme"
        color: root.panel ? root.panel.fg : Commons.Color.foreground
        font.family: root.panel && root.panel.bar ? root.panel.bar.fontFamily : Style.font.family
        font.pixelSize: Style.font.body
        font.bold: true
        elide: Text.ElideRight
        width: parent.width
      }

      Text {
        textFormat: Text.PlainText
        text: root.currentTheme
        color: Qt.darker(root.panel ? root.panel.fg : Commons.Color.foreground, 1.4)
        font.family: root.panel && root.panel.bar ? root.panel.bar.fontFamily : Style.font.family
        font.pixelSize: Style.font.caption
        elide: Text.ElideRight
        width: parent.width
      }
    }
  }
}
