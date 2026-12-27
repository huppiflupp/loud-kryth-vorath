
-- ===== KRYTH: KI-Vorlagen und Bauaufträge der Seraphim übernehmen =====
do
    local ok, err = pcall(function()
        local I = import('/lua/kryth/ids.lua')
        local nt, nb = 0, 0
        for _, t in PlatoonTemplates do
            local s = t.FactionSquads
            if s and s.Seraphim and not s.Kryth then s.Kryth = I.Map(s.Seraphim); nt = nt + 1 end
        end
        local new = {}
        for name, b in Builders do
            if b.FactionIndex == 4 then
                local c = table.copy(b)
                c.BuilderName, c.FactionIndex = name..' Kryth', 5
                new[name] = c
            end
        end
        for name, c in new do Builders[c.BuilderName] = c; nb = nb + 1 end
        for _, g in BuilderGroups do
            local add = {}
            for _, v in g do if type(v) == 'string' and new[v] then add[new[v].BuilderName] = true end end
            for v, _ in add do table.insert(g, v) end
        end
        LOG('KRYTH: KI mit '..nt..' Vorlagen und '..nb..' Bauaufträgen')
    end)
    if not ok then WARN('KRYTH: KI-Vorlagen fehlgeschlagen: '..tostring(err)) end
end

-- ===== VORATH: KI-Vorlagen und Bauaufträge der Cybran übernehmen =====
do
    local ok, err = pcall(function()
        local I = import('/lua/vorath/ids.lua')
        local nt, nb = 0, 0
        for _, t in PlatoonTemplates do
            local s = t.FactionSquads
            if s and s.Cybran and not s.Vorath then s.Vorath = I.Map(s.Cybran); nt = nt + 1 end
        end
        local new = {}
        for name, b in Builders do
            if b.FactionIndex == 3 then
                local c = table.copy(b)
                c.BuilderName, c.FactionIndex = name..' Vorath', 6
                new[name] = c
            end
        end
        for name, c in new do Builders[c.BuilderName] = c; nb = nb + 1 end
        for _, g in BuilderGroups do
            local add = {}
            for _, v in g do if type(v) == 'string' and new[v] then add[new[v].BuilderName] = true end end
            for v, _ in add do table.insert(g, v) end
        end
        LOG('VORATH: KI mit '..nt..' Vorlagen und '..nb..' Bauaufträgen')
    end)
    if not ok then WARN('VORATH: KI-Vorlagen fehlgeschlagen: '..tostring(err)) end
end

-- ===== T4-SCHILD: LOUD hat den Bauplatz, aber keinen Bauauftrag. Ein Schild je Hauptbasis, sobald die Energie reicht. =====
do
    local ok, err = pcall(function()
        local LUTL, UCBC = '/lua/loudutilities.lua', '/lua/editor/UnitCountBuildConditions.lua'
        local src, g = Builders['Shields - Core'], BuilderGroups['Engineer Shield Construction']
        if not src or not g then error('Vorlage fehlt') end
        local b = table.deepcopy(src)
        b.BuilderName, b.Priority, b.PriorityFunction, b.InstanceCount = 'Shield - Experimental', 840, nil, 1
        b.BuilderConditions = {
            { LUTL, 'UnitCapCheckLess', { .85 } },
            { LUTL, 'NoBaseAlert', { 'LocationType' } },
            { LUTL, 'GreaterThanEnergyIncome', { 21000 } },
            { '/lua/editor/EconomyBuildConditions.lua', 'GreaterThanEconTrendEfficiencyOverTime', { 1.5, 50, 1.0125, 1.025 } },
            { UCBC, 'UnitsLessAtLocation', { 'LocationType', 1, categories.STRUCTURE * categories.SHIELD * categories.EXPERIMENTAL } },
        }
        b.BuilderType = { 'SubCommander' }
        b.BuilderData.DesiresAssist, b.BuilderData.NumAssistees = true, 5
        b.BuilderData.Construction.BuildStructures = { 'T4ShieldDefense' }
        Builders[b.BuilderName] = b
        table.insert(g, b.BuilderName)
        LOG('T4SCHILD: KI-Bauauftrag angelegt')
    end)
    if not ok then WARN('T4SCHILD: KI-Bauauftrag fehlgeschlagen: '..tostring(err)) end
