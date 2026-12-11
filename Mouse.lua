-- IdleCam: drag with the left mouse button to look around while it runs. Let go
-- and the panning carries on from there. A click without dragging ends the run, and
-- so does any other button (right is for steering your character).
--
-- The overlay keeps the mouse from reaching the game (the faded-out buttons
-- underneath would still be clickable), so the turning is done here, from how
-- far the cursor moves. It doesn't turn your character.

local _, ns = ...
local Cam = ns.Cam
local Drag = {}
ns.Drag = Drag

local DEGREES = 0.25             -- turning per pixel dragged
local DIR_X, DIR_Y = -1, 1       -- which way a drag right / up turns (1 or -1)
local FOLLOW = 0.1               -- seconds to catch up with the cursor (smooths it)
local MAX_YAW, MAX_PITCH = 360, 180      -- degrees per second
local CLICK = 6                  -- moved less than this many pixels: a click

local down, turning = false, false
local startX, startY, lastX, lastY = 0, 0, 0, 0
local moved = false
local yawGoal, pitchGoal = 0, 0

function Drag.Reset() down, turning, moved = false, false, false end

function Drag.Down(button)
  if button ~= "LeftButton" then
    ns.Stop("you pressed " .. tostring(button))
    return
  end
  if down then return end
  down, turning, moved = true, false, false
  startX, startY = GetCursorPosition()
end

local function NoteMove()
  local x, y = GetCursorPosition()
  if math.abs(x - startX) >= CLICK or math.abs(y - startY) >= CLICK then moved = true end
  return x, y
end

-- Let go of the mouse: a click ends the run, a drag doesn't.
function Drag.Up()
  if not down then return end
  NoteMove()
  local click = not moved
  Drag.Reset()
  if click then ns.Stop("you clicked") end
end

local function Limit(v, most) return math.max(-most, math.min(most, v)) end

-- Every frame of panning. True while you're dragging (it then does the turning).
function Drag.Rotate()
  if not down then return false end
  if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then   -- let go without us hearing
    Drag.Reset()
    return false
  end
  local x, y = NoteMove()
  if not moved then return false end
  if not turning then
    turning = true
    lastX, lastY = x, y
    yawGoal, pitchGoal = Cam.yaw, Cam.pitch
  end
  yawGoal = yawGoal + (x - lastX) * DEGREES * DIR_X
  pitchGoal = pitchGoal + (y - lastY) * DEGREES * DIR_Y
  lastX, lastY = x, y
  Cam.Set(Limit((yawGoal - Cam.yaw) / FOLLOW, MAX_YAW), Limit((pitchGoal - Cam.pitch) / FOLLOW, MAX_PITCH))
  return true
end
