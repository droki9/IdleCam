-- IdleCam: third person, the normal view (/idlecam pov switches). The camera
-- slowly pulls back while it circles your character, then drifts a little closer
-- or further with each new shot. The Director calls Enter, Arrive, NewShot and
-- Dolly, which do first or third person.

local _, ns = ...
local Cam = ns.Cam

local PULL_SPEED = 2.5           -- yards per second: the opening pull-back
local DRIFT_SPEED = 0.6          -- and the drifts closer and further after it
local NEAREST = 0.55             -- closest drift, as a share of the furthest distance
local SLOWDOWN = 0.3             -- slows as it arrives (higher = later)
local SMOOTH = 1.5               -- seconds for the speed to settle
local WALK_IN = 1.0              -- seconds before the panning starts
local MAX_DIST = 30              -- yards: never further (the ground and hills behind a far
                                 -- camera push it down to grass level; seen in game)
local TILT = 15                  -- degrees: the view tilts down this much more than yours,
                                 -- so the camera sits higher, above slopes and bushes

local third = true               -- this run's mode (a change applies to the next run)
local furthest, dist, goal = 0, 0, 0
local speed, most = 0, PULL_SPEED

-- The start of a run: set off for the view.
function Cam.Enter()
  third = not ns.db.firstPerson
  if not third then
    Cam.FirstPerson()
    return
  end
  dist = GetCameraZoom and GetCameraZoom() or 15
  -- (kept if a run stopped a moment ago is still waiting to put it back)
  ns.db.savedZoom = ns.db.savedZoom or dist
  -- The furthest the game lets the camera go (a setting; 15 yards times 1 to 2.6).
  furthest = math.min(MAX_DIST, 15 * (tonumber(GetCVar("cameraDistanceMaxZoomFactor")) or 1.9))
  goal, speed, most = furthest, 0, PULL_SPEED
end

-- How long to wait before the panning starts.
function Cam.EnterTime(firstPersonTime) return third and WALK_IN or firstPersonTime end

-- Is the game itself gliding the camera to first person?
function Cam.GlidesIn() return not third end

-- How far the view tilts down during the run (third person only), in degrees.
function Cam.Tilt() return third and TILT or 0 end

-- The panning is about to start.
function Cam.Arrive()
  -- (third person: the count started from your own camera angle in Cam.Begin)
  if not third then Cam.FinishFirstPerson() end
end

-- A new shot (not the first): a new distance to drift to.
function Cam.NewShot()
  goal, most = furthest * (NEAREST + (1 - NEAREST) * math.random()), DRIFT_SPEED
end

-- Every frame: move in or out a little.
function Cam.Dolly(dt)
  if not third then return end
  local want = math.max(-most, math.min(most, (goal - dist) * SLOWDOWN))
  speed = speed + (want - speed) * math.min(1, dt / SMOOTH)
  local step = speed * dt
  if step > 0 and dist + step > furthest then step = math.max(0, furthest - dist) end   -- (never past it)
  dist = dist + step
  if step > 0.0005 then CameraZoomOut(step) elseif step < -0.0005 then CameraZoomIn(-step) end
end
