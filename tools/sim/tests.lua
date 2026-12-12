dofile("sim.lua")
local ns = setmetatable({}, {__index=function(_,k) return SIM.ns[k] end})
math.randomseed(7)
local fails = 0
local function check(cond, what)
  print((cond and "ok    " or "FAIL  ") .. what)
  if not cond then fails = fails + 1 end
end
local function approx(a, b, tol) return math.abs(a - b) <= tol end

-- Load
SIM.Fire("ADDON_LOADED", "IdleCam")
SIM.Fire("PLAYER_ENTERING_WORLD", true, false)
SIM.Step(1.5)
check(IdleCamDB and IdleCamDB.afk == true and IdleCamDB.speed == 1, "defaults saved")

-- The welcome window, first login only
SIM.Step(1)
check(IdleCamIntro and IdleCamIntro.shown and IdleCamIntro.alpha == 1, "welcome window shown at first login, faded in")
check(IdleCamIntro.okay.text == "Okay" and IdleCamDB.intro, "Okay button; setting on until closed")
IdleCamIntro.okay.scripts.OnClick()
check(not IdleCamIntro.shown and not IdleCamDB.intro, "Okay closes it and unchecks the setting")
SIM.Fire("PLAYER_ENTERING_WORLD", true, false)
SIM.Step(3)
check(not IdleCamIntro.shown, "not shown at the next login")
SIM.Slash("intro")
SIM.Fire("PLAYER_ENTERING_WORLD", true, false)
SIM.Step(3)
check(IdleCamDB.intro and IdleCamIntro.shown, "/idlecam intro: shown at the next login")

IdleCamIntro.close.scripts.OnClick()
check(not IdleCamIntro.shown and not IdleCamDB.intro, "the X closes it and unchecks the setting")
IdleCamDB.intro = true
IdleCamIntro:Hide()
SIM.Fire("PLAYER_ENTERING_WORLD", false, false)
SIM.Step(3)
check(not IdleCamIntro.shown, "not after a loading screen")
IdleCamDB.intro = false

check(IdleCamDB.firstPerson == false, "third person by default")
SIM.Slash("pov")   -- the tests below are first person
-- 1. Start and run 5 minutes at 60 fps
SIM.Slash("")
check(ns.IsRunning(), "starts with /idlecam")
check(IdleCamOverlay.shown and IdleCamOverlay.kb, "overlay shown and listening for keys")
check(CVARS.cameraSmoothStyle == "0", "adjust-camera set to Never while running")
SIM.Step(1.0)
check(UIParent.alpha < 0.9 and UIParent.alpha > 0.1, "interface fading (alpha " .. string.format("%.2f", UIParent.alpha) .. ")")
SIM.Step(4.0)
check(CAM.zoom == 0, "first person (zoom 0)")
SIM.Step(1.5)
check(approx(CAM.pitch, 0, 2), ("levelled with the horizon (pitch %.2f)"):format(CAM.pitch))
check(UIParent.alpha == 0 and not Minimap.shown, "interface and minimap hidden")
local maxYaw, maxPitchDev, minPitch, maxPitch = 0, 0, 99, -99
local yawStart = CAM.yaw
for _ = 1, 300 * 4 do
  SIM.Step(0.25)
  if ns.IsRunning() then
    if math.abs(CAM.yawRate) > maxYaw and math.abs(CAM.yawRate) < 20 then maxYaw = math.abs(CAM.yawRate) end
    minPitch = math.min(minPitch, CAM.pitch); maxPitch = math.max(maxPitch, CAM.pitch)
  end
