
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
        -- Feinere Schattenkarte: mit der üblichen Auflösung bekommen helle Plattenränder einen ausgefransten Eigenschatten, der bei jeder Kameradrehung flackert. Nur bei Schattenqualität Hoch.
        ForkThread(function()
            WaitSeconds(2)
            local ok, err = pcall(function()
                local q = import('/lua/user/prefs.lua').GetOption('shadow_quality')
                if q == 3 then ConExecute('ren_ShadowSize 4096') end
                LOG('RASSEN: Schattenqualität '..tostring(q))
            end)
            if not ok then WARN('RASSEN: Schatten: '..tostring(err)) end
        end)
        Old()
    end
end
