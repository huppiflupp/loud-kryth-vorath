-- Vorath-Waffen: vier Wirkungsarten auf vorhandenen Projektilklassen. Flugverhalten und Ziellogik bleiben von der Basis.
local Entity = import('/lua/sim/Entity.lua').Entity
local GetUnitsAroundPoint = moho.aibrain_methods.GetUnitsAroundPoint
local E = '/effects/emitters/vorath_'

local GROUND = categories.ALLUNITS - categories.AIR - categories.WALL - categories.UNTARGETABLE
local AIR = categories.AIR * categories.MOBILE - categories.UNTARGETABLE - categories.SATELLITE

function Alive(u) return u and not u.Dead and not u:BeenDestroyed() end
local function there(o) return o and not o:BeenDestroyed() end
local function Emit(entity, army, name) return CreateEmitterAtEntity(entity, army, E..name..'_emit.bp') end

local function Enemies(self, cat, pos, radius)
    local brain = GetArmyBrain(self.Army)
    return brain and GetUnitsAroundPoint(brain, cat, pos, radius, 'Enemy') or {}
end

-- Korrosion: Trefferschaden sammelt sich als Säure an und zersetzt das Ziel über mehrere Sekunden
function Corrode(target, who, army, amount)
    if not Alive(target) or not IsUnit(target) then return end
    local c = target.VCorrosion
    if c then c.Pool, c.Who = math.min(c.Pool + amount, target:GetMaxHealth() * 0.25), who return end
    c = { Pool = amount, Who = who }
    target.VCorrosion = c
    target:ForkThread(function(self)
        while Alive(self) and c.Pool > 0.5 and there(c.Who) do
            WaitTicks(10)
            if not Alive(self) or not there(c.Who) then break end
            local d = math.max(c.Pool * 0.3, math.min(c.Pool, 2))
            c.Pool = c.Pool - d
            Emit(self, army, 'movement_slime')
            Damage(c.Who, self:GetPosition(), self, d, 'Normal')
        end
        self.VCorrosion = nil
    end)
end

local Effects = {}

Effects.acid = function(self, tt, te, amount, who, pos)
    if tt == 'Shield' then return end
    Corrode(te, who, self.Army, amount * 0.35)
end
Effects.missile = Effects.acid
Effects.torpedo = Effects.acid

-- Bioplasma: Umstehende erleiden 20 %
Effects.plasma = function(self, tt, te, amount, who, pos)
    if tt == 'Shield' then return end
    local cat, n = GROUND, 0
    if te and IsUnit(te) and EntityCategoryContains(categories.AIR, te) then cat = AIR end
    for _, u in Enemies(self, cat, pos, 3) do
        if u ~= te and Alive(u) then
            Damage(who, pos, u, amount * 0.2, 'Normal')
            n = n + 1
            if n == 4 then break end
        end
    end
end
Effects.heavy = Effects.plasma

-- Knochensplitter: zwei weitere Gegner erhalten je 30 %
Effects.bone = function(self, tt, te, amount, who, pos)
    if tt == 'Shield' then return end
    local cat, n = GROUND, 0
    if te and IsUnit(te) and EntityCategoryContains(categories.AIR, te) then cat = AIR end
    for _, u in Enemies(self, cat, pos, 5) do
        if u ~= te and Alive(u) then
            Emit(u, self.Army, 'damage_chitin')
            Damage(who, pos, u, amount * 0.3, 'Normal')
            n = n + 1
            if n == 2 then break end
        end
    end
end

-- Sporenwolke: bleibt 6 s liegen und vergiftet Bodeneinheiten (zusammen 60 %)
Effects.spore = function(self, tt, te, amount, who, pos)
    if tt == 'Shield' or tt == 'Water' then return end
    local radius, army = math.max((self.DamageData.DamageRadius or 0) * 1.1, 2.5), self.Army
    local p, me = { pos[1], pos[2], pos[3] }, { Army = army }
    ForkThread(function()
        local cloud = Entity()
        Warp(cloud, p)
        for i = 1, 6 do
            CreateEmitterAtEntity(cloud, army, E..'impact_spore_heavy_emit.bp'):ScaleEmitter(radius / 2.5)
            WaitTicks(10)
            if not there(who) then break end
            for _, u in Enemies(me, GROUND, p, radius) do
                if Alive(u) then Damage(who, p, u, amount * 0.1, 'Normal') end
            end
        end
        cloud:Destroy()
    end)
end

local Data = import('/lua/vorath/rigs.lua').Kinds
local Special = { bomb = 'spore', siege = 'spore' }

function Hit(kind) return { E..'impact_'..kind..'_emit.bp', E..'muzzle_'..kind..'_emit.bp' } end

-- still: UpdateThread der Vorlage tauscht nur Modell und Spuren aus -> weglassen
function Make(Base, kind, still)
    local family, wide = Data[kind], 'thin'
    if string.find(kind, 'heavy') or string.find(kind, 'experimental') or kind == 'siege' then wide = 'wide' end
    local effect, hit = Effects[Special[kind] or family], Hit(kind)
    local trail = E..'trail_'..kind..'_emit.bp'
    if kind ~= 'heavy_plasma' then
        local base = string.gsub(string.gsub(kind, '_heavy', ''), '_rapid', '')
        if base == 'plasma_experimental' then base = 'heavy_plasma' end
        trail = E..'trail_'..base..'_emit.bp'
    end
    local poly = E..'poly_'..family..'_'..wide..'_emit.bp'
    -- manche Basisklassen wählen beim Start eine Gruppe von Spuren aus: ihnen eine leere Gruppe geben
    local groups = type(Base.PolyTrails) == 'table' and type(Base.PolyTrails[1]) == 'table'
    local beam = false
    if type(Base.BeamName) == 'string' and Base.BeamName ~= '' then beam = E..'exhaust_'..family..'_'..wide..'_emit.bp' end
    local spec = {
        PolyTrail = false, PolyTrails = groups and { {} } or false, FxTrails = {}, BeamName = beam,
        FxImpactUnit = hit, FxImpactLand = hit, FxImpactProp = hit, FxImpactAirUnit = hit, FxImpactNone = hit,

        OnCreate = function(self, inWater)
            Base.OnCreate(self, inWater)
            CreateTrail(self, -1, self.Army, poly)
            CreateEmitterOnEntity(self, self.Army, trail)
        end,

        OnImpact = function(self, tt, te)
            local D = self.DamageData
            local amount = D and D.DamageAmount
            if amount and amount > 0 and not self.VDone then
                self.VDone = true
                effect(self, tt, te, amount, self:GetLauncher() or self, self:GetPosition())
            end
            Base.OnImpact(self, tt, te)
        end,
    }
    if still then spec.UpdateThread = function() end end
    return Class(Base)(spec)
end
