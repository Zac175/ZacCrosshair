if ZacCrosshairDormant then return end ------------------------------------------------------------------------
-- Zac's Crosshair - the settings page
-- ZacUI's own crosshair section and the helpers it is written with, cut
-- out of ZacUI's nameplates page by the build (cross.py), on a page of
-- this addon's. Change it in ZacUI and build again.
------------------------------------------------------------------------
local ADDON_NAME, ns = ...
local UI = ns.UI
if not (UI and ns.RegisterPage and ns.Crosshair) then return end
local Print = ns.Print
local RefreshConfig = ns.RefreshConfig
local RegisterPage = ns.RegisterPage
local M, F = UI.M, UI.F
local function NPRefresh() ns.Crosshair.Refresh() end

local function BindCheck(L, tbl, key, label, desc, refresh)
    local w = UI.Checkbox(L.current, label, tbl[key] and true or false,
        function(v)
            tbl[key] = v and true or false
            local fn = refresh or NPRefresh
            fn()
        end)
    L:Row(w, 17)
    if desc then L:Desc(desc) end
    return w
end

local function BindSlider(L, tbl, key, label, opts)
    opts = opts or {}
    local refresh = opts.refresh or NPRefresh
    local w = UI.Slider(L.current, {
        width = opts.width or 200, min = opts.min, max = opts.max, step = opts.step or 1,
        value = opts.get and opts.get(tbl[key]) or tbl[key],
        label = label, format = opts.format,
        onChange = function(v)
            tbl[key] = opts.set and opts.set(v) or v
            refresh()
        end,
    })
    L:Row(w, 40)
    if opts.desc then L:Desc(opts.desc) end
    return w
end

local function PX(v) return v .. " px" end
local function PCT(v) return v .. "%" end
-- a 0..1 value shown as a percentage slider
local function PctOpts(def, opts)
    opts = opts or {}
    opts.get = function(v) return math.floor((v or def) * 100 + 0.5) end
    opts.set = function(v) return v / 100 end
    opts.format = PCT
    return opts
end

-- A labelled dropdown over a key; items are { text, value } pairs.
local function BindDropdown(L, tbl, key, label, items, desc, refresh)
    local title = UI.Font(L.current, F.LABEL, { text = label })
    L:Row(title, 16)
    local function TextOf(v)
        for _, it in ipairs(items) do
            if it.value == v then return it.text end
        end
        return tostring(v)
    end
    local dd = UI.Dropdown(L.current, { width = 240,
        items = function() return items end,
        selectedValue = function() return tbl[key] end,
        selected = function() return TextOf(tbl[key]) end,
        onSelect = function(v)
            tbl[key] = v
            local fn = refresh or NPRefresh
            fn()
        end })
    L:Row(dd, M.DROPDOWN_H + 6)
    if desc then L:Desc(desc) end
    return dd
end

-- A colour kept in OUR settings as an {r, g, b[, a]} array - the shape
-- the engine reads. UI.ColorPicker's getter takes the array as it is.
local function ColorSet(tbl, key, alpha, refresh)
    return function(r, g, b, a)
        local c = { r, g, b }
        if alpha then c[4] = a or 1 end
        tbl[key] = c
        local fn = refresh or NPRefresh
        fn()
    end
end

local function BindColor(L, tbl, key, label, opts)
    opts = opts or {}
    local w = UI.ColorPicker(L.current, { label = label, alpha = opts.alpha,
        tooltip = opts.tooltip,
        get = function() return tbl[key] or opts.default or { 1, 1, 1 } end,
        set = ColorSet(tbl, key, opts.alpha, opts.refresh) })
    L:Row(w, 20)
    if opts.desc then L:Desc(opts.desc) end
    return w
end

-- A row of preset swatches under a colour: one click sets the stored
-- {r,g,b} and repaints the picker above it. The border lights gold on
-- the preset that matches what is stored. A hand-made control, so it
-- raises the change signal itself.
-- (one swatch's frame, fill and edge: handed back by the settings pool
-- on a rebuild instead of made again)
local function NewPresetSwatch(row)
    local sw = CreateFrame("Button", nil, row)
    sw:SetSize(18, 14)
    local fill = sw:CreateTexture(nil, "BACKGROUND")
    fill:SetAllPoints()
    sw._zPresetFill = fill
    UI.Border(sw, "ui", "border")
    return sw
end

