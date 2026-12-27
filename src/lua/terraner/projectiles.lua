-- Terraner-Waffen: sechs Wirkungsarten, die auf vorhandene Projektilklassen aufgesetzt werden (Make wie bei den Kryth).
local ApplyBuff = import('/lua/rassen/wirkung.lua').ApplyBuff
local GetUnitsAroundPoint = moho.aibrain_methods.GetUnitsAroundPoint
local E = '/effects/emitters/terraner_'

local GROUND = categories.ALLUNITS - categories.AIR - categories.WALL - categories.UNTARGETABLE
local SLOWABLE = categories.MOBILE - categories.AIR - categories.EXPERIMENTAL - categories.COMMAND - categories.UNTARGETABLE

-- math.sqrt: die Engine quadriert den Tempofaktor (gemessen mit test/tempo); in der Klammer steht das Tempo, das bleibt
BuffBlueprint { Name = 'TerranerVortex', DisplayName = 'TerranerVortex', BuffType = 'TERRANERVORTEX', Stacks = 'REPLACE', Duration = 2,
    Affects = { MoveMult = { Add = 0, Mult = math.sqrt(0.45) } } }

function Alive(u) return u and not u.Dead and not u:BeenDestroyed() end
local function Enemies(army, cat, pos, radius)
    local brain = GetArmyBrain(army)
    return brain and GetUnitsAroundPoint(brain, cat, pos, radius, 'Enemy') or {}
end
function Emit(entity, army, names) for _, n in names do CreateEmitterAtEntity(entity, army, E..n..'_emit.bp') end end

-- Verbrennung: 25 % des Schadens über 3 s; ein Ziel brennt nur einmal zugleich
function Burn(u, who, army, amount)
    if not Alive(u) or not IsUnit(u) then return end
    if u.TBurn then u.TBurn = math.max(u.TBurn, amount) return end
    u.TBurn = amount
    u:ForkThread(function(self)
        Emit(self, army, { 'hit_burn' })
        for i = 1, 3 do
            WaitTicks(10)
            if not Alive(self) then return end
            Damage(who, self:GetPosition(), self, self.TBurn * 0.083, 'Normal')
        end
        self.TBurn = nil
    end)
end

local Effects = {}

-- Impuls: Schirme erleiden 35 % mehr
Effects.Ion = function(self, tt, te, amount, who, pos)
    if tt == 'Shield' and te and not te:BeenDestroyed() then
        Emit(self, self.Army, { 'hit_ion' })
        Damage(who, pos, te, amount * 0.35, 'Normal')
    end
end

Effects.Burn = function(self, tt, te, amount, who, pos)
    if tt ~= 'Shield' then Burn(te, who, self.Army, amount) end
end

-- Desintegration: zusätzlich 1,5 % der Trefferpunkte des Ziels, höchstens 60 % des Treffers
Effects.Decay = function(self, tt, te, amount, who, pos)
    if tt == 'Shield' or not Alive(te) or not IsUnit(te) then return end
    Emit(te, self.Army, { 'hit_decay' })
    Damage(who, pos, te, math.min(te:GetMaxHealth() * 0.015, amount * 0.6), 'Normal')
end

-- Intervallfeld: zwei Nachstöße mit je 20 % im Umkreis
Effects.Pulse = function(self, tt, te, amount, who, pos)
    local army, r, p = self.Army, math.max((self.DamageData.DamageRadius or 0) + 1, 2.5), { pos[1], pos[2], pos[3] }
    Emit(self, army, { 'burst_pulse' })
    ForkThread(function()
        for i = 1, 2 do
            WaitTicks(4)
            for _, u in Enemies(army, GROUND, p, r) do
                if Alive(u) then Damage(who, p, u, amount * 0.2, 'Normal') end
            end
        end
    end)
end

-- Transform: Druckwelle trifft Umstehende mit 25 %
Effects.Transform = function(self, tt, te, amount, who, pos)
    if tt == 'Shield' then return end
    for _, u in Enemies(self.Army, GROUND, pos, math.max((self.DamageData.DamageRadius or 0) * 1.3, 2)) do
        if u ~= te and Alive(u) then Damage(who, pos, u, amount * 0.25, 'Normal') end
    end
