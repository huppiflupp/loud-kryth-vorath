
-- Eigene Rassen: richtige Fraktionssymbole in der Mod Supreme Score Board (sie hält Fraktion 5 für die Nomaden)
do
    local Old = OnFirstUpdate
    function OnFirstUpdate()
        local ok, err = pcall(function()
            local S = import('/lua/ui/game/score.lua')
            local Icon = rawget(S, 'GetArmyIcon')
            if Icon then
                local F = import('/lua/factions.lua').Factions
                S.GetArmyIcon = function(id)
                    local f = type(id) == 'number' and F[id + 1]
                    if f and (f.Key == 'kryth' or f.Key == 'vorath' or f.Key == 'terraner' or f.Key == 'thyrax') then return UIUtil.UIFile(f.Icon) end
                    return Icon(id)
                end
            end
        end)
        if not ok then WARN('RASSEN: Fraktionssymbole: '..tostring(err)) end
        Old()
    end
end