local function BindPresetRow(L, tbl, key, presets, refresh, picker)
    local row = UI.Holder(L.current)
    row:SetSize(300, 14)
    local x = 0
    for _, preset in ipairs(presets) do
        local sw = ns.UIPool and ns.UIPool.Make("NPPresetSwatch", NewPresetSwatch, row) or NewPresetSwatch(row)
        sw:SetPoint("LEFT", row, "LEFT", x, 0)
        local fill = sw._zPresetFill
        local pc = preset.color
        fill:SetColorTexture(pc[1], pc[2], pc[3], 1)
        sw._zPaint = function(self)
            local c = tbl[key]
            local sel = c and math.abs((c[1] or 0) - pc[1]) < 0.02
                and math.abs((c[2] or 0) - pc[2]) < 0.02
                and math.abs((c[3] or 0) - pc[3]) < 0.02
            local b = ns.GetColor("ui", sel and "accent" or "border")
            for _, t in ipairs(self._zBorder or {}) do
                t:SetVertexColor(b.r, b.g, b.b, 1)
            end
        end
        sw:_zPaint()
        UI.Tooltip(sw, preset.name)
        sw:SetScript("OnClick", function()
            tbl[key] = { pc[1], pc[2], pc[3] }
            if picker and picker.Refresh then picker.Refresh() end
            for _, sib in ipairs({ row:GetChildren() }) do
                if sib._zPaint then sib:_zPaint() end
            end
            local fn = refresh or NPRefresh
            fn()
            if ns.SettingsChanged then ns.SettingsChanged("preset") end
        end)
        x = x + 22
    end
    L:Row(row, 18)
    return row
end

local CH_MODES = {
    { value = "target",         text = "While I have an attackable target" },
    { value = "combat",         text = "In combat" },
    { value = "targetOrCombat", text = "Target or combat" },
    { value = "always",         text = "Always" },
}
local CH_LENGTHS = {
    { value = "full",  text = "Full screen" },
    { value = "short", text = "Short arms (200 px out from the plate)" },
    { value = "none",  text = "No lines (frame only)" },
}
local CH_FRAMES = {
    { value = "none",    text = "None" },
    { value = "box",     text = "Box" },
    { value = "corners", text = "Corner brackets" },
    { value = "ring",    text = "Ring (circle)" },
    { value = "oval",    text = "Oval (hugs the plate)" },
    { value = "dots",    text = "Dotted ring" },
    { value = "ticks",   text = "Four ticks" },
    { value = "arrows",  text = "Four arrows pointing in" },
}
local CH_FOLLOWS = {
    { value = "target", text = "My target's nameplate" },
    { value = "soft",   text = "Target, else the soft target's nameplate" },
    { value = "center", text = "Fixed screen centre (never follows)" },
}
local CH_PRESETS = {
    { name = "Red",   color = { 1, 0.2, 0.2 } },
    { name = "Green", color = { 0.3, 1, 0.35 } },
    { name = "White", color = { 1, 1, 1 } },
}

