
-- ===== KRYTH: Die Vorlagen-Umrechnung kennt nur vier Fraktionen und bricht bei unbekannten ab =====
do
    local s = string
    string = setmetatable({ upper = function(x)
        local r = s.upper(x)
        if r == 'KRYTH' then return 'SERAPHIM' end
        return r
    end }, { __index = s })
end

-- ===== VORATH: Die Vorlagen-Umrechnung kennt nur vier Fraktionen und bricht bei unbekannten ab =====
do
    local s = string
    string = setmetatable({ upper = function(x)
        local r = s.upper(x)
        if r == 'VORATH' then return 'CYBRAN' end
        return r
    end }, { __index = s })
end

-- ===== TERRANER: Die Vorlagen-Umrechnung kennt nur vier Fraktionen und bricht bei unbekannten ab =====
do
    local s = string
    string = setmetatable({ upper = function(x)
        local r = s.upper(x)
        if r == 'TERRANER' then return 'UEF' end
        return r
    end }, { __index = s })
end

-- ===== THYRAX: Die Vorlagen-Umrechnung kennt nur vier Fraktionen und bricht bei unbekannten ab =====
do
    local s = string
    string = setmetatable({ upper = function(x)
        local r = s.upper(x)
        if r == 'THYRAX' then return 'CYBRAN' end
        return r
    end }, { __index = s })
end
