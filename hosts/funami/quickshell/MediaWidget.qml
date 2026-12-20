import Quickshell
import Quickshell.Services.Mpris
import QtQuick

Item {
  id: widget

  property var player: null
  property color background: "#2a273f"
  property color foreground: "#e0def4"
  property color secondary: "#908caa"
  property color accent: "#c4a7e7"
  property bool expanded: false

  visible: true
  implicitWidth: Math.min(label.implicitWidth + 16, 160)
  implicitHeight: 24

  Rectangle {
    id: chip
    anchors.fill: parent
    radius: 6
    color: widget.expanded ? widget.accent : widget.background

    Text {
      id: label
      anchors {
        left: parent.left
        right: parent.right
        verticalCenter: parent.verticalCenter
        leftMargin: 8
        rightMargin: 8
      }
      text: widget.player && widget.player.trackTitle.length > 0
        ? `♪ ${widget.player.trackTitle}`
        : widget.player ? widget.player.identity : "♪ 音楽"
      color: widget.expanded ? "#232136" : widget.foreground
      font.pixelSize: 11
      font.weight: Font.Medium
      elide: Text.ElideRight
    }

    MouseArea {
      anchors.fill: parent
      onClicked: widget.expanded = !widget.expanded
    }
  }

  PopupWindow {
    id: playerPopup
    anchor.item: widget
    anchor.edges: Edges.Bottom | Edges.Right
    anchor.gravity: Edges.Bottom | Edges.Left
    implicitWidth: 320
    implicitHeight: 132
    color: "transparent"
    grabFocus: true
    visible: widget.expanded

    Rectangle {
      anchors.fill: parent
      radius: 12
      color: widget.background
      border.width: 1
      border.color: "#393552"

      Row {
        anchors {
          left: parent.left
          right: parent.right
          top: parent.top
          margins: 12
        }
        spacing: 12

        Item {
          width: 72
          height: 72

          Rectangle {
            anchors.fill: parent
            radius: 8
            color: "#393552"
          }

          Image {
            id: albumArt
            anchors.fill: parent
            source: widget.player && widget.player.trackArtUrl.length > 0
              ? widget.player.trackArtUrl
              : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: status === Image.Ready
          }

          Text {
            anchors.centerIn: parent
            text: "♪"
            color: widget.accent
            font.pixelSize: 28
            visible: albumArt.status !== Image.Ready
          }
        }

        Column {
          anchors.verticalCenter: parent.verticalCenter
          width: parent.width - 108
          spacing: 5

          Text {
            width: parent.width
            text: widget.player && widget.player.trackTitle.length > 0
              ? widget.player.trackTitle
              : "再生中の曲はありません"
            color: widget.foreground
            font.pixelSize: 14
            font.weight: Font.DemiBold
            elide: Text.ElideRight
          }

          Text {
            width: parent.width
            text: widget.player && widget.player.trackArtist.length > 0
              ? widget.player.trackArtist
              : widget.player
                ? widget.player.identity
                : "MPRIS対応プレイヤーを開くと表示します"
            color: widget.secondary
            font.pixelSize: 12
            elide: Text.ElideRight
          }

          Text {
            width: parent.width
            text: widget.player && widget.player.trackAlbum.length > 0
              ? widget.player.trackAlbum
              : ""
            color: widget.secondary
            font.pixelSize: 11
            elide: Text.ElideRight
          }
        }
      }

      Row {
        anchors {
          horizontalCenter: parent.horizontalCenter
          bottom: parent.bottom
          bottomMargin: 10
        }
        spacing: 28

        Text {
          text: "⏮"
          color: widget.player && widget.player.canGoPrevious ? widget.foreground : widget.secondary
          font.pixelSize: 17

          MouseArea {
            anchors.fill: parent
            anchors.margins: -8
            enabled: widget.player && widget.player.canGoPrevious
            onClicked: widget.player.previous()
          }
        }

        Text {
          text: widget.player && widget.player.isPlaying ? "⏸" : "▶"
          color: widget.player && widget.player.canTogglePlaying ? widget.accent : widget.secondary
          font.pixelSize: 18

          MouseArea {
            anchors.fill: parent
            anchors.margins: -8
            enabled: widget.player && widget.player.canTogglePlaying
            onClicked: widget.player.togglePlaying()
          }
        }

        Text {
          text: "⏭"
          color: widget.player && widget.player.canGoNext ? widget.foreground : widget.secondary
          font.pixelSize: 17

          MouseArea {
            anchors.fill: parent
            anchors.margins: -8
            enabled: widget.player && widget.player.canGoNext
            onClicked: widget.player.next()
          }
        }
      }
    }
  }
}
