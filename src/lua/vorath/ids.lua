-- Kennungen der Cybran-Vorlagen auf Vorath abbilden (für KI-Listen)
local M = import('/lua/vorath/rigs.lua').Map

function Id(s)
    if type(s) ~= 'string' then return s end
    return M[string.lower(s)] or s
end

function Map(t)
    if type(t) ~= 'table' then return Id(t) end
    local r = {}
    for k, v in t do r[k] = Map(v) end
    return r
end
