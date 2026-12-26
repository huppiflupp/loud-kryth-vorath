
-- ===== KRYTH: SCU-Aufrüstung wie bei den Seraphim =====
do
    local Old = SCUSelfEnhanceThread
    function SCUSelfEnhanceThread(unit, faction, aiBrain)
        if faction == 5 then faction = 4 end
        return Old(unit, faction, aiBrain)
    end
end

-- ===== VORATH: SCU-Aufrüstung wie bei den Cybran =====
do
    local Old = SCUSelfEnhanceThread
    function SCUSelfEnhanceThread(unit, faction, aiBrain)
        if faction == 6 then faction = 3 end
        return Old(unit, faction, aiBrain)
    end
end

-- ===== TERRANER: SCU-Aufrüstung wie bei der UEF =====
do
    local Old = SCUSelfEnhanceThread
    function SCUSelfEnhanceThread(unit, faction, aiBrain)
        if faction == 7 then faction = 1 end
        return Old(unit, faction, aiBrain)
    end
end

-- ===== THYRAX: SCU-Aufrüstung wie bei den Cybran =====
do
    local Old = SCUSelfEnhanceThread
    function SCUSelfEnhanceThread(unit, faction, aiBrain)
        if faction == 8 then faction = 3 end
        return Old(unit, faction, aiBrain)
    end
end