end
check(ns.IsRunning(), "still running after 5 minutes")
check(maxYaw > 1 and maxYaw <= 4.6, ("pan speed slow (max %.2f deg/s)"):format(maxYaw))
check(minPitch > -8 and maxPitch < 8, ("rise and fall stays gentle (%.1f to %.1f deg)"):format(minPitch, maxPitch))
-- 2. Key press stops; Print Screen doesn't
check(SIM.Key("PRINTSCREEN") and ns.IsRunning(), "Print Screen keeps it running")
check(SIM.Key("LSHIFT") and ns.IsRunning(), "Shift alone keeps it running")
SIM.Key("W")
check(IdleCamOverlay.propagate == true, "W still reaches the game")
SIM.Step(2)
check(not ns.IsRunning() and not IdleCamOverlay.shown, "W stops it and the overlay goes")
check(UIParent.alpha == 1 and Minimap.shown, "interface and minimap back")
check(CVARS.cameraSmoothStyle == "4", "adjust-camera setting restored")
check(CAM.yawRate == 0 and CAM.pitchRate == 0, "camera stopped turning")
SIM.Step(2)
check(approx(CAM.zoom, 15, 0.01), ("zoom restored (%.2f)"):format(CAM.zoom))
check(IdleCamDB.running == nil and IdleCamDB.savedZoom == nil and IdleCamDB.smoothStyle == nil, "nothing left over in saved settings")

-- 3. Escape is swallowed
SIM.Slash("")
SIM.Step(8)
SIM.Key("ESCAPE")
check(IdleCamOverlay.propagate == false, "Escape doesn't also open the game menu")
SIM.Step(2)
check(not ns.IsRunning(), "Escape stops it")
SIM.Step(2)

-- 4. Combat stops at once
SIM.Slash("")
SIM.Step(10)
SIM.combat = true
SIM.Fire("PLAYER_REGEN_DISABLED")
check(not ns.IsRunning() and UIParent.alpha == 1 and Minimap.shown and not IdleCamOverlay.shown, "combat: everything back at once")
SIM.Slash("")
check(not ns.IsRunning(), "won't start in combat")
SIM.combat = false
SIM.Step(2)

-- 5. AFK auto start (on by default; off, then on again)
SIM.Slash("afk")
SIM.afk = true
SIM.Fire("PLAYER_FLAGS_CHANGED", "player")
check(not ns.IsRunning(), "AFK does nothing while the option is off")
SIM.afk = false
SIM.Fire("PLAYER_FLAGS_CHANGED", "player")
SIM.Slash("afk")
SIM.afk = true
SIM.Fire("PLAYER_FLAGS_CHANGED", "player")
check(ns.IsRunning(), "AFK starts it when switched on")
SIM.Step(20)
SIM.Key("F12")
SIM.Step(3)
SIM.Fire("PLAYER_FLAGS_CHANGED", "player")
check(not ns.IsRunning(), "stopped with a key while still AFK: doesn't start again")
SIM.afk = false
SIM.Fire("PLAYER_FLAGS_CHANGED", "player")
SIM.afk = true
SIM.Fire("PLAYER_FLAGS_CHANGED", "player")
check(ns.IsRunning(), "going AFK again starts it again")
SIM.Step(20)
SIM.afk = false
SIM.Fire("PLAYER_FLAGS_CHANGED", "player")
SIM.Step(2)
check(not ns.IsRunning(), "back from AFK stops it")
SIM.Step(2)

SIM.Slash("")
SIM.Step(5)
SIM.afk = true
SIM.Fire("PLAYER_FLAGS_CHANGED", "player")
SIM.Step(5)
check(ns.IsRunning(), "going AFK during a run you started: keeps running")
SIM.afk = false
SIM.Fire("PLAYER_FLAGS_CHANGED", "player")
SIM.Step(2)
check(not ns.IsRunning(), "back from AFK stops a run you started, too")
SIM.Step(5)
SIM.afk = true
SIM.Fire("PLAYER_FLAGS_CHANGED", "player")
SIM.Step(5)
SIM.afk = false
SIM.Step(2)
check(not ns.IsRunning(), "back from AFK stops it even if the event is missed")
SIM.Step(5)

