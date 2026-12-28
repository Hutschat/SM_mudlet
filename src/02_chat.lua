-- Ebenen-Fenster mit Reitern. Gefuellt ueber Comm.Channel.Text.
-- Reiter "Alle" zeigt alles, fuer jede Ebene entsteht beim ersten
-- Text ein eigener Reiter.

SM.chat = SM.chat or {}
local C = SM.chat

C.styleOn  = "background-color: rgb(70,70,110); color: white; border: 1px solid grey;"
C.styleOff = "background-color: rgb(30,30,40); color: silver; border: 1px solid grey;"

function C.build(parent)
  if C.box then
    -- neue Oberflaeche nach Paket-Update: vorhandene Reiter mitnehmen
    C.box:changeContainer(parent)
    C.box:show()
    return
  end
  C.tabs, C.order, C.active = {}, {}, "Alle"
  C.box = Geyser.VBox:new({
    name = "SM.chat.box", x = 0, y = 0, width = "100%", height = "100%",
  }, parent)
  C.bar = Geyser.HBox:new({
    name = "SM.chat.bar", height = 24, v_policy = Geyser.Fixed,
  }, C.box)
  C.area = Geyser.Container:new({ name = "SM.chat.area" }, C.box)
  C.addTab("Alle")
end

-- Eingabezeile unten im abgekoppelten Fenster. Sie gehoert zum Fenster und
-- verschwindet mit ihm, wenn die Ebenen wieder in der Spalte sind.
-- Liefert false, wenn dieses Mudlet keine eigenen Eingabezeilen kennt.
C.inputHeight = 28

function C.buildInput(win)
  if not Geyser.CommandLine then
    return false
  end
  if not C.input then
    C.input = Geyser.CommandLine:new({
      name = "SM.chat.eingabe", x = 0, y = "-" .. C.inputHeight .. "px",
      width = "100%", height = C.inputHeight .. "px",
    }, win)
    C.input:setAction(function(text) C.send(text) end)
  end
  -- rechts daneben zwei Knoepfe fuer die Schriftgroesse
  C.input:resize("-64px", C.inputHeight .. "px")
  if not C.fontButtons then
    C.fontButtons = {}
    for i, b in ipairs({ { "A-", -1 }, { "A+", 1 } }) do
      local label = Geyser.Label:new({
        name = "SM.chat.schrift" .. i, x = (i == 1 and "-64px" or "-32px"),
        y = "-" .. C.inputHeight .. "px", width = "32px",
        height = C.inputHeight .. "px",
      }, win)
      label:setStyleSheet(C.styleOn)
      label:echo("<center>" .. b[1] .. "</center>")
      label:setClickCallback(function() C.changeFont(b[2]) end)
      C.fontButtons[i] = label
    end
  end
  C.hint()
  return true
end

-- Hinweis in der leeren Zeile, wohin der Text geht (nur neuere Mudlets)
function C.hint()
  if C.input and C.input.setPlaceholder then
    pcall(C.input.setPlaceholder, C.input,
          C.active == "Alle" and "-ebene Text" or "Text an " .. C.active)
  end
end

-- Text aus der Eingabezeile: im Reiter einer Ebene geht er auf diese Ebene.
-- Im Reiter "Alle" gibt man die Ebene selbst an, wie im Spiel ("-aben Text").
-- Mit "-" am Anfang geht das auch in jedem anderen Reiter.
function C.send(text)
  text = (text or ""):gsub("[\r\n]+", " "):match("^%s*(.-)%s*$")
  if text == "" then
    return
  end
  if text:sub(1, 1) ~= "-" then
    if C.active == "Alle" then
      C.tabs["Alle"].console:cecho(
        "<yellow>Bitte gib die Ebene an, z.B. -allgemein Hallo\n")
      C.tabs["Alle"].lastHead = nil
      return
    end
    -- Emotes haengen direkt am Ebenennamen ("-allgemein:lacht")
    local sep = text:find("^[:;]") and "" or " "
    text = "-" .. C.active .. sep .. text
  end
  send(text, false)
  C.input:clear()
end

