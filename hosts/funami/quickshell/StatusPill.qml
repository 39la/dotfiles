import QtQuick

Rectangle {
  id: pill

  property string text: ""
  property color foreground: "#e0def4"
  property color background: "#2a273f"

  implicitWidth: label.implicitWidth + 16
  implicitHeight: 24
  radius: 6
  color: background

  Text {
    id: label
    anchors.centerIn: parent
    text: pill.text
    color: pill.foreground
    font.pixelSize: 11
    font.weight: Font.Medium
  }
}
