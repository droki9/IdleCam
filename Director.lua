-- IdleCam: the director. Runs a session from start to finish:
--
--   glide  the interface fades out and the camera pulls back (ThirdPerson.lua),
--          or in first person glides to your character's eyes (they disappear),
--          level with the horizon
--   roll   slow pans that change every 20-30 s, with a gentle rise and fall
--   exit   you pressed a key: everything fades back, the camera zoom returns
--
-- All timings and speeds are at the top, to tune after trying it in game.

local _, ns = ...
local Cam, Ov, Drag = ns.Cam, ns.Ov, ns.Drag
local Ease, DevPrint = ns.Ease, ns.DevPrint

local FADE = 2.0                 -- the interface fades out
local GLIDE = 2.5                -- time for the camera to get there
local SWAY_DELAY = 6             -- left/right comes first: no rise and fall until then
local SWAY_IN = 6                -- then it starts gently
local EXIT = 0.7                 -- the interface fades back when you take over
local RETURN, RETURN_FAR = 0.8, 0.8      -- turning back to your own view: at least, plus up to
local RETURN_FOLLOW, RETURN_SPEED = 0.06, 600

local EASE_TIME = 3.0            -- seconds for the turning speed to settle (twice: an S-curve)
local SHOT_MIN, SHOT_MAX = 18, 32
local PAN_MIN, PAN_MAX = 2.0, 4.5        -- degrees per second at speed 1
local STILL_CHANCE = 0.15        -- share of shots that hold still (only the rise and fall)
local TURN_CHANCE = 0.10         -- share of shots that pan the other way
local SWAY_A, SWAY_A_T = 3.0, 47 -- rise and fall: degrees, period in seconds
local SWAY_B, SWAY_B_T = 1.5, 19
local PITCH_FOLLOW = 0.8         -- how firmly the view follows the rise and fall
local PITCH_MAX_SPEED = 6

local running, phase, t = false, nil, 0
local why                        -- what started it: "command" or "afk"
local clock = 0                  -- seconds of drifting, for the rise and fall
local panTarget, panMid, panNow, panDir = 0, 0, 0, 1
local shotLeft = 0
local dragged = false            -- you were rotating the view with the mouse last frame
local ui = 1                     -- how visible the interface is now (0 to 1)
local fromUI = 1                 -- the exit fades back from this
local fromYaw, fromPitch, returnTime = 0, 0, 0   -- and turns back from these
local pitchBase = 0              -- the up/down angle the rise and fall is around
local runTime = 0

local function ShowUI(a)
  ui = a
  Ov.SetUI(a)
end

local function Phase(name)
  phase, t = name, 0
  DevPrint("phase: " .. name)
end

local function Random(a, b) return a + (b - a) * math.random() end

-- first: a run's first shot always pans (left/right comes first).
local function NewShot(first)
  shotLeft = Random(SHOT_MIN, SHOT_MAX)
  if not first and math.random() < STILL_CHANCE then
    panTarget = 0
    DevPrint(("shot: still, %.0f s"):format(shotLeft))
    return
  end
  if math.random() < TURN_CHANCE then panDir = -panDir end
  panTarget = panDir * Random(PAN_MIN, PAN_MAX) * (ns.db.speed or 1)
  DevPrint(("shot: pan %.1f deg/s, %.0f s"):format(panTarget, shotLeft))
end

-- The drift: smoothed panning plus the rise and fall.
local function Drift(dt, sway)
  local k = math.min(1, dt / EASE_TIME)
  panMid = panMid + (panTarget - panMid) * k
  panNow = panNow + (panMid - panNow) * k
  clock = clock + dt
  local want = sway * (SWAY_A * math.sin(clock * 2 * math.pi / SWAY_A_T)
                     + SWAY_B * math.sin(clock * 2 * math.pi / SWAY_B_T + 1.3)
                     - Cam.Tilt())   -- third person: looks down a bit more, eased in with the rest
  -- After a drag, the rise and fall carries on from the new angle.
  if dragged then dragged, pitchBase = false, Cam.pitch - want end
  local pitch = (want + pitchBase - Cam.pitch) * PITCH_FOLLOW
  if pitch > PITCH_MAX_SPEED then pitch = PITCH_MAX_SPEED elseif pitch < -PITCH_MAX_SPEED then pitch = -PITCH_MAX_SPEED end
  Cam.Set(panNow, pitch)
end

local function Limit(v) return math.max(-RETURN_SPEED, math.min(RETURN_SPEED, v)) end

local function Finish()
  running, phase = false, nil
  Cam.Stop()
  Cam.ReleaseFollow()
  Ov.Catch(false)
  Ov.Hide()
  ui = 1
  ns.db.running = nil
  DevPrint("finished")
