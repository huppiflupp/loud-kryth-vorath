
-- ===== KRYTH: gleiche Basisaufteilung wie die Seraphim =====
for _, t in { PerimeterDefenseTemplates, NavalPerimeterDefenseTemplate, PerimeterDefenseExpansionTemplates } do
    if t[4] and not t[5] then t[5] = table.deepcopy(t[4]) end
end

-- ===== VORATH: gleiche Basisaufteilung wie die Cybran =====
for _, t in { PerimeterDefenseTemplates, NavalPerimeterDefenseTemplate, PerimeterDefenseExpansionTemplates } do
    if t[3] and not t[6] then t[6] = table.deepcopy(t[3]) end
end

-- ===== TERRANER: gleiche Basisaufteilung wie die UEF =====
for _, t in { PerimeterDefenseTemplates, NavalPerimeterDefenseTemplate, PerimeterDefenseExpansionTemplates } do
    if t[1] and not t[7] then t[7] = table.deepcopy(t[1]) end
end

-- ===== THYRAX: gleiche Basisaufteilung wie die Cybran =====
for _, t in { PerimeterDefenseTemplates, NavalPerimeterDefenseTemplate, PerimeterDefenseExpansionTemplates } do
    if t[3] and not t[8] then t[8] = table.deepcopy(t[3]) end
end
