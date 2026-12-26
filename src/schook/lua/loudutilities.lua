
-- Luftwellen der starken KI: LOUD kennt nur vier Fraktionen; eigene Rassen bekommen die Entsprechung ihrer Vorlage
do
    local Old = SpawnWaveThread
    local Race = { [5] = { 4, 'kryth' }, [6] = { 3, 'vorath' }, [7] = { 1, 'terraner' }, [8] = { 3, 'thyrax' } }
    function SpawnWaveThread(aiBrain)
        local f = aiBrain.FactionIndex
        local r = Race[f]
        if not r then return Old(aiBrain) end
        local Id = import('/lua/'..r[2]..'/ids.lua').Id
        local Create = aiBrain.CreateUnitNearSpot
        aiBrain.CreateUnitNearSpot = function(b, id, x, y) return Create(b, Id(id), x, y) end
        -- die Vorlage liest die Fraktion nur vor ihrer ersten Wartezeit
        aiBrain.FactionIndex = r[1]
        ForkThread(function() WaitTicks(2) aiBrain.FactionIndex = f end)
        return Old(aiBrain)
    end
end
