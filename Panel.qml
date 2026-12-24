import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Storage.js" as Storage

Item {
  id: root

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  property var bar: null
  property string moduleName: "batputer"
  property var settings: ({})
  property var anchorItem: null
  property var hostWidget: null
  readonly property var barIdentity: hostWidget || root

  readonly property bool opened: panelController.open

  function localPath(rel) {
    return decodeURIComponent(String(Qt.resolvedUrl(rel)).replace(/^file:\/\//, ""))
  }

  function open() {
    refreshData()
    panelController.show()
  }

  function close() {
    saveCurrentNote()
    panelController.hide()
  }

  function toggle() {
    if (opened) close()
    else open()
  }

  function closeForPopoutSwitch() {
    close()
  }

  PanelController {
    id: panelController
  }

  readonly property string home: Quickshell.env("HOME") || ""
  readonly property string batputerDir: home + "/.config/omarchy/batputer"

  // User & Configuration State (config is owned by the host BarWidget)
  readonly property string callSign: (root.hostWidget && root.hostWidget.callSign) ? root.hostWidget.callSign : "Batman"
  readonly property real pinnedMissionId: (root.hostWidget && root.hostWidget.pinnedMissionId) ? root.hostWidget.pinnedMissionId : 0

  // Live Telemetry properties
  property string cpuLoad: "0.0"
  property string memUsage: "0%"
  property string diskUsage: "--"
  property string netDown: "0 KB/s"
  property string netUp: "0 KB/s"
  property real lastRxBytes: 0
  property real lastTxBytes: 0

  // Data models with strict bounded fallbacks
  property var agendaList: []
  property string caseFilter: "all" // "all" | "active" | "resolved"
  readonly property int activeCaseCount: root.agendaList.filter(function(it) { return it && !it.completed }).length
  readonly property int resolvedCaseCount: root.agendaList.filter(function(it) { return it && it.completed }).length
  readonly property var filteredAgendaList: {
    if (root.caseFilter === "active") {
      return root.agendaList.filter(function(it) { return it && !it.completed })
    }
    if (root.caseFilter === "resolved") {
      return root.agendaList.filter(function(it) { return it && it.completed })
    }
    return root.agendaList
  }
  readonly property var activeObjective: Storage.selectActiveObjective(root.agendaList, root.pinnedMissionId)

  onActiveObjectiveChanged: {
    if (root.hostWidget) {
      root.hostWidget.activeObjectiveTitle = root.activeObjective ? String(root.activeObjective.title || "") : ""
    }
  }

  property var notesData: ({ activeTab: 0, tabs: [
    { title: "Daily Log", content: "# DAILY MISSION LOG\n- Status: All systems operational\n- Focus: Complete primary objectives." },
    { title: "Scratchpad", content: "Quick ideas, tactical observations, thoughts..." },
    { title: "Snippets", content: "# USEFUL COMMANDS\nomarchy theme current\nhyprctl reload" }
  ]})
  property int activeNoteTabIndex: 0
  property int currentTab: 0
  property string newMissionTitle: ""
  property string newMissionPriority: "alpha"

  // Interactive Alfred Tactical Console state (bounded in-memory log)
  property string alfredQuery: ""
  property var alfredLog: []

  readonly property string agendaPath: root.batputerDir + "/agenda.json"
  readonly property string notesPath: root.batputerDir + "/notes.json"
  readonly property string ioScript: root.localPath("bat_read.py")

  Process {
    id: ensureDir
    command: ["mkdir", "-p", "-m", "700", root.batputerDir]
    running: false
    onExited: { agendaReader.running = true; notesReader.running = true }
  }

  // Writes: native atomic writer. Reads: bat_read.py (bounded, O_NOFOLLOW).
  FileView {
    id: agendaFile
    path: root.agendaPath
    watchChanges: false
    atomicWrites: true
    printErrors: false
    preload: false
  }

  FileView {
    id: notesFile
    path: root.notesPath
    watchChanges: false
    atomicWrites: true
    printErrors: false
    preload: false
  }

  Process {
    id: agendaReader
    command: ["python3", root.ioScript, root.agendaPath, "65536"]
    stdout: StdioCollector {
      onStreamFinished: root.agendaList = Storage.sanitizeAgenda(Storage.parseJsonSafe(text, [], 65536))
    }
  }

  Process {
    id: notesReader
    command: ["python3", root.ioScript, root.notesPath, "131072"]
    stdout: StdioCollector {
      onStreamFinished: root.applyNotes(Storage.sanitizeNotes(Storage.parseJsonSafe(text, null, 131072)))
    }
  }

  function applyNotes(data) {
    root.notesData = data
    root.activeNoteTabIndex = Math.min(Math.max(0, data.activeTab || 0), data.tabs.length - 1)
    if (hudContent && data.tabs[root.activeNoteTabIndex]) {
      hudContent.setNoteText(data.tabs[root.activeNoteTabIndex].content || "")
    }
  }

  Process {
    id: clipboardCopyProcess
    property string payload: ""
    command: ["wl-copy"]
    stdinEnabled: true
    onStarted: {
      write(payload + "\n")
      payload = ""
    }
  }

  // Telemetry: Direct df Process without temporary file
  Process {
    id: diskProc
    command: ["df", "-h", "/"]
    stdout: SplitParser {
      onRead: function(line) {
        var parts = line.trim().split(/\s+/)
        if (parts.length >= 5 && parts[0] !== "Filesystem") {
          root.diskUsage = (parts[2] + "/" + parts[1]).substring(0, 20)
        }
      }
    }
  }

  // Telemetry FileViews (Standard system /proc endpoints)
  FileView {
    id: loadFile
    path: "/proc/loadavg"
    watchChanges: true
    printErrors: false
    onLoaded: {
      var parts = text().trim().split(" ")
      if (parts.length > 0) root.cpuLoad = parts[0].substring(0, 10)
    }
  }

  FileView {
    id: memFile
    path: "/proc/meminfo"
    watchChanges: true
    printErrors: false
    onLoaded: {
      var txt = text()
      var matchTotal = txt.match(/MemTotal:\s+(\d+)/)
      var matchAvail = txt.match(/MemAvailable:\s+(\d+)/)
      if (matchTotal && matchAvail) {
        var total = parseInt(matchTotal[1], 10)
        var avail = parseInt(matchAvail[1], 10)
        var used = total - avail
        var pct = Math.round((used / total) * 100)
        root.memUsage = pct + "%"
      }
    }
  }

  FileView {
    id: netFile
    path: "/proc/net/dev"
    watchChanges: true
    printErrors: false
    onLoaded: {
      root.updateNetStats(text())
    }
  }

  Component.onCompleted: {
    ensureDir.running = true
    root.refreshData()
  }

  onOpenedChanged: {
    if (root.opened) {
      root.refreshData()
    }
  }

  Timer {
    interval: 2000
    repeat: true
    running: root.opened
    onTriggered: {
      loadFile.reload()
      memFile.reload()
      netFile.reload()
      diskProc.running = true
    }
  }

  function updateNetStats(text) {
    if (!text) return
    var lines = text.split("\n")
    var totalRx = 0
    var totalTx = 0
    for (var i = 2; i < lines.length; i++) {
      var line = lines[i].trim()
      if (!line || line.indexOf("lo:") === 0) continue
      var parts = line.split(/\s+/)
      if (parts.length >= 10) {
        var rx = parseInt(parts[1], 10) || 0
        var tx = parseInt(parts[9], 10) || 0
        totalRx += rx
        totalTx += tx
      }
    }
    if (root.lastRxBytes > 0 && totalRx >= root.lastRxBytes) {
      var rxDiff = (totalRx - root.lastRxBytes) / 2
      var txDiff = (totalTx - root.lastTxBytes) / 2
      root.netDown = Storage.formatSpeed(rxDiff)
      root.netUp = Storage.formatSpeed(txDiff)
    }
    root.lastRxBytes = totalRx
    root.lastTxBytes = totalTx
  }

  function refreshData() {
    diskProc.running = true
    agendaReader.running = true
    notesReader.running = true
    loadFile.reload()
    memFile.reload()
    netFile.reload()
  }

  function saveCurrentNote() {
    if (!hudContent) return
    var data = Storage.sanitizeNotes(root.notesData)
    if (!data || !data.tabs || data.tabs.length === 0) return
    if (!data.tabs[root.activeNoteTabIndex]) return

    data.tabs[root.activeNoteTabIndex].content = hudContent.getNoteText().substring(0, 16384)
    data.activeTab = root.activeNoteTabIndex
    root.notesData = data

    notesFile.setText(JSON.stringify(data) + "\n")
  }

  function appendNoteLine(entry) {
    var safeEntry = String(entry || "").trim().substring(0, 180)
    if (!safeEntry) return
    var data = Storage.sanitizeNotes(root.notesData)
    if (!data || !data.tabs || data.tabs.length === 0) return
    var cur = data.tabs[0].content || ""
    var prefix = cur.length > 0 && cur.charAt(cur.length - 1) !== "\n" ? "\n" : ""
    data.tabs[0].content = (cur + prefix + "- " + safeEntry).substring(0, 16384)
    root.notesData = data
    if (root.activeNoteTabIndex === 0 && hudContent) {
      hudContent.setNoteText(data.tabs[0].content)
    }
    notesFile.setText(JSON.stringify(data) + "\n")
  }

  function switchNoteTab(idx) {
    saveCurrentNote()
    root.activeNoteTabIndex = idx
    if (root.notesData && root.notesData.tabs && root.notesData.tabs[idx] && hudContent) {
      hudContent.setNoteText(root.notesData.tabs[idx].content || "")
    }
  }

  function addMission(customTitle, customPriority) {
    var rawTitle = customTitle !== undefined ? String(customTitle) : root.newMissionTitle
    var title = rawTitle.trim().substring(0, 140)
    if (!title) return
    var priority = customPriority || root.newMissionPriority || "alpha"
    var list = root.agendaList.slice(0, 49)
    list.unshift({
      id: Date.now(),
      title: title,
      section: "today",
      priority: priority,
      completed: false,
      created: new Date().toISOString().split("T")[0]
    })
    root.agendaList = Storage.sanitizeAgenda(list)
    if (customTitle === undefined) root.newMissionTitle = ""
    saveMissions(root.agendaList)
  }

  function toggleMission(id) {
    var list = root.agendaList.map(function(it) {
      return it.id === id ? Object.assign({}, it, { completed: !it.completed }) : it
    })
    root.agendaList = list
    if (root.hostWidget && Number(root.hostWidget.pinnedMissionId) === Number(id)) {
      root.hostWidget.pinnedMissionId = 0
      root.hostWidget.saveConfig()
    }
    saveMissions(list)
  }

  function pinMission(id) {
    if (!root.hostWidget) return
    var numericId = Number(id) || 0
    if (Number(root.hostWidget.pinnedMissionId) === numericId) {
      root.hostWidget.pinnedMissionId = 0
    } else {
      root.hostWidget.pinnedMissionId = numericId
    }
    root.hostWidget.saveConfig()
  }

  function deleteMission(id) {
    var list = root.agendaList.filter(function(it) { return it.id !== id })
    root.agendaList = list
    if (root.hostWidget && Number(root.hostWidget.pinnedMissionId) === Number(id)) {
      root.hostWidget.pinnedMissionId = 0
      root.hostWidget.saveConfig()
    }
    saveMissions(list)
  }

  function sendNotification(title, message) {
    var bg = Commons.Color.background
    var isLightTheme = bg && ((bg.r * 0.299 + bg.g * 0.587 + bg.b * 0.114) > 0.5)
    var iconName = isLightTheme ? "batman_black.png" : "batman_white.png"
    var iconPath = root.localPath("assets/" + iconName)

    Quickshell.execDetached([
      "omarchy-notification-send",
      "--app-name", "BatPuter",
      "-i", iconPath,
      "--image", iconPath,
      Storage.neutralizeMarkup(title, 120),
      Storage.neutralizeMarkup(message, 280)
    ])
  }

  function clearResolvedMissions() {
    var list = root.agendaList.filter(function(it) { return !it.completed })
    root.agendaList = list
    saveMissions(list)
    sendNotification(strings.t("notify.casesCleared.title"), strings.t("notify.casesCleared.body"))
  }

  function saveMissions(list) {
    var cleanList = Storage.sanitizeAgenda(list)
    root.agendaList = cleanList
    agendaFile.setText(JSON.stringify(cleanList) + "\n")
  }

  function promoteNoteToCase() {
    if (!hudContent) return
    var txt = hudContent.getNoteText().trim()
    if (!txt) return
    var firstLine = txt.split("\n")[0].replace(/^[#\-\*\s]+/, "").trim().substring(0, 140)
    if (!firstLine) firstLine = "Forensic Note Objective"

    addMission(firstLine, "alpha")
    root.currentTab = 1
    sendNotification(strings.t("notify.casePromoted.title"), strings.t("notify.casePromoted.body"))
  }

  function submitAlfredQuery(customQuery) {
    var q = (customQuery !== undefined ? String(customQuery) : root.alfredQuery).trim().substring(0, 200)
    if (!q) return
    var now = new Date()
    var stamp = (now.getHours() < 10 ? "0" : "") + now.getHours() + ":" + (now.getMinutes() < 10 ? "0" : "") + now.getMinutes()
    var result = Storage.queryAlfred(q, {
      callSign: root.callSign,
      agendaList: root.agendaList,
      pinnedMissionId: root.pinnedMissionId,
      sessionsCompleted: root.hostWidget ? root.hostWidget.sessionsCompleted : 0,
      totalFocusSeconds: root.hostWidget ? root.hostWidget.totalFocusSeconds : 0,
      streakDays: root.hostWidget ? root.hostWidget.streakDays : 1,
      timerRunning: root.hostWidget ? root.hostWidget.timerRunning : false,
      timeRemaining: root.hostWidget ? root.hostWidget.timeRemaining : 0,
      cpuLoad: root.cpuLoad,
      memUsage: root.memUsage,
      diskUsage: root.diskUsage,
      netDown: root.netDown,
      netUp: root.netUp
    })
    if (result.action === "addCase" && result.payload) {
      root.addMission(result.payload, "alpha")
    } else if (result.action === "appendNote" && result.payload) {
      root.appendNoteLine(result.payload)
    } else if (result.action === "pinCase" && result.payload) {
      if (root.hostWidget) {
        root.hostWidget.pinnedMissionId = Number(result.payload) || 0
        root.hostWidget.saveConfig()
      }
    }
    var updated = root.alfredLog.slice(0, 4)
    updated.unshift({ role: "alfred", text: result.reply, time: stamp })
    updated.unshift({ role: "user", text: q, time: stamp })
    root.alfredLog = updated.slice(0, 6)
    if (customQuery === undefined) root.alfredQuery = ""
  }

  function exportDebrief() {
    var report = Storage.generateDebriefReport(
      root.callSign,
      root.hostWidget ? root.hostWidget.sessionsCompleted : 0,
      root.hostWidget ? root.hostWidget.totalFocusSeconds : 0,
      root.hostWidget ? root.hostWidget.streakDays : 1,
      root.agendaList,
      root.notesData,
      root.pinnedMissionId
    )
    clipboardCopyProcess.payload = report
    clipboardCopyProcess.running = true
    sendNotification(strings.t("notify.debriefCopied.title"), strings.t("notify.debriefCopied.body"))
  }

  // Copies tactical context via wl-copy stdin and launches `omarchy agent`
  // with zero private data in argv.
  function launchCodingAgentWithBrief() {
    var report = Storage.generateDebriefReport(
      root.callSign,
      root.hostWidget ? root.hostWidget.sessionsCompleted : 0,
      root.hostWidget ? root.hostWidget.totalFocusSeconds : 0,
      root.hostWidget ? root.hostWidget.streakDays : 1,
      root.agendaList,
      root.notesData,
      root.pinnedMissionId
    )
    var q = root.alfredQuery.trim().substring(0, 200)
    if (q) {
      report += "\n\n### Current Question\n" + q
    }
    clipboardCopyProcess.payload = report
    clipboardCopyProcess.running = true
    sendNotification(strings.t("notify.agentContextCopied.title"), strings.t("notify.agentContextCopied.body"))
    Quickshell.execDetached(["omarchy", "agent"])
    root.close()
  }

  KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root.barIdentity
    bar: root.bar
    open: root.opened
    contentWidth: Style.space(520)
    contentHeight: Style.space(620)

    HudContent {
      id: hudContent
      anchors.fill: parent
      panelRoot: root
      strings: strings
    }
  }
}
