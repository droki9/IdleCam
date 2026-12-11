-- IdleCam: fades the interface out, and the invisible catcher that ends the
-- run when you press a key or click.
--
-- The overlay is NOT a child of UIParent, so it stays when the interface
-- fades out (UIParent's alpha) and it sits above every window.

local _, ns = ...
local Ov = {}
ns.Ov = Ov

-- Keys that don't end a run: Print Screen (screenshots are half the fun),
-- and modifier keys pressed on their own.
local KEEP_GOING = {
  PRINTSCREEN = true, LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true,
  LALT = true, RALT = true, LMETA = true, RMETA = true,
}

local f
local uiFaded = false

local function Build()
  f = CreateFrame("Frame", "IdleCamOverlay", nil)
  f:SetFrameStrata("FULLSCREEN_DIALOG")
  f:SetAllPoints(WorldFrame)
  f:Hide()

  f:SetScript("OnKeyDown", function(self, key)
    -- Keys still reach the game (W walks, Enter opens chat), except Escape,
    -- which only ends the run instead of also opening the game menu.
    if not InCombatLockdown() then self:SetPropagateKeyboardInput(key ~= "ESCAPE") end
    if KEEP_GOING[key] then return end
    ns.Stop("you pressed " .. tostring(key))
  end)
  f:SetScript("OnMouseDown", function(_, button) ns.Drag.Down(button) end)
  f:SetScript("OnMouseUp", function(_, button) if button == "LeftButton" then ns.Drag.Up() end end)
  f:SetScript("OnMouseWheel", function() ns.Stop("you used the mouse wheel") end)
  f:SetScript("OnUpdate", function(_, elapsed) ns.OnFrame(elapsed) end)
end

function Ov.Show()
  if not f then Build() end
  f:Show()
end

function Ov.Hide()
  if f then f:Hide() end
  Ov.SetUI(1)
end

function Ov.Shown() return f ~= nil and f:IsShown() end

-- Listen for keys and clicks (only while the camera is running).
function Ov.Catch(on)
  if not f then return end
  f:EnableMouse(on)
  f:EnableMouseWheel(on)
  f:EnableKeyboard(on)
  if on and not InCombatLockdown() then f:SetPropagateKeyboardInput(true) end
end

-- The game draws the minimap's arrow and icons itself, and they don't fade with
-- the rest: the minimap is hidden halfway through the fade, and shown again
-- halfway back (only if it was showing to begin with).
local minimapHidden = false

local function ShowMinimap(show)
  if not Minimap then return end
  if not show and not minimapHidden and Minimap:IsShown() and not InCombatLockdown() then
    Minimap:Hide()
    minimapHidden = true
  elseif show and minimapHidden then
    Minimap:Show()
    minimapHidden = false
  end
end

-- The interface (everything under UIParent). Only touched with "hide UI" on;
-- always put back to full when a run ends.
function Ov.SetUI(a)
  if ns.db.hideUI and a < 1 then
    UIParent:SetAlpha(a)
    uiFaded = true
    ShowMinimap(a >= 0.5)
  elseif uiFaded then
    UIParent:SetAlpha(a)
    ShowMinimap(a >= 0.5)
    if a >= 1 then uiFaded = false end
  end
end
