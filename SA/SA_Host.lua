if ZacCrosshairDormant then return end ------------------------------------------------------------------------
-- Zac's Crosshair - the crosshair's host
-- The crosshair itself is Crosshair_Core.lua, ZacUI's own file. A host
-- tells it where the settings are and how to print. Reading a nameplate
-- is left to the core: it knows the game's own plates and Plater's.
------------------------------------------------------------------------
local ADDON_NAME, ns = ...
local Core = _G.ZacCrosshairCore
if not Core then return end

-- SETTINGS: ZacCrosshairDB.crosshair. Read on every re-measure and on the range
-- tick, so the defaults are merged in once per settings table (again
-- after CH.Refresh).
local normalized
local function DB()
    if type(ZacCrosshairDB) ~= "table" then return nil end
    local c = ZacCrosshairDB.crosshair
    if c ~= nil and c == normalized then return c end
    if type(c) ~= "table" then c = {} ZacCrosshairDB.crosshair = c end
    normalized = Core.Normalize(c)
    return normalized
end

local CH = Core.New({
    name = "ZacCrosshairFrame",
    DB = DB,
    Print = ns.Print,
    FLAT = ns.FLAT,
    ARROW = [[Interface\AddOns\ZacCrosshair\Media\Textures\target_chevron]],
    IsEditMode = function() return ns.IsEditMode and ns.IsEditMode() end,
    WatchEditMode = ns.WatchEditMode,
})
CH.DEFAULTS = Core.DEFAULTS

-- a settings change: normalize the table again on the next read
local coreRefresh = CH.Refresh
function CH.Refresh()
    normalized = nil
    return coreRefresh()
end

ns.Crosshair = CH