-- 6. Moving: stops, but not on a flight path
SIM.Slash("")
SIM.Step(10)
SIM.Fire("PLAYER_STARTED_MOVING")
SIM.Step(2)
check(not ns.IsRunning(), "moving stops it")
SIM.Step(2)
SIM.taxi = true; SIM.moving = true
SIM.Slash("")
check(ns.IsRunning(), "starts on a flight path while moving")
SIM.Fire("PLAYER_STARTED_MOVING")
check(ns.IsRunning(), "flight path movement doesn't stop it")
SIM.Fire("PLAYER_LEAVING_WORLD")
check(not ns.IsRunning(), "loading screen stops it")
SIM.taxi = false; SIM.moving = true
SIM.Slash("")
check(not ns.IsRunning(), "won't start while walking")
SIM.moving = false
SIM.Step(5)

-- 7. Stop during the glide in: zoom comes back
local zoomBefore = CAM.zoom
SIM.Slash("")
SIM.Step(0.5)
SIM.Click()
SIM.Step(5)
check(not ns.IsRunning() and approx(CAM.zoom, zoomBefore, 0.01), "stopped during the glide in: zoom back")

-- 8. /reload mid-run: next load stops the camera and restores settings
SIM.Slash("")
SIM.Step(12)
check(CVARS.cameraSmoothStyle == "0" and IdleCamDB.running, "mid-run state saved")
SIM.Reload()
check(CAM.yawRate == 0 and CAM.pitchRate == 0, "after reload: camera not turning")
check(CVARS.cameraSmoothStyle == "4", "after reload: adjust-camera restored")
SIM.Step(2)
check(approx(CAM.zoom, 15, 0.01), "after reload: zoom restored")

-- 9. Low frame rate: levelling still lands
CAM.pitch = 40
SIM.Slash("")
SIM.Step(7, 20)
check(approx(CAM.pitch, 0, 3), ("20 fps: still levelled (pitch %.2f)"):format(CAM.pitch))
CAM.pitch = -60
SIM.Key("SPACE")
SIM.Step(3, 20)
CVARS.cameraPitchMoveSpeed = "45"; CVARS.cameraYawMoveSpeed = "90"
SIM.Slash("")
SIM.Step(8)
check(approx(CAM.pitch, 0, 4.5), ("player's slower camera-speed settings: still levelled (pitch %.2f)"):format(CAM.pitch))
SIM.Step(60)
check(math.abs(CAM.yawRate) < 5, ("slower settings: pan still slow (%.2f deg/s)"):format(CAM.yawRate))
SIM.Key("SPACE")
SIM.Step(3)
CVARS.cameraPitchMoveSpeed = "90"; CVARS.cameraYawMoveSpeed = "180"

-- 10. Dev mode, pans both ways
SIM.Slash("dev")
SIM.Slash("")
SIM.Step(900)
local left, right = false, false
for _, l in ipairs(SIM.log) do
  if l:find("shot: pan %-") then right = true elseif l:find("shot: pan") then left = true end
end
check(left and right, "pans both ways with no error")
SIM.Slash("state")
SIM.Slash("")
SIM.Step(2)
check(not ns.IsRunning(), "/idlecam again stops it")
SIM.Slash("speed 9"); SIM.Slash("speed 0.5")
check(IdleCamDB.speed == 0.5, "speed setting")

-- 11. Left/right first, then up/down (both modes)
local function LeftRightFirst(name)
  local ok = true
  for _ = 1, 20 do
    SIM.Step(5)
    SIM.Slash("")
    SIM.Step(2.6)
    local yaw, pitch = CAM.yaw, CAM.pitch
    SIM.Step(3.9)
    if math.abs(CAM.yaw - yaw) < 0.2 or CAM.pitch ~= pitch then ok = false end
    SIM.Step(12)
    if CAM.pitch == pitch then ok = false end
    SIM.Slash("")
  end
  check(ok, name .. ": left/right first, then up/down joins in")
end
LeftRightFirst("first person")
SIM.Slash("pov")
LeftRightFirst("third person")
SIM.Slash("pov")

