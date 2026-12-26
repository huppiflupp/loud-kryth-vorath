
-- ===== KRYTH: Bedingungen für Seraphim gelten auch für Kryth =====
do
    local Old = FactionIndex
    function FactionIndex(aiBrain, a, b, c)
        return Old(aiBrain, a, b, c) or (aiBrain.FactionIndex == 5 and (a == 4 or b == 4 or c == 4))
    end
end

-- ===== VORATH: Bedingungen für Cybran gelten auch für Vorath =====
do
    local Old = FactionIndex
    function FactionIndex(aiBrain, a, b, c)
        return Old(aiBrain, a, b, c) or (aiBrain.FactionIndex == 6 and (a == 3 or b == 3 or c == 3))
    end
end

-- ===== TERRANER: Bedingungen für UEF gelten auch für Terraner =====
do
    local Old = FactionIndex
    function FactionIndex(aiBrain, a, b, c)
        return Old(aiBrain, a, b, c) or (aiBrain.FactionIndex == 7 and (a == 1 or b == 1 or c == 1))
    end
end

-- ===== THYRAX: Bedingungen für Cybran gelten auch für Thyrax =====
do
    local Old = FactionIndex
    function FactionIndex(aiBrain, a, b, c)
        return Old(aiBrain, a, b, c) or (aiBrain.FactionIndex == 8 and (a == 3 or b == 3 or c == 3))
    end
end

-- ===== SPEZIALEINHEITEN: genau diese Rasse, ohne die Gleichsetzung mit der Vorlagenrasse =====
function RasseIndex(aiBrain, f) return aiBrain.FactionIndex == f end
function RasseWeniger(aiBrain, n, cat) return aiBrain:GetCurrentUnits(cat) < n end
