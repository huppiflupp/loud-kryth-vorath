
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

-- ===== SPEZIALEINHEITEN: eigene Bauaufträge der KI für Kryth und Vorath =====
do
    local ok, err = pcall(function()
        local LUTL, UCBC = '/lua/loudutilities.lua', '/lua/editor/UnitCountBuildConditions.lua'
        local src, g = Builders['T3 Engineering Support - Base Template'], BuilderGroups['Engineer Eng Station Construction']
        if not src or not g then error('Vorlage fehlt') end
        for _, x in {
            { 'Kryth Stasis', 5, 'A', 2, categories.xkb6202, 810, { 'T2', 'T3' }, 2000 }, { 'Kryth Mirror', 5, 'B', 2, categories.xkb6302, 846, { 'T3' }, 7000 }, { 'Kryth Web', 5, 'C', 4, categories.xkb6303, 847, { 'T3' }, 5500 },
            { 'Vorath Pool', 6, 'A', 2, categories.vrb0224, 815, { 'T2', 'T3' }, 2500 }, { 'Vorath Bloom', 6, 'B', 2, categories.vrb0322, 846, { 'T3' }, 6500 },
        } do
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
        local s = PlatoonTemplates.T3MobileShields.FactionSquads
        s.Vorath = { { 'vrl0310', 1, 1, 'Guard', 'none' } }
        -- LOUD zählt hier mobile Schilde; die Nährmutter ist keiner und braucht eine eigene Obergrenze
        for _, b in Builders do
            if b.FactionIndex == 6 and b.PlatoonTemplate == 'T3MobileShields' then
                b.BuilderConditions = table.deepcopy(b.BuilderConditions)
                table.insert(b.BuilderConditions, { '/lua/editor/MiscBuildConditions.lua', 'RasseWeniger', { 10, categories.vrl0310 } })
            end
        end
        LOG('SPEZIAL: KI-Bauaufträge angelegt')
    end)
    if not ok then WARN('SPEZIAL: KI-Bauaufträge fehlgeschlagen: '..tostring(err)) end
end
