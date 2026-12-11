-- IdleCam: the /idlecam slash commands.

local _, ns = ...
local GREEN, WHITE, OnOff, Print = ns.GREEN, ns.WHITE, ns.OnOff, ns.Print

local function ShowHelp()
  local db = ns.db
  local lines = {
    "IdleCam - a slow, cinematic camera that shows the scenery around you while you're AFK.",
    "The interface fades away, the camera pulls back and slowly circles your character (or, in first person, looks out from their eyes). Drag with the left mouse button to look around. Press any key or click to take over again (Print Screen still takes screenshots).",
    "Commands:",
    "  /idlecam - start or stop",
    "  /idlecam afk - start by itself when you go AFK (now " .. OnOff(db.afk) .. ")",
    "  /idlecam autocancel - WoW's Auto Cancel Away Mode option; keep it on (now " .. OnOff(ns.AutoCancel()) .. ")",
    "  /idlecam pov - switch between third and first person (now " .. (db.firstPerson and "first" or "third") .. ")",
    "  /idlecam speed <0.25-3> - how fast the camera pans (now " .. db.speed .. ")",
    "  /idlecam ui - hide the interface while it runs (now " .. OnOff(db.hideUI) .. ")",
    "  /idlecam intro - the welcome window the next time you log in (now " .. OnOff(db.intro) .. ")",
    "  /idlecam loginhelp - the tip in chat when you log in (now " .. OnOff(db.loginHelp) .. ")",
    "  /idlecam dev - developer mode, for bug fixing (now " .. OnOff(db.dev) .. ")",
    "  /idlecam settings - open the settings window",
    "  /idlecam minimap - the minimap button (now " .. OnOff(db.minimap) .. ")",
    "  /idlecam help - show this help",
  }
  if db.dev then
    lines[#lines + 1] = "Developer commands:"
    lines[#lines + 1] = "  /idlecam state - what the camera is doing, how far it has turned, the camera settings"
    lines[#lines + 1] = "  Each step of a run (glide, shots, stop and why) is printed in chat."
  end
  -- Green for "IdleCam", headings and the commands; white for the rest (as in Minstrel).
  for i, line in ipairs(lines) do
    local indent, command, text = line:match("^(%s*)(/idlecam.-) %- (.*)$")
    if i == 1 then
      line = GREEN .. "IdleCam|r" .. WHITE .. line:gsub("^IdleCam", "") .. "|r"
    elseif command then
      line = indent .. GREEN .. command .. "|r" .. WHITE .. " - " .. text .. "|r"
    elseif line:match(":$") then
      line = GREEN .. line .. "|r"
    else
      line = WHITE .. line .. "|r"
    end
    DEFAULT_CHAT_FRAME:AddMessage(line)
  end
end

-- On/off settings: command -> saved setting and what to call it in chat.
local TOGGLES = {
  afk = { "afk", "Cinematic idle cam" },
  ui = { "hideUI", "Hide the interface" },
  minimap = { "minimap", "Minimap button" },
  intro = { "intro", "Intro window on login" },
  loginhelp = { "loginHelp", "Login tip" },
  dev = { "dev", "Developer mode" },
}

SLASH_IDLECAM1 = "/idlecam"
SLASH_IDLECAM2 = "/icam"
SlashCmdList.IDLECAM = function(msg)
  local cmd, rest = (msg or ""):match("^(%S*)%s*(.-)$")
  cmd = cmd:lower()
  if cmd == "" then
    if ns.IsRunning() then ns.Stop("/idlecam") else ns.Start("command") end
  elseif cmd == "settings" or cmd == "config" or cmd == "options" then
    ns.ToggleSettings()
  elseif cmd == "help" or cmd == "?" then
    ShowHelp()
  elseif TOGGLES[cmd] then
    local key, label = TOGGLES[cmd][1], TOGGLES[cmd][2]
    ns.db[key] = not ns.db[key]
    ns.SettingsChanged()
    Print(label .. " " .. OnOff(ns.db[key]) .. "." .. ((cmd == "dev" and ns.db.dev) and " Type /idlecam help to see the developer commands." or ""))
  elseif cmd == "autocancel" then
    ns.SetAutoCancel(not ns.AutoCancel())
    Print("WoW's Auto Cancel Away Mode " .. OnOff(ns.AutoCancel()) .. ".")
  elseif cmd == "pov" then
    ns.db.firstPerson = not ns.db.firstPerson
    ns.SettingsChanged()
    Print((ns.db.firstPerson and "First person: the scenery, without your character." or "Third person: the camera circles your character.")
      .. (ns.IsRunning() and " It applies from the next start." or ""))
  elseif cmd == "speed" then
    local n = tonumber(rest)
    if n and n >= 0.25 and n <= 3 then
      ns.db.speed = n
      ns.SettingsChanged()
      Print("Camera speed " .. n .. ". It applies from the next pan.")
    else
      Print("Usage: /idlecam speed <0.25 to 3>   (now " .. ns.db.speed .. ", normal is 1)")
    end
  elseif cmd == "state" then
    if ns.db.dev then ns.DevState() else Print("That's a developer command. Turn on developer mode with /idlecam dev.") end
  else
    Print("Unknown command. Type /idlecam help.")
  end
end
