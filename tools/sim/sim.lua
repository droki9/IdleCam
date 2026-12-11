-- Fake WoW API for testing IdleCam under Lua 5.1.
local ADDON_DIR = (arg and arg[1]) or "../.."
local log = {}
local function L(s) log[#log + 1] = s end
SIM = { log = log, time = 0, combat = false, moving = false, taxi = false, afk = false, dead = false }

-- Camera model: yaw/pitch with the game's pitch limit, zoom.
CAM = { yaw = 0, pitch = -20, left = 0, right = 0, up = 0, down = 0, yawRate = 0, pitchRate = 0, zoom = 15, zoomTarget = 15, LIMIT = 88 }
CVARS = { autoClearAFK = "0", cameraYawMoveSpeed = "180", cameraPitchMoveSpeed = "90", cameraSmoothStyle = "4", cameraDistanceMaxZoomFactor = "2.6" }
function GetCVar(k) return CVARS[k] end
function SetCVar(k, v) L("SetCVar " .. k .. "=" .. tostring(v)) CVARS[k] = tostring(v) end
-- Forever refuses negative speeds.
local function Move(name, way, cvar)
  _G["MoveView" .. name .. "Start"] = function(m)
    m = m or 1
    if m < 0 then error("bad argument #1 to 'MoveView" .. name .. "Start' (speed cannot be negative)") end
    CAM[way] = m * tonumber(CVARS[cvar])
    CAM.yawRate, CAM.pitchRate = CAM.left - CAM.right, CAM.up - CAM.down
  end
  _G["MoveView" .. name .. "Stop"] = function() _G["MoveView" .. name .. "Start"](0) end
end
Move("Left", "left", "cameraYawMoveSpeed")
Move("Right", "right", "cameraYawMoveSpeed")
Move("Up", "up", "cameraPitchMoveSpeed")
Move("Down", "down", "cameraPitchMoveSpeed")
function SetView(n) L("SetView " .. n) if n == 1 then CAM.zoomTarget = 0 CAM.pitch = 0 end end
function GetCameraZoom() return CAM.zoom end
function CameraZoomIn(d) CAM.zoomTarget = math.max(0, CAM.zoomTarget - d) L("ZoomIn " .. d) end
function CameraZoomOut(d) CAM.zoomTarget = math.min(39, CAM.zoom + d) L("ZoomOut " .. d) end

function InCombatLockdown() return SIM.combat end
function UnitIsDeadOrGhost() return SIM.dead end
function IsPlayerMoving() return SIM.moving end
function UnitOnTaxi() return SIM.taxi end
function UnitIsAFK() return SIM.afk end
function GetZoneText() return "Elwynn Forest" end
function GetSubZoneText() return "Goldshire" end

local timers = {}
C_Timer = { After = function(s, fn) timers[#timers + 1] = { at = SIM.time + s, fn = fn } end }

-- Frames: any method works; a few return values.
local frames = {}
local Obj = {}
Obj.__index = function(t, k)
  local v = rawget(Obj, k)
  if v then return v end
  return function() end
end
function Obj:SetScript(k, fn) self.scripts[k] = fn end
function Obj:Show() self:SetShown(true) end
function Obj:Hide() self:SetShown(false) end
function Obj:IsShown() return self.shown end
function Obj:SetShown(v)
  local was = self.shown
  self.shown = v and true or false
  if was and not self.shown and self.scripts.OnHide then self.scripts.OnHide(self) end
  if self.shown and not was and self.scripts.OnShow then self.scripts.OnShow(self) end
end
function Obj:SetAlpha(a) self.alpha = a end
function Obj:GetAlpha() return self.alpha end
function Obj:GetHeight() return 768 end
function Obj:GetWidth() return 140 end
function Obj:GetCenter() return 400, 300 end
function Obj:GetEffectiveScale() return 1 end
function Obj:GetUnboundedStringWidth() return 50 end
function Obj:SetChecked(v) self.checked = v and true or false end
function Obj:GetChecked() return self.checked end
function Obj:SetValue(v) self.scripts.OnValueChanged(self, v) end
function Obj:SetHeight(h) self.height = h end
function Obj:SetText(s) self.text = s end
function Obj:RegisterEvent(e) self.events[e] = true end
function Obj:UnregisterEvent(e) self.events[e] = nil end
function Obj:EnableKeyboard(v) self.kb = v end
function Obj:EnableMouse(v) self.mouse = v end
function Obj:SetPropagateKeyboardInput(v) self.propagate = v end
local function New(name)
  local o = setmetatable({ scripts = {}, events = {}, shown = true, alpha = 1, name = name }, Obj)
  return o
end
function Obj:CreateTexture() return New() end
function Obj:CreateMaskTexture() return New() end
function Obj:CreateFontString() return New() end
function CreateFrame(kind, name)
  local f = New(name)
  f.kind = kind
  frames[#frames + 1] = f
  if name then _G[name] = f end
  return f
end
UIParent = New("UIParent")
WorldFrame = New("WorldFrame")
Minimap = New("Minimap")
GameTooltip = New("GameTooltip")
UISpecialFrames = {}
OKAY = "Okay"
function CreateColor(r, g, b, a) return { r, g, b, a } end
tinsert = table.insert
SIM.frames = frames
local chat = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) chat[#chat + 1] = m; L("CHAT " .. m:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end }
ChatFrame1 = DEFAULT_CHAT_FRAME
SlashCmdList = {}

function SIM.Fire(event, ...)
  for _, f in ipairs(frames) do
    if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
  end
end
function SIM.Slash(msg) SlashCmdList.IDLECAM(msg) end
function SIM.Step(seconds, fps)
  fps = fps or 60
  local dt = 1 / fps
  for _ = 1, math.floor(seconds * fps + 0.5) do
    SIM.time = SIM.time + dt
    -- camera physics
    CAM.yaw = CAM.yaw + CAM.yawRate * dt
    CAM.pitch = math.max(-CAM.LIMIT, math.min(CAM.LIMIT, CAM.pitch + CAM.pitchRate * dt))
    local dz = CAM.zoomTarget - CAM.zoom
    local step = 20 * dt
    if math.abs(dz) <= step then CAM.zoom = CAM.zoomTarget else CAM.zoom = CAM.zoom + (dz > 0 and step or -step) end
    for i = #timers, 1, -1 do
      if timers[i].at <= SIM.time then local fn = timers[i].fn; table.remove(timers, i); fn() end
    end
    for _, f in ipairs(frames) do
      if f.shown and f.scripts.OnUpdate then f.scripts.OnUpdate(f, dt) end
    end
  end
end
function SIM.Key(key)
  local o = _G.IdleCamOverlay
  if o and o.shown and o.kb and o.scripts.OnKeyDown then o.scripts.OnKeyDown(o, key) return true end
  return false
end
SIM.x, SIM.y = 500, 400
function GetCursorPosition() return SIM.x, SIM.y end
function SIM.Mouse(which, button) IdleCamOverlay.scripts[which](IdleCamOverlay, button or "LeftButton") end
function SIM.Click()
  local o = _G.IdleCamOverlay
  if o and o.shown and o.mouse then o.scripts.OnMouseDown(o, "LeftButton") o.scripts.OnMouseUp(o, "LeftButton") return true end
  return false
end

-- Load the addon like the game does.
function SIM.Load()
  local ns = {}
  SIM.ns = ns
  for line in io.lines(ADDON_DIR .. "/IdleCam.toc") do
    if line:match("%.lua%s*$") then
      local chunk = assert(loadfile(ADDON_DIR .. "/" .. line:match("^%s*(.-)%s*$")))
      chunk("IdleCam", ns)
    end
  end
end
-- /reload: Lua frames and UI state go, saved variables and the camera stay.
function SIM.Reload()
  for i = #frames, 1, -1 do frames[i] = nil end
  UIParent.alpha = 1
  IdleCamOverlay = nil
  SIM.Load()
  SIM.Fire("ADDON_LOADED", "IdleCam")
end
SIM.Load()