-- Schriftgroesse der Ebenen, liegt mit der Anordnung im Mudlet-Profil
function C.fontSize()
  return SM.gui.state and SM.gui.state.schrift or 10
end

local function applyFont(console)
  console:setFontSize(C.fontSize())
  -- Umbruch an die neue Schriftbreite anpassen
  if console.enableAutoWrap then
    console:enableAutoWrap()
  end
end

function C.changeFont(step)
  SM.gui.state.schrift = math.max(6, math.min(30, C.fontSize() + step))
  for _, tab in pairs(C.tabs) do
    applyFont(tab.console)
  end
  SM.gui.saveState()
end

function C.addTab(name)
  if C.tabs[name] then
    return C.tabs[name]
  end
  local tab = {}
  tab.label = Geyser.Label:new({
    name = "SM.chat.tab." .. name,
    message = "<center>" .. name .. "</center>",
  }, C.bar)
  tab.label:setClickCallback(function() C.switch(name) end)
  tab.console = Geyser.MiniConsole:new({
    name = "SM.chat.con." .. name,
    x = 0, y = 0, width = "100%", height = "100%",
    autoWrap = true, color = "black", fontSize = C.fontSize(),
  }, C.area)
  C.tabs[name] = tab
  C.order[#C.order + 1] = name
  C.switch(C.active)
  return tab
end

function C.switch(name)
  if not C.tabs[name] then
    return
  end
  C.active = name
  for n, tab in pairs(C.tabs) do
    if n == name then
      tab.console:show()
      tab.label:setStyleSheet(C.styleOn)
    else
      tab.console:hide()
      tab.label:setStyleSheet(C.styleOff)
    end
  end
  C.hint()
end

-- Ueberschrift "---- [Ebene:Wer] TT.MM.JJJJ HH:MM ----" nur, wenn sie sich
-- gegenueber der letzten Meldung im selben Fenster aendert (anderer
-- Sprecher, andere Ebene oder neue Minute), darunter nur der Text.
local function show(tab, head, body)
  if head and tab.lastHead ~= head then
    tab.console:cecho("<cyan>" .. head .. "\n")
    tab.lastHead = head
  elseif not head then
    tab.lastHead = nil
  end
  tab.console:echo(body)
end

function C.receive()
  local m = gmcp.Comm and gmcp.Comm.Channel and gmcp.Comm.Channel.Text
  if not (C.tabs and m and m.text) then
    return
  end
  local channel = m.channel or "?"
  local name = m.name or channel
  local head, body
  if type(m.message) == "string" then
    local when = os.date("%d.%m.%Y %H:%M", tonumber(m.zeit) or os.time())
    if tonumber(m.emote) == 1 then
      head = "[" .. name .. "] " .. when
      body = (m.talker or "") .. " " .. m.message
    else
      head = "[" .. name .. ":" .. (m.talker or "") .. "] " .. when
      body = m.message
    end
  else
    body = m.text
  end
  if body:sub(-1) ~= "\n" then
    body = body .. "\n"
  end
  show(C.tabs["Alle"], head, body)
  show(C.addTab(channel), head, body)
end

-- Klick ins Hauptfenster: Mudlet setzt den Cursor wieder in die zuletzt
-- benutzte Eingabezeile, also in die der Ebenen oder der Karte. Sind sie
-- in dem Moment ausgeblendet, bleibt nur die des Hauptfensters.
function C.mainClick(_, _, _, _, window)
  local state = SM.gui.state
  if window ~= "main" or not state or C.inputHidden then
    return
  end
  local lines = {}
  if C.input and state.ebenen then
    lines[#lines + 1] = C.input
  end
  if SM.gui.mapInput and state.karte then
    lines[#lines + 1] = SM.gui.mapInput
  end
  if #lines == 0 then
    return
  end
  C.inputHidden = true
  for _, line in ipairs(lines) do
    line:hide()
  end
  tempTimer(0.3, function()
    C.inputHidden = false
    for _, line in ipairs(lines) do
      line:show()
    end
  end)
end

SM.on("sysWindowMousePressEvent", C.mainClick)
SM.on("gmcp.Comm.Channel.Text", C.receive)