end

---------------------------------------------------------------------------
-- Every frame while the overlay is shown.
---------------------------------------------------------------------------

function ns.OnFrame(elapsed)
  if not running then return end
  Cam.Tick(elapsed)                    -- real time: the camera really turned this much
  local dt = math.min(elapsed, 0.1)    -- for fades: a long hitch shouldn't skip them
  t = t + dt
  runTime = runTime + dt

  if phase == "glide" then
    ShowUI(1 - Ease(runTime / FADE))
    Cam.Dolly(dt)
    if t >= Cam.EnterTime(GLIDE) then
      Cam.Arrive()
      clock = 0
      NewShot(true)
      Phase("roll")
    end

  elseif phase == "roll" then
    if Drag.Rotate() then
      dragged = true
      panMid, panNow = 0, 0             -- the panning starts gently again afterwards
    else
      Drift(dt, Ease((t - SWAY_DELAY) / SWAY_IN))
    end
    ShowUI(1 - Ease(runTime / FADE))
    Cam.Dolly(dt)
    shotLeft = shotLeft - dt
    if shotLeft <= 0 then
      NewShot()
      Cam.NewShot()
    end

  elseif phase == "exit" then
    local a = Ease(t / EXIT)
    ShowUI(fromUI + (1 - fromUI) * a)
    -- Turn back to the view you had, easing to a stop.
    local left = 1 - Ease(t / returnTime)
    local follow = math.max(RETURN_FOLLOW, elapsed * 1.5)   -- (steady at low frame rates)
    Cam.Set(Limit((fromYaw * left - Cam.yaw) / follow), Limit((fromPitch * left - Cam.pitch) / follow))
    if t >= returnTime then Finish() end
  end

  Cam.Flush()
end

---------------------------------------------------------------------------
-- Start and stop
---------------------------------------------------------------------------

function ns.IsRunning() return running end

-- reason: "command" or "afk". Returns false with a message if it can't start.
function ns.Start(reason)
  if running then return false end
  local quiet = reason == "afk"
  local refuse
  if InCombatLockdown() then
    refuse = "Not in combat."
  elseif UnitIsDeadOrGhost("player") then
    refuse = "Not while dead."
  elseif IsPlayerMoving() and not UnitOnTaxi("player") then
    refuse = "Stand still first (or take a flight path: it works in flight too)."
  end
  if refuse then
    if not quiet then ns.Print(refuse) end
    return false
  end
  running, why = true, reason
  ns.db.running = true
  panTarget, panMid, panNow = 0, 0, 0
  dragged, pitchBase, runTime = false, 0, 0
  Drag.Reset()
  Ov.Show()
  Ov.Catch(true)
  Cam.Begin()
  Cam.HoldFollow()
  Cam.Enter()
  Phase("glide")
  DevPrint("started (" .. reason .. ")")
  return true
end

-- urgent: combat, logout, loading screen: give everything back at once.
function ns.Stop(reason, urgent)
  if not running then return end
  if phase == "exit" then               -- already on the way out
    if urgent then Finish() end
    return
  end
  DevPrint("stopping: " .. tostring(reason))
  Drag.Reset()
  Ov.Catch(false)
  if phase == "glide" and Cam.GlidesIn() then
    -- The camera may still be gliding: let it arrive, then put the zoom back.
    C_Timer.After(GLIDE, function() if not running then Cam.RestoreZoom() end end)
  else
    Cam.RestoreZoom()
  end
  if urgent then
    Finish()
    return
  end
  -- The short way round: turning 300 degrees left is turning 60 right.
  Cam.yaw = (Cam.yaw + 180) % 360 - 180
  fromUI, fromYaw, fromPitch = ui, Cam.yaw, Cam.pitch
  returnTime = RETURN + RETURN_FAR * math.abs(fromYaw) / 180
  Phase("exit")
end

function ns.StartedBy() return running and why or nil end

-- Developer report.
function ns.DevState()
  ns.Print(("running: %s, phase: %s, started by: %s"):format(tostring(running), tostring(phase), tostring(why)))
  ns.Print(("turned: %.1f deg sideways, %.1f deg up/down; pan %.2f deg/s (target %.2f)"):format(Cam.yaw, Cam.pitch, panNow, panTarget))
  ns.Print(("camera distance: %.1f yd"):format(GetCameraZoom and GetCameraZoom() or -1))
  ns.Print(("camera turn speeds (game settings): sideways %s, up/down %s; adjust-camera setting: %s"):format(
    tostring(GetCVar("cameraYawMoveSpeed")), tostring(GetCVar("cameraPitchMoveSpeed")), tostring(GetCVar("cameraSmoothStyle"))))
end
