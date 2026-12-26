
-- ===== KRYTH: Bauliste aus der Seraphim-Liste, Einheiten anderer Mods entfallen =====
do
    local I = import('/lua/kryth/ids.lua')
    local own = { T2EngineerSupport = 'xkb6201', T3EngineerSupport = 'xkb6301', T3GroundDefense = 'xkb2310', T4GroundDefense = 'xkb2310', T4LandExperimental2 = 'xkl0403', T4LandExperimental3 = 'xkl0403' }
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
    local own = { T4AADefense = 'vrb0318', T4GroundDefense = 'vrb0209', T4LandExperimental1 = 'vrl0402', T4LandExperimental2 = 'vrl0401', T4LandExperimental3 = 'vrl0401', T4LandExperimental4 = 'vrl0403',
        T4SeaExperimental1 = 'vrn0401', T4SeaExperimental2 = 'vrn0401', T4ShieldDefense = 'vrb0403', T4Storage = 'vrb0106' }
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

-- ===== SPEZIALGEBÄUDE der eigenen Rassen für die KI =====
for f, list in { [5] = { RasseSpezialA = 'xkb6202', RasseSpezialB = 'xkb6302', RasseSpezialC = 'xkb6303' }, [6] = { RasseSpezialA = 'vrb0224', RasseSpezialB = 'vrb0322' } } do
    for name, id in list do table.insert(BuildingTemplates[f], { name, id }) end
end
