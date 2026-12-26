
-- ===== KRYTH =====
factions[5] = 'Kryth'
do
    local Old = AIBrain
    AIBrain = Class(Old) {
        OnSpawnPreBuiltUnits = function(self)
            if self.FactionIndex ~= 5 then return Old.OnSpawnPreBuiltUnits(self) end
            local Id = import('/lua/kryth/ids.lua').Id
            self.CreateResourceBuildingNearest = function(b, id, x, y) return Old.CreateResourceBuildingNearest(b, Id(id), x, y) end
            self.CreateUnitNearSpot = function(b, id, x, y) return Old.CreateUnitNearSpot(b, Id(id), x, y) end
            self.FactionIndex = 4
            local ok, err = pcall(Old.OnSpawnPreBuiltUnits, self)
            self.FactionIndex = 5
            self.CreateResourceBuildingNearest, self.CreateUnitNearSpot = nil, nil
            if not ok then WARN('KRYTH: '..tostring(err)) end
        end,
    }
end

-- ===== VORATH =====
factions[6] = 'Vorath'
do
    local Old = AIBrain
    AIBrain = Class(Old) {
        OnSpawnPreBuiltUnits = function(self)
            if self.FactionIndex ~= 6 then return Old.OnSpawnPreBuiltUnits(self) end
            local Id = import('/lua/vorath/ids.lua').Id
            self.CreateResourceBuildingNearest = function(b, id, x, y) return Old.CreateResourceBuildingNearest(b, Id(id), x, y) end
            self.CreateUnitNearSpot = function(b, id, x, y) return Old.CreateUnitNearSpot(b, Id(id), x, y) end
            self.FactionIndex = 3
            local ok, err = pcall(Old.OnSpawnPreBuiltUnits, self)
            self.FactionIndex = 6
            self.CreateResourceBuildingNearest, self.CreateUnitNearSpot = nil, nil
            if not ok then WARN('VORATH: '..tostring(err)) end
        end,
    }
end

-- ===== TERRANER =====
factions[7] = 'Terraner'
do
    local Old = AIBrain
    AIBrain = Class(Old) {
        OnSpawnPreBuiltUnits = function(self)
            if self.FactionIndex ~= 7 then return Old.OnSpawnPreBuiltUnits(self) end
            local Id = import('/lua/terraner/ids.lua').Id
            self.CreateResourceBuildingNearest = function(b, id, x, y) return Old.CreateResourceBuildingNearest(b, Id(id), x, y) end
            self.CreateUnitNearSpot = function(b, id, x, y) return Old.CreateUnitNearSpot(b, Id(id), x, y) end
            self.FactionIndex = 1
            local ok, err = pcall(Old.OnSpawnPreBuiltUnits, self)
            self.FactionIndex = 7
            self.CreateResourceBuildingNearest, self.CreateUnitNearSpot = nil, nil
            if not ok then WARN('TERRANER: '..tostring(err)) end
        end,
    }
end

-- ===== THYRAX =====
factions[8] = 'Thyrax'
do
    local Old = AIBrain
    AIBrain = Class(Old) {
        OnSpawnPreBuiltUnits = function(self)
            if self.FactionIndex ~= 8 then return Old.OnSpawnPreBuiltUnits(self) end
            local Id = import('/lua/thyrax/ids.lua').Id
            self.CreateResourceBuildingNearest = function(b, id, x, y) return Old.CreateResourceBuildingNearest(b, Id(id), x, y) end
            self.CreateUnitNearSpot = function(b, id, x, y) return Old.CreateUnitNearSpot(b, Id(id), x, y) end
            self.FactionIndex = 3
            local ok, err = pcall(Old.OnSpawnPreBuiltUnits, self)
            self.FactionIndex = 8
            self.CreateResourceBuildingNearest, self.CreateUnitNearSpot = nil, nil
            if not ok then WARN('THYRAX: '..tostring(err)) end
        end,
    }
end
