import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Storage.js" as Storage

BarWidget {
  id: root
  moduleName: "batputer"

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  readonly property bool opened: panelLoader.item ? panelLoader.item.opened === true : false
  readonly property bool popoutSwitchClosing: panelLoader.item ? panelLoader.item.popoutSwitchClosing === true : false

  // Global Pomodoro / Focus State
  property int timerMode: 0 // 0: Focus (25m), 1: Deep (60m), 2: Short Break (5m), 3: Long Break (15m), -1: Custom
  property int focusDurationMinutes: 25
  property int breakDurationMinutes: 5
  property int timeRemaining: 25 * 60
  property int totalDuration: 25 * 60
  property bool timerRunning: false
  property int sessionsCompleted: 0
  property int totalFocusSeconds: 0
  property bool batSignalActive: false
  property string callSign: "Batman"
  property int streakDays: 1
  property string lastActiveDate: ""
  property real pinnedMissionId: 0
  property string activeObjectiveTitle: ""

  // User-tunable toggles (defaults come from manifest/shell.json; persisted in config.json)
  property bool checkInsEnabled: true
  property bool soundAlerts: true
  property bool showBarCountdown: true
  property int checkInIntervalMinutes: 30
  property int checkInSecondsLeft: 30 * 60

  readonly property string home: Quickshell.env("HOME") || ""
  readonly property string batputerDir: home + "/.config/omarchy/batputer"
  readonly property string configPath: root.batputerDir + "/config.json"

  function localPath(rel) {
    return decodeURIComponent(String(Qt.resolvedUrl(rel)).replace(/^file:\/\//, ""))
  }

  readonly property string ioScript: root.localPath("bat_read.py")
  property bool _defaultsApplied: false

  function applySettingsDefaults() {
    var focusMins = Math.max(1, Math.min(180, parseInt(setting("focusDuration", 25), 10) || 25))
    var breakMins = Math.max(1, Math.min(60, parseInt(setting("breakDuration", 5), 10) || 5))
    var checkInMins = Math.max(1, Math.min(240, parseInt(setting("checkInIntervalMinutes", 30), 10) || 30))
    root.focusDurationMinutes = focusMins
    root.breakDurationMinutes = breakMins
    root.checkInIntervalMinutes = checkInMins
    if (!root._defaultsApplied) {
      root.checkInsEnabled = Boolean(setting("enableCheckIns", true))
      root.soundAlerts = Boolean(setting("soundAlerts", true))
      root.showBarCountdown = Boolean(setting("showBarCountdown", true))
      root.checkInSecondsLeft = checkInMins * 60
      if (!root.timerRunning && root.timerMode === 0) {
        root.totalDuration = focusMins * 60
        root.timeRemaining = focusMins * 60
      }
      root._defaultsApplied = true
    }
  }

  Process {
    id: ensureDir
    command: ["mkdir", "-p", "-m", "700", root.batputerDir]
    running: false
    onExited: configReader.running = true
  }

  // Writes: native atomic writer. Reads: bat_read.py (bounded, O_NOFOLLOW).
  FileView {
    id: configFile
    path: root.configPath
    watchChanges: false
    atomicWrites: true
    printErrors: false
    preload: false
  }

  Process {
    id: configReader
    command: ["python3", root.ioScript, root.configPath, "32768"]
    stdout: StdioCollector {
      onStreamFinished: {
        var parsed = Storage.parseJsonSafe(text, null, 32768)
        var d = Storage.sanitizeConfig(parsed)
        root.callSign = d.callSign
        root.sessionsCompleted = d.sessionsCompleted
        root.totalFocusSeconds = d.totalFocusSeconds
        root.streakDays = d.streakDays
        root.lastActiveDate = d.lastActiveDate
        root.pinnedMissionId = d.pinnedMissionId
        if (parsed && typeof parsed === "object") {
          if (parsed.checkInsEnabled !== undefined) root.checkInsEnabled = d.checkInsEnabled
          if (parsed.soundAlerts !== undefined) root.soundAlerts = d.soundAlerts
          if (parsed.showBarCountdown !== undefined) root.showBarCountdown = d.showBarCountdown
        }
        root.checkStreak()
      }
    }
  }

  Component.onCompleted: {
    applySettingsDefaults()
    ensureDir.running = true
  }

  function saveConfig() {
    var data = Storage.sanitizeConfig({
      callSign: root.callSign,
      sessionsCompleted: root.sessionsCompleted,
      totalFocusSeconds: root.totalFocusSeconds,
      streakDays: root.streakDays,
      lastActiveDate: root.lastActiveDate,
      pinnedMissionId: root.pinnedMissionId,
      checkInsEnabled: root.checkInsEnabled,
      soundAlerts: root.soundAlerts,
      showBarCountdown: root.showBarCountdown
    })
    configFile.setText(JSON.stringify(data) + "\n")
  }

  function checkStreak() {
    var today = new Date().toISOString().split("T")[0]
    if (root.lastActiveDate === "") {
      root.lastActiveDate = today
      root.streakDays = 1
      root.saveConfig()
    } else if (root.lastActiveDate !== today) {
      var last = new Date(root.lastActiveDate)
      var now = new Date(today)
      var diffDays = Math.round((now - last) / (1000 * 60 * 60 * 24))
      if (diffDays === 1) {
        root.streakDays += 1
      } else if (diffDays > 1) {
        root.streakDays = 1
      }
      root.lastActiveDate = today
      root.saveConfig()
    }
  }

  function open() {
    if (panelLoader.item) panelLoader.item.open()
  }

  function close() {
    if (panelLoader.item) panelLoader.item.close()
  }

  function togglePanel() {
    if (panelLoader.item) panelLoader.item.toggle()
  }

  function closeForPopoutSwitch() {
    if (panelLoader.item) panelLoader.item.closeForPopoutSwitch()
  }

  function injectPanel() {
    var target = panelLoader.item
    if (!target) return
    if ("bar" in target) target.bar = root.bar
    if ("settings" in target) target.settings = root.settings
    if ("anchorItem" in target) target.anchorItem = button
    if ("hostWidget" in target) target.hostWidget = root
  }

  function playChime() {
    if (!root.soundAlerts) return
    Quickshell.execDetached([
      "bash", "-c",
      "pw-play \"$1\" 2>/dev/null || paplay \"$1\" 2>/dev/null || aplay \"$1\" 2>/dev/null",
      "--",
      root.localPath("assets/bat_finish.wav")
    ])
  }

  function sendNotification(title, message, urgencyLevel) {
    var bg = Commons.Color.background
    var isLightTheme = bg && ((bg.r * 0.299 + bg.g * 0.587 + bg.b * 0.114) > 0.5)
    var iconName = isLightTheme ? "batman_black.png" : "batman_white.png"
    var iconPath = root.localPath("assets/" + iconName)
    var safeTitle = Storage.neutralizeMarkup(title, 120)
    var safeMessage = message ? Storage.neutralizeMarkup(message, 280) : ""
    var args = [
      "omarchy-notification-send",
      "--app-name", "BatPuter",
      "-i", iconPath,
      "--image", iconPath
    ]
    if (urgencyLevel) {
      args.push("-u", String(urgencyLevel))
    }
    args.push(safeTitle)
    if (safeMessage) {
      args.push(safeMessage)
    }
    Quickshell.execDetached(args)
  }

  function toggleBatSignal() {
    batSignalActive = !batSignalActive
    if (batSignalActive) {
      playChime()
      sendNotification(strings.t("notify.signalOn.title"), strings.t("notify.signalOn.body"))
    } else {
      sendNotification(strings.t("notify.signalOff.title"), strings.t("notify.signalOff.body"))
    }
  }

  function toggleCheckIns() {
    checkInsEnabled = !checkInsEnabled
    if (checkInsEnabled) {
      checkInSecondsLeft = checkInIntervalMinutes * 60
    }
    saveConfig()
  }

  function toggleSoundAlerts() {
    soundAlerts = !soundAlerts
    saveConfig()
  }

  function toggleBarCountdown() {
    showBarCountdown = !showBarCountdown
    saveConfig()
  }

  function startTimer() {
    timerRunning = true
    sendNotification(
      strings.t("notify.focusStart.title"),
      strings.t("notify.focusStart.body").arg(Storage.neutralizeMarkup(root.callSign, 32))
    )
  }

  function pauseTimer() {
    timerRunning = false
  }

  function toggleTimer() {
    if (timerRunning) pauseTimer()
    else startTimer()
  }

  function resetTimer() {
    timerRunning = false
    if (timerMode === -1) {
      timeRemaining = totalDuration
    } else {
      setTimerDuration(timerMode)
    }
  }

  function setTimerDuration(mode) {
    timerMode = mode
    var mins = root.focusDurationMinutes
    if (mode === 1) mins = 60
    else if (mode === 2) mins = root.breakDurationMinutes
    else if (mode === 3) mins = 15
    totalDuration = mins * 60
    timeRemaining = mins * 60
  }

  function setCustomMinutes(mins) {
    if (mins < 1) mins = 1
    if (mins > 180) mins = 180
    timerMode = -1
    totalDuration = mins * 60
    timeRemaining = mins * 60
  }

  function adjustMinutes(delta) {
    var cur = Math.ceil(timeRemaining / 60)
    setCustomMinutes(cur + delta)
  }

  function onTimerFinished() {
    timerRunning = false
    playChime()

    if (timerMode === 0 || timerMode === 1 || timerMode === -1) {
      sessionsCompleted++
      totalFocusSeconds += totalDuration
      root.checkStreak()
      root.saveConfig()
      var rankLabel = strings.t(Storage.getDetectiveRankKey(root.sessionsCompleted))
      sendNotification(
        strings.t("notify.focusDone.title"),
        strings.t("notify.focusDone.body")
          .arg(Storage.neutralizeMarkup(root.callSign, 32))
          .arg(rankLabel)
      )
      setTimerDuration(2)
    } else {
      sendNotification(
        strings.t("notify.breakDone.title"),
        strings.t("notify.breakDone.body").arg(Storage.neutralizeMarkup(root.callSign, 32))
      )
      setTimerDuration(0)
    }
  }

  function triggerCheckIn() {
    var prompt = Storage.getNextCheckInPrompt(root.callSign)
    sendNotification(strings.t("notify.checkIn.title"), prompt, "normal")
    checkInSecondsLeft = checkInIntervalMinutes * 60
  }

  // Idle-safe timers: 1Hz timer runs strictly while a patrol countdown is active;
  // check-in timer ticks once per minute only when periodic check-ins are enabled.
  Timer {
    id: patrolTimer
    interval: 1000
    repeat: true
    running: root.timerRunning
    onTriggered: {
      if (root.timeRemaining > 0) {
        root.timeRemaining--
      } else {
        root.onTimerFinished()
      }
    }
  }

  Timer {
    id: checkInTimer
    interval: 60000
    repeat: true
    running: root.checkInsEnabled
    onTriggered: {
      root.checkInSecondsLeft = Math.max(0, root.checkInSecondsLeft - 60)
      if (root.checkInSecondsLeft <= 0) {
        root.triggerCheckIn()
      }
    }
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  onBarChanged: injectPanel()
  onSettingsChanged: {
    applySettingsDefaults()
    injectPanel()
  }

  Loader {
    id: panelLoader
    active: true
    source: Qt.resolvedUrl("Panel.qml")
    visible: false
    onLoaded: {
      root.injectPanel()
      Qt.callLater(root.injectPanel)
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    labelVisible: false
    hasVisualContent: true
    keepSpace: true
    readonly property bool showingCountdown: !root.vertical && root.timerRunning && root.showBarCountdown
    fixedWidth: showingCountdown ? (barContentRow.implicitWidth + Style.space(14)) : Style.bar.iconSlot
    horizontalMargin: 0
    active: root.timerRunning || root.batSignalActive
    activeColor: Commons.Color.accent
    useActiveColor: true
    tooltipText: root.batSignalActive
      ? strings.t("tooltip.signalActive")
      : (root.timerRunning
          ? (root.activeObjectiveTitle
              ? strings.t("tooltip.patrolWithObjective")
                  .arg(Storage.formatTime(root.timeRemaining))
                  .arg(Storage.neutralizeMarkup(root.activeObjectiveTitle, 60))
              : strings.t("tooltip.patrolRunning").arg(Storage.formatTime(root.timeRemaining)))
          : strings.t("tooltip.idle"))

    Row {
      id: barContentRow
      anchors.centerIn: parent
      spacing: Style.space(5)

      Item {
        width: Style.space(22)
        height: Style.space(22)
        anchors.verticalCenter: parent.verticalCenter

        // Circular Radial Progress Ring
        Canvas {
          id: progressRing
          anchors.fill: parent
          visible: root.timerRunning

          onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            var cx = width / 2
            var cy = height / 2
            var radius = (width / 2) - 1.5
            var progress = (root.totalDuration > 0) ? (root.timeRemaining / root.totalDuration) : 0

            ctx.beginPath()
            ctx.arc(cx, cy, radius, 0, 2 * Math.PI)
            ctx.strokeStyle = Qt.rgba(button.foreground.r, button.foreground.g, button.foreground.b, 0.2)
            ctx.lineWidth = 1.8
            ctx.stroke()

            if (progress > 0) {
              ctx.beginPath()
              var startAngle = -Math.PI / 2
              var endAngle = startAngle + (2 * Math.PI * progress)
              ctx.arc(cx, cy, radius, startAngle, endAngle, false)
              ctx.strokeStyle = (root.timerMode === 2 || root.timerMode === 3) ? "#30d158" : Commons.Color.accent
              ctx.lineWidth = 1.8
              ctx.lineCap = "round"
              ctx.stroke()
            }
          }

          Connections {
            target: root
            function onTimeRemainingChanged() { progressRing.requestPaint() }
            function onTimerRunningChanged() { progressRing.requestPaint() }
          }
        }

        // Centered Batman Cowl Icon with Bat-Signal Halo
        BatmanMaskIcon {
          anchors.centerIn: parent
          iconSize: Style.space(14)
          maskColor: button.foreground
          active: root.timerRunning || root.batSignalActive
          pulsing: root.timerRunning
          batSignalActive: root.batSignalActive
        }
      }

      Text {
        visible: button.showingCountdown
        textFormat: Text.PlainText
        text: Storage.formatTime(root.timeRemaining)
        font.family: button.fontFamily
        font.pixelSize: Style.font.caption
        font.bold: true
        color: (root.timerMode === 2 || root.timerMode === 3) ? "#30d158" : Commons.Color.accent
        anchors.verticalCenter: parent.verticalCenter
      }
    }

    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton) {
        root.togglePanel()
      } else if (mouseButton === Qt.RightButton) {
        root.toggleTimer()
      } else if (mouseButton === Qt.MiddleButton) {
        root.resetTimer()
      }
    }
  }

  IpcHandler {
    target: "batputer"
    function open(): void { root.open() }
    function close(): void { root.close() }
    function show(): void { root.open() }
    function hide(): void { root.close() }
    function toggle(): void { root.togglePanel() }
    function startFocus(): void { root.startTimer() }
    function pauseFocus(): void { root.pauseTimer() }
    function resetFocus(): void { root.resetTimer() }
    function toggleSignal(): void { root.toggleBatSignal() }
    function toggleCountdown(): void { root.toggleBarCountdown() }
    function toggleCheckIns(): void { root.toggleCheckIns() }
    function checkIn(): void { root.triggerCheckIn() }
  }
}
