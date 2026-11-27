import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "engine"
import "ui"
import "activities"

// Serviço da ilha: uma instância só para o shell inteiro. Segura o engine,
// as fontes de atividade e uma superfície (layer) por tela. O widget da barra
// (Island.qml) só reserva o espaço no centro e repassa os ajustes.
Item {
  id: root

  // Injetados pelo shell.
  property var shell: null
  property var manifest: null

  readonly property string pluginDir: decodeURIComponent(String(Qt.resolvedUrl(".")).replace(/^file:\/\//, ""))
  readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
  readonly property string stateDir: (Quickshell.env("HOME") || "") + "/.local/state/omarchy"

  // ---------------------------------------------------------- ajustes
  // O widget repassa o bloco do shell.json; os padrões ficam aqui.
  property var settings: ({})
  function setting(name, fallback) {
    var v = settings ? settings[name] : undefined
    return v === undefined || v === null ? fallback : v
  }
  readonly property string clockFormat: setting("clockFormat", "dddd HH:mm")
  readonly property string clockFormatAlt: setting("clockFormatAlt", "d MMMM 'W'ww yyyy")
  readonly property bool expandOnHover: setting("expandOnHover", true)
  readonly property bool sounds: setting("sounds", false)
  readonly property string whatsappMatch: setting("whatsappMatch", "whatsapp")
  readonly property bool mirrorNotifications: setting("mirrorNotifications", false)
  readonly property bool volumeOsd: setting("volumeOsd", false)
  readonly property bool watchAgents: setting("agents", true)

  // ------------------------------------------------------------ barra
  readonly property var barApi: shell && shell.bar ? shell.bar : null
  readonly property bool barVisible: barApi ? !barApi.barHidden && barApi.position === "top" : true
  readonly property string fontFamily: barApi && barApi.fontFamily ? barApi.fontFamily : Style.font.family
  function barSizeFor(screen) {
    var s = barApi && typeof barApi.barSizeFor === "function" ? barApi.barSizeFor(String(screen ? screen.name : "")) : 0
    return s > 0 ? s : Style.bar.sizeHorizontal
  }

  property int compactSpan: 160
  function reportSpan(px) { if (px > 0 && Math.abs(px - compactSpan) >= 1) compactSpan = px }

  // ------------------------------------------------------------ núcleo
  Engine { id: islandEngine }
  Palette { id: islandPalette }
  readonly property alias engine: islandEngine
  readonly property alias pal: islandPalette

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  function t(key) { return strings.t(key) }

  function run(argv) { Quickshell.execDetached(argv) }

  // Sons do tema (opcional, desligado por padrão).
  function playSound(name) {
    if (!sounds) return
    var path = Commons.Color.currentThemePath + "/sounds/" + name + ".opus"
    run(["sh", "-c", "[ -f \"$1\" ] && exec pw-play \"$1\"", "island-sound", path])
  }

  // ----------------------------------------------------------- relógio
  property bool clockAlt: false
  function cycleClockFormat() { clockAlt = !clockAlt }
  property date now: new Date()
  Timer {
    interval: 1000
    running: true
    repeat: true
    // Alinha no minuto quando o formato não mostra segundos.
    onTriggered: {
      var d = new Date()
      if (/s/.test(root.clockAlt ? root.clockFormatAlt : root.clockFormat) || d.getSeconds() === 0 || d.getMinutes() !== root.now.getMinutes())
        root.now = d
    }
  }
  function isoWeek(d) {
    var t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()))
    var day = t.getUTCDay() || 7
    t.setUTCDate(t.getUTCDate() + 4 - day)
    var y0 = new Date(Date.UTC(t.getUTCFullYear(), 0, 1))
    return Math.ceil(((t - y0) / 86400000 + 1) / 7)
  }
  function formatDate(d, fmt) {
    var w = String(isoWeek(d))
    return d.toLocaleString(Qt.locale(Commons.I18n.formatLocale), String(fmt).replace(/ww/g, "'" + w + "'").replace(/''/g, ""))
  }
  readonly property string clockText: formatDate(now, clockAlt ? clockFormatAlt : clockFormat)

  // --------------------------------------------------------------- DND
  property bool dnd: false
  FileView {
    path: root.stateDir + "/notifications/quiet.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      try { root.dnd = JSON.parse(text()).dnd === true } catch (e) { root.dnd = false }
    }
  }

  readonly property int agentsCount: {
    if (!watchAgents || !probe || !probe.agents) return 0
    var n = 0
    for (var k in probe.agents) n += Math.max(0, Number(probe.agents[k]) || 0)
    return n
  }
  readonly property string agentsSummary: {
    if (!probe || !probe.agents) return ""
    var parts = []
    for (var k in probe.agents) if (Number(probe.agents[k]) > 0) parts.push(k + " ×" + Number(probe.agents[k]))
    return parts.join("  ")
  }

  // ------------------------------------------------------ abas e feedback
  // Aba do expandido: "activity" (atividade atual), "center" (central) ou "music".
  property string view: "center"
  function showView(v) {
    view = v
    if (v === "activity") { if (engine.primary) engine.expand(engine.primary.id, true) }
    else engine.expand("", true)
  }

  // Toggles mudam na hora (otimista) e confirmam quando a sonda alcança.
  property var opt: ({})
  function optGet(key, real) {
    var o = opt[key]
    return o && o.until > Date.now() ? o.value : real
  }
  function optSet(key, value) {
    var n = {}
    for (var k in opt) n[k] = opt[k]
    n[key] = { value: value, until: Date.now() + 5000 }
    opt = n
    optExpire.restart()
  }
  Timer { id: optExpire; interval: 5100; onTriggered: root.opt = ({}) }

  // Ações que abrem outra janela fecham a ilha depois do flash do botão.
  function collapseSoon() { collapseDelay.restart() }
  Timer { id: collapseDelay; interval: 320; onTriggered: root.engine.collapse() }

  MusicPlayer { id: musicPlayer; service: root }
  readonly property alias music: musicPlayer

  // ---------------------------------------------------- estado da topbar
  // O que antes eram botões no centro da barra (indicators, elsewhen,
  // weather, system-update) agora vive na ilha.
  readonly property bool sudoActive: probe && Number(probe.sudo) === 1
  readonly property bool stayAwake: probe && Number(probe.awake) === 1
  readonly property bool nightLight: probe && Number(probe.night) === 1
  readonly property bool recording: probe && Number(probe.rec) > 0

  function toggleSudo() {
    if (sudoActive) { optSet("sudo", false); run(["omarchy-sudo-passwordless", "--disable"]) }
    else { collapseSoon(); run(["omarchy-launch-floating-terminal-with-presentation", "omarchy-sudo-passwordless"]) }
    Qt.callLater(function() { probeProc.running = true })
  }
  function toggleRecording() {
    collapseSoon()
    if (recording) run(["omarchy-capture-screenrecording", "--stop-recording"])
    else run(["omarchy-menu", "toggle", "trigger.capture.screenrecord"])
  }
  function toggleAwake() { optSet("awake", !awakeShown); run(["omarchy-toggle-idle"]); probeSoon.restart() }
  function toggleNight() { optSet("night", !nightShown); run(["omarchy-toggle-nightlight"]); probeSoon.restart() }
  function toggleDnd() { optSet("dnd", !dndShown); run(["omarchy-shell", "notifications", "toggleDnd"]) }
  readonly property bool dndShown: optGet("dnd", dnd)
  readonly property bool awakeShown: optGet("awake", stayAwake)
  readonly property bool nightShown: optGet("night", nightLight)
  readonly property bool sudoShown: optGet("sudo", sudoActive)
  function update() { collapseSoon(); run(["omarchy-launch-floating-terminal-with-presentation", "omarchy-update"]) }
  Timer { id: probeSoon; interval: 600; onTriggered: if (!probeProc.running) probeProc.running = true }

  // ------------------------------------------------- relógio mundial
  readonly property var cities: {
    var c = setting("cities", [])
    return Array.isArray(c) ? c.slice(0, 6) : []
  }
  property var zones: []
  Process {
    id: zonesProc
    command: [root.pluginDir + "bin/island-zones"].concat(root.cities.map(function(c) {
      return String(c.name || "").slice(0, 24) + "=" + String(c.zone || "")
    }))
    stdout: StdioCollector {
      onStreamFinished: { try { var z = JSON.parse(text); if (Array.isArray(z)) root.zones = z.slice(0, 6) } catch (e) { } }
    }
  }
  onCitiesChanged: zonesKick.restart()
  Timer { id: zonesKick; interval: 300; onTriggered: if (root.cities.length > 0 && !zonesProc.running) zonesProc.running = true }
  onNowChanged: if (cities.length > 0 && !zonesProc.running) zonesProc.running = true

  // ------------------------------------------------------------ clima
  // Mesma fonte do widget de clima do Omarchy (wttr.in, local do
  // omarchy-weather-location), a cada 30 min, com timeout e limite de tamanho.
  property var weather: null
  property string weatherPlace: ""
  Process {
    id: placeProc
    command: ["omarchy-weather-location"]
    stdout: StdioCollector {
      onStreamFinished: {
        root.weatherPlace = String(text || "").trim().split("\n")[0].slice(0, 60)
        weatherProc.running = true
      }
    }
  }
  Process {
    id: weatherProc
    command: ["curl", "-fsS", "--max-time", "10", "--max-filesize", "400000",
      "https://wttr.in/" + encodeURIComponent(root.weatherPlace) + "?format=j1&lang=pt"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var cur = JSON.parse(text).current_condition[0]
          var desc = cur.lang_pt && cur.lang_pt[0] ? cur.lang_pt[0].value : (cur.weatherDesc && cur.weatherDesc[0] ? cur.weatherDesc[0].value : "")
          root.weather = {
            temp: parseInt(cur.temp_C, 10), feels: parseInt(cur.FeelsLikeC, 10),
            humidity: parseInt(cur.humidity, 10), wind: parseInt(cur.windspeedKmph, 10),
            code: parseInt(cur.weatherCode, 10), desc: String(desc).slice(0, 40)
          }
        } catch (e) { }
      }
    }
  }
  Timer { interval: 1800000; running: true; repeat: true; triggeredOnStart: true; onTriggered: placeProc.running = true }
  function weatherIcon(code) {
    if (code === 113) return "sun"
    if (code === 116) return "partly"
    if (code === 119 || code === 122) return "cloud"
    if ([143, 248, 260].indexOf(code) >= 0) return "fog"
    if ([200, 386, 389, 392, 395].indexOf(code) >= 0) return "storm"
    if ((code >= 179 && code <= 230) || (code >= 323 && code <= 350) || (code >= 362 && code <= 377)) return "snow"
    return "rain"
  }

  // ---------------------------------------------- update disponível
  property bool updateAvailable: false
  Process {
    id: updateCheck
    command: ["omarchy-update-available"]
    onExited: function(code) { root.updateAvailable = code === 0 }
  }
  Timer { interval: 21600000; running: true; repeat: true; triggeredOnStart: true; onTriggered: updateCheck.running = true }

  // Idle expandido = central de controle da topbar.
  readonly property var idleExpanded: ({
    leading: { kind: "icon", icon: "eclipse", tone: "accent" },
    title: formatDate(now, "dddd, d MMMM"),
    subtitle: formatDate(now, "HH:mm · 'W'ww · yyyy") + (agentsCount > 0 ? " · " + t("agents.running").arg(agentsSummary) : ""),
    tall: true,
    sections: [].concat(
      zones.length > 0 ? [{ kind: "zones", items: zones }] : [],
      weather ? [{ kind: "line", icon: weatherIcon(weather.code), tone: "gold",
        text: weather.temp + "°C  " + weather.desc + (weatherPlace !== "" ? "  ·  " + weatherPlace : "")
          + "  ·  " + t("weather.feels").arg(weather.feels) + "  ·  " + weather.wind + " km/h" }] : [],
      [{ kind: "toggles", columns: 4, items: [
        { label: recording ? t("rec.stop") : t("ctl.record"), icon: recording ? "stop" : "record", active: recording, action: root.toggleRecording },
        { label: t("reminder.new"), icon: "hourglass", active: false,
          action: function() { root.collapseSoon(); root.run(["omarchy-reminder", "-i"]) } },
        { label: t("ctl.silence"), icon: "dnd", active: dndShown, action: root.toggleDnd },
        { label: awakeShown ? t("ctl.allowLock") : t("ctl.stayAwake"), icon: "eye", active: awakeShown, action: root.toggleAwake },
        { label: t("ctl.sudo"), icon: "key", active: sudoShown, action: root.toggleSudo },
        { label: t("ctl.night"), icon: "nightlight", active: nightShown, action: root.toggleNight },
        { label: updateAvailable ? t("ctl.updateNow") : t("ctl.update"), icon: "update", active: updateAvailable, action: root.update },
        { label: t("ctl.lock"), icon: "sigil", active: false,
          action: function() { root.collapseSoon(); root.run(["omarchy-system-lock"]) } }
      ] }]
    )
  })

  // Aba Música: biblioteca de ~/Music tocada pelo mpv.
  readonly property var musicExpanded: {
    var m = musicPlayer
    var cur = m.current >= 0 && m.current < m.tracks.length ? m.tracks[m.current] : null
    return {
      leading: { kind: "icon", icon: "note", tone: m.active ? "accent" : "dim" },
      title: cur ? cur.title : t("music.title"),
      subtitle: cur ? (cur.folder !== "" ? cur.folder : t("music.playing")) + (m.paused ? " · " + t("music.paused") : "")
        : (m.scanning ? t("music.scanning") : t("music.count").arg(m.tracks.length)),
      tall: true,
      sections: [{ kind: "tracks", items: m.tracks, current: m.current, empty: t("music.empty").arg(m.musicDir),
        onPick: function(i) { m.play(i) } }],
      controlsCentered: true,
      controls: [
        { icon: "shuffle", tone: m.shuffle ? "gold" : "bone", action: function() { if (m.active) m.toggleShuffle(); else m.playAll(true) } },
        { icon: "prev", tone: "bone", action: m.prev },
        { icon: m.active && !m.paused ? "pause" : "play", tone: "accent", action: m.togglePause },
        { icon: "next", tone: "bone", action: m.next },
        { icon: "stop", tone: "bone", action: m.stop },
        { icon: "folder", tone: "bone", action: function() { root.collapseSoon(); m.openFolder() } },
        { icon: "update", tone: "bone", action: m.rescan }
      ]
    }
  }

  // ------------------------------------------------------ sonda leve
  // Gravação, update e agentes não têm evento: uma amostra a cada 2 s.
  property var probe: ({ rec: 0, upd: 0, agents: {} })
  Process {
    id: probeProc
    command: [root.pluginDir + "bin/island-probe"]
    stdout: StdioCollector {
      onStreamFinished: {
        try { root.probe = JSON.parse(text) } catch (e) { }
      }
    }
  }
  Timer {
    interval: 2000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: if (!probeProc.running) probeProc.running = true
  }

  // --------------------------------------------------------- atividades
  MediaActivity { engine: root.engine; service: root }
  RecordingActivity { engine: root.engine; service: root }
  ReminderActivity { engine: root.engine; service: root }
  NotificationActivity { engine: root.engine; service: root }
  DictationActivity { engine: root.engine; service: root }
  SystemActivity { engine: root.engine; service: root }
  VolumeActivity { engine: root.engine; service: root }

  // ---------------------------------------------------------- telas
  Variants {
    model: Quickshell.screens
    Surface { service: root }
  }

  // IPC: omarchy-shell eclipse-island expand|collapse|toggle
  ShellIpc {
    target: "eclipse-island"
    function expand(): void { root.engine.expand("") }
    function collapse(): void { root.engine.collapse() }
    function toggle(): void {
      if (root.engine.presentation === "expanded") root.engine.collapse()
      else root.engine.expand("", true)
    }
    function state(): string { return root.engine.presentation }
    // omarchy-shell eclipse-island show center|music|activity
    function show(v: string): void { if (["center", "music", "activity"].indexOf(v) >= 0) root.showView(v) }
    // omarchy-shell eclipse-island music play|pause|next|prev|stop|shuffle
    function music(cmd: string): void {
      var m = root.music
      if (cmd === "play" || cmd === "pause") m.togglePause()
      else if (cmd === "next") m.next()
      else if (cmd === "prev") m.prev()
      else if (cmd === "stop") m.stop()
      else if (cmd === "shuffle") m.playAll(true)
    }
    function activities(): string {
      return JSON.stringify(root.engine.activities.map(function(a) { return { id: a.id, priority: a.priority, group: a.group } }))
    }
  }
}