local function CrosshairSection(L)
    local CH = ns.Crosshair
    L:Card("Crosshair")
    if not CH or not CH.DB then
        L:Desc("The crosshair module did not load.")
        L:EndCard()
        return
    end
    local c = CH.DB()
    if not c then
        L:Desc("Settings are not available yet.")
        L:EndCard()
        return
    end
    local Refresh = CH.Refresh

    BindCheck(L, c, "enabled", "Show the crosshair",
        "Thin lines from the screen edges in to your target's nameplate, "
        .. "stopping at its edges and following it around. It draws over the "
        .. "world itself: turn it on and target something to see it.",
        Refresh)
    BindDropdown(L, c, "follow", "Cross sits on", CH_FOLLOWS, nil, Refresh)
    BindDropdown(L, c, "mode", "Show", CH_MODES, nil, Refresh)
    BindDropdown(L, c, "length", "Length", CH_LENGTHS, nil, Refresh)
    L:EndCard()

    -- ============================================================
    L:Card("Crosshair look")
    BindSlider(L, c, "thickness", "Line thickness", { min = 1, max = 8,
        refresh = Refresh, format = PX, desc = "1 is a hairline." })
    BindSlider(L, c, "gap", "Gap from the plate", { min = 0, max = 30,
        refresh = Refresh, format = PX,
        desc = "Air between the plate's edge and where each line stops." })
    BindCheck(L, c, "outline", "Soft shadow round the lines",
        "A faint dark edge along each line and the centre dot, so even a "
        .. "hairline stands out on a bright or busy background.", Refresh)
    BindSlider(L, c, "alpha", "Opacity", PctOpts(0.6, { min = 10, max = 100, step = 5, refresh = Refresh }))
    local colRow = BindColor(L, c, "color", "Colour", { refresh = Refresh })
    BindPresetRow(L, c, "color", CH_PRESETS, Refresh, colRow)
    L:EndCard()

    -- ============================================================
    L:Card("Reticle frame")
    L:Desc("A shape drawn around the plate itself, with the lines or instead "
        .. "of them. It follows the plate's size.")
    BindDropdown(L, c, "frame", "Shape", CH_FRAMES, nil, Refresh)
    BindSlider(L, c, "framePad", "Padding from the plate", { min = 0, max = 40,
        refresh = Refresh, format = PX })
    BindSlider(L, c, "frameThickness", "Frame thickness", { min = 1, max = 8,
        refresh = Refresh, format = PX })
    BindCheck(L, c, "frameOwnColor", "Frame has its own colour",
        "Off, the frame takes the lines' colour, range and warning colours included.",
        Refresh)
    BindColor(L, c, "frameColor", "Frame colour", { refresh = Refresh })
    BindCheck(L, c, "centerDot", "Centre dot",
        "A dot in the middle of the plate, in the frame's colour.", Refresh)
    BindSlider(L, c, "centerDotSize", "Dot size", { min = 2, max = 16,
        refresh = Refresh, format = PX })
    L:EndCard()

    -- ============================================================
    L:Card("Colour by range and position")
    BindCheck(L, c, "rangeColor", "Colour by melee range",
        "Lines turn the first colour while an enemy you can attack is in "
        .. "melee range and the second when it is out. Friendly targets, "
        .. "and anything the game can't give a range for, use the colour above.",
        Refresh)
    BindColor(L, c, "inColor", "In melee range", { refresh = Refresh })
    BindColor(L, c, "outColor", "Out of melee range", { refresh = Refresh })
    BindCheck(L, c, "posWarn", "Warn when I am in front of the target",
        "When it parries or blocks one of your attacks (which a mob can only "
        .. "do from the front), or swings at you in melee. The lines hold the "
        .. "colour below for 3 seconds and sit on top of the range colours. "
        .. "Leave it off when you tank.", Refresh)
    BindColor(L, c, "frontColor", "I am in front of it", { refresh = Refresh })
    L:EndCard()

    -- ============================================================
    L:Card("Leave these alone")
    L:Desc("Units the cross treats differently, by name. 'No cross' hides it "
        .. "while that unit is your target - a boss where there is nothing to "
        .. "line up. 'No warning' keeps the cross but never changes its colour "
        .. "for that unit being on you. Click the tag on a row to switch.")
    local names = {}
    for n in pairs(c.skip) do names[#names + 1] = n end
    table.sort(names)
    for _, n in ipairs(names) do
        local row = UI.Holder(L.current)
        row:SetSize(340, 18)
        local fs = UI.Font(row, F.LABEL, { text = n:gsub("^%l", string.upper) })
        fs:SetPoint("LEFT")
        local mode = c.skip[n]
        local tag = UI.Button(row, mode == "hide" and "no cross" or "no warning", {
            width = 86, height = 16, size = F.SMALL,
            tooltip = "Click to switch.",
            onClick = function()
                c.skip[n] = (c.skip[n] == "hide") and "warn" or "hide"
                Refresh()
                RefreshConfig()
            end })
        tag:SetPoint("LEFT", fs, "RIGHT", 10, 0)
        local del = UI.Button(row, "x", { width = 16, height = 14, size = F.SMALL,
            onClick = function()
                c.skip[n] = nil
                Refresh()
                RefreshConfig()
            end })
        del:SetPoint("LEFT", tag, "RIGHT", 6, 0)
        L:Row(row, 20)
    end
    if #names == 0 then L:Desc("Nothing yet.") end

    local add = UI.Holder(L.current)
    add:SetSize(360, M.BUTTON_H)
    local eb = UI.EditBox(add, { width = 150, hint = "unit name" })
    eb:SetPoint("LEFT")
    local function AddName(n)
        n = n and n:gsub("^%s+", ""):gsub("%s+$", "")
        if not n or n == "" then return end
        c.skip[n:lower()] = c.skip[n:lower()] or "hide"
        if eb.SetText then eb:SetText("") end
        Refresh()
        RefreshConfig()
    end
    local addBtn = UI.Button(add, "Add", { width = 50,
        onClick = function() AddName(eb.GetText and eb:GetText()) end })
    addBtn:SetPoint("LEFT", eb, "RIGHT", 6, 0)
    local tgtBtn = UI.Button(add, "Add my target", { width = 100,
        tooltip = "Adds whatever you have targeted right now.",
        onClick = function()
            local n = UnitExists("target") and UnitName("target")
            if not n then Print("no target.") return end
            AddName(n)
        end })
    tgtBtn:SetPoint("LEFT", addBtn, "RIGHT", 6, 0)
    L:Row(add, M.BUTTON_H + 4)
    L:EndCard()
end

RegisterPage("SACrosshair", function(L)
    L:Header("Crosshair", "Lines and a frame on your target's nameplate")
    CrosshairSection(L)
end)

-- its row in the menu (SA_Finish keeps it)
local menu = ns.ConfigMenu
if type(menu) == "table" then
    menu[#menu + 1] = { id = "sa_crosshair", label = "Crosshair", page = "SACrosshair",
        keywords = "crosshair cross lines line reticle frame box ring oval dots ticks corners target nameplate plate range melee colour color front parry block dot centre center opacity thickness" }
end
