
-- Steht vorn, läuft dadurch zuletzt: die Schilde werden nicht in die neuen Rassen kopiert
-- ===== T4-SCHILDE für die vier Originalrassen (Daten in /lua/t4schild/data.lua) =====
do
    local OldExtractAll = ExtractAllMeshBlueprints
    function ExtractAllMeshBlueprints()
        local ok, err = pcall(function()
            local D = setmetatable({}, { __index = _G })
            doscript('/lua/t4schild/data.lua', D)
            D.Create(original_blueprints)
        end)
        if not ok then WARN('T4SCHILD: nicht angelegt: '..tostring(err)) end
        ok, err = pcall(function()
            local D = setmetatable({}, { __index = _G })
            doscript('/lua/rassen/restklang.lua', D)
            D.Create(original_blueprints)
        end)
        if not ok then WARN('RESTKLANG: '..tostring(err)) end
        OldExtractAll()
    end
end

-- ===== KRYTH =====
-- Leitet die Rassen mit gemeinsamem Kern beim Laden aus LOUD-Vorlagen ab (Kern /lua/rassen/kern.lua, Werte in /lua/<rasse>/data.lua).
do
    local Races = { { 'kryth', 'Kryth', 'Seraphim' } }

    local OldExtractAll = ExtractAllMeshBlueprints
    function ExtractAllMeshBlueprints()
        for _, r in Races do
            local ok, err = pcall(function()
                local D = setmetatable({}, { __index = _G })
                doscript('/lua/'..r[1]..'/rigs.lua', D)
                doscript('/lua/'..r[1]..'/data.lua', D)
                doscript('/lua/rassen/bauarm.lua', D)
                doscript('/lua/rassen/kern.lua', D)
                D.Create(original_blueprints)
            end)
            if not ok then WARN(r[2]..': Blueprints nicht angelegt: '..tostring(err)) end
        end
        OldExtractAll()
    end

    local function race(bp)
        for _, r in Races do if bp.General and bp.General.FactionName == r[2] then return r end end
    end

    -- Bauvorschau- und Tarnmodell kennen nur die vier Originalfraktionen
    local OldBuildMesh = ExtractBuildMeshBlueprint
    function ExtractBuildMeshBlueprint(bp)
        local r = race(bp)
        if r then bp.General.FactionName = r[3] end
        OldBuildMesh(bp)
        if r then bp.General.FactionName = r[2] end
    end

    local OldCloakMesh = ExtractCloakMeshBlueprint
    function ExtractCloakMeshBlueprint(bp)
        OldCloakMesh(bp)
        if race(bp) and bp.Display.CloakMeshBlueprint then
            local m = original_blueprints.Mesh[bp.Display.CloakMeshBlueprint]
            for _, l in (m and m.LODs) or {} do l.ShaderName = 'ShieldAeon' end
        end
    end
end

-- ===== VORATH =====
-- Leitet die Vorath beim Laden aus LOUD-Vorlagen ab (Daten und Regeln in /lua/vorath/data.lua).
do
    local OldExtractAll = ExtractAllMeshBlueprints
    function ExtractAllMeshBlueprints()
        local ok, err = pcall(function()
            local D = setmetatable({}, { __index = _G })
            doscript('/lua/vorath/rigs.lua', D)
            doscript('/lua/vorath/data.lua', D)
            doscript('/lua/rassen/bauarm.lua', D)
            D.Create(original_blueprints)
        end)
        if not ok then WARN('VORATH: Blueprints nicht angelegt: '..tostring(err)) end
        OldExtractAll()
    end

    -- Bauvorschau: flüssig wachsende Oberfläche
    local OldBuildMesh = ExtractBuildMeshBlueprint
    function ExtractBuildMeshBlueprint(bp)
        if bp.General and bp.General.FactionName == 'Vorath' then
            bp.General.FactionName = 'Aeon'
            OldBuildMesh(bp)
            bp.General.FactionName = 'Vorath'
        else
            OldBuildMesh(bp)
        end
    end

    local OldCloakMesh = ExtractCloakMeshBlueprint
    function ExtractCloakMeshBlueprint(bp)
        OldCloakMesh(bp)
        if bp.General and bp.General.FactionName == 'Vorath' and bp.Display.CloakMeshBlueprint then
            local m = original_blueprints.Mesh[bp.Display.CloakMeshBlueprint]
            for _, l in (m and m.LODs) or {} do l.ShaderName = 'ShieldAeon' end
        end
    end
end
