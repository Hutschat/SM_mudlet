-- Oberflaeche: rechte Spalte mit einer Zeile Balken, einer Knopfzeile,
-- Karte und Ebenen-Fenster. Karte und Ebenen lassen sich tauschen und
-- einzeln in ein eigenes Fenster abkoppeln.

SM.gui = SM.gui or {}
local G = SM.gui

G.width = 0.32   -- Anteil der rechten Spalte am Fenster
G.narrowWidth = 150   -- Breite in Pixeln, wenn Karte und Ebenen abgekoppelt sind
-- Bei jeder Aenderung am Aufbau hochzaehlen: SM bleibt beim Paket-Update
-- erhalten, sonst wuerde nur die alte Oberflaeche wieder eingeblendet.
G.layout = 1

function G.resize()
  if G.right and not G.hidden then
    local w = getMainWindowSize()
    setBorderRight(G.narrow and G.narrowWidth or math.floor(w * G.width))
  end
end

local function gauge(name, parent, r, g, b)
  local gg = Geyser.Gauge:new({ name = "SM." .. name }, parent)
  gg.front:setStyleSheet(string.format(
    "background-color: rgb(%d,%d,%d); border-radius: 3px; margin: 1px;", r, g, b))
  gg.back:setStyleSheet(string.format(
    "background-color: rgb(%d,%d,%d); border-radius: 3px; margin: 1px;",
    math.floor(r / 4), math.floor(g / 4), math.floor(b / 4)))
  gg.text:setStyleSheet("color: white; font-weight: bold;")
  return gg
end

-- Legende der Raumbuchstaben unter der Karte (Farben wie SM.map.symColors)
local function legendText()
  local items = {
    { "k", "Kneipe" }, { "l", "Laden" }, { "p", "Post" },
    { "g", "Gilde" }, { "h", "Haus" }, { "a", "Transporter" },
  }
  local parts = {}
  for _, it in ipairs(items) do
    local c = SM.map and SM.map.symColors and SM.map.symColors[it[1]]
    local bg = c and string.format("rgb(%d,%d,%d)", c[2], c[3], c[4]) or "grey"
    parts[#parts + 1] = string.format(
      "<span style='background-color:%s; color:black;'>&nbsp;%s&nbsp;</span> %s",
      bg, it[1], it[2])
  end
  return "<center>" .. table.concat(parts, "&nbsp; ")
         .. "&nbsp; Gross: Sehertor</center>"
end

-- Anordnung, liegt im Mudlet-Profil und uebersteht so auch Paket-Updates:
-- tausch = Ebenen oben, karte/ebenen = in eigenem Fenster,
-- schrift = Schriftgroesse der Ebenen, fenster = Platz der eigenen Fenster
local function stateFile()
  return getMudletHomeDir() .. "/magicmud_fenster.lua"
end

local function loadState()
  local t = {}
  if io.exists(stateFile()) then
    pcall(table.load, stateFile(), t)
  end
  G.state = {
    tausch = t.tausch == true,
    karte  = t.karte == true,
    ebenen = t.ebenen == true,
    schrift = tonumber(t.schrift),
    fenster = type(t.fenster) == "table" and t.fenster or {},
  }
end

function G.saveState()
  pcall(table.save, stateFile(), G.state)
end

-- Unter Balken und Knopfzeile bleiben 93% der Spalte fuer Karte und Ebenen.
local TOP, FULL = 7, 93
local PANES = {
  karte  = { box = "mapBox",  title = "Karte",  share = 57, x = 80,  y = 80 },
  ebenen = { box = "chatBox", title = "Ebenen", share = 36, x = 140, y = 140 },
}

local function place(pane, parent, y, height)
  local box = G[pane.box]
  if box.container ~= parent then
    box:changeContainer(parent)
  end
  box:move(0, y .. "%")
  box:resize("100%", type(height) == "number" and height .. "%" or height)
end

-- Platz und Groesse der offenen eigenen Fenster merken. Mudlet vergisst
-- sie beim Ausblenden. Auslesen geht erst ab Mudlet 5.0, davor gehen die
-- Fenster immer an der Startposition auf.
function G.rememberWindows()
  if not (getWindowGeometry and G.state) then
    return
  end
  G.state.fenster = G.state.fenster or {}
  for key, win in pairs(G.win or {}) do
    if G.state[key] and windowVisible(win.name) then
      local x, y, w, h = getWindowGeometry(win.name)
      if tonumber(x) and tonumber(y) and (tonumber(w) or 0) > 50
         and (tonumber(h) or 0) > 50 then
        G.state.fenster[key] = { x, y, w, h }
      end
    end
  end
  G.saveState()
end

-- Eingabezeile unten im abgekoppelten Kartenfenster, zum Laufen ohne
-- Fensterwechsel. Wirkt wie die Haupteingabe, auch mit Aliasen.
-- Liefert false, wenn dieses Mudlet keine eigenen Eingabezeilen kennt.
G.inputHeight = 28

