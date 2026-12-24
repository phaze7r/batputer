.pragma library

function formatTime(seconds) {
  var safe = Math.max(0, Math.floor(Number(seconds) || 0));
  var mins = Math.floor(safe / 60);
  var secs = safe % 60;
  return (mins < 10 ? "0" : "") + mins + ":" + (secs < 10 ? "0" : "") + secs;
}

function formatDuration(totalSeconds) {
  var safe = Math.max(0, Math.floor(Number(totalSeconds) || 0));
  var hrs = Math.floor(safe / 3600);
  var mins = Math.floor((safe % 3600) / 60);
  if (hrs > 0) {
    return hrs + "h " + mins + "m";
  }
  return mins + "m";
}

function formatSpeed(bytesPerSec) {
  var safe = Math.max(0, Number(bytesPerSec) || 0);
  if (safe >= 1048576) {
    return (safe / 1048576).toFixed(1) + " MB/s";
  }
  if (safe >= 1024) {
    return (safe / 1024).toFixed(0) + " KB/s";
  }
  return Math.round(safe) + " B/s";
}

// Neutralize markup-shaped text before passing dynamic strings into shared
// Omarchy components (tooltips, desktop notifications) whose internal Text
// format the plugin cannot force to PlainText.
function neutralizeMarkup(text, maxLen) {
  if (text === null || text === undefined) return "";
  var limit = (typeof maxLen === "number" && maxLen > 0) ? Math.floor(maxLen) : 240;
  var cleaned = String(text)
    .replace(/[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]/g, "")
    .replace(/</g, "\u2039")
    .replace(/>/g, "\u203A")
    .trim();
  if (cleaned.length > limit) {
    cleaned = cleaned.substring(0, limit);
  }
  return cleaned;
}

// Bounded and Safe JSON Parser (Max Byte Limit)
function parseJsonSafe(text, fallback, maxBytes) {
  try {
    if (!text || typeof text !== "string" || text.trim() === "") return fallback;
    var limit = maxBytes || 65536; // Default 64KB bound
    if (text.length > limit) {
      console.warn("BatPuter: Payload exceeded maximum byte limit (" + text.length + " > " + limit + ")");
      return fallback;
    }
    return JSON.parse(text);
  } catch (e) {
    console.warn("BatPuter JSON parse error:", e);
    return fallback;
  }
}

// Strict Bounded Config Sanitizer (backward-compatible with v3.x config.json)
function sanitizeConfig(raw) {
  if (!raw || typeof raw !== "object") raw = {};
  var callSign = typeof raw.callSign === "string" ? raw.callSign.trim().substring(0, 32) : "Batman";
  if (!callSign) callSign = "Batman";
  var pinned = Number(raw.pinnedMissionId);
  if (!isFinite(pinned) || pinned <= 0) pinned = 0;
  return {
    callSign: callSign,
    sessionsCompleted: Math.max(0, Math.min(100000, parseInt(raw.sessionsCompleted, 10) || 0)),
    totalFocusSeconds: Math.max(0, Math.min(100000000, parseInt(raw.totalFocusSeconds, 10) || 0)),
    streakDays: Math.max(1, Math.min(10000, parseInt(raw.streakDays, 10) || 1)),
    lastActiveDate: (typeof raw.lastActiveDate === "string" && /^\d{4}-\d{2}-\d{2}$/.test(raw.lastActiveDate)) ? raw.lastActiveDate : "",
    pinnedMissionId: Math.floor(pinned),
    checkInsEnabled: raw.checkInsEnabled === undefined ? true : Boolean(raw.checkInsEnabled),
    soundAlerts: raw.soundAlerts === undefined ? true : Boolean(raw.soundAlerts),
    showBarCountdown: raw.showBarCountdown === undefined ? true : Boolean(raw.showBarCountdown)
  };
}

// Strict Bounded Agenda Sanitizer (Max 50 items, max 140 chars per title)
function sanitizeAgenda(raw) {
  if (!Array.isArray(raw)) return [];
  var list = raw.slice(0, 50);
  var validPriorities = { "omega": 1, "alpha": 1, "beta": 1, "gamma": 1 };
  var result = [];
  for (var i = 0; i < list.length; i++) {
    var it = list[i];
    if (!it || typeof it !== "object") continue;
    var title = typeof it.title === "string" ? it.title.trim().substring(0, 140) : (typeof it.text === "string" ? it.text.trim().substring(0, 140) : "");
    if (!title) continue;
    var p = typeof it.priority === "string" ? it.priority.toLowerCase().trim() : "alpha";
    if (!validPriorities[p]) p = "alpha";
    result.push({
      id: Number(it.id) || (Date.now() + i),
      title: title,
      section: typeof it.section === "string" ? it.section.substring(0, 20) : "today",
      priority: p,
      completed: Boolean(it.completed),
      created: (typeof it.created === "string" && /^\d{4}-\d{2}-\d{2}$/.test(it.created)) ? it.created : new Date().toISOString().split("T")[0]
    });
  }
  return result;
}

