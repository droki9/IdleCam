-- IdleCam: game events -- loading, going AFK, and everything that should end
-- a run at once (combat, moving, dying, loading screens, logging out).

local ADDON, ns = ...
local Cam = ns.Cam

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")

local function Urgent(reason) ns.Stop(reason, true) end

local handlers = {}

function handlers.ADDON_LOADED(name)
  if name ~= ADDON then return end
  IdleCamDB = IdleCamDB or {}
  for k, v in pairs(ns.defaults) do
    if IdleCamDB[k] == nil then IdleCamDB[k] = v end
  end
  ns.db = IdleCamDB
  -- The game closed or reloaded mid-run: put back what IdleCam changed.
  -- (The camera keeps turning across a /reload unless told to stop.)
  if ns.db.running then
    Cam.Stop()
    Cam.RestoreZoom()
    ns.db.running = nil
  end
  Cam.ReleaseFollow()
  ev:UnregisterEvent("ADDON_LOADED")
  for event in pairs(handlers) do
    if event ~= "ADDON_LOADED" then ev:RegisterEvent(event) end
  end
  ns.UpdateMinimapButton()
end

-- isInitialLogin, isReloadingUi: a tip on login and /reload, not on every loading screen.
function handlers.PLAYER_ENTERING_WORLD(login, reload)
  if login or reload then ns.IntroAtLogin() end
  if (login or reload) and ns.db.loginHelp then
    C_Timer.After(1, function()
      local general = ChatFrame1 or DEFAULT_CHAT_FRAME
      general:AddMessage(ns.GREEN .. "IdleCam:|r " .. ns.WHITE .. "go AFK (or type /afk) and the camera pans across the scenery. Press any key to stop. /idlecam help for settings.|r")
    end)
  end
end

-- Going AFK (the game's own timer, or /afk) starts it, unless switched off;
-- coming back stops any run, however it started. The event also fires for other
-- flags (PvP...), so only a change counts: a run you stopped with a key
-- doesn't start again while you're still marked AFK.
local wasAFK = false

function handlers.PLAYER_FLAGS_CHANGED(unit)
  if unit ~= "player" then return end
  local afk = UnitIsAFK("player")
  -- In some fights the game hides this answer from addons, and using it would
  -- be an error.
  if issecretvalue and issecretvalue(afk) then return end
  afk = afk and true or false
  if afk == wasAFK then return end
  wasAFK = afk
  if afk then
    if ns.db.afk and not ns.IsRunning() then ns.Start("afk") end
  elseif ns.IsRunning() then
    ns.Stop("you're back from AFK")
  end
end

function handlers.PLAYER_REGEN_DISABLED() Urgent("combat") end
function handlers.PLAYER_DEAD() Urgent("you died") end
function handlers.PLAYER_LEAVING_WORLD() Urgent("loading screen") end
function handlers.CINEMATIC_START() Urgent("a game cinematic started") end
function handlers.PLAY_MOVIE() Urgent("a game movie started") end
function handlers.PLAYER_LOGOUT() Urgent("logging out") end

-- Moving ends it (being knocked back, a mount, a summon...), except on a
-- flight path, where the moving scenery is the point.
function handlers.PLAYER_STARTED_MOVING()
  if ns.IsRunning() and not UnitOnTaxi("player") then ns.Stop("you started moving") end
end

-- The event could be missed, so a run also checks for itself twice a second.
local sinceCheck = 0
ev:SetScript("OnUpdate", function(_, elapsed)
  sinceCheck = sinceCheck + elapsed
  if sinceCheck < 0.5 then return end
  sinceCheck = 0
  if ns.IsRunning() then handlers.PLAYER_FLAGS_CHANGED("player") end
end)

ev:SetScript("OnEvent", function(_, event, ...)
  local handler = handlers[event]
  if handler then handler(...) end
end)
