
-- ===== KRYTH: gleiche Basisaufteilung wie die Seraphim =====
for _, t in { FactoryLayout, PowerLayout, MassFabLayout, MassStorageLayout, ShieldLayoutInner, ShieldLayout, SupportLayout, BaseDefenseLayout, ResourceFacility, EnergyAdjacency, MassAdjacency, MassAdjacencyDefense, T3AirStagingComplex } do
    if t[4] and not t[5] then t[5] = table.deepcopy(t[4]) end
end

-- ===== VORATH: gleiche Basisaufteilung wie die Cybran =====
for _, t in { FactoryLayout, PowerLayout, MassFabLayout, MassStorageLayout, ShieldLayoutInner, ShieldLayout, SupportLayout, BaseDefenseLayout, ResourceFacility, EnergyAdjacency, MassAdjacency, MassAdjacencyDefense, T3AirStagingComplex } do
    if t[3] and not t[6] then t[6] = table.deepcopy(t[3]) end
end

-- ===== TERRANER: gleiche Basisaufteilung wie die UEF =====
for _, t in { FactoryLayout, PowerLayout, MassFabLayout, MassStorageLayout, ShieldLayoutInner, ShieldLayout, SupportLayout, BaseDefenseLayout, ResourceFacility, EnergyAdjacency, MassAdjacency, MassAdjacencyDefense, T3AirStagingComplex } do
    if t[1] and not t[7] then t[7] = table.deepcopy(t[1]) end
end

-- ===== THYRAX: gleiche Basisaufteilung wie die Cybran =====
for _, t in { FactoryLayout, PowerLayout, MassFabLayout, MassStorageLayout, ShieldLayoutInner, ShieldLayout, SupportLayout, BaseDefenseLayout, ResourceFacility, EnergyAdjacency, MassAdjacency, MassAdjacencyDefense, T3AirStagingComplex } do
    if t[3] and not t[8] then t[8] = table.deepcopy(t[3]) end
end

-- ===== SPEZIALGEBÄUDE: Bauplätze der Technikstationen mitbenutzen =====
for f = 5, 8 do
    local plan = SupportLayout[f]
    local pick
    for _, e in plan do
        for _, n in e[1] do if n == 'T3EngineerSupport' or n == 'T2RadarJammer' and not pick then pick = e end end
    end
    if pick then
        local c = table.deepcopy(pick)
        c[1] = { 'RasseSpezialA', 'RasseSpezialB', 'RasseSpezialC', 'RasseSpezialD', 'RasseSpezialE', 'RasseSpezialF', 'RasseSpezialG', 'RasseSpezialH', 'RasseSpezialI' }
        -- eigene Plaetze: die der Technikstationen sind im spaeten Spiel oft alle belegt
        for _, p in { { 27, 6 }, { -27, 6 }, { 27, -6 }, { -27, -6 }, { 6, 27 }, { -6, 27 }, { 6, -27 }, { -6, -27 }, { 27, 16 }, { -27, 16 }, { 27, -16 }, { -27, -16 }, { 34, 0 }, { -34, 0 }, { 0, 34 }, { 0, -34 } } do table.insert(c, p) end
        table.insert(plan, c)
    end
end
