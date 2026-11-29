------------------------------------------------------------------------
-- Zac's Crosshair - first file
-- ZacUI has this crosshair built in. While ZacUI is switched on for this
-- character this addon does nothing at all: every other file of it
-- starts by leaving when the flag below is set.
------------------------------------------------------------------------
local PARENT = "Zacui"
local function On(name)
    local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    if loaded and loaded(name) then return true end
    local me = UnitName and UnitName("player") or nil
    local state
    if C_AddOns and C_AddOns.GetAddOnEnableState then
        state = C_AddOns.GetAddOnEnableState(name, me)
    elseif GetAddOnEnableState then
        state = GetAddOnEnableState(me, name)
    end
    return type(state) == "number" and state > 0
end
local ok, on = pcall(On, PARENT)
ZacCrosshairDormant = (ok and on) and true or nil
