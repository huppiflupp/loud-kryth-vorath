
-- ===== Eigene Rassen: eigene Schriftfarben =====
do
    local function skin(name, from, colors)
        local s = table.copy(skins[from])
        s.default, s.texturesPath = from, '/textures/ui/'..from
        for k, v in colors do s[k] = v end
        skins[name] = s
    end
    skin('kryth', 'seraphim', { fontColor = 'FFd6d4e2', bodyColor = 'FFd6d4e2', factionFontOverColor = 'FFffa04a', disabledColor = 'FF45454f', tooltipBorderColor = 'FFe07a34', tooltipTitleColor = 'FF33333f', highlightColor = 'FFffb870' })
end