-- Dragging rotates and keeps running
SIM.Step(5)
CAM.pitch = -20
local yawAtStart = CAM.yaw
SIM.Slash("")
SIM.Step(20)
local y0, p0 = CAM.yaw, CAM.pitch
SIM.Mouse("OnMouseDown")
for _ = 1, 60 do SIM.x = SIM.x + 4; SIM.y = SIM.y + 2; SIM.Step(1 / 60) end
SIM.Step(2)
check(approx(math.abs(CAM.yaw - y0), 60, 4) and approx(math.abs(CAM.pitch - p0), 30, 3),
  ("drag turns the view (%.0f, %.0f deg)"):format(CAM.yaw - y0, CAM.pitch - p0))
SIM.Mouse("OnMouseUp")
check(ns.IsRunning(), "drag keeps it running")
local p1, off = CAM.pitch, 0
for _ = 1, 400 do SIM.Step(0.1); off = math.max(off, math.abs(CAM.pitch - p1)) end
check(ns.IsRunning() and off < 10, ("carries on from the new angle (%.1f deg away at most)"):format(off))
SIM.Click()
SIM.Step(5)
check(not ns.IsRunning(), "a click still stops it")
local yawOff = (CAM.yaw - yawAtStart + 180) % 360 - 180
check(math.abs(yawOff) < 4 and approx(CAM.pitch, 0, 4), ("view returned to where it was (%.1f, %.1f off)"):format(yawOff, CAM.pitch))
SIM.Slash("")
SIM.Step(10)
SIM.Mouse("OnMouseDown", "RightButton")
SIM.Step(3)
check(not ns.IsRunning(), "right button stops it")