function G.buildMapInput(win)
  if not Geyser.CommandLine then
    return false
  end
  if not G.mapInput then
    G.mapInput = Geyser.CommandLine:new({
      name = "SM.karte.eingabe", x = 0, y = "-" .. G.inputHeight .. "px",
      width = "100%", height = G.inputHeight .. "px",
    }, win)
    G.mapInput:setAction(function(text) G.mapSend(text) end)
  end
  if G.mapInput.setPlaceholder then
    pcall(G.mapInput.setPlaceholder, G.mapInput, "Befehl ans Spiel, z.B. n")
  end
  return true
end

function G.mapSend(text)
  text = text or ""
  G.mapInput:clear()
  if text == "" then
    send("", false)   -- nur Enter, z.B. zum Weiterblaettern
  else
    expandAlias(text)
  end
end

local function floatPane(key)
  local pane = PANES[key]
  G.win = G.win or {}
  if not G.win[key] then
    -- ohne restoreLayout: sonst dockt Mudlet das Fenster rechts an
    G.win[key] = Geyser.UserWindow:new({
      name = "SM.fenster." .. key, titleText = "MagicMud: " .. pane.title,
      x = pane.x, y = pane.y, width = 500, height = 450,
      dockPosition = "floating",
    })
  end
  local win = G.win[key]
  win:show()
  if G[pane.box].container ~= win then
    -- frisch abgekoppelt: frei schwebend an den gemerkten Platz, sonst an
    -- die Startposition
    local pos = G.state.fenster and G.state.fenster[key]
    win:setDockPosition("floating")
    win:move(pane.x, pane.y)
    win:resize(pos and pos[3] or 500, pos and pos[4] or 450)
    if pos then
      -- nicht ueber Geyser: dort hiessen Werte unter 0 "vom rechten Rand",
      -- bei mehreren Bildschirmen sind sie aber moeglich
      moveWindow(win.name, pos[1], pos[2])
    end
  end
  local height = 100
  if key == "ebenen" and SM.chat and SM.chat.buildInput
     and SM.chat.buildInput(win) then
    height = "-" .. SM.chat.inputHeight .. "px"   -- Platz fuer die Eingabezeile
  elseif key == "karte" and G.buildMapInput(win) then
    height = "-" .. G.inputHeight .. "px"
  end
  place(pane, win, 0, height)
end

local function updateButtons()
  local both = not (G.state.karte or G.state.ebenen)
  G.btnSwap:setStyleSheet(both and G.styleBtn or G.styleBtnOff)
  G.btnSwap:echo("<center>Tauschen</center>")
  for key, btn in pairs({ karte = G.btnMap, ebenen = G.btnChat }) do
    btn:setStyleSheet(G.styleBtn)
    btn:echo("<center>" .. PANES[key].title
             .. (G.state[key] and " zurück" or " abkoppeln") .. "</center>")
  end
end

-- Balken und Knoepfe: normal drei Balken und darunter drei Knoepfe
-- nebeneinander ueber der vollen Spalte.
-- Sind Karte und Ebenen beide abgekoppelt, wird die Spalte schmal, und
-- alles steht untereinander.
local function arrangeBars()
  G.narrow = G.state.karte and G.state.ebenen
  local bars = { G.hp, G.sp, G.gift, G.btnSwap, G.btnMap, G.btnChat }
  if G.narrow then
    G.right:move("-" .. G.narrowWidth .. "px", 0)
    G.right:resize(G.narrowWidth .. "px", "100%")
    for i, b in ipairs(bars) do
      b:move(0, (i - 1) * 30 .. "px")
      b:resize("100%", "28px")
    end
  else
    local pct = math.floor(G.width * 100) .. "%"
    G.right:move("-" .. pct, 0)
    G.right:resize(pct, "100%")
    for i, b in ipairs(bars) do
      if i <= 3 then
        b:move((i - 1) * 33 .. "%", "0%")
        b:resize(i == 3 and "34%" or "33%", "4%")
      else
        b:move((i - 4) * 33 .. "%", "4%")
        b:resize(i == 6 and "34%" or "33%", "3%")
      end
    end
  end
  G.resize()
end

-- Karte und Ebenen nach G.state anordnen
function G.arrange()
  local st = G.state
  for key in pairs(PANES) do
    if st[key] then
      local ok, err = pcall(floatPane, key)
      if not ok then
        st[key] = false
        cecho("\n<red>[MagicMud] Eigenes Fenster nicht moeglich: "
              .. tostring(err) .. "\n")
      end
    end
  end
  arrangeBars()
  local y = TOP
  for _, key in ipairs(st.tausch and { "ebenen", "karte" } or { "karte", "ebenen" }) do
    if not st[key] then
      local other = key == "karte" and "ebenen" or "karte"
      local height = st[other] and FULL or PANES[key].share
      place(PANES[key], G.right, y, height)
      y = y + height
      if G.win and G.win[key] then
        G.win[key]:hide()
      end
    end
  end
  -- nach dem Umhaengen nur den aktiven Reiter zeigen
  if SM.chat and SM.chat.tabs then
    SM.chat.switch(SM.chat.active)
  end
  updateButtons()