// Strict Bounded Notes Sanitizer (Max 5 tabs, max 16KB per tab)
function sanitizeNotes(raw) {
  var fallback = {
    activeTab: 0,
    tabs: [
      { title: "Daily Log", content: "# DAILY MISSION LOG\n- Status: All systems operational\n- Focus: Complete primary objectives." },
      { title: "Scratchpad", content: "Quick ideas, tactical observations, thoughts..." },
      { title: "Snippets", content: "# USEFUL COMMANDS\nomarchy theme current\nhyprctl reload" }
    ]
  };
  if (!raw || typeof raw !== "object") return fallback;
  var tabs = Array.isArray(raw.tabs) ? raw.tabs.slice(0, 5) : fallback.tabs;
  var cleanTabs = [];
  for (var i = 0; i < tabs.length; i++) {
    var t = tabs[i];
    if (!t || typeof t !== "object") continue;
    var title = typeof t.title === "string" ? t.title.trim().substring(0, 32) : ("Tab " + (i + 1));
    var content = typeof t.content === "string" ? t.content.substring(0, 16384) : "";
    cleanTabs.push({ title: title || ("Tab " + (i + 1)), content: content });
  }
  if (cleanTabs.length === 0) cleanTabs = fallback.tabs;
  var activeTab = Math.max(0, Math.min(cleanTabs.length - 1, parseInt(raw.activeTab, 10) || 0));
  return { activeTab: activeTab, tabs: cleanTabs };
}

// Threat Priority Weight (for ranking & active objective selection)
function priorityWeight(priority) {
  switch (String(priority || "").toLowerCase()) {
    case "critical":
    case "omega":
      return 4;
    case "high":
    case "alpha":
      return 3;
    case "medium":
    case "beta":
      return 2;
    case "low":
    case "gamma":
      return 1;
    default:
      return 0;
  }
}

// Pick pinned unresolved case if valid, otherwise highest-priority unresolved case
function selectActiveObjective(agendaList, pinnedId) {
  if (!Array.isArray(agendaList) || agendaList.length === 0) return null;
  var pinNum = Number(pinnedId) || 0;
  if (pinNum > 0) {
    for (var i = 0; i < agendaList.length; i++) {
      var candidate = agendaList[i];
      if (candidate && !candidate.completed && Number(candidate.id) === pinNum) {
        return candidate;
      }
    }
  }
  var best = null;
  var bestWeight = -1;
  for (var j = 0; j < agendaList.length; j++) {
    var it = agendaList[j];
    if (!it || it.completed) continue;
    var w = priorityWeight(it.priority);
    if (w > bestWeight) {
      best = it;
      bestWeight = w;
    }
  }
  return best;
}

// Detective Threat Level Colors
function priorityColor(priority, fallbackAccent) {
  switch (priority) {
    case "critical":
    case "omega":
      return "#ff3b30"; // Omega Level Threat (Red)
    case "high":
    case "alpha":
      return "#ff9500"; // Alpha Level Threat (Amber/Orange)
    case "medium":
    case "beta":
      return "#ffd60a"; // Beta Level Threat (Yellow)
    case "low":
    case "gamma":
      return "#30d158"; // Gamma Level Threat (Green)
    default:
      return fallbackAccent || "#00d2ff";
  }
}

// Detective Threat Labels
function priorityLabel(priority) {
  switch (priority) {
    case "critical":
    case "omega":
      return "OMEGA";
    case "high":
    case "alpha":
      return "ALPHA";
    case "medium":
    case "beta":
      return "BETA";
    case "low":
    case "gamma":
      return "GAMMA";
    default:
      return "CASE";
  }
}

function getDetectiveRank(sessions) {
  if (sessions >= 25) return "The Dark Knight";
  if (sessions >= 10) return "Caped Crusader";
  if (sessions >= 3) return "Gotham Detective";
  return "Cadet Investigator";
}

function getDetectiveRankKey(sessions) {
  if (sessions >= 25) return "rank.darkKnight";
  if (sessions >= 10) return "rank.crusader";
  if (sessions >= 3) return "rank.detective";
  return "rank.cadet";
}

