-- IdleCam: the welcome window, shown at login while "Intro window on login" is on
-- (db.intro, on at first). Okay, the X or Escape closes it and turns that off.

local _, ns = ...
local BORDER = { 0.66, 0.50, 0.31 }   -- Minstrel's bronze
local FADE = 0.6                      -- seconds to fade in
local f

local function Build()
  f = CreateFrame("Frame", "IdleCamIntro", UIParent, "BackdropTemplate")
  f:Hide()
  f:SetSize(340, 226)
  f:SetPoint("CENTER", 240, -150)   -- just below and right of the middle
  f:SetFrameStrata("DIALOG")
  f:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 14,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
  })
  f:SetBackdropColor(0.02, 0.02, 0.03, 0.94)
  f:SetBackdropBorderColor(BORDER[1], BORDER[2], BORDER[3])
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function(self) self:StartMoving() end)
  f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
  tinsert(UISpecialFrames, "IdleCamIntro")   -- Escape closes it

  local icon = f:CreateTexture(nil, "ARTWORK")
  icon:SetTexture("Interface\\AddOns\\IdleCam\\Media\\Icon")
  icon:SetSize(48, 48)
  icon:SetPoint("TOP", 0, -18)

  local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOP", icon, "BOTTOM", 0, -8)
  title:SetText("Welcome to " .. ns.GREEN .. "IdleCam|r")

  -- A thin gold line under the title, fading out at both ends.
  local clear = CreateColor(0.85, 0.68, 0.36, 0)
  local gold = CreateColor(0.85, 0.68, 0.36, 0.9)
  local function Line(from, left, right)
    local line = f:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(1, 1, 1, 1)
    line:SetSize(120, 1)
    line:SetPoint("TOP" .. from, title, "BOTTOM", 0, -8)
    line:SetGradient("HORIZONTAL", left, right)
  end
  Line("RIGHT", clear, gold)
  Line("LEFT", gold, clear)

  local text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  text:SetPoint("TOP", title, "BOTTOM", 0, -20)
  text:SetWidth(290)
  text:SetJustifyH("CENTER")
  text:SetSpacing(3)
  text:SetText("The camera starts by itself when the game marks you AFK, or you type /afk.")

  local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  hint:SetPoint("TOP", text, "BOTTOM", 0, -8)
  hint:SetText("Turn this on or off with " .. ns.GOLD .. "/idlecam afk|r")

  local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
  close:SetSize(24, 24)
  close:SetPoint("TOPRIGHT", -5, -5)
  close:SetScript("OnClick", function() f:Hide() end)

  -- The game's own red button, and its own word for it.
  local okay = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  okay:SetSize(120, 22)
  okay:SetPoint("BOTTOM", 0, 16)
  okay:SetText(OKAY or "Okay")
  okay:SetScript("OnClick", function() f:Hide() end)
  f.okay, f.close = okay, close

  f:SetScript("OnShow", function(self)
    local t = 0
    self:SetAlpha(0)
    self:SetScript("OnUpdate", function(_, elapsed)
      t = t + elapsed
      self:SetAlpha(ns.Ease(t / FADE))
      if t >= FADE then self:SetScript("OnUpdate", nil) end
    end)
  end)
  f:SetScript("OnHide", function(self)
    if self:IsShown() then return end   -- only hidden along with the whole interface (Alt+Z)
    ns.db.intro = false
    ns.SettingsChanged()
  end)
end

function ns.ShowIntro()
  if not f then Build() end
  f:Show()
end

-- Called when you log in or /reload.
function ns.IntroAtLogin()
  if ns.db.intro then C_Timer.After(1.5, ns.ShowIntro) end
end