-- Minimap button and settings window
local mb = IdleCamMinimapButton
check(mb and mb.shown, "minimap button there")
mb.scripts.OnEnter(mb)
mb.scripts.OnClick(mb, "LeftButton")
check(IdleCamSettings and IdleCamSettings.shown, "left-click opens the settings")
local checks, sliders = {}, {}
for _, fr in ipairs(SIM.frames) do
  if fr.kind == "CheckButton" then checks[#checks + 1] = fr elseif fr.kind == "Slider" then sliders[#sliders + 1] = fr end
end
local auto = table.remove(checks, 2)
check(not auto.checked, "auto cancel box shows WoW's setting (off)")
auto.checked = true
auto.scripts.OnClick(auto)
check(CVARS.autoClearAFK == "1" and auto.checked, "auto cancel box switches WoW's setting on")
SIM.Slash("autocancel")
check(CVARS.autoClearAFK == "0" and not auto.checked, "/idlecam autocancel switches it, and the open window follows")
SIM.Slash("autocancel")
for i, key in ipairs({ "afk", "firstPerson", "hideUI", "minimap", "loginHelp", "intro", "dev" }) do
  local was = IdleCamDB[key]
  local same = checks[i].checked == (was and true or false)
  checks[i].checked = not checks[i].checked
  checks[i].scripts.OnClick(checks[i])
  local changed = IdleCamDB[key] ~= was
  if key == "minimap" then changed = changed and not mb.shown end
  checks[i].checked = not checks[i].checked
  checks[i].scripts.OnClick(checks[i])
  check(same and changed and IdleCamDB[key] == was, "settings window: " .. key)
end
local wasSpeed = IdleCamDB.speed
SIM.Slash("speed 0.33")
SIM.Slash("settings")
SIM.Slash("settings")
check(IdleCamDB.speed == 0.33, "opening the window doesn't change the speed")
sliders[1].scripts.OnValueChanged(sliders[1], 1.52)
check(IdleCamDB.speed == 1.5, "speed slider")
IdleCamDB.speed = wasSpeed
SIM.Slash("afk")
check(checks[1].checked == IdleCamDB.afk, "a command updates the open window")
SIM.Slash("afk")
SIM.Slash("minimap")
check(not mb.shown, "/idlecam minimap hides the button")
SIM.Slash("minimap")
check(mb.shown, "and shows it again")
mb.scripts.OnDragStart(mb)
mb.scripts.OnUpdate(mb, 0.1)
mb.scripts.OnDragStop(mb)
check(type(IdleCamDB.minimapAngle) == "number" and not mb.scripts.OnUpdate, "button can be dragged")
mb.scripts.OnClick(mb, "RightButton")
check(ns.IsRunning(), "right-click starts the camera")
SIM.Step(5)
SIM.Key("SPACE")
SIM.Step(5)
SIM.Slash("settings")

-- 12. Third person
SIM.Step(5)
CAM.zoom, CAM.zoomTarget, CAM.pitch = 12, 12, -25
SIM.Slash("pov")
SIM.Slash("")
SIM.Step(1)
check(CAM.zoom < 16, ("third person: pulls back slowly (%.1f after 1 s)"):format(CAM.zoom))
local far, near, fastest, last = 0, 99, 0, CAM.zoom
for _ = 1, 600 do
  SIM.Step(0.25)
  far = math.max(far, CAM.zoom)
  if far > 29 then near = math.min(near, CAM.zoom) end
  fastest = math.max(fastest, math.abs(CAM.zoom - last) * 4); last = CAM.zoom
end
check(not IdleCamDB.firstPerson and far > 29 and far <= 30.01 and fastest < 3, ("third person: pulled back to %.1f (at most 30), at most %.1f yd/s"):format(far, fastest))
check(near < 29 and near > 15, ("third person: drifts closer again (%.1f)"):format(near))
check(CAM.pitch > -48 and CAM.pitch < -32, ("third person: your own angle, tilted down 15 deg (%.1f)"):format(CAM.pitch))
SIM.Slash("pov")
SIM.Key("SPACE")
SIM.Step(5)
check(approx(CAM.zoom, 12, 0.1), ("third person: zoom restored (%.2f)"):format(CAM.zoom))
SIM.Slash("pov")
SIM.Slash("")
SIM.Step(0.5)
SIM.Key("SPACE")
SIM.Step(8)
check(approx(CAM.zoom, 12, 0.1), ("third person stopped early: zoom restored (%.2f)"):format(CAM.zoom))
SIM.Slash("")
SIM.Step(10)
SIM.Reload()
SIM.Step(5)
check(approx(CAM.zoom, 12, 0.1), "third person, /reload mid-run: zoom restored")
SIM.Slash("pov")
SIM.Slash("")
SIM.Step(10)
check(CAM.zoom == 0, "switched back: first person again")
SIM.Slash("")
SIM.Step(3)
Minimap.shown = false
SIM.Slash("")
SIM.Step(10)
SIM.Slash("")
SIM.Step(5)
check(not Minimap.shown, "a minimap you had hidden stays hidden")
-- Zoomed out further than 30 yd: the camera comes in to 30 at most, then goes back after.
IdleCamDB.firstPerson = false
CAM.zoom, CAM.zoomTarget, CAM.pitch = 38, 38, -10
SIM.Slash("")
local hi, jump, prev = 0, 0, CAM.zoom
for _ = 1, 400 do
  SIM.Step(0.25)
  if _ > 120 then hi = math.max(hi, CAM.zoom) end
  jump = math.max(jump, math.abs(CAM.zoom - prev) * 4); prev = CAM.zoom
end
check(jump < 3, ("zoomed out to 38: comes in slowly (at most %.1f yd/s)"):format(jump))
check(hi <= 30.01, ("zoomed out to 38: stays within 30 yd (%.1f)"):format(hi))
SIM.Key("SPACE")
SIM.Step(5)
check(approx(CAM.zoom, 38, 0.1) and approx(CAM.pitch, -10, 4), ("zoom and angle back as they were (%.1f yd, %.1f deg)"):format(CAM.zoom, CAM.pitch))
SIM.Slash("help")
SIM.Slash("bogus")

for _, l in ipairs(SIM.log) do if l:find("attempt to") or l:find("nil value") then fails = fails + 1 print("ERR " .. l) end end
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
