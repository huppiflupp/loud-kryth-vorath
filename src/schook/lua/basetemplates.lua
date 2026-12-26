
-- ===== KRYTH: gleiche Basisaufteilung wie die Seraphim =====
BaseTemplates[5] = table.deepcopy(BaseTemplates[4])

-- ===== VORATH: gleiche Basisaufteilung wie die Cybran =====
BaseTemplates[6] = table.deepcopy(BaseTemplates[3])

-- ===== TERRANER: gleiche Basisaufteilung wie die UEF =====
BaseTemplates[7] = table.deepcopy(BaseTemplates[1])

-- ===== THYRAX: gleiche Basisaufteilung wie die Cybran =====
BaseTemplates[8] = table.deepcopy(BaseTemplates[3])

-- ===== SPEZIALGEBÄUDE: überall dort erlaubt, wo Technikstationen stehen dürfen =====
for f = 5, 8 do
    local function add(t)
        for _, v in t do if type(v) == 'table' then add(v) end end
        for _, v in t do
            if v == 'T3EngineerSupport' then
                for _, n in { 'RasseSpezialA', 'RasseSpezialB', 'RasseSpezialC', 'RasseSpezialD', 'RasseSpezialE', 'RasseSpezialF', 'RasseSpezialG', 'RasseSpezialH', 'RasseSpezialI' } do table.insert(t, n) end
                break
            end
        end
    end
    add(BaseTemplates[f])
end