end

-- ===== TERRANER: KI-Vorlagen und Bauaufträge der UEF übernehmen =====
do
    local ok, err = pcall(function()
        local I = import('/lua/terraner/ids.lua')
        local nt, nb = 0, 0
        for _, t in PlatoonTemplates do
            local s = t.FactionSquads
            if s and s.UEF and not s.Terraner then s.Terraner = I.Map(s.UEF); nt = nt + 1 end
        end
        local new = {}
        for name, b in Builders do
            if b.FactionIndex == 1 then
                local c = table.copy(b)
                c.BuilderName, c.FactionIndex = name..' Terraner', 7
                new[name] = c
            end
        end
        for name, c in new do Builders[c.BuilderName] = c; nb = nb + 1 end
        for _, g in BuilderGroups do
            local add = {}
            for _, v in g do if type(v) == 'string' and new[v] then add[new[v].BuilderName] = true end end
            for v, _ in add do table.insert(g, v) end
        end
        LOG('TERRANER: KI mit '..nt..' Vorlagen und '..nb..' Bauaufträgen')
    end)
    if not ok then WARN('TERRANER: KI-Vorlagen fehlgeschlagen: '..tostring(err)) end
end

-- ===== THYRAX: KI-Vorlagen und Bauaufträge der Cybran übernehmen =====
do
    local ok, err = pcall(function()
        local I = import('/lua/thyrax/ids.lua')
        local nt, nb = 0, 0
        for _, t in PlatoonTemplates do
            local s = t.FactionSquads
            if s and s.Cybran and not s.Thyrax then s.Thyrax = I.Map(s.Cybran); nt = nt + 1 end
        end
        local new = {}
        for name, b in Builders do
            if b.FactionIndex == 3 then
                local c = table.copy(b)
                c.BuilderName, c.FactionIndex = name..' Thyrax', 8
                new[name] = c
            end
        end
        for name, c in new do Builders[c.BuilderName] = c; nb = nb + 1 end
        for _, g in BuilderGroups do
            local add = {}
            for _, v in g do if type(v) == 'string' and new[v] then add[new[v].BuilderName] = true end end
            for v, _ in add do table.insert(g, v) end
        end
        LOG('THYRAX: KI mit '..nt..' Vorlagen und '..nb..' Bauaufträgen')
    end)
    if not ok then WARN('THYRAX: KI-Vorlagen fehlgeschlagen: '..tostring(err)) end
end

