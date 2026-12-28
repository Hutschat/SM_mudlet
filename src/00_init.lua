-- MagicMud - Grundgeruest des Pakets.
-- Alle Teile haengen an der Tabelle SM. Event-Handler laufen ueber SM.on(),
-- damit sie beim Neuladen oder Deinstallieren sauber entfernt werden.

SM = SM or {}
SM.packageName = "MagicMud"

if SM.handlers then
  for _, id in ipairs(SM.handlers) do
    killAnonymousEventHandler(id)
  end
end
SM.handlers = {}

function SM.on(event, fn)
  SM.handlers[#SM.handlers + 1] = registerAnonymousEventHandler(event, fn)
end

-- Der Server sagt mit SM.gui, ob der Spieler die Oberflaeche will
-- ("gui an" / "gui aus" im Spiel).
SM.on("gmcp.SM.gui", function()
  local g = gmcp.SM and gmcp.SM.gui
  if g and tonumber(g.aktiv) == 0 then
    cecho("\n<yellow>[MagicMud] Die Oberflaeche wird entfernt (\"gui an\" holt sie zurueck).\n")
    tempTimer(0, function() uninstallPackage(SM.packageName) end)
  end
end)

SM.on("sysUninstallPackage", function(_, name)
  if name ~= SM.packageName then
    return
  end
  if SM.gui and SM.gui.remove then
    SM.gui.remove()
  end
  if SM.map and SM.map.hideNumbers then
    SM.map.hideNumbers()
  end
  for _, id in ipairs(SM.handlers) do
    killAnonymousEventHandler(id)
  end
  SM.handlers = {}
end)
