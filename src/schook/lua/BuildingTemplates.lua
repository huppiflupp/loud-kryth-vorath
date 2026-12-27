
-- ===== KRYTH: Bauliste aus der Seraphim-Liste, Einheiten anderer Mods entfallen =====
do
    local I = import('/lua/kryth/ids.lua')
    local own = { T2EngineerSupport = 'xkb6201', T3EngineerSupport = 'xkb6301', T3GroundDefense = 'xkb2310', T4GroundDefense = 'xkb2310', T4LandExperimental2 = 'xkl0403', T4LandExperimental3 = 'xkl0403', T4AirExperimental2 = 'xka0403', T4SeaExperimental1 = 'xks0401', T4SeaExperimental2 = 'xks0401' }
    local t = {}
    for _, e in BuildingTemplates[4] do
        local id = own[e[1]] or (e[2] and I.Id(e[2]))
        if id and string.sub(id, 1, 2) ~= 'xk' then id = nil end
        table.insert(t, { e[1], id })
    end
    BuildingTemplates[5] = t
end

-- ===== VORATH: Bauliste aus der Cybran-Liste, Einheiten anderer Mods entfallen =====
do
    local I = import('/lua/vorath/ids.lua')
    local own = { T4AADefense = 'vrb0318', T4GroundDefense = 'vrb0209', T4LandExperimental1 = 'vrl0402', T4LandExperimental2 = 'vrl0401', T4LandExperimental3 = 'vrl0406', T4AirExperimental2 = 'vra0402', T4LandExperimental4 = 'vrl0403',
        T4SeaExperimental1 = 'vrn0401', T4SeaExperimental2 = 'vrn0402', T4ShieldDefense = 'vrb0403', T4Storage = 'vrb0106' }
    local t = {}
    for _, e in BuildingTemplates[3] do
        local id = own[e[1]] or (e[2] and I.Id(e[2]))
        if id and string.sub(id, 1, 2) ~= 'vr' then id = nil end
        table.insert(t, { e[1], id })
    end
    BuildingTemplates[6] = t
end

-- ===== T4-SCHILDE der Originalrassen: In LOUD ist der Platz vorgesehen, aber leer =====
for f, id in { 'ueb4401', 'uab4401', 'urb4401', 'xsb4401' } do
    for _, e in BuildingTemplates[f] do
        if e[1] == 'T4ShieldDefense' and not e[2] then e[2] = id end
    end
end

-- ===== TERRANER: Bauliste aus der UEF-Liste, Einheiten anderer Mods entfallen =====
do
    local I = import('/lua/terraner/ids.lua')
    local own = { T4GroundDefense = 'trb4006', T4ShieldDefense = 'trb4004', T4LandExperimental2 = 'trl4002', T4LandExperimental3 = 'trl4004', T4LandExperimental4 = 'trl4003', T4AirExperimental1 = 'tra4001', T4AirExperimental2 = 'tra4002', T4AirExperimental3 = 'tra4003', T4SeaExperimental1 = 'trn4001', T4SeaExperimental2 = 'trn4002' }
    local t = {}
    for _, e in BuildingTemplates[1] do
        local id = own[e[1]] or (e[2] and I.Id(e[2]))
        if id and string.sub(id, 1, 2) ~= 'tr' then id = nil end
        table.insert(t, { e[1], id })
    end
    BuildingTemplates[7] = t
end

-- ===== THYRAX: Bauliste aus der Cybran-Liste, Einheiten anderer Mods entfallen =====
do
    local I = import('/lua/thyrax/ids.lua')
    local own = { T4AADefense = 'thb0318', T4GroundDefense = 'thb0209', T4LandExperimental1 = 'thl0402', T4LandExperimental2 = 'thl0401', T4LandExperimental3 = 'thl0406', T4AirExperimental2 = 'tha0402', T4LandExperimental4 = 'thl0403',
        T4SeaExperimental1 = 'thn0401', T4SeaExperimental2 = 'thn0402', T4ShieldDefense = 'thb0403', T4Storage = 'thb0106' }
    local t = {}
    for _, e in BuildingTemplates[3] do
        local id = own[e[1]] or (e[2] and I.Id(e[2]))
        if id and string.sub(id, 1, 2) ~= 'th' then id = nil end
        table.insert(t, { e[1], id })
    end
    BuildingTemplates[8] = t
end

-- ===== SPEZIALGEBÄUDE der eigenen Rassen für die KI =====
-- Runde 2
for n, id in { D = 'xkb1411', E = 'xkb2211', F = 'xkb2311', G = 'xkb2212', H = 'xkb2412', I = 'xkb2411' } do table.insert(BuildingTemplates[5], { 'RasseSpezial'..n, id }) end
for n, id in { D = 'vrb0407', E = 'vrb0226', F = 'vrb0227', G = 'vrb0325', H = 'vrl0405' } do table.insert(BuildingTemplates[6], { 'RasseSpezial'..n, id }) end
for n, id in { B = 'trb2032', C = 'trb3033', D = 'trb4010', E = 'trb3034', F = 'trb2033', G = 'trb2034', H = 'trl4005' } do table.insert(BuildingTemplates[7], { 'RasseSpezial'..n, id }) end   -- TERRANER
for n, id in { D = 'thb0407', E = 'thb0226', F = 'thb0227', G = 'thb0325', H = 'thl0405' } do table.insert(BuildingTemplates[8], { 'RasseSpezial'..n, id }) end   -- THYRAX
for f, list in { [5] = { RasseSpezialA = 'xkb6202', RasseSpezialB = 'xkb6302', RasseSpezialC = 'xkb6303' }, [6] = { RasseSpezialA = 'vrb0224', RasseSpezialB = 'vrb0322' }, [7] = { RasseSpezialA = 'trb2023' }, [8] = { RasseSpezialA = 'thb0224', RasseSpezialB = 'thb0322' } } do
    for name, id in list do table.insert(BuildingTemplates[f], { name, id }) end
end

-- ===== UMFANG: gesperrte Zusatzeinheiten (ohne Erweiterungsmods) ersetzen oder leeren =====
do
    local U = import('/lua/rassen/umfang.lua')
    for f = 5, 8 do
        for _, e in BuildingTemplates[f] or {} do e[2] = U.Ersatz(e[2]) end
    end
end
