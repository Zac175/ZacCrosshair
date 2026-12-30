if ZacCrosshairDormant then return end ------------------------------------------------------------------------
-- Zac's Crosshair - last file
-- ZacUI's own start-up dresses the whole interface. This addon's is this
-- file: the saved variables, the settings window with its two pages, the
-- slash command, and the hand-over of the settings to and from ZacUI.
-- Nothing else on screen is touched.
------------------------------------------------------------------------
local ADDON_NAME, ns = ...
local Print = ns.Print
local CH = ns.Crosshair

-- ZacUI's font goes on the game's own font objects from here: not in
-- this addon.
ns.ApplyFonts = nil

-- THE MENU: the crosshair's page and this addon's Appearance page.
local PAGE = "sa_crosshair"
do
    local menu = ns.ConfigMenu
    if type(menu) == "table" then
        local rows = {}
        for i = #menu, 1, -1 do
            local item = table.remove(menu, i)
            if item.id == PAGE then rows[1] = item end
            if item.id == "sa_appearance" then rows[2] = item end
        end
        for _, r in ipairs({ rows[1], rows[2] }) do menu[#menu + 1] = r end
    end
end

local function Open()
    if type(ZacCrosshairDB) == "table" and type(ZacCrosshairDB.config) == "table" then ZacCrosshairDB.config.selected = PAGE end
    if ns.OpenConfig then ns.OpenConfig(PAGE) end
end

local function Copy(v, seen)
    if type(v) ~= "table" then return v end
    seen = seen or {}
    if seen[v] then return seen[v] end
    local out = {}
    seen[v] = out
    for k, x in pairs(v) do out[Copy(k, seen)] = Copy(x, seen) end
    return out
end

-- THE HAND-OVER. Only one of the two runs: this addon sleeps while ZacUI
-- is switched on. Whichever ran last holds the newer settings:
--   * this addon, at logout, stamps the time (handoff.out); ZacUI takes
--     the crosshair from here when that stamp is newer than its last take;
--   * ZacUI, at logout, leaves a copy of its own (handoff.give); this
--     addon takes it the same way.
-- What a take replaces is kept in ZacCrosshairDB.crosshairBackup.
local function HandoffTake(db)
    local slot = db.handoff
    local give = type(slot) == "table" and slot.give
    if type(give) ~= "table" or type(give.data) ~= "table" then return false end
    local stamp = tonumber(give.at)
    if not stamp or stamp <= (tonumber(db.crosshairTaken) or 0) then return false end
    if type(db.crosshair) == "table" then db.crosshairBackup = { t = time(), data = Copy(db.crosshair) } end
    db.crosshair = Copy(give.data)
    db.crosshairTaken = stamp
    if C_Timer and C_Timer.After and Print then
        C_Timer.After(6, function() Print("Your crosshair came over from ZacUI.") end)
    end
    return true
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_LOGOUT")
ev:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" then
        if name ~= ADDON_NAME then return end
        self:UnregisterEvent("ADDON_LOADED")
        -- a first install: nothing saved yet (what ZacUI left for this addon
        -- to take over is not a setting of its own)
        local fresh = type(ZacCrosshairDB) ~= "table"
        if not fresh then
            fresh = true
            for k in pairs(ZacCrosshairDB) do if k ~= "handoff" then fresh = false break end end
        end
        ns.freshInstall = fresh
        ZacCrosshairDB = ZacCrosshairDB or {}
        ZacCrosshairCharDB = ZacCrosshairCharDB or {}
        local db = ZacCrosshairDB
        if fresh then
            db.defaultsGen = 2
            db.config = { scale = ns.NEW_WINDOW_SCALE or 0.8 }
        end
        if ns.MoversNewDefaults then ns.MoversNewDefaults() end
        db.modules = db.modules or {}
        db.movers = db.movers or {}
        db.colors = db.colors or {}
        db.palette = db.palette or {}
        db.insets = db.insets or {}
        db.lines = db.lines or {}
        db.font = db.font or { delta = 0 }
        if fresh and db.font.name == nil and ns.MEDIA_FONT_HD_NAME then
            db.font.name = ns.MEDIA_FONT_HD_NAME
        end
        local took = HandoffTake(db)
        -- a first install with nothing handed over: the crosshair is on
        -- (ZacUI ships it off, as one part among many; here it is the addon)
        if fresh and not took then db.crosshair = { enabled = true } end
        if CH and CH.Refresh then CH.Refresh() end
    elseif event == "PLAYER_LOGIN" then
        self:UnregisterEvent("PLAYER_LOGIN")
        if ns.Look and ns.Look.Relatch then ns.Look.Relatch() end
        if ns.ApplyAllMovers then ns.ApplyAllMovers() end
        -- The login line, once per version: on the first login after an
        -- install or an update, on any character of the account, then it
        -- stays out of the chat (ZacCrosshairDB.loginLinesVersion).
        local v = ns.STANDALONE.version
        if ZacCrosshairDB.loginLinesVersion ~= v then
            ZacCrosshairDB.loginLinesVersion = v
            Print("v" .. v .. " loaded. /zch opens the settings.")
        end
    else
        if type(ZacCrosshairDB) ~= "table" then return end
        ZacCrosshairDB.handoff = type(ZacCrosshairDB.handoff) == "table" and ZacCrosshairDB.handoff or {}
        ZacCrosshairDB.handoff.out = time()
    end
end)

SLASH_ZACCROSSHAIR1 = "/zch"
SLASH_ZACCROSSHAIR2 = "/crosshair"
SlashCmdList["ZACCROSSHAIR"] = function(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if msg == "toggle" or msg == "on" or msg == "off" then
        local c = CH and CH.DB and CH.DB()
        if not c then return end
        if (msg == "on" and c.enabled) or (msg == "off" and not c.enabled) then return end
        if CH.Toggle then CH.Toggle() end
        return
    end
    if msg == "range" and CH and CH.RangeReport then CH.RangeReport() return end
    Open()
end
