-- IdleCam: the settings window (the minimap button, or /idlecam settings). Every
-- setting is also a /idlecam command; both change the same saved settings.

local _, ns = ...
local BORDER = { 0.66, 0.50, 0.31 }   -- Minstrel's bronze
local f

local function Build()
  f = CreateFrame("Frame", "IdleCamSettings", UIParent, "BackdropTemplate")
  f:SetWidth(290)
  f:SetPoint("CENTER")
  f:SetFrameStrata("DIALOG")
  f:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
  })
  f:SetBackdropColor(0, 0, 0, 0.92)
  f:SetBackdropBorderColor(BORDER[1], BORDER[2], BORDER[3])
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function(self) self:StartMoving() end)
  f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
  tinsert(UISpecialFrames, "IdleCamSettings")   -- Escape closes it

  local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOPLEFT", 14, -12)
  title:SetText(ns.GREEN .. "IdleCam|r  Settings")
  local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
  close:SetSize(20, 20)
  close:SetPoint("TOPRIGHT", -6, -6)

  local refreshers = {}
  local y = -38

  local function Section(text)
    local h = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    h:SetPoint("TOPLEFT", 14, y)
    h:SetText(text)
    y = y - 18
  end

  local function Tip(owner, text)
    owner:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(text, 1, 1, 1, 1, true)
      GameTooltip:Show()
    end)
    owner:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end

  -- get and set: for a setting that isn't one of IdleCam's own saved ones.
  local function Check(label, tip, key, get, set)
    local cb = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    cb:SetSize(22, 22)
    cb:SetPoint("TOPLEFT", 18, y + 3)
    local t = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    t:SetPoint("LEFT", cb, "RIGHT", 2, 0)
    t:SetText(label)
    cb:SetHitRectInsets(0, -(t:GetUnboundedStringWidth() + 4), 0, 0)   -- the label is clickable too
    cb:SetScript("OnClick", function(self)
      local on = self:GetChecked() and true or false
      if set then return set(on) end
      ns.db[key] = on
      ns.SettingsChanged()
    end)
    Tip(cb, tip)
    refreshers[#refreshers + 1] = function() 
      if get then cb:SetChecked(get()) else cb:SetChecked(ns.db[key]) end
    end
    y = y - 22
  end

  Section("Camera")
  Check("Start when you go AFK", "Start by itself when the game marks you AFK, or you type /afk.\n/idlecam afk", "afk")
  Check("Auto cancel AFK when you move", "WoW's own \"Auto Cancel Away Mode\" option. Keep it on, or the camera only starts the first time you go AFK.\n/idlecam autocancel",
    nil, ns.AutoCancel, ns.SetAutoCancel)
  Check("First person", "Look out from your character's eyes, which hides them, instead of circling them. Applies from the next start.\n/idlecam pov", "firstPerson")
  Check("Hide the interface", "Fade out the interface while the camera runs.\n/idlecam ui", "hideUI")
  y = y - 4

  local speed = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  speed:SetPoint("TOPLEFT", 22, y)
  local slider = CreateFrame("Slider", nil, f, "BackdropTemplate")
  slider:SetOrientation("HORIZONTAL")
  slider:SetSize(200, 16)
  slider:SetPoint("TOPLEFT", 22, y - 14)
  slider:SetBackdrop({
    bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
    edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
    tile = true, tileSize = 8, edgeSize = 8,
    insets = { left = 6, right = 6, top = 3, bottom = 3 },
  })
  slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
  slider:SetMinMaxValues(0.25, 3)
  slider:SetValueStep(0.05)
  slider:SetObeyStepOnDrag(true)
  local function ShowSpeed() speed:SetText(("Camera speed: %.2f"):format(ns.db.speed)) end
  local refreshing = false     -- showing the saved speed, not you moving the slider
  slider:SetScript("OnValueChanged", function(_, v)
    if refreshing then return end
    ns.db.speed = math.floor(v * 20 + 0.5) / 20
    ShowSpeed()
  end)
  Tip(slider, "How fast the camera pans (1 is normal). Applies from the next pan.\n/idlecam speed")
  refreshers[#refreshers + 1] = function()
    refreshing = true
    slider:SetValue(ns.db.speed)
    refreshing = false
    ShowSpeed()
  end
  y = y - 42

  Section("Other")
  Check("Show the minimap button", "Type /idlecam settings to open this window without it.\n/idlecam minimap", "minimap")
  Check("Message in chat at login", "A short tip in chat when you log in.\n/idlecam loginhelp", "loginHelp")
  Check("Intro window on login", "Show the welcome window the next time you log in. Closing it unchecks this.\n/idlecam intro", "intro")
  Check("Developer mode", "Prints what the camera is doing in chat, for bug reports.\n/idlecam dev", "dev")

  local start = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  start:SetSize(130, 22)
  start:SetPoint("TOP", f, "TOP", 0, y - 8)
  start:SetText("Start the camera")
  start:SetScript("OnClick", function()
    GameTooltip:Hide()
    if ns.Start("command") then f:Hide() end
  end)
  Tip(start, "Any key or click stops it.\n/idlecam")

  f:SetHeight(-y + 42)
  f.refresh = function() for _, r in ipairs(refreshers) do r() end end
  f:SetScript("OnShow", f.refresh)
  f:Hide()
end

function ns.ToggleSettings()
  if not f then Build() end
  f:SetShown(not f:IsShown())
end

-- A setting was changed, here or by a command: bring everything up to date.
function ns.SettingsChanged()
  ns.UpdateMinimapButton()
  if f and f:IsShown() then f.refresh() end
end