-- ===== SPEZIALEINHEITEN: eigene Bauaufträge der KI für Kryth, Vorath und Terraner =====
do
    local ok, err = pcall(function()
        local LUTL, UCBC = '/lua/loudutilities.lua', '/lua/editor/UnitCountBuildConditions.lua'
        local src, g = Builders['T3 Engineering Support - Base Template'], BuilderGroups['Engineer Eng Station Construction']
        if not src or not g then error('Vorlage fehlt') end
        for _, x in {
            { 'Kryth Stasis', 5, 'A', 2, categories.xkb6202, 810, { 'T2', 'T3' }, 2000 }, { 'Kryth Mirror', 5, 'B', 2, categories.xkb6302, 846, { 'T3' }, 7000 }, { 'Kryth Web', 5, 'C', 4, categories.xkb6303, 847, { 'T3' }, 5500 },
            { 'Vorath Pool', 6, 'A', 2, categories.vrb0224, 815, { 'T2', 'T3' }, 2500 }, { 'Vorath Bloom', 6, 'B', 2, categories.vrb0322, 846, { 'T3' }, 6500 },
            { 'Thyrax Pool', 8, 'A', 2, categories.thb0224, 815, { 'T2', 'T3' }, 2500 }, { 'Thyrax Bloom', 8, 'B', 2, categories.thb0322, 846, { 'T3' }, 6500 },   -- THYRAX
            -- Runde 2
            { 'Kryth Storage', 5, 'D', 1, categories.xkb1411, 838, { 'T3', 'SubCommander' }, 22000 }, { 'Kryth Relay', 5, 'E', 4, categories.xkb2211, 812, { 'T2', 'T3' }, 2600 }, { 'Kryth Lance', 5, 'F', 2, categories.xkb2311, 844, { 'T3' }, 8000 },
            { 'Kryth Mines', 5, 'G', 2, categories.xkb2212, 811, { 'T2', 'T3' }, 2200 }, { 'Kryth Citadel', 5, 'H', 1, categories.xkb2412, 836, { 'T3', 'SubCommander' }, 16000 }, { 'Kryth Faultbreaker', 5, 'I', 1, categories.xkb2411, 834, { 'T3', 'SubCommander' }, 40000 },
            { 'Vorath Storage', 6, 'D', 1, categories.vrb0407, 838, { 'T3', 'SubCommander' }, 22000 }, { 'Vorath Geyser', 6, 'E', 2, categories.vrb0226, 812, { 'T2', 'T3' }, 3200 }, { 'Vorath Tentacles', 6, 'F', 3, categories.vrb0227, 811, { 'T2', 'T3' }, 2200 },
            { 'Vorath Nerves', 6, 'G', 1, categories.vrb0325, 844, { 'T3' }, 8000 }, { 'Vorath Hydra', 6, 'H', 1, categories.vrl0405, 836, { 'T3', 'SubCommander' }, 16000 },
            { 'Thyrax Storage', 8, 'D', 1, categories.thb0407, 838, { 'T3', 'SubCommander' }, 22000 }, { 'Thyrax Geyser', 8, 'E', 2, categories.thb0226, 812, { 'T2', 'T3' }, 3200 }, { 'Thyrax Tentacles', 8, 'F', 3, categories.thb0227, 811, { 'T2', 'T3' }, 2200 },   -- THYRAX
            { 'Thyrax Nerves', 8, 'G', 1, categories.thb0325, 844, { 'T3' }, 8000 }, { 'Thyrax Hydra', 8, 'H', 1, categories.thl0405, 836, { 'T3', 'SubCommander' }, 16000 },   -- THYRAX
            { 'Terraner Storage', 7, 'D', 1, categories.trb4010, 838, { 'T3', 'SubCommander' }, 22000 }, { 'Terraner Screen', 7, 'B', 2, categories.trb2032, 813, { 'T2', 'T3' }, 3200 }, { 'Terraner Grand Screen', 7, 'C', 2, categories.trb3033, 845, { 'T3' }, 8000 },   -- TERRANER
            { 'Terraner Rail', 7, 'E', 2, categories.trb3034, 844, { 'T3' }, 8000 }, { 'Terraner Barrage', 7, 'F', 2, categories.trb2033, 812, { 'T2', 'T3' }, 3000 }, { 'Terraner Jammer', 7, 'G', 1, categories.trb2034, 811, { 'T2', 'T3' }, 2600 }, { 'Terraner Yard', 7, 'H', 1, categories.trl4005, 834, { 'T3', 'SubCommander' }, 16000 },   -- TERRANER
            { 'Terraner Tractor', 7, 'A', 3, categories.trb2023, 815, { 'T2', 'T3' }, 2500 },
        } do
            local frei = false
            for _, e in import('/lua/BuildingTemplates.lua').BuildingTemplates[x[2]] do if e[1] == 'RasseSpezial'..x[3] and e[2] then frei = true end end
            if frei then
            local b = table.deepcopy(src)
            b.BuilderName, b.Priority, b.BuilderType, b.InstanceCount = 'Special - '..x[1], x[6], x[7], 1
            b.BuilderConditions = {
                { '/lua/editor/MiscBuildConditions.lua', 'RasseIndex', { x[2] } },
                { LUTL, 'UnitCapCheckLess', { .85 } },
                { LUTL, 'GreaterThanEnergyIncome', { x[8] } },
                { UCBC, 'UnitsLessAtLocation', { 'LocationType', x[4], x[5] } },
                { '/lua/editor/EconomyBuildConditions.lua', 'GreaterThanEconEfficiencyOverTime', { 0.85, 1.0 } },
            }
            b.BuilderData.Construction.BuildStructures = { 'RasseSpezial'..x[3] }
            Builders[b.BuilderName] = b
            table.insert(g, b.BuilderName)
            end
        end
        local s = PlatoonTemplates.T3MobileShields.FactionSquads
        s.Vorath = { { 'vrl0310', 1, 1, 'Guard', 'none' } }
        s.Thyrax = { { 'thl0310', 1, 1, 'Guard', 'none' } }   -- THYRAX
        -- LOUD zählt hier mobile Schilde; die Nährmutter ist keiner und braucht eine eigene Obergrenze
        local nurse = { [6] = categories.vrl0310 }
        nurse[8] = categories.thl0310   -- THYRAX
        nurse[7] = categories.trl3011   -- TERRANER
        for _, b in Builders do
            if nurse[b.FactionIndex or 0] and b.PlatoonTemplate == 'T3MobileShields' then
                b.BuilderConditions = table.deepcopy(b.BuilderConditions)
                table.insert(b.BuilderConditions, { '/lua/editor/MiscBuildConditions.lua', 'RasseWeniger', { 10, nurse[b.FactionIndex] } })
            end
        end
        if s.Terraner then table.insert(s.Terraner, { 'trl3010', 1, 1, 'Guard', 'none' }) table.insert(s.Terraner, { 'trl3011', 1, 1, 'Guard', 'none' }) end
        -- gesperrte Zusatzeinheiten ersetzen, sonst wartet die Fabrik der KI auf etwas, das sie nicht bauen kann
        local U, weg = import('/lua/rassen/umfang.lua'), 0
        for _, p in PlatoonTemplates do
            for _, r in { 'Kryth', 'Vorath', 'Terraner', 'Thyrax' } do
                local q = p.FactionSquads and p.FactionSquads[r]
                if q then
                    local neu, da = {}, {}
                    for _, e in q do
                        local i = U.Ersatz(e[1])
                        if i ~= e[1] then weg = weg + 1 end
                        if i and not (i ~= e[1] and da[i]) then
                            local c = table.copy(e)
                            c[1], da[i] = i, true
                            table.insert(neu, c)
                        end
                    end
                    p.FactionSquads[r] = neu
                end
            end
        end
        LOG('SPEZIAL: KI-Bauaufträge angelegt, '..weg..' gesperrte Einheiten ersetzt')
    end)
    if not ok then WARN('SPEZIAL: KI-Bauaufträge fehlgeschlagen: '..tostring(err)) end
end

-- ===== SICHTBARKEIT: auf dunklen Karten die kontrastreichen Modelle der neuen Rassen benutzen (siehe system/Blueprints.lua) =====
do
    local function sicht()
        local ok, err = pcall(function()
            local _, _, k = string.find(string.lower(ScenarioInfo.map or ''), '([^/\\]+)%.scmap$')
            local hell = k and import('/lua/rassen/karten.lua').Dunkel[k]
            if not hell or hell > 45 then return end     -- gemessen: auf mäßig dunklen Karten bringt es nichts, bei kräftiger Sonne (Seton's Clutch) überstrahlt es
            local n = 0
            for _, bp in __blueprints do
                local D = type(bp) == 'table' and bp.Display
                if D and D.MeshDunkel and D.MeshBlueprint ~= D.MeshDunkel then D.MeshBlueprint, n = D.MeshDunkel, n + 1 end
            end
            LOG('SICHT: dunkle Karte '..k..', '..n..' Modelle')
        end)
        if not ok then WARN('SICHT: '..tostring(err)) end
    end
    local OldSetup, OldLoad = SetupSession, OnPostLoad
    function SetupSession() OldSetup() sicht() end
    function OnPostLoad() sicht() OldLoad() end
end
