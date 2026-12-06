import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.Commons
import qs.Commons as Commons
import qs.Ui

CursorSurface {
  id: root

  property var panel: null
  property string moduleDir: ""
  readonly property string moduleId: "so.omacenter.battery"

  readonly property var batteryDevice: UPower.displayDevice
  readonly property int batteryPercent: batteryDevice && batteryDevice.ready && isFinite(batteryDevice.percentage)
    ? Math.max(0, Math.min(100, Math.round(batteryDevice.percentage * 100))) : 100
  readonly property bool isCharging: batteryDevice && batteryDevice.ready
    ? (batteryDevice.state === UPowerDeviceState.Charging || batteryDevice.state === UPowerDeviceState.FullyCharged) : false
  property string activeProfile: "balanced"

  readonly property string batteryIcon: {
    if (root.isCharging) return "󰂄"
    if (root.batteryPercent >= 80) return "󰁹"
    if (root.batteryPercent >= 40) return "󰁽"
    return "󰁺"
  }

  readonly property string formattedProfile: {
    if (root.activeProfile === "performance") return "Performance"
    if (root.activeProfile === "power-saver") return "Power Saver"
    return "Balanced"
  }

  function updateProfile(raw) {
    var lines = String(raw || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
      var parts = lines[i].trim().split("\t")
      if (parts.length > 1 && parts[1] === "1") {
        root.activeProfile = parts[0]
        return
      }
    }
  }

  Process {
    id: profProc
    command: ["omarchy-powerprofiles-list", "--active-state"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.updateProfile(text)
    }
  }

  Timer {
    interval: 5000
    running: root.panel ? root.panel.opened : false
    repeat: true
    triggeredOnStart: true
    onTriggered: {
      if (!profProc.running) profProc.running = true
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
      if (root.panel) root.panel.expandModule(root.moduleId, "Battery & Power")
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
      color: Util.alpha(root.panel ? root.panel.fg : Commons.Color.foreground, root.isCharging ? 0.18 : 0.13)

      Text {
        textFormat: Text.PlainText
        anchors.centerIn: parent
        text: root.batteryIcon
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
        text: root.batteryPercent + "%" + (root.isCharging ? " Charging" : "")
        color: root.panel ? root.panel.fg : Commons.Color.foreground
        font.family: root.panel && root.panel.bar ? root.panel.bar.fontFamily : Style.font.family
        font.pixelSize: Style.font.body
        font.bold: true
        elide: Text.ElideRight
        width: parent.width
      }

      Text {
        textFormat: Text.PlainText
        text: root.formattedProfile
        color: Qt.darker(root.panel ? root.panel.fg : Commons.Color.foreground, 1.4)
        font.family: root.panel && root.panel.bar ? root.panel.bar.fontFamily : Style.font.family
        font.pixelSize: Style.font.caption
        elide: Text.ElideRight
        width: parent.width
      }
    }
  }
}
