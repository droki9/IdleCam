-- IdleCam: moves the game camera.
--
-- Turning uses MoveViewLeftStart / MoveViewUpStart (not protected, listed for
-- Forever 1.60.1). Each takes a multiplier on the cameraYawMoveSpeed /
-- cameraPitchMoveSpeed settings, so IdleCam works in degrees per second and
-- divides. Forever refuses negative speeds, so the other way needs the
-- Right / Down function.
--
-- The game can't tell an addon where the camera points, so IdleCam keeps its
-- own count of how far it has turned (Cam.yaw, Cam.pitch).

local _, ns = ...
local Cam = {}
ns.Cam = Cam

local STEP = 1 / 30           -- send new speeds at most 30 times a second
local yawSetting, pitchSetting = 180, 90
local yawSent, pitchSent = 0, 0
local yawWant, pitchWant = 0, 0
local sinceSend = 0

Cam.yaw, Cam.pitch = 0, 0     -- degrees turned (our own count)

local function ReadSettings()
  yawSetting = tonumber(GetCVar("cameraYawMoveSpeed")) or 180
  pitchSetting = tonumber(GetCVar("cameraPitchMoveSpeed")) or 90
  if yawSetting <= 0 then yawSetting = 180 end
  if pitchSetting <= 0 then pitchSetting = 90 end
end

-- Turn one way, with the opposite way at 0 (sent first, so it can't cancel
-- the real one).
local function Turn(forward, back, speed)
  if speed < 0 then
    forward(0)
    back(-speed)
  else
    back(0)
    forward(speed)
  end
end

local function Send()
  Turn(MoveViewLeftStart, MoveViewRightStart, yawWant / yawSetting)
  Turn(MoveViewUpStart, MoveViewDownStart, pitchWant / pitchSetting)
  yawSent, pitchSent = yawWant, pitchWant
  sinceSend = 0
end

-- Start of a run. The first call goes out at once: the wiki notes that a
-- first MoveViewLeftStart made later (from a timer) jumps instead of turning.
function Cam.Begin()
  ReadSettings()
  yawWant, pitchWant = 0, 0
  Send()
  Cam.yaw, Cam.pitch = 0, 0
end

-- Speeds wanted, in degrees per second. Sent by Flush.
function Cam.Set(yaw, pitch)
  yawWant, pitchWant = yaw or 0, pitch or 0
end

-- Every frame, before the Director: count the turning done since last frame.
function Cam.Tick(elapsed)
  Cam.yaw = Cam.yaw + yawSent * elapsed
  Cam.pitch = Cam.pitch + pitchSent * elapsed
  sinceSend = sinceSend + elapsed
end

-- Every frame, after the Director: send speeds that changed.
function Cam.Flush()
  if sinceSend >= STEP and (yawWant ~= yawSent or pitchWant ~= pitchSent) then Send() end
end

function Cam.Stop()
  yawWant, pitchWant = 0, 0
  MoveViewLeftStop()
  MoveViewRightStop()
  MoveViewUpStop()
  MoveViewDownStop()
  yawSent, pitchSent = 0, 0
end

---------------------------------------------------------------------------
-- Zoom: first person hides your character. The old distance is remembered
-- (also in IdleCamDB, in case of a /reload mid-run) and put back afterwards.
---------------------------------------------------------------------------

-- The game's own saved view 1 is first person, level with the horizon; the
-- camera glides there. FinishFirstPerson then makes sure of the distance, in
-- case the player has saved a different view 1.
function Cam.FirstPerson()
  local zoom = GetCameraZoom and GetCameraZoom() or nil
  -- (kept if a run stopped a moment ago is still waiting to put it back)
  ns.db.savedZoom = ns.db.savedZoom or ((zoom and zoom > 0.5) and zoom or nil)
  SetView(1)
end

function Cam.FinishFirstPerson()
  CameraZoomIn(50)               -- more than the longest zoom: ends at 0
  Cam.yaw, Cam.pitch = 0, 0      -- level with the horizon: our count starts here
end

function Cam.RestoreZoom()
  local zoom = ns.db.savedZoom
  ns.db.savedZoom = nil
  if not zoom then return end
  -- From wherever the camera is now: out after first person, in after third.
  local now = GetCameraZoom and GetCameraZoom() or 0
  if zoom > now then CameraZoomOut(zoom - now) elseif zoom < now then CameraZoomIn(now - zoom) end
end

---------------------------------------------------------------------------
-- "Always adjust camera" would keep swinging the view back behind you. The
-- option is set to Never while IdleCam runs and put back afterwards (also at
-- the next login if the game closed mid-run). Nothing else is changed.
---------------------------------------------------------------------------

function Cam.HoldFollow()
  local v = GetCVar("cameraSmoothStyle")
  if v and v ~= "0" and not ns.db.smoothStyle then
    ns.db.smoothStyle = v
    SetCVar("cameraSmoothStyle", "0")
  end
end

function Cam.ReleaseFollow()
  if ns.db.smoothStyle then
    SetCVar("cameraSmoothStyle", ns.db.smoothStyle)
    ns.db.smoothStyle = nil
  end
end