end

function G.swap()
  if G.state.karte or G.state.ebenen then
    return   -- nur eins von beiden in der Spalte, nichts zu tauschen
  end
  G.state.tausch = not G.state.tausch
  G.arrange()
  G.saveState()
end

function G.toggleFloat(key)
  G.rememberWindows()
  G.state[key] = not G.state[key]
  G.arrange()
  G.saveState()
end

G.styleBtn    = "background-color: rgb(70,70,110); color: white; border: 1px solid grey; font-size: 8pt;"
G.styleBtnOff = "background-color: rgb(30,30,40); color: grey; border: 1px solid grey; font-size: 8pt;"

local function button(name, callback)
  local b = Geyser.Label:new({ name = "SM.knopf." .. name }, G.right)
  b:setClickCallback(callback)
  return b
end

-- Balken und Knoepfe, die Plaetze vergibt arrangeBars()
local function buildBars()
  local sfx = "." .. G.layout
  G.hp   = gauge("hp" .. sfx,   G.right, 190, 30, 30)
  G.sp   = gauge("sp" .. sfx,   G.right, 40, 80, 200)
  G.gift = gauge("gift" .. sfx, G.right, 40, 150, 40)
  G.btnSwap = button("tausch" .. sfx, function() G.swap() end)
  G.btnMap  = button("karte" .. sfx, function() G.toggleFloat("karte") end)
  G.btnChat = button("ebenen" .. sfx, function() G.toggleFloat("ebenen") end)
end

function G.build()
  if G.right and G.builtLayout == G.layout then
    if G.legend then
      G.legend:echo(legendText())
    end
    G.right:show()
    G.hidden = false
    G.arrange()
    G.resize()
    return
  end
  if G.right then
    -- Oberflaeche aus einer aelteren Paketversion: ausblenden und neu bauen
    G.right:hide()
  end
  loadState()
  G.builtLayout = G.layout
  local pct = math.floor(G.width * 100) .. "%"
  local sfx = "." .. G.layout

  G.right = Geyser.Container:new({
    name = "SM.right" .. sfx, x = "-" .. pct, y = 0, width = pct, height = "100%",
  })
  buildBars()

  -- Karte und Legende stecken in einem Behaelter und wandern zusammen
  G.mapBox = Geyser.Container:new({
    name = "SM.mapbox" .. sfx, x = 0, y = "7%", width = "100%", height = "57%",
  }, G.right)
  G.mapper = Geyser.Mapper:new({
    name = "SM.mapper", x = 0, y = 0, width = "100%", height = "93%",
  }, G.mapBox)

  G.legend = Geyser.Label:new({
    name = "SM.legende" .. sfx, x = 0, y = "93%", width = "100%", height = "7%",
  }, G.mapBox)
  G.legend:setStyleSheet("background-color: rgb(20,20,20); color: white; font-size: 8pt;")
  G.legend:echo(legendText())

  G.chatBox = Geyser.Container:new({
    name = "SM.chatbox" .. sfx, x = 0, y = "64%", width = "100%", height = "36%",
  }, G.right)

  G.hidden = false
  G.resize()
  G.vitalsUpdate()
  if SM.chat and SM.chat.build then
    SM.chat.build(G.chatBox)
  end
  G.arrange()
end

function G.remove()
  G.rememberWindows()
  if G.right then
    G.right:hide()
  end
  for _, w in pairs(G.win or {}) do
    w:hide()
  end
  G.hidden = true
  setBorderRight(0)
end

local function setGauge(gg, label, cur, max)
  cur = tonumber(cur) or 0
  max = tonumber(max) or 0
  local shown = math.max(math.min(cur, max), 0)
  gg:setValue(shown, math.max(max, 1),
    string.format("<center>%s: %d / %d</center>", label, cur, max))
end

function G.vitalsUpdate()
  local v = gmcp.Char and gmcp.Char.Vitals
  if not (G.hp and v) then
    return
  end
  setGauge(G.hp,   "LP",   v.hp,     v.maxhp)
  setGauge(G.sp,   "MP",   v.sp,     v.maxsp)
  setGauge(G.gift, "Gift", v.poison, v.maxpoison)
end

SM.on("gmcp.Char.Vitals", G.vitalsUpdate)
SM.on("sysWindowResizeEvent", G.resize)
SM.on("sysExitEvent", G.rememberWindows)
SM.on("sysDisconnectionEvent", G.rememberWindows)
