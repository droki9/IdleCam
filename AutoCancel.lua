-- IdleCam: WoW's own "Auto Cancel Away Mode" option (Options > Controls). With it
-- off, you stay marked AFK after you come back, so the next AFK can't start the
-- camera. Nothing is saved here: the checkbox and command show and change WoW's
-- own setting, and only when you ask.

local _, ns = ...
local CVAR = "autoClearAFK"

function ns.AutoCancel() return GetCVar(CVAR) == "1" end

function ns.SetAutoCancel(on)
  pcall(SetCVar, CVAR, on and "1" or "0")
  if ns.AutoCancel() ~= on then
    ns.Print("WoW didn't allow that change. You can change it in WoW's Options, under Controls.")
  end
  ns.SettingsChanged()
end