function getNextCheckInPrompt(callSign) {
  var name = neutralizeMarkup(callSign || "Batman", 32) || "Batman";
  var prompts = [
    "Status report, " + name + ". Gotham surveillance telemetry is active. What is your primary objective?",
    "Alfred here. The Batcave computer has compiled forensic data. Do you require tactical analysis, " + name + "?",
    "Batcave Diagnostics: " + name + ", remember to monitor your physical vitals and stay hydrated during deep surveillance.",
    "Detective Protocol: Eliminating cognitive clutter is key to solving the case. Review your Active Dossiers, " + name + ".",
    "Wayne Tech Alert: Perimeter sensors are quiet. Proceed with your current tactical investigation, " + name + ".",
    "Alfred Check-in: The city relies on your sharp focus, " + name + ". Have you completed your current milestone?"
  ];
  return prompts[Math.floor(Math.random() * prompts.length)];
}

// Interactive Offline Alfred Deduction Engine (zero network, bounded output)
function queryAlfred(input, ctx) {
  var safeInput = String(input || "").trim().substring(0, 200);
  var lower = safeInput.toLowerCase();
  var c = ctx || {};
  var callSign = neutralizeMarkup(c.callSign || "Batman", 32) || "Batman";
  var agenda = Array.isArray(c.agendaList) ? c.agendaList : [];
  var active = [];
  var resolved = 0;
  var urgentCount = 0;
  for (var i = 0; i < agenda.length; i++) {
    var it = agenda[i];
    if (!it) continue;
    if (it.completed) {
      resolved++;
    } else {
      active.push(it);
      if (it.priority === "omega" || it.priority === "alpha") urgentCount++;
    }
  }
  active.sort(function(a, b) {
    return priorityWeight(b.priority) - priorityWeight(a.priority);
  });

  function clipReply(text, action, payload) {
    return {
      reply: String(text || "").substring(0, 600),
      action: action || "",
      payload: payload === undefined || payload === null ? "" : String(payload)
    };
  }

  // Action command: case: <title> or todo: <title>
  var caseMatch = safeInput.match(/^(?:case|todo|add)\s*:\s*(.+)$/i);
  if (caseMatch && caseMatch[1].trim()) {
    var newTitle = caseMatch[1].trim().substring(0, 140);
    return clipReply(
      "Logged new ALPHA dossier: \"" + newTitle + "\". Ready for target lock, " + callSign + ".",
      "addCase",
      newTitle
    );
  }

  // Action command: note: <text>
  var noteMatch = safeInput.match(/^(?:note|log)\s*:\s*(.+)$/i);
  if (noteMatch && noteMatch[1].trim()) {
    var newNote = noteMatch[1].trim().substring(0, 180);
    return clipReply(
      "Appended entry to Daily Log, " + callSign + ".",
      "appendNote",
      newNote
    );
  }

  // Tactical Sitrep / Status
  if (/\b(sitrep|status|report|summary|brief)\b/.test(lower)) {
    var sessions = Math.max(0, parseInt(c.sessionsCompleted, 10) || 0);
    var streak = Math.max(1, parseInt(c.streakDays, 10) || 1);
    var rank = getDetectiveRank(sessions);
    var focusText = formatDuration(c.totalFocusSeconds || 0);
    var timerState = c.timerRunning
      ? ("Patrol active (" + formatTime(c.timeRemaining || 0) + " left).")
      : "Patrol standing by.";
    return clipReply(
      "Sitrep for " + callSign + " [" + rank + "]: " +
      active.length + " active (" + urgentCount + " high-threat), " +
      resolved + " resolved. Patrol total: " + focusText +
      " across " + sessions + " mission(s), " + streak + "d streak. " + timerState
    );
  }

  // Next Priority / Target Lock
  if (/\b(next|focus|priority|target|lock)\b/.test(lower)) {
    var topCase = selectActiveObjective(agenda, c.pinnedMissionId);
    if (!topCase) {
      return clipReply("All case files are resolved, " + callSign + ". Log a new dossier with \"case: <task>\".");
    }
    var lbl = priorityLabel(topCase.priority);
    var titleText = (topCase.title || "").substring(0, 120);
    return clipReply(
      "Primary recommendation: [" + lbl + "] " + titleText +
      ". Target lock engaged on the Patrol chronometer.",
      "pinCase",
      topCase.id
    );
  }

  // Sprint Plan
  if (/\b(plan|sprint|roadmap|schedule)\b/.test(lower)) {
    if (active.length === 0) {
      return clipReply("No open objectives to schedule, " + callSign + ". Take a recharge sprint or log new cases.");
    }
    var planLines = ["Proposed 25m patrol sequence:"];
    var count = Math.min(4, active.length);
    for (var j = 0; j < count; j++) {
      var item = active[j];
      planLines.push((j + 1) + ". [" + priorityLabel(item.priority) + "] " + (item.title || "").substring(0, 64) + " — 25m");
    }
    if (active.length > 4) {
      planLines.push("+" + (active.length - 4) + " queued dossier(s) behind this cycle.");
    }
    return clipReply(planLines.join("\n"));
  }

  // System Vitals / Telemetry
  if (/\b(vitals|telemetry|system|diag|cpu|ram|mem|disk|net)\b/.test(lower)) {
    var memStr = String(c.memUsage || "0%");
    var memNum = parseInt(memStr, 10) || 0;
    var cpuStr = String(c.cpuLoad || "0.0");
    var diskStr = String(c.diskUsage || "--");
    var downStr = String(c.netDown || "0 KB/s");
    var upStr = String(c.netUp || "0 KB/s");
    var advice = memNum >= 85
      ? "Memory pressure is elevated; consider closing idle surfaces."
      : "Nominal headroom for deep tactical work.";
    return clipReply(
      "Batcave Vitals — CPU Load: " + cpuStr + " | RAM: " + memStr +
      " | Disk: " + diskStr + " | Net: ↓" + downStr + " ↑" + upStr + ". " + advice
    );
  }

  // Contextual fallback
  var fallbackTarget = selectActiveObjective(agenda, c.pinnedMissionId);
  var targetNote = fallbackTarget
    ? (" Top dossier: [" + priorityLabel(fallbackTarget.priority) + "] " + (fallbackTarget.title || "").substring(0, 80) + ".")
    : "";
  return clipReply(
    "Acknowledged, " + callSign + ". " + active.length + " active case(s) remain." + targetNote +
    " Try: sitrep, next, plan, vitals, \"case: <task>\", or click Copy Brief & Launch Agent for deep analysis."
  );
}

