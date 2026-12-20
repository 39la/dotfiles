import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import Quickshell.WindowManager
import Quickshell.Widgets
import QtQuick

ShellRoot {
  id: shell

  readonly property color base: "#232136"
  readonly property color surface: "#2a273f"
  readonly property color overlay: "#393552"
  readonly property color subtext: "#908caa"
  readonly property color text: "#e0def4"
  readonly property color iris: "#c4a7e7"
  readonly property color foam: "#9ccfd8"
  readonly property color rose: "#eb6f92"

  property string inputMethodName: "IME"
  readonly property bool networkConnected: Networking.devices.values.some(device => device.connected)
  readonly property var currentPlayer: {
    const players = Mpris.players.values
    for (let index = 0; index < players.length; index++) {
      if (players[index].isPlaying) return players[index]
    }
    return players.length > 0 ? players[0] : null
  }

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  Process {
    id: inputMethodProcess
    command: ["fcitx5-remote", "-n"]

    stdout: StdioCollector {
      onStreamFinished: {
        const method = text.trim()
        shell.inputMethodName = method.length > 0
          ? method.replace(/^keyboard-/, "").toUpperCase()
          : "IME"
      }
    }
  }

  Timer {
    interval: 3000
    repeat: true
    running: true
    triggeredOnStart: true
    onTriggered: inputMethodProcess.running = true
  }

  Variants {
    model: Quickshell.screens

    delegate: Component {
      PanelWindow {
        id: barWindow
        required property var modelData
        screen: modelData

        anchors {
          top: true
          left: true
          right: true
        }

        implicitHeight: 36
        exclusiveZone: 36
        color: shell.base

        property var workspaceProjection: WindowManager.screenProjection(screen)

        Rectangle {
          anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
          }
          height: 1
          color: shell.overlay
        }

        Row {
          id: workspaces
          anchors {
            left: parent.left
            leftMargin: 12
            verticalCenter: parent.verticalCenter
          }
          spacing: 4

          Repeater {
            model: barWindow.workspaceProjection
              ? barWindow.workspaceProjection.windowsets
              : []

            delegate: Rectangle {
              required property var modelData
              required property int index

              visible: modelData.shouldDisplay
              implicitWidth: workspaceName.implicitWidth + 18
              implicitHeight: 24
              radius: 6
              color: modelData.active
                ? shell.iris
                : modelData.urgent
                  ? shell.surface
                  : hoverArea.containsMouse
                    ? shell.surface
                    : "transparent"

              Text {
                id: workspaceName
                anchors.centerIn: parent
                text: modelData.name.length > 0 ? modelData.name : `${index + 1}`
                color: modelData.active
                  ? shell.base
                  : modelData.urgent
                    ? shell.rose
                    : shell.text
                font.pixelSize: 12
                font.weight: modelData.active ? Font.DemiBold : Font.Normal
              }

              MouseArea {
                id: hoverArea
                anchors.fill: parent
                enabled: modelData.canActivate
                hoverEnabled: true
                onClicked: modelData.activate()
              }
            }
          }
        }

        Text {
          anchors.centerIn: parent
          text: Qt.formatDateTime(clock.date, "ddd, MMM d  HH:mm")
          color: shell.text
          font.pixelSize: 13
          font.weight: Font.Medium
        }

        Row {
          anchors {
            right: parent.right
            rightMargin: 12
            verticalCenter: parent.verticalCenter
          }
          spacing: 6

          MediaWidget {
            player: shell.currentPlayer
            background: shell.surface
            foreground: shell.text
            secondary: shell.subtext
            accent: shell.iris
          }

          StatusPill {
            text: shell.inputMethodName
            foreground: shell.inputMethodName === "MOZC" ? shell.iris : shell.subtext
            background: shell.surface
          }

          StatusPill {
            visible: Pipewire.ready && Pipewire.defaultAudioSink !== null
            text: {
              const sink = Pipewire.defaultAudioSink
              if (!sink || !sink.audio) return "VOL"
              if (sink.audio.muted) return "MUTE"
              return `VOL ${Math.round(sink.audio.volume * 100)}%`
            }
            foreground: shell.text
            background: shell.surface
          }

          StatusPill {
            text: shell.networkConnected ? "NET" : "OFF"
            foreground: shell.networkConnected ? shell.foam : shell.subtext
            background: shell.surface
          }

          StatusPill {
            visible: UPower.displayDevice
              && UPower.displayDevice.ready
              && UPower.displayDevice.isLaptopBattery
              && UPower.displayDevice.isPresent
            text: {
              const battery = UPower.displayDevice
              if (!battery) return "BAT"
              const source = UPower.onBattery ? "BAT" : "AC"
              return `${source} ${Math.round(battery.percentage)}%`
            }
            foreground: UPower.onBattery
              && UPower.displayDevice
              && UPower.displayDevice.percentage <= 15
                ? shell.rose
                : shell.subtext
            background: shell.surface
          }

          Repeater {
            model: SystemTray.items

            delegate: Item {
              required property var modelData
              implicitWidth: 20
              implicitHeight: 24

              IconImage {
                anchors.centerIn: parent
                width: 18
                height: 18
                source: modelData.icon.startsWith("/") || modelData.icon.includes(":")
                  ? modelData.icon
                  : Quickshell.iconPath(modelData.icon, "application-x-executable")
              }

              MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: function(mouse) {
                  if (mouse.button === Qt.RightButton) {
                    const position = barWindow.contentItem.mapFromItem(parent, mouse.x, mouse.y)
                    modelData.display(barWindow, Math.round(position.x), Math.round(position.y))
                  } else {
                    modelData.activate()
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
