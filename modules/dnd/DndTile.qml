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
  readonly property string moduleId: "so.omacenter.dnd"

  property bool dndEnabled: false
  property int dndRevision: 0
  property int statusRequestRevision: 0

  function toggleDnd() {
    root.dndEnabled = !root.dndEnabled
    root.dndRevision++
    Quickshell.execDetached(["omarchy-toggle-notification-silencing"])
    refreshTimer.restart()
  }

  function updateStatus(raw) {
    var txt = String(raw || "").trim()
    if (root.statusRequestRevision !== root.dndRevision)
      return
    if (["true", "on", "1"].indexOf(txt.toLowerCase()) >= 0)
      root.dndEnabled = true
    else if (["false", "off", "0"].indexOf(txt.toLowerCase()) >= 0)
      root.dndEnabled = false
  }

  function refreshStatus() {
    if (!statusProc.running) {
      statusRequestRevision = dndRevision
      statusProc.running = true
    }
  }

  Process {
    id: statusProc
    command: ["omarchy-shell", "notifications", "isDnd"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        root.updateStatus(text)
      }
    }
  }

  Timer {
    id: refreshTimer
    interval: 350
    repeat: false
    onTriggered: root.refreshStatus()
  }

  Timer {
    interval: 2000
    running: root.panel ? root.panel.opened : false
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refreshStatus()
  }

  hasCursor: false
  radius: Style.space(14)
  color: Util.alpha(panel ? panel.fg : Commons.Color.foreground, (dndEnabled || mouseArea.containsMouse) ? 0.12 : 0.055)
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
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor
    onClicked: function(mouse) {
      if (mouse.button === Qt.LeftButton) {
        root.toggleDnd()
      } else {
        if (root.panel) root.panel.summonPanel("omarchy.notifications")
      }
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
      color: Util.alpha(root.panel ? root.panel.fg : Commons.Color.foreground, root.dndEnabled ? 0.18 : 0.13)

      Text {
        textFormat: Text.PlainText
        anchors.centerIn: parent
        text: root.dndEnabled ? "󰂛" : "󰂚"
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
        text: "Do Not Disturb"
        color: root.panel ? root.panel.fg : Commons.Color.foreground
        font.family: root.panel && root.panel.bar ? root.panel.bar.fontFamily : Style.font.family
        font.pixelSize: Style.font.body
        font.bold: true
        elide: Text.ElideRight
        width: parent.width
      }

      Text {
        textFormat: Text.PlainText
        text: root.dndEnabled ? "On" : "Off"
      color: Qt.darker(root.panel ? root.panel.fg : Commons.Color.foreground, 1.4)
        font.family: root.panel && root.panel.bar ? root.panel.bar.fontFamily : Style.font.family
        font.pixelSize: Style.font.caption
        elide: Text.ElideRight
        width: parent.width
      }
    }
  }
}
