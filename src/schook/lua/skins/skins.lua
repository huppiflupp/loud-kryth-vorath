
-- ===== Eigene Rassen: eigene Schriftfarben =====
do
    local function skin(name, from, colors)
        local s = table.copy(skins[from])
        s.default, s.texturesPath = from, '/textures/ui/'..from
        for k, v in colors do s[k] = v end
        skins[name] = s
    end
    skin('kryth', 'seraphim', { fontColor = 'FFd6d4e2', bodyColor = 'FFd6d4e2', factionFontOverColor = 'FFffa04a', disabledColor = 'FF45454f', tooltipBorderColor = 'FFe07a34', tooltipTitleColor = 'FF33333f', highlightColor = 'FFffb870' })
    skin('thyrax', 'aeon', { fontColor = 'FFe6dcc4', bodyColor = 'FFe6dcc4', factionFontOverColor = 'FFc9f06a', disabledColor = 'FF4c4650', tooltipBorderColor = 'FFb79ad6', tooltipTitleColor = 'FF3a2c4c', highlightColor = 'FFe9d9b4' })   -- THYRAX
    skin('terraner', 'uef', { fontColor = 'FFc9e4ff', bodyColor = 'FFc9e4ff', factionFontOverColor = 'FF7dc0ff', disabledColor = 'FF3c4c5c', tooltipBorderColor = 'FF6fb4f2', tooltipTitleColor = 'FF1d3a56', highlightColor = 'FF9fd0ff' })
end
