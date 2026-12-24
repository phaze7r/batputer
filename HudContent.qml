import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Storage.js" as Storage

Item {
  id: hud

  property var panelRoot: null
  property var strings: null

  function tr(key, fallback) {
    return (hud.strings && typeof hud.strings.t === "function") ? hud.strings.t(key, fallback) : (fallback || key)
  }

  function trn(key, count, fallback) {
    return (hud.strings && typeof hud.strings.tn === "function") ? hud.strings.tn(key, count, fallback) : (fallback || key)
  }

  function fmtNum(val) {
    return Commons.I18n.formatNumber(val)
  }

  function setNoteText(val) {
    if (noteArea) noteArea.text = val
  }

  function getNoteText() {
    return noteArea ? noteArea.text : ""
  }

  readonly property var hw: (panelRoot && panelRoot.hostWidget) ? panelRoot.hostWidget : null
  readonly property string callSign: panelRoot ? panelRoot.callSign : "Batman"
  readonly property int currentTab: panelRoot ? panelRoot.currentTab : 0
  readonly property int sessionsCompleted: hw ? hw.sessionsCompleted : 0
  readonly property int streakDays: hw ? hw.streakDays : 1
  readonly property bool timerRunning: hw ? hw.timerRunning : false
  readonly property int timeRemaining: hw ? hw.timeRemaining : 25 * 60
  readonly property int totalDuration: hw ? hw.totalDuration : 25 * 60
  readonly property int timerMode: hw ? hw.timerMode : 0
  readonly property bool batSignalActive: hw ? hw.batSignalActive : false
  readonly property var activeObjective: panelRoot ? panelRoot.activeObjective : null

  focus: true
  Keys.onPressed: function(event) {
    var typing = missionInput.activeFocus || noteArea.activeFocus || alfredInput.activeFocus
    if (typing) return
    if (event.modifiers & Qt.AltModifier) {
      if (event.key === Qt.Key_1 && panelRoot) { panelRoot.currentTab = 0; event.accepted = true }
      else if (event.key === Qt.Key_2 && panelRoot) { panelRoot.currentTab = 1; event.accepted = true }
      else if (event.key === Qt.Key_3 && panelRoot) { panelRoot.currentTab = 2; event.accepted = true }
      else if (event.key === Qt.Key_4 && panelRoot) { panelRoot.currentTab = 3; event.accepted = true }
      else if (event.key === Qt.Key_5 && panelRoot) { panelRoot.currentTab = 4; event.accepted = true }
    } else if (event.key === Qt.Key_Space && hud.currentTab === 0 && hw) {
      hw.toggleTimer()
      event.accepted = true
    }
  }

  ColumnLayout {
    anchors.fill: parent
    anchors.margins: Style.space(14)
    spacing: Style.space(10)

    // ── Detective Batcave Header ────────────────────────────────────────────
    RowLayout {
      Layout.fillWidth: true
      spacing: Style.space(10)

      Rectangle {
        width: Style.space(44)
        height: Style.space(44)
        radius: Style.space(6)
        color: Commons.Color.background
        border.color: Commons.Color.accent
        border.width: 1.5

        BatmanMaskIcon {
          anchors.centerIn: parent
          iconSize: Style.space(30)
          maskColor: Commons.Color.foreground
          active: true
          pulsing: hud.timerRunning
          batSignalActive: hud.batSignalActive
        }
      }

      ColumnLayout {
        spacing: 2

        RowLayout {
          spacing: Style.space(6)

          Text {
            textFormat: Text.PlainText
            text: hud.tr("header.title", "BATPUTER")
            font.family: Style.font.family
            font.pixelSize: Style.font.heading
            font.bold: true
            font.letterSpacing: 2
            color: Commons.Color.accent
          }

          Rectangle {
            height: Style.space(18)
            implicitWidth: badgeText.implicitWidth + Style.space(14)
            radius: Style.space(4)
            color: Commons.Color.background
            border.color: "#30d158"
            border.width: 1

            RowLayout {
              anchors.centerIn: parent
              spacing: 4
              Rectangle { width: 6; height: 6; radius: 3; color: "#30d158" }
              Text {
                id: badgeText
                textFormat: Text.PlainText
                text: hud.tr("header.badge", "BATCAVE v4.0")
                font.family: Style.font.family
                font.pixelSize: 9
                font.bold: true
                color: "#30d158"
              }
            }
          }

          // Callsign pill badge
          Rectangle {
            height: Style.space(18)
            implicitWidth: callSignTxt.implicitWidth + Style.space(12)
            radius: Style.space(4)
            color: Commons.Color.background
            border.color: Commons.Color.accent
            border.width: 1

            Text {
              id: callSignTxt
              textFormat: Text.PlainText
              anchors.centerIn: parent
              text: "🦇 " + hud.callSign
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
              font.bold: true
              color: Commons.Color.accent
            }
          }

          // Streak Badge
          Rectangle {
            height: Style.space(18)
            implicitWidth: streakTxt.implicitWidth + Style.space(10)
            radius: Style.space(4)
            color: Commons.Color.background
            border.color: "#ff9500"
            border.width: 1

            Text {
              id: streakTxt
              textFormat: Text.PlainText
              anchors.centerIn: parent
              text: "🔥 " + hud.trn("header.streak", hud.streakDays, "%1d Streak").arg(hud.fmtNum(hud.streakDays))
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
              font.bold: true
              color: "#ff9500"
            }
          }
        }

        Text {
          textFormat: Text.PlainText
          text: hud.timerRunning
            ? "⚡ " + hud.tr("header.surveillanceActive", "SURVEILLANCE ACTIVE — %1").arg(Storage.formatTime(hud.timeRemaining))
            : hud.tr(Storage.getDetectiveRankKey(hud.sessionsCompleted), Storage.getDetectiveRank(hud.sessionsCompleted)) + "  //  " + hud.callSign
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
          font.bold: true
          color: hud.timerRunning ? Commons.Color.accent : Commons.Color.foreground
        }
      }

      Item { Layout.fillWidth: true }
    }

    // ── High-Contrast Batcave Telemetry HUD (CPU, RAM, DISK, NET) ───────────
    Rectangle {
      Layout.fillWidth: true
      height: Style.space(28)
      radius: Style.space(4)
      color: Commons.Color.background
      border.color: Commons.Color.muted
      border.width: 1

      RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Style.space(8)
        anchors.rightMargin: Style.space(8)
        spacing: Style.space(8)

        RowLayout {
          spacing: 3
          Text { textFormat: Text.PlainText; text: hud.tr("telemetry.cpu", "CPU"); font.family: Style.font.family; font.pixelSize: 10; font.bold: true; color: Commons.Color.muted }
          Text { textFormat: Text.PlainText; text: panelRoot ? panelRoot.cpuLoad : "0.0"; font.family: Style.font.family; font.pixelSize: 11; font.bold: true; color: Commons.Color.accent }
        }

        RowLayout {
          spacing: 3
          Text { textFormat: Text.PlainText; text: hud.tr("telemetry.ram", "RAM"); font.family: Style.font.family; font.pixelSize: 10; font.bold: true; color: Commons.Color.muted }
          Text { textFormat: Text.PlainText; text: panelRoot ? panelRoot.memUsage : "0%"; font.family: Style.font.family; font.pixelSize: 11; font.bold: true; color: Commons.Color.foreground }
        }

        RowLayout {
          spacing: 3
          Text { textFormat: Text.PlainText; text: hud.tr("telemetry.disk", "DISK"); font.family: Style.font.family; font.pixelSize: 10; font.bold: true; color: Commons.Color.muted }
          Text { textFormat: Text.PlainText; text: panelRoot ? panelRoot.diskUsage : "--"; font.family: Style.font.family; font.pixelSize: 11; font.bold: true; color: Commons.Color.foreground }
        }

        RowLayout {
          spacing: 3
          Text { textFormat: Text.PlainText; text: hud.tr("telemetry.net", "NET"); font.family: Style.font.family; font.pixelSize: 10; font.bold: true; color: Commons.Color.muted }
          Text { textFormat: Text.PlainText; text: "↓ " + (panelRoot ? panelRoot.netDown : "0 KB/s"); font.family: Style.font.family; font.pixelSize: 10; font.bold: true; color: "#30d158" }
          Text { textFormat: Text.PlainText; text: "↑ " + (panelRoot ? panelRoot.netUp : "0 KB/s"); font.family: Style.font.family; font.pixelSize: 10; font.bold: true; color: Commons.Color.accent }
        }

        Item { Layout.fillWidth: true }

        RowLayout {
          spacing: 4
          Rectangle { width: 6; height: 6; radius: 3; color: "#30d158" }
          Text { textFormat: Text.PlainText; text: hud.tr("telemetry.linkOk", "LINK OK"); font.family: Style.font.family; font.pixelSize: 10; font.bold: true; color: "#30d158" }
        }
      }
    }

    // ── Tab Bar Navigation ──────────────────────────────────────────────────
    RowLayout {
      Layout.fillWidth: true
      spacing: Style.space(4)

      Repeater {
        model: [
          { key: "tab.patrol", fallback: "Patrol", icon: "⏱" },
          { key: "tab.cases", fallback: "Cases", icon: "📋" },
          { key: "tab.notes", fallback: "Notes", icon: "📝" },
          { key: "tab.alfred", fallback: "Alfred", icon: "🦇" },
          { key: "tab.dashboard", fallback: "Dashboard", icon: "📊" }
        ]
        delegate: Rectangle {
          Layout.fillWidth: true
          height: Style.space(32)
          radius: Style.space(4)
          color: hud.currentTab === index
            ? Commons.Color.accent
            : (tabArea.containsMouse ? Qt.rgba(Commons.Color.accent.r, Commons.Color.accent.g, Commons.Color.accent.b, 0.12) : Commons.Color.background)
          border.color: hud.currentTab === index ? Commons.Color.accent : Commons.Color.muted
          border.width: 1

          Behavior on color {
            ColorAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic }
          }

          RowLayout {
            anchors.centerIn: parent
            spacing: 3

            Text {
              textFormat: Text.PlainText
              text: modelData.icon
              font.pixelSize: Style.font.caption
            }
            Text {
              textFormat: Text.PlainText
              text: hud.tr(modelData.key, modelData.fallback)
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
              font.bold: hud.currentTab === index
              color: hud.currentTab === index ? Commons.Color.background : Commons.Color.foreground
            }
          }

          MouseArea {
            id: tabArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (panelRoot) panelRoot.currentTab = index
          }
        }
      }
    }

    // ── Tab Contents ────────────────────────────────────────────────────────
    Item {
      Layout.fillWidth: true
      Layout.fillHeight: true

      // ═════════════════════════════════════════════════════════════════════
      // Tab 0: Tactical Patrol (Batarang Chronometer + Target Lock)
      // ═════════════════════════════════════════════════════════════════════
      ColumnLayout {
        visible: hud.currentTab === 0
        anchors.fill: parent
        spacing: Style.space(10)

        // Exact Dark Knight Batarang Chronometer
        Item {
          Layout.alignment: Qt.AlignHCenter
          width: Style.space(320)
          height: Style.space(168)

          Canvas {
            id: batarangCanvas
            anchors.fill: parent

            property var batPts: [
              [-1.0, -0.0033], [-0.9647, -0.1973], [-0.8941, -0.4649], [-0.7922, -0.7993], [-0.7255, -0.9666],
              [-0.7216, -0.5251], [-0.698, -0.5117], [-0.4941, -0.4582], [-0.2471, -0.4716], [-0.2235, -0.4916],
              [-0.1922, -0.5853], [-0.1255, -1.0], [-0.0784, -0.7124], [-0.0588, -0.7124], [-0.0196, -0.7592],
              [0.0157, -0.7592], [0.0549, -0.7057], [0.0784, -0.7057], [0.0902, -0.7324], [0.1255, -1.0],
              [0.2, -0.505], [0.2196, -0.4783], [0.2706, -0.4582], [0.4, -0.4582], [0.5686, -0.4916],
              [0.7176, -0.5452], [0.7216, -0.9933], [0.8078, -0.7993], [0.902, -0.4783], [0.9922, -0.0702],
              [1.0, 0.0702], [0.9529, 0.311], [0.8627, 0.6388], [0.8039, 0.7993], [0.7098, 0.9866],
              [0.7059, 0.5251], [0.6863, 0.5117], [0.6078, 0.5117], [0.5255, 0.5652], [0.451, 0.6656],
              [0.4039, 0.7726], [0.3569, 0.6589], [0.2941, 0.5719], [0.2588, 0.5518], [0.1843, 0.5652],
              [0.1373, 0.6187], [0.0941, 0.7057], [0.0039, 1.0], [-0.0941, 0.7057], [-0.1882, 0.5652],
              [-0.2353, 0.5452], [-0.2941, 0.5585], [-0.3412, 0.6054], [-0.4078, 0.7391], [-0.4431, 0.6522],
              [-0.502, 0.5585], [-0.5686, 0.505], [-0.6392, 0.4916], [-0.702, 0.5184], [-0.7059, 1.0],
              [-0.7686, 0.8796], [-0.8549, 0.6388], [-0.9569, 0.2642], [-1.0, 0.01]
            ]

            function drawExactBatarang(ctx, cx, cy, rx, ry) {
              ctx.beginPath()
              ctx.moveTo(cx + batPts[0][0] * rx, cy + batPts[0][1] * ry)
              for (var i = 1; i < batPts.length; i++) {
                ctx.lineTo(cx + batPts[i][0] * rx, cy + batPts[i][1] * ry)
              }
              ctx.closePath()
            }

            onPaint: {
              var ctx = getContext("2d")
              ctx.reset()
              var cx = width / 2
              var cy = height / 2
              var rx = (width - 16) / 2
              var ry = (height - 16) / 2

              var progress = hud.totalDuration > 0 ? (hud.timeRemaining / hud.totalDuration) : 1.0
              var isBreak = (hud.timerMode === 2 || hud.timerMode === 3)
              var arcColor = isBreak ? "#30d158" : Commons.Color.accent

              drawExactBatarang(ctx, cx, cy, rx, ry)
              ctx.fillStyle = Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.06)
              ctx.fill()

              drawExactBatarang(ctx, cx, cy, rx, ry)
              ctx.strokeStyle = Qt.rgba(Commons.Color.muted.r, Commons.Color.muted.g, Commons.Color.muted.b, 0.25)
              ctx.lineWidth = 1.8
              ctx.lineJoin = "miter"
              ctx.miterLimit = 5.0
              ctx.stroke()

              if (progress > 0) {
                var totalPerimeter = (rx + ry) * 4.4
                var dashLength = totalPerimeter * progress
                ctx.save()
                drawExactBatarang(ctx, cx, cy, rx, ry)
                ctx.setLineDash([dashLength, totalPerimeter])
                ctx.lineDashOffset = 0
                ctx.strokeStyle = arcColor
                ctx.lineWidth = 2.8
                ctx.lineJoin = "miter"
                ctx.miterLimit = 5.0
                ctx.stroke()
                ctx.restore()
              }
            }

            Connections {
              target: hud.hw
              function onTimeRemainingChanged() { batarangCanvas.requestPaint() }
              function onTimerRunningChanged() { batarangCanvas.requestPaint() }
              function onTotalDurationChanged() { batarangCanvas.requestPaint() }
            }
            Connections {
              target: Commons.Color
              function onAccentChanged() { batarangCanvas.requestPaint() }
              function onForegroundChanged() { batarangCanvas.requestPaint() }
              function onBackgroundChanged() { batarangCanvas.requestPaint() }
            }
          }

          ColumnLayout {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: Style.space(4)
            spacing: 0

            Text {
              textFormat: Text.PlainText
              Layout.alignment: Qt.AlignHCenter
              text: Storage.formatTime(hud.timeRemaining)
              font.family: Style.font.family
              font.pixelSize: Style.font.display + Style.space(4)
              font.bold: true
              font.letterSpacing: 1.5
              color: (hud.timerMode === 2 || hud.timerMode === 3) ? "#30d158" : Commons.Color.accent
            }

            Text {
              textFormat: Text.PlainText
              Layout.alignment: Qt.AlignHCenter
              text: {
                if (hud.timerMode === -1) return hud.tr("patrol.modeCustom", "CUSTOM // %1M").arg(hud.fmtNum(Math.round(hud.totalDuration / 60)))
                if (hud.timerMode === 0) return hud.tr("patrol.modeFocus", "FOCUS // 25M")
                if (hud.timerMode === 1) return hud.tr("patrol.modeDeep", "DEEP WORK // 60M")
                if (hud.timerMode === 2) return hud.tr("patrol.modeRest", "REST // 5M")
                if (hud.timerMode === 3) return hud.tr("patrol.modeRecharge", "RECHARGE // 15M")
                return hud.tr("patrol.modeFallback", "PATROL // %1M").arg(hud.fmtNum(Math.round(hud.totalDuration / 60)))
              }
              font.family: Style.font.family
              font.pixelSize: 10
              font.bold: true
              font.letterSpacing: 1.0
              color: Commons.Color.foreground
              opacity: 0.85
            }
          }
        }

        // Target-Locked Active Objective Card
        Rectangle {
          Layout.fillWidth: true
          height: Style.space(42)
          radius: Style.space(4)
          color: Commons.Color.background
          border.color: hud.activeObjective ? Storage.priorityColor(hud.activeObjective.priority, Commons.Color.accent) : Commons.Color.muted
          border.width: 1

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Style.space(10)
            anchors.rightMargin: Style.space(8)
            spacing: Style.space(8)

            Rectangle {
              height: Style.space(18)
              implicitWidth: lockLabel.implicitWidth + Style.space(10)
              radius: Style.space(3)
              color: Commons.Color.background
              border.color: hud.activeObjective ? Storage.priorityColor(hud.activeObjective.priority, Commons.Color.accent) : Commons.Color.muted
              border.width: 1

              Text {
                id: lockLabel
                textFormat: Text.PlainText
                anchors.centerIn: parent
                text: hud.activeObjective
                  ? Storage.priorityLabel(hud.activeObjective.priority)
                  : hud.tr("patrol.activeObjective", "TARGET LOCK")
                font.family: Style.font.family
                font.pixelSize: 9
                font.bold: true
                color: hud.activeObjective ? Storage.priorityColor(hud.activeObjective.priority, Commons.Color.accent) : Commons.Color.muted
              }
            }

            Text {
              textFormat: Text.PlainText
              Layout.fillWidth: true
              elide: Text.ElideRight
              text: hud.activeObjective
                ? String(hud.activeObjective.title || "")
                : hud.tr("patrol.noObjective", "No active objective — click to open Case Files")
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
              font.bold: Boolean(hud.activeObjective)
              color: hud.activeObjective ? Commons.Color.foreground : Commons.Color.muted

              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: if (panelRoot) panelRoot.currentTab = 1
              }
            }

            Rectangle {
              visible: Boolean(hud.activeObjective)
              height: Style.space(24)
              implicitWidth: doneBtnTxt.implicitWidth + Style.space(12)
              radius: Style.space(3)
              color: Commons.Color.background
              border.color: "#30d158"
              border.width: 1

              Text {
                id: doneBtnTxt
                textFormat: Text.PlainText
                anchors.centerIn: parent
                text: "✓ " + hud.tr("patrol.resolveObjective", "Done")
                font.family: Style.font.family
                font.pixelSize: 9
                font.bold: true
                color: "#30d158"
              }

              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: if (panelRoot && hud.activeObjective) panelRoot.toggleMission(hud.activeObjective.id)
              }
            }
          }
        }

        // Row 1: Unified Tactical Time Bar
        Rectangle {
          Layout.fillWidth: true
          height: Style.space(34)
          radius: Style.space(4)
          color: Commons.Color.background
          border.color: Commons.Color.muted
          border.width: 1

          RowLayout {
            anchors.fill: parent
            anchors.margins: 2
            spacing: 2

            Rectangle {
              Layout.preferredWidth: Style.space(38)
              Layout.fillHeight: true
              radius: Style.space(3)
              color: Commons.Color.background
              border.color: Commons.Color.muted
              border.width: 1

              Text {
                textFormat: Text.PlainText
                anchors.centerIn: parent
                text: "-5m"
                font.family: Style.font.family
                font.pixelSize: 10
                font.bold: true
                color: Commons.Color.foreground
              }
              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: if (hw) hw.adjustMinutes(-5)
              }
            }

            Repeater {
              model: [
                { label: "15m", mode: 3, mins: 15 },
                { label: "25m", mode: 0, mins: 25 },
                { label: "45m", mode: -1, mins: 45 },
                { label: "60m", mode: 1, mins: 60 }
              ]

              delegate: Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Style.space(3)

                property bool isSelected: (
                  (modelData.mode >= 0 && hud.timerMode === modelData.mode) ||
                  (modelData.mode === -1 && hud.timerMode === -1 && Math.round(hud.totalDuration / 60) === modelData.mins)
                )

                color: isSelected ? Commons.Color.accent : "transparent"

                Text {
                  textFormat: Text.PlainText
                  anchors.centerIn: parent
                  text: modelData.label
                  font.family: Style.font.family
                  font.pixelSize: 11
                  font.bold: true
                  color: parent.isSelected ? Commons.Color.background : Commons.Color.foreground
                }

                MouseArea {
                  anchors.fill: parent
                  cursorShape: Qt.PointingHandCursor
                  onClicked: {
                    if (hw) {
                      if (modelData.mode >= 0) hw.setTimerDuration(modelData.mode)
                      else hw.setCustomMinutes(modelData.mins)
                    }
                  }
                }
              }
            }

            Rectangle {
              Layout.preferredWidth: Style.space(38)
              Layout.fillHeight: true
              radius: Style.space(3)
              color: Commons.Color.background
              border.color: Commons.Color.muted
              border.width: 1

              Text {
                textFormat: Text.PlainText
                anchors.centerIn: parent
                text: "+5m"
                font.family: Style.font.family
                font.pixelSize: 10
                font.bold: true
                color: Commons.Color.foreground
              }
              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: if (hw) hw.adjustMinutes(5)
              }
            }
          }
        }

        // Row 2: Master Tactical Action Trigger
        RowLayout {
          Layout.fillWidth: true
          spacing: Style.space(8)

          Rectangle {
            Layout.fillWidth: true
            height: Style.space(40)
            radius: Style.space(4)
            color: (hud.timerMode === 2 || hud.timerMode === 3) ? "#30d158" : Commons.Color.accent

            RowLayout {
              anchors.centerIn: parent
              spacing: Style.space(8)

              Text {
                textFormat: Text.PlainText
                text: hud.timerRunning ? "⏸" : "▶"
                font.pixelSize: 13
                color: Commons.Color.background
              }

              Text {
                textFormat: Text.PlainText
                text: hud.timerRunning
                  ? hud.tr("patrol.pause", "PAUSE PATROL")
                  : hud.tr("patrol.commence", "COMMENCE PATROL")
                font.family: Style.font.family
                font.bold: true
                font.pixelSize: Style.font.body
                font.letterSpacing: 1.0
                color: Commons.Color.background
              }
            }

            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: if (hw) hw.toggleTimer()
            }
          }

          Rectangle {
            height: Style.space(40)
            radius: Style.space(4)
            color: Commons.Color.background
            border.color: Commons.Color.muted
            border.width: 1
            implicitWidth: Style.space(88)

            RowLayout {
              anchors.centerIn: parent
              spacing: Style.space(4)

              Text { textFormat: Text.PlainText; text: "↺"; font.pixelSize: 13; color: Commons.Color.foreground }
              Text {
                textFormat: Text.PlainText
                text: hud.tr("patrol.reset", "Reset")
                font.family: Style.font.family
                font.pixelSize: Style.font.body
                font.bold: true
                color: Commons.Color.foreground
              }
            }

            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: if (hw) hw.resetTimer()
            }
          }
        }

        // Row 3: Standup Debrief Export
        Rectangle {
          Layout.fillWidth: true
          height: Style.space(32)
          radius: Style.space(4)
          color: Commons.Color.background
          border.color: Commons.Color.accent
          border.width: 1

          RowLayout {
            anchors.centerIn: parent
            spacing: Style.space(6)
            Text { textFormat: Text.PlainText; text: "📋"; font.pixelSize: Style.font.caption }
            Text {
              textFormat: Text.PlainText
              text: hud.tr("patrol.exportDebrief", "Export Daily Standup Debrief")
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
              font.bold: true
              color: Commons.Color.accent
            }
          }

          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: if (panelRoot) panelRoot.exportDebrief()
          }
        }

        Item { Layout.fillHeight: true }
      }

      // ═════════════════════════════════════════════════════════════════════
      // Tab 1: Case Files (Filter Pills + Target-Lock Pinning)
      // ═════════════════════════════════════════════════════════════════════
      ColumnLayout {
        visible: hud.currentTab === 1
        anchors.fill: parent
        spacing: Style.space(8)

        RowLayout {
          Layout.fillWidth: true
          spacing: Style.space(6)

          TextField {
            id: missionInput
            Layout.fillWidth: true
            implicitHeight: Style.space(38)
            placeholderText: hud.tr("cases.placeholder", "Log new case objective / to-do...")
            text: panelRoot ? panelRoot.newMissionTitle : ""
            maximumLength: 140
            onTextChanged: if (panelRoot) panelRoot.newMissionTitle = text
            onAccepted: if (panelRoot) panelRoot.addMission()
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            color: Commons.Color.foreground
            leftPadding: Style.space(10)
            rightPadding: Style.space(10)
            background: Rectangle {
              radius: Style.space(4)
              color: Commons.Color.background
              border.color: Commons.Color.accent
              border.width: 1
            }
          }

          ComboBox {
            id: priorityCombo
            textRole: "text"
            valueRole: "value"
            model: [
              { text: "OMEGA", value: "omega" },
              { text: "ALPHA", value: "alpha" },
              { text: "BETA",  value: "beta" },
              { text: "GAMMA", value: "gamma" }
            ]
            currentIndex: 1
            onCurrentValueChanged: if (panelRoot) panelRoot.newMissionPriority = currentValue
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
            implicitWidth: Style.space(98)
            implicitHeight: Style.space(38)

            background: Rectangle {
              implicitHeight: Style.space(38)
              radius: Style.space(4)
              color: Commons.Color.background
              border.color: Storage.priorityColor(priorityCombo.currentValue, Commons.Color.accent)
              border.width: 1
            }

            contentItem: Text {
              textFormat: Text.PlainText
              leftPadding: Style.space(10)
              rightPadding: Style.space(10)
              text: priorityCombo.displayText
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
              font.bold: true
              color: Storage.priorityColor(priorityCombo.currentValue, Commons.Color.accent)
              verticalAlignment: Text.AlignVCenter
              horizontalAlignment: Text.AlignHCenter
            }

            delegate: ItemDelegate {
              width: priorityCombo.width
              implicitHeight: Style.space(32)
              highlighted: priorityCombo.highlightedIndex === index
              background: Rectangle {
                radius: Style.space(3)
                color: priorityCombo.highlightedIndex === index ? Commons.Color.accent : Commons.Color.background
              }
              contentItem: Text {
                textFormat: Text.PlainText
                leftPadding: Style.space(8)
                text: modelData.text
                font.family: Style.font.family
                font.pixelSize: Style.font.caption
                font.bold: true
                color: priorityCombo.highlightedIndex === index ? Commons.Color.background : Storage.priorityColor(modelData.value, Commons.Color.accent)
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
              }
            }

            popup: Popup {
              y: priorityCombo.height + Style.space(3)
              width: priorityCombo.width
              padding: Style.space(3)
              background: Rectangle {
                radius: Style.space(4)
                color: Commons.Color.background
                border.color: Commons.Color.accent
                border.width: 1
              }
              contentItem: ListView {
                implicitHeight: contentHeight
                model: priorityCombo.popup.visible ? priorityCombo.delegateModel : null
                clip: true
                spacing: Style.space(2)
              }
            }
          }

          Rectangle {
            width: Style.space(38)
            height: Style.space(38)
            radius: Style.space(4)
            color: Commons.Color.accent

            Text {
              textFormat: Text.PlainText
              anchors.centerIn: parent
              text: "+"
              font.family: Style.font.family
              font.bold: true
              font.pixelSize: Style.font.heading
              color: Commons.Color.background
            }
            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: if (panelRoot) panelRoot.addMission()
            }
          }
        }

        // Filter Pills Row
        RowLayout {
          Layout.fillWidth: true
          spacing: Style.space(6)

          Repeater {
            model: [
              { id: "all", key: "cases.filterAll", count: panelRoot ? panelRoot.agendaList.length : 0 },
              { id: "active", key: "cases.filterActive", count: panelRoot ? panelRoot.activeCaseCount : 0 },
              { id: "resolved", key: "cases.filterResolved", count: panelRoot ? panelRoot.resolvedCaseCount : 0 }
            ]
            delegate: Rectangle {
              Layout.fillWidth: true
              height: Style.space(26)
              radius: Style.space(4)
              readonly property bool selected: panelRoot && panelRoot.caseFilter === modelData.id
              color: selected ? Commons.Color.accent : Commons.Color.background
              border.color: selected ? Commons.Color.accent : Commons.Color.muted
              border.width: 1

              Text {
                textFormat: Text.PlainText
                anchors.centerIn: parent
                text: hud.tr(modelData.key, modelData.id + " (%1)").arg(hud.fmtNum(modelData.count))
                font.family: Style.font.family
                font.pixelSize: 10
                font.bold: parent.selected
                color: parent.selected ? Commons.Color.background : Commons.Color.foreground
              }

              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: if (panelRoot) panelRoot.caseFilter = modelData.id
              }
            }
          }
        }

        // Case Dossiers List
        Item {
          Layout.fillWidth: true
          Layout.fillHeight: true

          ScrollView {
            anchors.fill: parent
            clip: true
            visible: panelRoot && panelRoot.filteredAgendaList.length > 0

            ListView {
              model: panelRoot ? panelRoot.filteredAgendaList : []
              spacing: Style.space(6)

              delegate: Item {
                width: ListView.view.width
                height: mRow.implicitHeight + Style.space(16)
                readonly property bool isPinned: panelRoot && Number(panelRoot.pinnedMissionId) === Number(modelData.id) && !modelData.completed

                Rectangle {
                  anchors.fill: parent
                  radius: Style.space(4)
                  color: Commons.Color.background
                  border.color: parent.isPinned ? Commons.Color.accent : Storage.priorityColor(modelData.priority, Commons.Color.accent)
                  border.width: parent.isPinned ? 1.5 : 1
                  opacity: modelData.completed ? 0.45 : 1.0
                }

                RowLayout {
                  id: mRow
                  anchors.fill: parent
                  anchors.margins: Style.space(8)
                  spacing: Style.space(8)

                  // Threat Badge
                  Rectangle {
                    height: Style.space(20)
                    implicitWidth: threatTxt.implicitWidth + Style.space(8)
                    radius: Style.space(3)
                    color: Commons.Color.background
                    border.color: Storage.priorityColor(modelData.priority, Commons.Color.accent)
                    border.width: 1

                    Text {
                      id: threatTxt
                      textFormat: Text.PlainText
                      anchors.centerIn: parent
                      text: Storage.priorityLabel(modelData.priority)
                      font.family: Style.font.family
                      font.pixelSize: 9
                      font.bold: true
                      color: Storage.priorityColor(modelData.priority, Commons.Color.accent)
                    }
                  }

                  Text {
                    textFormat: Text.PlainText
                    Layout.fillWidth: true
                    text: modelData.title || modelData.text || ""
                    font.family: Style.font.family
                    font.pixelSize: Style.font.body
                    font.bold: true
                    color: Commons.Color.foreground
                    wrapMode: Text.WordWrap
                    font.strikeout: modelData.completed
                  }

                  // Target-Lock Pin Button
                  Text {
                    visible: !modelData.completed
                    textFormat: Text.PlainText
                    text: (panelRoot && Number(panelRoot.pinnedMissionId) === Number(modelData.id)) ? "◈" : "◎"
                    font.pixelSize: Style.font.heading
                    color: (panelRoot && Number(panelRoot.pinnedMissionId) === Number(modelData.id)) ? Commons.Color.accent : Commons.Color.muted
                    MouseArea {
                      anchors.fill: parent
                      cursorShape: Qt.PointingHandCursor
                      onClicked: if (panelRoot) panelRoot.pinMission(modelData.id)
                    }
                  }

                  // Resolve Case
                  Text {
                    textFormat: Text.PlainText
                    text: modelData.completed ? "✓" : "○"
                    font.pixelSize: Style.font.heading
                    color: modelData.completed ? "#30d158" : Commons.Color.muted
                    MouseArea {
                      anchors.fill: parent
                      cursorShape: Qt.PointingHandCursor
                      onClicked: if (panelRoot) panelRoot.toggleMission(modelData.id)
                    }
                  }

                  // Minimal Delete
                  Rectangle {
                    height: Style.space(20)
                    implicitWidth: Style.space(28)
                    radius: Style.space(3)
                    color: Commons.Color.background
                    border.color: Commons.Color.muted
                    border.width: 1

                    Text {
                      textFormat: Text.PlainText
                      anchors.centerIn: parent
                      text: hud.tr("cases.delete", "Del")
                      font.family: Style.font.family
                      font.pixelSize: 9
                      color: Commons.Color.muted
                    }
                    MouseArea {
                      anchors.fill: parent
                      cursorShape: Qt.PointingHandCursor
                      onClicked: if (panelRoot) panelRoot.deleteMission(modelData.id)
                    }
                  }
                }
              }
            }
          }

          // Empty State
          Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent
            width: parent.width - Style.space(32)
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            visible: !panelRoot || panelRoot.filteredAgendaList.length === 0
            text: (panelRoot && panelRoot.agendaList.length === 0)
              ? hud.tr("cases.emptyAll", "No case files logged. Add an objective above to begin.")
              : hud.tr("cases.emptyFiltered", "No cases match this filter.")
            font.family: Style.font.family
            font.pixelSize: Style.font.bodySmall
            color: Commons.Color.muted
          }
        }
      }

      // ═════════════════════════════════════════════════════════════════════
      // Tab 2: Notes (3-Category Scratchpad + Note-to-Case Promotion)
      // ═════════════════════════════════════════════════════════════════════
      ColumnLayout {
        visible: hud.currentTab === 2
        anchors.fill: parent
        spacing: Style.space(8)

        RowLayout {
          Layout.fillWidth: true
          spacing: Style.space(4)

          Repeater {
            model: [
              { key: "notes.tabDaily", fallback: "Daily Log" },
              { key: "notes.tabScratch", fallback: "Scratchpad" },
              { key: "notes.tabSnippets", fallback: "Snippets" }
            ]
            delegate: Rectangle {
              Layout.fillWidth: true
              height: Style.space(28)
              radius: Style.space(4)
              readonly property bool selected: panelRoot && panelRoot.activeNoteTabIndex === index
              color: selected ? Commons.Color.accent : Commons.Color.background
              border.color: selected ? Commons.Color.accent : Commons.Color.muted
              border.width: 1

              Text {
                textFormat: Text.PlainText
                anchors.centerIn: parent
                text: hud.tr(modelData.key, modelData.fallback)
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
                font.bold: parent.selected
                color: parent.selected ? Commons.Color.background : Commons.Color.foreground
              }

              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: if (panelRoot) panelRoot.switchNoteTab(index)
              }
            }
          }
        }

        ScrollView {
          id: noteScroll
          Layout.fillWidth: true
          Layout.fillHeight: true
          clip: true
          ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

          TextArea {
            id: noteArea
            textFormat: TextEdit.PlainText
            width: noteScroll.width
            placeholderText: hud.tr("notes.placeholder", "Type notes, thoughts, tasks, code snippets here...")
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            color: Commons.Color.foreground
            wrapMode: TextEdit.WordWrap
            onTextChanged: noteSaveTimer.restart()
            background: Rectangle {
              radius: Style.space(4)
              color: Commons.Color.background
              border.color: Commons.Color.muted
              border.width: 1
            }
          }
        }

        Timer {
          id: noteSaveTimer
          interval: 400
          onTriggered: if (panelRoot) panelRoot.saveCurrentNote()
        }

        RowLayout {
          Layout.fillWidth: true
          spacing: Style.space(6)

          Text {
            textFormat: Text.PlainText
            readonly property int len: noteArea ? noteArea.text.length : 0
            text: hud.trn("notes.characters", len, "%1 characters").arg(hud.fmtNum(len))
            font.family: Style.font.family
            font.pixelSize: 10
            font.bold: true
            color: Commons.Color.muted
          }

          Item { Layout.fillWidth: true }

          Rectangle {
            height: Style.space(32)
            radius: Style.space(4)
            color: Commons.Color.background
            border.color: Commons.Color.accent
            border.width: 1
            implicitWidth: promoteTxt.implicitWidth + Style.space(20)

            Text {
              id: promoteTxt
              textFormat: Text.PlainText
              anchors.centerIn: parent
              text: hud.tr("notes.promote", "Promote to Case")
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
              font.bold: true
              color: Commons.Color.accent
            }
            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: if (panelRoot) panelRoot.promoteNoteToCase()
            }
          }
        }
      }

      // ═════════════════════════════════════════════════════════════════════
      // Tab 3: Alfred Tactical AI Console (Offline Deduction + Agent Bridge)
      // ═════════════════════════════════════════════════════════════════════
      ColumnLayout {
        visible: hud.currentTab === 3
        anchors.fill: parent
        spacing: Style.space(8)

        // Encrypted Comms Header Card
        Rectangle {
          Layout.fillWidth: true
          height: Style.space(58)
          radius: Style.space(4)
          color: Commons.Color.background
          border.color: Commons.Color.accent
          border.width: 1

          ColumnLayout {
            anchors.fill: parent
            anchors.margins: Style.space(10)
            spacing: Style.space(3)

            RowLayout {
              spacing: 6
              Rectangle { width: 7; height: 7; radius: 3.5; color: "#30d158" }
              Text {
                textFormat: Text.PlainText
                text: hud.tr("alfred.header", "ALFRED PENNYWORTH // TACTICAL AI CONSOLE")
                font.family: Style.font.family
                font.bold: true
                font.pixelSize: Style.font.bodySmall
                color: Commons.Color.accent
              }
            }

            Text {
              textFormat: Text.PlainText
              text: (hw && hw.checkInsEnabled)
                ? hud.tr("alfred.nextBriefing", "Next scheduled briefing for %1 in: %2")
                    .arg(hud.callSign)
                    .arg(Storage.formatTime(hw.checkInSecondsLeft))
                : hud.tr("alfred.checkInsPaused", "Periodic check-ins paused — manual comms ready")
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
              color: Commons.Color.foreground
            }
          }
        }

        // Quick Toggles Row (persisted via BarWidget config.json)
        RowLayout {
          Layout.fillWidth: true
          spacing: Style.space(6)

          Repeater {
            model: [
              { id: "checkIns", key: "alfred.toggleCheckIns", fallback: "Auto Check-ins", on: hw ? hw.checkInsEnabled : true },
              { id: "sound", key: "alfred.toggleSound", fallback: "Audio Chimes", on: hw ? hw.soundAlerts : true },
              { id: "countdown", key: "alfred.toggleCountdown", fallback: "Bar Timer", on: hw ? hw.showBarCountdown : true }
            ]
            delegate: Rectangle {
              Layout.fillWidth: true
              height: Style.space(26)
              radius: Style.space(4)
              color: modelData.on
                ? Qt.rgba(Commons.Color.accent.r, Commons.Color.accent.g, Commons.Color.accent.b, 0.16)
                : Commons.Color.background
              border.color: modelData.on ? Commons.Color.accent : Commons.Color.muted
              border.width: 1

              Text {
                textFormat: Text.PlainText
                anchors.centerIn: parent
                text: (modelData.on ? "● " : "○ ") + hud.tr(modelData.key, modelData.fallback)
                font.family: Style.font.family
                font.pixelSize: 10
                font.bold: modelData.on
                color: modelData.on ? Commons.Color.accent : Commons.Color.muted
              }

              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                  if (!hw) return
                  if (modelData.id === "checkIns") hw.toggleCheckIns()
                  else if (modelData.id === "sound") hw.toggleSoundAlerts()
                  else if (modelData.id === "countdown") hw.toggleBarCountdown()
                }
              }
            }
          }
        }

        // Ask Alfred Input Row
        RowLayout {
          Layout.fillWidth: true
          spacing: Style.space(6)

          TextField {
            id: alfredInput
            Layout.fillWidth: true
            implicitHeight: Style.space(36)
            placeholderText: hud.tr("alfred.placeholder", "sitrep, next, plan, vitals, case: <task>")
            text: panelRoot ? panelRoot.alfredQuery : ""
            maximumLength: 200
            onTextChanged: if (panelRoot) panelRoot.alfredQuery = text
            onAccepted: if (panelRoot) panelRoot.submitAlfredQuery()
            font.family: Style.font.family
            font.pixelSize: Style.font.bodySmall
            color: Commons.Color.foreground
            leftPadding: Style.space(10)
            rightPadding: Style.space(10)
            background: Rectangle {
              radius: Style.space(4)
              color: Commons.Color.background
              border.color: Commons.Color.accent
              border.width: 1
            }
          }

          Rectangle {
            height: Style.space(36)
            implicitWidth: Style.space(58)
            radius: Style.space(4)
            color: Commons.Color.accent

            Text {
              textFormat: Text.PlainText
              anchors.centerIn: parent
              text: hud.tr("alfred.ask", "Ask")
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
              font.bold: true
              color: Commons.Color.background
            }

            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: if (panelRoot) panelRoot.submitAlfredQuery()
            }
          }
        }

        // Quick Deduction Chips
        RowLayout {
          Layout.fillWidth: true
          spacing: Style.space(6)

          Repeater {
            model: [
              { key: "alfred.chipSitrep", fallback: "Sitrep", query: "sitrep" },
              { key: "alfred.chipNext", fallback: "Next Case", query: "next" },
              { key: "alfred.chipPlan", fallback: "Sprint Plan", query: "plan" },
              { key: "alfred.chipVitals", fallback: "Vitals", query: "vitals" }
            ]
            delegate: Rectangle {
              Layout.fillWidth: true
              height: Style.space(26)
              radius: Style.space(4)
              color: Commons.Color.background
              border.color: Commons.Color.muted
              border.width: 1

              Text {
                textFormat: Text.PlainText
                anchors.centerIn: parent
                text: hud.tr(modelData.key, modelData.fallback)
                font.family: Style.font.family
                font.pixelSize: 10
                font.bold: true
                color: Commons.Color.foreground
              }

              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: if (panelRoot) panelRoot.submitAlfredQuery(modelData.query)
              }
            }
          }
        }

        // Scrollable Tactical Response Feed
        Rectangle {
          Layout.fillWidth: true
          Layout.fillHeight: true
          radius: Style.space(4)
          color: Commons.Color.background
          border.color: Commons.Color.muted
          border.width: 1

          ScrollView {
            anchors.fill: parent
            anchors.margins: Style.space(8)
            clip: true

            ColumnLayout {
              width: parent.width
              spacing: Style.space(6)

              Rectangle {
                visible: !panelRoot || panelRoot.alfredLog.length === 0
                Layout.fillWidth: true
                implicitHeight: welcomeTxt.implicitHeight + Style.space(16)
                radius: Style.space(4)
                color: Qt.rgba(Commons.Color.accent.r, Commons.Color.accent.g, Commons.Color.accent.b, 0.08)
                border.color: Commons.Color.accent
                border.width: 1

                Text {
                  id: welcomeTxt
                  textFormat: Text.PlainText
                  anchors.fill: parent
                  anchors.margins: Style.space(8)
                  wrapMode: Text.WordWrap
                  text: hud.tr("alfred.welcome", "Comms online, %1.").arg(hud.callSign)
                  font.family: Style.font.family
                  font.pixelSize: Style.font.bodySmall
                  color: Commons.Color.foreground
                }
              }

              Repeater {
                model: panelRoot ? panelRoot.alfredLog : []
                delegate: Rectangle {
                  Layout.fillWidth: true
                  implicitHeight: msgCol.implicitHeight + Style.space(12)
                  radius: Style.space(4)
                  color: modelData.role === "alfred"
                    ? Qt.rgba(Commons.Color.accent.r, Commons.Color.accent.g, Commons.Color.accent.b, 0.08)
                    : Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.05)
                  border.color: modelData.role === "alfred" ? Commons.Color.accent : Commons.Color.muted
                  border.width: 1

                  ColumnLayout {
                    id: msgCol
                    anchors.fill: parent
                    anchors.margins: Style.space(6)
                    spacing: 2

                    Text {
                      textFormat: Text.PlainText
                      text: (modelData.role === "alfred" ? "ALFRED" : hud.callSign.toUpperCase()) + "  •  " + String(modelData.time || "")
                      font.family: Style.font.family
                      font.pixelSize: 9
                      font.bold: true
                      color: modelData.role === "alfred" ? Commons.Color.accent : Commons.Color.muted
                    }

                    Text {
                      textFormat: Text.PlainText
                      Layout.fillWidth: true
                      wrapMode: Text.WordWrap
                      text: String(modelData.text || "")
                      font.family: Style.font.family
                      font.pixelSize: Style.font.bodySmall
                      color: Commons.Color.foreground
                    }
                  }
                }
              }
            }
          }
        }

        // Bottom Comms Actions Row
        RowLayout {
          Layout.fillWidth: true
          spacing: Style.space(8)

          Rectangle {
            Layout.fillWidth: true
            height: Style.space(36)
            radius: Style.space(4)
            color: Commons.Color.background
            border.color: Commons.Color.muted
            border.width: 1

            Text {
              textFormat: Text.PlainText
              anchors.centerIn: parent
              text: "🎙 " + hud.tr("alfred.briefingBtn", "Trigger Check-in")
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
              font.bold: true
              color: Commons.Color.foreground
            }

            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: if (hw) hw.triggerCheckIn()
            }
          }

          Rectangle {
            Layout.fillWidth: true
            height: Style.space(36)
            radius: Style.space(4)
            color: Commons.Color.accent

            Text {
              textFormat: Text.PlainText
              anchors.centerIn: parent
              text: hud.tr("alfred.agentBtn", "Copy Brief & Launch Agent")
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
              font.bold: true
              color: Commons.Color.background
            }

            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: if (panelRoot) panelRoot.launchCodingAgentWithBrief()
            }
          }
        }
      }

      // ═════════════════════════════════════════════════════════════════════
      // Tab 4: Daily Productivity Dashboard & Tactical System Controls
      // ═════════════════════════════════════════════════════════════════════
      ColumnLayout {
        visible: hud.currentTab === 4
        anchors.fill: parent
        spacing: Style.space(10)

        Rectangle {
          Layout.fillWidth: true
          height: Style.space(110)
          radius: Style.space(4)
          color: Commons.Color.background
          border.color: Commons.Color.accent
          border.width: 1

          ColumnLayout {
            anchors.fill: parent
            anchors.margins: Style.space(10)
            spacing: Style.space(8)

            RowLayout {
              Layout.fillWidth: true
              spacing: 6
              Text { textFormat: Text.PlainText; text: "📊"; font.pixelSize: Style.font.caption }
              Text {
                textFormat: Text.PlainText
                text: hud.tr("dashboard.title", "TODAY'S MISSION DASHBOARD")
                font.family: Style.font.family
                font.bold: true
                font.pixelSize: Style.font.caption
                color: Commons.Color.accent
              }
              Item { Layout.fillWidth: true }
              Text {
                textFormat: Text.PlainText
                text: hud.tr(Storage.getDetectiveRankKey(hud.sessionsCompleted), Storage.getDetectiveRank(hud.sessionsCompleted))
                font.family: Style.font.family
                font.bold: true
                font.pixelSize: 10
                color: Commons.Color.foreground
              }
            }

            RowLayout {
              Layout.fillWidth: true
              spacing: Style.space(6)

              Text {
                textFormat: Text.PlainText
                text: hud.tr("dashboard.caseFiles", "Case Files:")
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
                font.bold: true
                color: Commons.Color.muted
              }

              Text {
                textFormat: Text.PlainText
                readonly property int activeCount: panelRoot ? panelRoot.activeCaseCount : 0
                readonly property int resolvedCount: panelRoot ? panelRoot.resolvedCaseCount : 0
                text: hud.tr("dashboard.casesSummary", "%1 Active  •  %2 Resolved")
                  .arg(hud.fmtNum(activeCount))
                  .arg(hud.fmtNum(resolvedCount))
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
                font.bold: true
                color: Commons.Color.foreground
              }

              Item { Layout.fillWidth: true }

              Rectangle {
                height: Style.space(24)
                implicitWidth: clearTxt.implicitWidth + Style.space(16)
                radius: Style.space(3)
                color: Commons.Color.background
                border.color: Commons.Color.muted
                border.width: 1

                Text {
                  id: clearTxt
                  textFormat: Text.PlainText
                  anchors.centerIn: parent
                  text: hud.tr("dashboard.clearDone", "Clear Done")
                  font.family: Style.font.family
                  font.pixelSize: 9
                  font.bold: true
                  color: Commons.Color.foreground
                }
                MouseArea {
                  anchors.fill: parent
                  cursorShape: Qt.PointingHandCursor
                  onClicked: if (panelRoot) panelRoot.clearResolvedMissions()
                }
              }
            }

            RowLayout {
              Layout.fillWidth: true
              spacing: Style.space(6)

              Text {
                textFormat: Text.PlainText
                text: hud.tr("dashboard.patrolTime", "Patrol Time:")
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
                font.bold: true
                color: Commons.Color.muted
              }

              Text {
                textFormat: Text.PlainText
                text: hud.trn("dashboard.missions", hud.sessionsCompleted, "%1 (%2 missions)")
                  .arg(Storage.formatDuration(hw ? hw.totalFocusSeconds : 0))
                  .arg(hud.fmtNum(hud.sessionsCompleted))
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
                font.bold: true
                color: Commons.Color.accent
              }

              Item { Layout.fillWidth: true }

              Rectangle {
                height: Style.space(24)
                implicitWidth: standupTxt.implicitWidth + Style.space(16)
                radius: Style.space(3)
                color: Commons.Color.accent

                Text {
                  id: standupTxt
                  textFormat: Text.PlainText
                  anchors.centerIn: parent
                  text: hud.tr("dashboard.copyStandup", "Copy Standup")
                  font.family: Style.font.family
                  font.pixelSize: 9
                  font.bold: true
                  color: Commons.Color.background
                }
                MouseArea {
                  anchors.fill: parent
                  cursorShape: Qt.PointingHandCursor
                  onClicked: if (panelRoot) panelRoot.exportDebrief()
                }
              }
            }
          }
        }

        Text {
          textFormat: Text.PlainText
          text: hud.tr("dashboard.systemControls", "Tactical System Controls")
          font.family: Style.font.family
          font.bold: true
          font.pixelSize: Style.font.bodySmall
          color: Commons.Color.foreground
        }

        GridLayout {
          Layout.fillWidth: true
          columns: 2
          columnSpacing: Style.space(8)
          rowSpacing: Style.space(8)

          Rectangle {
            Layout.fillWidth: true
            height: Style.space(38)
            radius: Style.space(4)
            color: Commons.Color.background
            border.color: hud.batSignalActive ? Commons.Color.accent : Commons.Color.muted
            border.width: hud.batSignalActive ? 1.5 : 1

            RowLayout {
              anchors.centerIn: parent
              spacing: 6
              Text { textFormat: Text.PlainText; text: "⚡"; font.pixelSize: Style.font.body }
              Text {
                textFormat: Text.PlainText
                text: hud.tr("dashboard.batSignal", "Bat-Signal Mode")
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
                font.bold: true
                color: hud.batSignalActive ? Commons.Color.accent : Commons.Color.foreground
              }
            }
            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: if (hw) hw.toggleBatSignal()
            }
          }

          Rectangle {
            Layout.fillWidth: true
            height: Style.space(38)
            radius: Style.space(4)
            color: Commons.Color.background
            border.color: Commons.Color.muted
            border.width: 1

            RowLayout {
              anchors.centerIn: parent
              spacing: 6
              Text { textFormat: Text.PlainText; text: "🔇"; font.pixelSize: Style.font.body }
              Text {
                textFormat: Text.PlainText
                text: hud.tr("dashboard.mute", "Toggle Mute")
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
                font.bold: true
                color: Commons.Color.foreground
              }
            }
            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                Quickshell.execDetached(["pactl", "set-sink-mute", "@DEFAULT_SINK@", "toggle"])
                if (panelRoot) panelRoot.close()
              }
            }
          }

          Rectangle {
            Layout.fillWidth: true
            height: Style.space(38)
            radius: Style.space(4)
            color: Commons.Color.background
            border.color: Commons.Color.muted
            border.width: 1

            RowLayout {
              anchors.centerIn: parent
              spacing: 6
              Text { textFormat: Text.PlainText; text: "🌙"; font.pixelSize: Style.font.body }
              Text {
                textFormat: Text.PlainText
                text: hud.tr("dashboard.nightLight", "Night Light")
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
                font.bold: true
                color: Commons.Color.foreground
              }
            }
            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                Quickshell.execDetached(["omarchy", "toggle", "nightlight"])
                if (panelRoot) panelRoot.close()
              }
            }
          }

          Rectangle {
            Layout.fillWidth: true
            height: Style.space(38)
            radius: Style.space(4)
            color: Commons.Color.background
            border.color: Commons.Color.muted
            border.width: 1

            RowLayout {
              anchors.centerIn: parent
              spacing: 6
              Text { textFormat: Text.PlainText; text: "📸"; font.pixelSize: Style.font.body }
              Text {
                textFormat: Text.PlainText
                text: hud.tr("dashboard.screenshot", "Screenshot")
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
                font.bold: true
                color: Commons.Color.foreground
              }
            }
            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                Quickshell.execDetached(["omarchy", "capture", "screenshot"])
                if (panelRoot) panelRoot.close()
              }
            }
          }

          Rectangle {
            Layout.fillWidth: true
            height: Style.space(38)
            radius: Style.space(4)
            color: Commons.Color.background
            border.color: Commons.Color.muted
            border.width: 1

            RowLayout {
              anchors.centerIn: parent
              spacing: 6
              Text { textFormat: Text.PlainText; text: "🔒"; font.pixelSize: Style.font.body }
              Text {
                textFormat: Text.PlainText
                text: hud.tr("dashboard.lockScreen", "Lock Screen")
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
                font.bold: true
                color: Commons.Color.foreground
              }
            }
            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                Quickshell.execDetached(["omarchy", "system", "lock"])
                if (panelRoot) panelRoot.close()
              }
            }
          }

          Rectangle {
            Layout.fillWidth: true
            height: Style.space(38)
            radius: Style.space(4)
            color: Commons.Color.background
            border.color: Commons.Color.muted
            border.width: 1

            RowLayout {
              anchors.centerIn: parent
              spacing: 6
              Text { textFormat: Text.PlainText; text: "🔄"; font.pixelSize: Style.font.body }
              Text {
                textFormat: Text.PlainText
                text: hud.tr("dashboard.reloadShell", "Reload Shell")
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
                font.bold: true
                color: Commons.Color.foreground
              }
            }
            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                Quickshell.execDetached(["omarchy", "restart", "shell"])
                if (panelRoot) panelRoot.close()
              }
            }
          }
        }

        Item { Layout.fillHeight: true }
      }
    }
  }
}
