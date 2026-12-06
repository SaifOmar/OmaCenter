import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: host

  property var panel: null
  property string moduleId: ""
  property string moduleName: ""
  property string moduleDir: ""
  property string entry: ""
  property string expandedEntry: ""
  property bool expandable: false
  property var moduleConfig: ({})

  readonly property bool isExpanded: panel && panel.expandedModuleId !== "" && panel.expandedModuleId === moduleId

  property string _resolvedExpandedSource: ""

  onIsExpandedChanged: {
    if (isExpanded && host.expandedEntry) {
      _resolvedExpandedSource = host.moduleDir + "/" + host.expandedEntry
    }
  }

  implicitHeight: isExpanded
    ? expandedColumn.height
    : (collapsedLoader.item ? collapsedLoader.item.implicitHeight : 0)
  height: implicitHeight

  visible: moduleId !== ""

  // Collapsed view — load the entry QML (kept alive for instant collapse)
  Loader {
    id: collapsedLoader
    anchors.fill: parent
    visible: !host.isExpanded
    source: host.entry ? host.moduleDir + "/" + host.entry : ""

    onLoaded: {
      item.panel = host.panel
      item.moduleDir = host.moduleDir
      if (item.moduleConfig !== undefined) item.moduleConfig = host.moduleConfig
    }
  }

  // Expanded view — back header + expanded content
  Column {
    id: expandedColumn
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    spacing: Style.space(10)
    height: Math.max(headerRow.implicitHeight + expandedLoader.height + spacing, 0)
    visible: host.isExpanded

    // Back button header
    Row {
      id: headerRow
      width: parent.width
      spacing: Style.space(8)
      z: 5

      Text {
        textFormat: Text.PlainText
        id: backText
        text: (Commons.I18n.rightToLeft ? "\u2192 " : "\u2190 ") + host.moduleName
        color: backMouse.containsMouse
          ? (host.panel ? host.panel.fg : Commons.Color.foreground)
          : Util.alpha(host.panel ? host.panel.fg : Commons.Color.foreground, 0.88)
        font.family: host.panel && host.panel.bar ? host.panel.bar.fontFamily : Style.font.family
        font.pixelSize: Style.font.title
        font.bold: true
        scale: backMouse.pressed ? 0.96 : 1.0
        z: 10

        Behavior on scale {
          NumberAnimation {
            duration: Style.duration(140)
            easing.type: Easing.Bezier
            easing.bezierCurve: Style.easeOut
          }
        }

        Behavior on color {
          ColorAnimation {
            duration: Style.duration(140)
            easing.type: Easing.OutCubic
          }
        }

        MouseArea {
          id: backMouse
          anchors.fill: parent
          anchors.margins: -Style.space(6)
          cursorShape: Qt.PointingHandCursor
          hoverEnabled: true
          z: 10
          onClicked: {
            if (host.panel) host.panel.collapseExpanded()
          }
        }
      }

      Item {
        width: parent.width - backText.implicitWidth - parent.spacing
        height: 1
      }
    }

    // Expanded content
    Loader {
      id: expandedLoader
      width: parent.width
      height: item ? item.implicitHeight : 0
      source: _resolvedExpandedSource
      opacity: status === Loader.Ready ? 1 : 0

      Behavior on opacity {
        NumberAnimation {
          duration: Style.duration(160)
          easing.type: Easing.OutCubic
        }
      }

      onLoaded: {
        item.panel = host.panel
        item.moduleDir = host.moduleDir
        if (item.moduleConfig !== undefined) item.moduleConfig = host.moduleConfig
      }
    }
  }
}