end

-- Paratrans: Hyperraumwirbel hält Bodeneinheiten und verursacht 40 % über 2 s
function Vortex(who, army, pos, amount, radius)
    local p = { pos[1], pos[2], pos[3] }
    ForkThread(function()
        for i = 1, 4 do
            WaitTicks(5)
            for _, u in Enemies(army, GROUND, p, radius) do
                if Alive(u) and u:GetFractionComplete() == 1 then
                    if EntityCategoryContains(SLOWABLE, u) then ApplyBuff(u, 'TerranerVortex') end
                    Damage(who, p, u, amount * 0.1, 'Normal')
                end
            end
        end
    end)
end
Effects.Vortex = function(self, tt, te, amount, who, pos)
    if tt == 'Shield' then return end
    Emit(self, self.Army, { 'burst_vortex_a', 'burst_vortex_b' })
    Vortex(who, self.Army, pos, amount, 4)
end

-- Phasenkanone: Das Geschoss verschwindet im Hyperraum und wird hoch über dem Ziel wieder stofflich.
-- Von dort fällt es herab, damit Schirme es abfangen können.
local function Materialize(self)
    local t = self:GetCurrentTargetPosition()
    local a = self:GetPosition()
    if not t then return end
    t = { t[1], t[2], t[3] }
    local d = VDist2(a[1], a[3], t[1], t[3])
    WaitTicks(5)
    if self:BeenDestroyed() then return end
    Emit(self, self.Army, { 'jump_out' })
    local f, w = Random() * 6.283, Random() * d * 0.014
    local h = 38
    Warp(self, { t[1] + math.sin(f) * w, t[2] + h, t[3] + math.cos(f) * w })
    self:TrackTarget(false)
    self:SetVelocity(0, -1, 0)
    self:SetVelocity(18)
    self:SetBallisticAcceleration(-30)
    self:SetLifetime(8)
    Emit(self, self.Army, { 'jump_in_a', 'jump_in_b' })
end
local JUMPS = { transform = true, transform_heavy = true }

local Data = import('/lua/terraner/rigs.lua').Kinds
local Anhaengen = import('/lua/rassen/geschoss.lua').Anhaengen
-- große Geschosse mit wabernder Hülle (Liste wie in tools/geschosse.py)
local Huelle = { disintegrator_heavy = true, paratrans = true, transform = true, transform_heavy = true }
function Hit(kind) return { E..'impact_'..kind..'_a_emit.bp', E..'impact_'..kind..'_b_emit.bp', E..'impact_'..kind..'_c_emit.bp' } end

function Make(Base, kind)
    local effect, hit = Effects[Data[kind]], Hit(kind)
    local groups = type(Base.PolyTrails) == 'table' and type(Base.PolyTrails[1]) == 'table'
    local beam = false
    if type(Base.BeamName) == 'string' and Base.BeamName ~= '' then beam = E..'exhaust_emit.bp' end
    return Class(Base) {
        PolyTrail = false, PolyTrails = groups and { {} } or false, FxTrails = {}, BeamName = beam,
        FxImpactUnit = hit, FxImpactLand = hit, FxImpactProp = hit, FxImpactAirUnit = hit, FxImpactNone = hit, FxImpactShield = hit,

        OnCreate = function(self, inWater)
            Base.OnCreate(self, inWater)
            Anhaengen(self, self.Army, E, kind, Huelle[kind])
            if JUMPS[kind] then self:ForkThread(Materialize) end
        end,

        OnImpact = function(self, tt, te)
            local D = self.DamageData
            if D and D.DamageAmount and D.DamageAmount > 0 and not self.TDone then
                self.TDone = true
                if self.TWeak then      -- Hyperwaffe ohne Energie
                    D = table.copy(D)
                    D.DamageAmount = D.DamageAmount * 0.6
                    self.DamageData = D
                end
                effect(self, tt, te, D.DamageAmount, self:GetLauncher() or self, self:GetPosition())
            end
            Base.OnImpact(self, tt, te)
        end,
    }
end
