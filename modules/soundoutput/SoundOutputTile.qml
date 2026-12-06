import QtQuick
import Quickshell.Services.Pipewire
import qs.Commons
import qs.Commons as Commons
import qs.Ui

CursorSurface {
  id: root

  property var panel: null
  property string moduleDir: ""
  readonly property string moduleId: "so.omacenter.soundoutput"

  readonly property var defaultSink: Pipewire.defaultAudioSink
  readonly property string sinkName: defaultSink ? (defaultSink.description || defaultSink.name || "Audio Device") : "No Device"

  hasCursor: false
  radius: Style.space(14)
  color: Util.alpha(panel ? panel.fg : Commons.Color.foreground, mouseArea.containsMouse ? 0.12 : 0.055)
  border.width: mouseArea.containsMouse ? Math.max(1, Style.normalBorderWidth) : 0
  border.color: Util.alpha(panel ? panel.fg : Commons.Color.foreground, 0.4)
  Behavior on color { ColorAnimation { duration: Style.duration(120) } }

  MouseArea {
    id: mouseArea
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: {
      if (root.panel) root.panel.expandModule(root.moduleId, "Sound Output")
    }
  }

  Column {
    anchors.centerIn: parent
    spacing: Style.space(3)

    Rectangle {
      width: Style.space(34)
      height: width
      radius: width / 2
      anchors.horizontalCenter: parent.horizontalCenter
      color: Util.alpha(root.panel ? root.panel.fg : Commons.Color.foreground, 0.18)

      Text {
        textFormat: Text.PlainText
        anchors.centerIn: parent
        text: "󰓃"
        color: root.panel ? root.panel.fg : Commons.Color.foreground
        font.family: root.panel && root.panel.bar ? root.panel.bar.fontFamily : Style.font.family
        font.pixelSize: Style.font.icon
      }
    }

    Text {
      textFormat: Text.PlainText
      anchors.horizontalCenter: parent.horizontalCenter
      text: root.sinkName
      color: Qt.darker(root.panel ? root.panel.fg : Commons.Color.foreground, 1.4)
      font.family: root.panel && root.panel.bar ? root.panel.bar.fontFamily : Style.font.family
      font.pixelSize: Style.font.caption
      font.bold: true
      elide: Text.ElideRight
      width: root.width - Style.space(8)
      horizontalAlignment: Text.AlignHCenter
    }
  }
}
