if ZacCrosshairDormant then return end ------------------------------------------------------------------------
-- Zac's Crosshair - the Appearance page
-- ZacUI picks the font for its whole interface on a page of its own.
-- Here there is only this window, so the one choice sits on one small
-- page, written with the same page kit.
------------------------------------------------------------------------
local ADDON_NAME, ns = ...
local UI = ns.UI
if not (UI and ns.RegisterPage) then return end
local M = UI.M
local Media = ns.Media

ns.RegisterPage("SAAppearance", function(L)
    L:Header("Appearance", "The font of this window")

    L:Card("Font")
    local face = UI.FontFaceDropdown(L.current, {
        width = 240,
        defaultLabel = "The game's font",
        defaultPath = function() return ns.GAME_FONT end,
        get = function()
            local n = ZacCrosshairDB.font and ZacCrosshairDB.font.name
            return (n and n ~= "") and n or nil
        end,
        set = function(value)
            if Media and Media.SetFont then Media.SetFont(value) end
            if ns.SettingsChanged then ns.SettingsChanged("appearance") end
            if ns.RefreshConfig then ns.RefreshConfig() end
        end,
    })
    L:Row(face, M.DROPDOWN_H + 6)
    L:Desc("Every text in this window. The crosshair itself draws no text.")
    L:EndCard()
end)

-- its row in the menu (SA_Finish keeps it)
local menu = ns.ConfigMenu
if type(menu) == "table" then
    menu[#menu + 1] = { id = "sa_appearance", label = "Appearance", page = "SAAppearance",
        keywords = "appearance font fonts face typeface text" }
end
