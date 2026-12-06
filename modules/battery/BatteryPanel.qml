import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Item {
  id: root

  property var panel: null
  property string moduleDir: ""
  readonly property string moduleId: "so.omacenter.battery"

  implicitHeight: batteryContent.implicitHeight

  readonly property var batteryDevice: UPower.displayDevice
  readonly property int batteryPercent: batteryDevice && batteryDevice.ready && isFinite(batteryDevice.percentage)
    ? Math.max(0, Math.min(100, Math.round(batteryDevice.percentage * 100))) : 100
  readonly property bool isCharging: batteryDevice && batteryDevice.ready
    ? (batteryDevice.state === UPowerDeviceState.Charging || batteryDevice.state === UPowerDeviceState.FullyCharged) : false
  property string activeProfile: "balanced"

  readonly property var profiles: [
    { id: "performance", name: "Performance", icon: "󰓅", desc: "Maximum processing speed" },
    { id: "balanced", name: "Balanced", icon: "󰾅", desc: "Balanced power & performance" },
    { id: "power-saver", name: "Power Saver", icon: "󰌪", desc: "Preserve battery runtime" }
  ]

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

  function setPowerProfile(profId) {
    if (["performance", "balanced", "power-saver"].indexOf(profId) === -1) return
    if (actionProc.running) return
    actionProc.command = ["omarchy-powerprofiles-set", "autodetect", profId]
    actionProc.running = true
  }

  Process {
    id: profProc
    command: ["omarchy-powerprofiles-list", "--active-state"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.updateProfile(text)
    }
  }

  Process {
    id: actionProc
    onExited: refreshTimer.restart()
  }

  Timer {
    id: refreshTimer
    interval: 500
    repeat: false
    onTriggered: {
      if (!profProc.running) profProc.running = true
    }
  }

  Component.onCompleted: {
    profProc.running = true
  }

  Column {
    id: batteryContent
    width: parent.width
    spacing: Style.space(12)

    // Battery Hero Status Banner
    Rectangle {
      width: parent.width
      height: Style.space(70)
      radius: Style.space(14)
      color: Util.alpha(root.panel ? root.panel.fg : Commons.Color.foreground, 0.05)

      Row {
        anchors.fill: parent
        anchors.margins: Style.space(12)
        spacing: Style.space(12)

        Rectangle {
          width: Style.space(46)
          height: width
          radius: width / 2
          anchors.verticalCenter: parent.verticalCenter
          color: Util.alpha(root.panel ? root.panel.fg : Commons.Color.foreground, root.isCharging ? 0.18 : 0.1)

          Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent
            text: root.isCharging ? "󰂄" : (root.batteryPercent >= 80 ? "󰁹" : (root.batteryPercent >= 40 ? "󰁽" : "󰁺"))
            color: root.panel ? root.panel.fg : Commons.Color.foreground
            font.family: root.panel && root.panel.bar ? root.panel.bar.fontFamily : Style.font.family
            font.pixelSize: Style.space(24)
          }
        }

        Column {
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(2)

          Text {
            textFormat: Text.PlainText
            text: root.batteryPercent + "%"
            color: root.panel ? root.panel.fg : Commons.Color.foreground
            font.family: root.panel && root.panel.bar ? root.panel.bar.fontFamily : Style.font.family
            font.pixelSize: Style.font.title
            font.bold: true
          }

          Text {
            textFormat: Text.PlainText
            text: root.isCharging ? "Charging" : "Discharging"
            color: Qt.darker(root.panel ? root.panel.fg : Commons.Color.foreground, 1.4)
            font.family: root.panel && root.panel.bar ? root.panel.bar.fontFamily : Style.font.family
            font.pixelSize: Style.font.caption
          }
        }
      }
    }

    // Power Profiles Menu Section
    Column {
      width: parent.width
      spacing: Style.space(6)

      Text {
        textFormat: Text.PlainText
        text: "POWER PROFILES"
        color: Qt.darker(root.panel ? root.panel.fg : Commons.Color.foreground, 1.4)
        font.family: root.panel && root.panel.bar ? root.panel.bar.fontFamily : Style.font.family
        font.pixelSize: Style.font.caption
        font.bold: true
        font.letterSpacing: 1.2
      }

      Repeater {
        model: root.profiles
        delegate: Rectangle {
          required property var modelData
          readonly property bool isSelected: root.activeProfile === modelData.id
          width: parent.width
          height: Style.space(48)
          radius: Style.space(10)
          color: isSelected
            ? Util.alpha(root.panel ? root.panel.fg : Commons.Color.foreground, 0.08)
            : Util.alpha(root.panel ? root.panel.fg : Commons.Color.foreground, 0.03)

          Row {
            anchors.fill: parent
            anchors.margins: Style.space(10)
            spacing: Style.space(10)

            Text {
              textFormat: Text.PlainText
              text: modelData.icon
              color: isSelected
                ? (root.panel ? root.panel.fg : Commons.Color.foreground)
                : Util.alpha(root.panel ? root.panel.fg : Commons.Color.foreground, 0.6)
              font.family: root.panel && root.panel.bar ? root.panel.bar.fontFamily : Style.font.family
              font.pixelSize: Style.font.icon
              anchors.verticalCenter: parent.verticalCenter
            }

            Column {
              anchors.verticalCenter: parent.verticalCenter
              spacing: Style.space(2)
              width: parent.width - Style.space(40)

              Text {
                textFormat: Text.PlainText
                text: modelData.name
                color: root.panel ? root.panel.fg : Commons.Color.foreground
                font.family: root.panel && root.panel.bar ? root.panel.bar.fontFamily : Style.font.family
                font.pixelSize: Style.font.body
                font.bold: isSelected
                elide: Text.ElideRight
                width: parent.width
              }

              Text {
                textFormat: Text.PlainText
                text: modelData.desc
                color: Qt.darker(root.panel ? root.panel.fg : Commons.Color.foreground, 1.4)
                font.family: root.panel && root.panel.bar ? root.panel.bar.fontFamily : Style.font.family
                font.pixelSize: Style.font.caption
                elide: Text.ElideRight
                width: parent.width
              }
            }
          }

          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.setPowerProfile(modelData.id)
          }
        }
      }
    }
  }
}