function generateDebriefReport(callSign, sessions, focusSeconds, streak, agendaList, notesData, pinnedMissionId) {
  var today = new Date().toISOString().split("T")[0];
  var safeCallSign = (callSign || "Batman").substring(0, 32);
  var rank = getDetectiveRank(sessions);
  var totalTime = formatDuration(focusSeconds);

  var lines = [];
  lines.push("# Wayne Tech Tactical Debrief // " + today);
  lines.push("**Detective:** " + safeCallSign);
  lines.push("**Rank:** " + rank + " | **Active Streak:** " + (streak || 1) + " Days");
  lines.push("**Patrol Surveillance:** " + totalTime + " (" + sessions + " missions completed)");

  var activeObj = selectActiveObjective(agendaList, pinnedMissionId);
  if (activeObj) {
    lines.push("**Target Lock:** `[" + priorityLabel(activeObj.priority) + "]` " + (typeof activeObj.title === "string" ? activeObj.title : "").substring(0, 140));
  }
  lines.push("");

  lines.push("### Resolved Objectives");
  var completedCount = 0;
  if (agendaList && Array.isArray(agendaList)) {
    for (var i = 0; i < agendaList.length; i++) {
      var item = agendaList[i];
      if (item && item.completed) {
        var itemTitle = (typeof item.title === "string" ? item.title : (item.text || "")).substring(0, 140);
        lines.push("- [x] `[" + priorityLabel(item.priority) + "]` " + itemTitle);
        completedCount++;
      }
    }
  }
  if (completedCount === 0) lines.push("- *No resolved cases logged today.*");

  lines.push("\n### Active Case Files");
  var activeCount = 0;
  if (agendaList && Array.isArray(agendaList)) {
    for (var j = 0; j < agendaList.length; j++) {
      var it = agendaList[j];
      if (it && !it.completed) {
        var itTitle = (typeof it.title === "string" ? it.title : (it.text || "")).substring(0, 140);
        lines.push("- [ ] `[" + priorityLabel(it.priority) + "]` " + itTitle);
        activeCount++;
      }
    }
  }
  if (activeCount === 0) lines.push("- *All active cases resolved.*");

  lines.push("\n### Forensic Summary");
  if (notesData && notesData.tabs && Array.isArray(notesData.tabs) && notesData.tabs.length > 0) {
    var primaryNote = (notesData.tabs[0] && typeof notesData.tabs[0].content === "string") ? notesData.tabs[0].content : "";
    lines.push(primaryNote.trim().substring(0, 500) + (primaryNote.length > 500 ? "\n..." : ""));
  } else {
    lines.push("*No notes recorded.*");
  }

  lines.push("\n---\n*Transmitted securely via BatPuter v4.0 // Omarchy*");
  return lines.join("\n");
}
