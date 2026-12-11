-- IdleCam: the minimap button. Left-click opens the settings, right-click starts
-- the camera, drag it round the edge to move it.

local _, ns = ...
local ICON = "Interface\\AddOns\\IdleCam\\Media\\Minimap"
local atan2 = math.atan2 or math.atan   -- WoW's Lua 5.1 has math.atan2
local button

local function Place()
  local angle = math.rad(ns.db.minimapAngle or 190)
  local r = (Minimap:GetWidth() / 2) + 5
  button:ClearAllPoints()
  button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * r, math.sin(angle) * r)
end

local function FollowMouse()
  local mx, my = Minimap:GetCenter()
  local scale = Minimap:GetEffectiveScale()
  local cx, cy = GetCursorPosition()
  ns.db.minimapAngle = math.deg(atan2(cy / scale - my, cx / scale - mx))
  Place()
end

local function ShowTip(self)
  -- Below the button (above it in the lower half of the screen), growing away
  -- from the nearest screen edge.
  local x, y = self:GetCenter()
  local right = x and x > UIParent:GetWidth() / 2
  local top = y and y > UIParent:GetHeight() / 2
  GameTooltip:SetOwner(self, "ANCHOR_NONE")
  GameTooltip:SetPoint((top and "TOP" or "BOTTOM") .. (right and "RIGHT" or "LEFT"), self,
    (top and "BOTTOM" or "TOP") .. (right and "LEFT" or "RIGHT"))
  GameTooltip:SetText(ns.GREEN .. "IdleCam|r")
  GameTooltip:AddLine("Left-click: Settings", 1, 1, 1)
  GameTooltip:AddLine("Right-click: Start the camera", 1, 1, 1)
  GameTooltip:AddLine("Drag: Move", 0.6, 0.6, 0.6)
  GameTooltip:Show()
end

local function Build()
  local b = CreateFrame("Button", "IdleCamMinimapButton", Minimap)
  button = b
  b:SetSize(31, 31)
  b:SetFrameStrata("MEDIUM")
  b:SetFrameLevel(8)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:RegisterForDrag("LeftButton")
  b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  local icon = b:CreateTexture(nil, "ARTWORK")
  icon:SetTexture(ICON)
  icon:SetSize(20, 20)
  icon:SetPoint("TOPLEFT", 6, -5)
  if b.CreateMaskTexture then   -- round the square icon to fit the ring
    local mask = b:CreateMaskTexture()
    mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(icon)
    icon:AddMaskTexture(mask)
  end
  local border = b:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT")

  b:SetScript("OnClick", function(_, mouse)
    GameTooltip:Hide()
    if mouse == "RightButton" then ns.Start("command") else ns.ToggleSettings() end
  end)
  b:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", FollowMouse) end)
  b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  b:SetScript("OnEnter", ShowTip)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  Place()
end

-- At load, and whenever the setting changes.
function ns.UpdateMinimapButton()
  if not Minimap then return end
  if not button then Build() end
  button:SetShown(ns.db.minimap)
end
