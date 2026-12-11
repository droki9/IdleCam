-- IdleCam: a slow, cinematic camera that shows the scenery around you instead
-- of your character.
-- Core: colours, chat lines, saved settings. Loaded first; the other files
-- share the addon table (ns) and add to it.

local _, ns = ...

ns.GREEN = "|cff5dbf5d"
ns.WHITE = "|cffffffff"
ns.GOLD = "|cffffd100"

-- Saved settings (IdleCamDB, account-wide) and their defaults.
ns.defaults = {
  afk = true,         -- start by itself when you go AFK (the main way to use it)
  firstPerson = false, -- first person (hides your character) instead of third
  speed = 1.0,        -- camera speed, 0.25 to 3
  hideUI = true,      -- fade out the interface while it runs
  minimap = true,     -- the minimap button
  intro = true,       -- the welcome window at login; closing it turns this off
  loginHelp = true,   -- one tip in chat at login
  dev = false,        -- developer mode
}

function ns.Print(msg)
  DEFAULT_CHAT_FRAME:AddMessage(ns.GREEN .. "IdleCam:|r " .. ns.WHITE .. msg .. "|r")
end

function ns.DevPrint(msg)
  if ns.db and ns.db.dev then
    DEFAULT_CHAT_FRAME:AddMessage(ns.GREEN .. "IdleCam|r |cffff9933[dev]|r " .. ns.WHITE .. msg .. "|r")
  end
end

function ns.OnOff(v) return v and "on" or "off" end

-- Smooth start and finish for fades (0..1 in, 0..1 out).
function ns.Ease(a)
  if a <= 0 then return 0 elseif a >= 1 then return 1 end
  return 0.5 - 0.5 * math.cos(a * math.pi)
end
