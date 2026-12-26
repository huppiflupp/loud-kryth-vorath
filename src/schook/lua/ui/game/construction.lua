
-- ===== KRYTH: Aufrüstungssymbole der Seraphim benutzen =====
do
    local function as4(id)
        if type(id) == 'string' and string.lower(string.sub(id, 1, 2)) == 'xk' then return 'xs'..string.sub(id, 3) end
        return id
    end
    local OldPrefix, OldTextures = GetEnhancementPrefix, GetEnhancementTextures
    function GetEnhancementPrefix(unitID, iconID) return OldPrefix(as4(unitID), iconID) end
    function GetEnhancementTextures(unitID, iconID) return OldTextures(as4(unitID), iconID) end
end

-- ===== KRYTH: Die Vorlagen-Umrechnung kennt nur vier Fraktionen und bricht bei unbekannten ab =====
do
    local s = string
    string = setmetatable({ upper = function(x)
        local r = s.upper(x)
        if r == 'KRYTH' then return 'SERAPHIM' end
        return r
    end }, { __index = s })
end

-- ===== VORATH: Aufrüstungssymbole der Cybran benutzen =====
do
    local Rigs = import('/lua/vorath/rigs.lua').Rigs
    local function as4(id)
        local r = type(id) == 'string' and Rigs[string.lower(id)]
        return r and r.From or id
    end
    local OldPrefix, OldTextures = GetEnhancementPrefix, GetEnhancementTextures
    function GetEnhancementPrefix(unitID, iconID) return OldPrefix(as4(unitID), iconID) end
    function GetEnhancementTextures(unitID, iconID) return OldTextures(as4(unitID), iconID) end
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

-- ===== TERRANER: Aufrüstungssymbole der UEF benutzen =====
do
    local Rigs = import('/lua/terraner/rigs.lua').Rigs
    local function as4(id)
        local r = type(id) == 'string' and Rigs[string.lower(id)]
        return r and r.From or id
    end
    local OldPrefix, OldTextures = GetEnhancementPrefix, GetEnhancementTextures
    function GetEnhancementPrefix(unitID, iconID) return OldPrefix(as4(unitID), iconID) end
    function GetEnhancementTextures(unitID, iconID) return OldTextures(as4(unitID), iconID) end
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

-- ===== THYRAX: Aufrüstungssymbole der Cybran benutzen =====
do
    local Rigs = import('/lua/thyrax/rigs.lua').Rigs
    local function as4(id)
        local r = type(id) == 'string' and Rigs[string.lower(id)]
        return r and r.From or id
    end
    local OldPrefix, OldTextures = GetEnhancementPrefix, GetEnhancementTextures
    function GetEnhancementPrefix(unitID, iconID) return OldPrefix(as4(unitID), iconID) end
    function GetEnhancementTextures(unitID, iconID) return OldTextures(as4(unitID), iconID) end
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
