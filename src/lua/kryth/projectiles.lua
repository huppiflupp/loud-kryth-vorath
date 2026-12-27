-- Kryth-Waffen: fünf Wirkungsarten, die auf vorhandene Projektilklassen aufgesetzt werden.
-- Make(Basisklasse, Art) liefert eine neue Klasse; Flugverhalten und Ziellogik bleiben von der Basis.
local ApplyBuff = import('/lua/rassen/wirkung.lua').ApplyBuff

local GetUnitsAroundPoint = moho.aibrain_methods.GetUnitsAroundPoint
local E = '/effects/emitters/kryth_'

local GROUND = categories.ALLUNITS - categories.AIR - categories.WALL - categories.UNTARGETABLE
local AIR = categories.AIR * categories.MOBILE - categories.UNTARGETABLE - categories.SATELLITE
local CHILLABLE = categories.MOBILE - categories.AIR - categories.EXPERIMENTAL - categories.COMMAND - categories.UNTARGETABLE

-- math.sqrt: die Engine quadriert den Tempofaktor (gemessen mit test/tempo); in der Klammer steht das Tempo, das bleibt
BuffBlueprint { Name = 'KrythKryo', DisplayName = 'KrythKryo', BuffType = 'KRYTHKRYO', Stacks = 'REPLACE', Duration = 4,
    Affects = { MoveMult = { Add = 0, Mult = math.sqrt(0.6) }, RateOfFire = { Add = 0, Mult = 1.3 } } }
BuffBlueprint { Name = 'KrythGravity', DisplayName = 'KrythGravity', BuffType = 'KRYTHGRAVITY', Stacks = 'REPLACE', Duration = 2,
    Affects = { MoveMult = { Add = 0, Mult = math.sqrt(0.35) } } }

function Alive(u) return u and not u.Dead and not u:BeenDestroyed() end

local function Enemies(self, cat, pos, radius)
    local brain = GetArmyBrain(self.Army)
    return brain and GetUnitsAroundPoint(brain, cat, pos, radius, 'Enemy') or {}
end

function Emit(entity, army, names)
    for _, n in names do CreateEmitterAtEntity(entity, army, E..n..'_emit.bp') end
end

function Chill(units)
    for _, u in units do
        if Alive(u) and EntityCategoryContains(CHILLABLE, u) and u:GetFractionComplete() == 1 then ApplyBuff(u, 'KrythKryo') end
    end
end

-- Aufschaukeln: jeder Treffer innerhalb von 8 s erhöht den Schaden, bei vollem Aufbau Entladung im Umkreis
function Resonate(source, target, instigator, amount, step)
    if not Alive(target) or not IsUnit(target) or not amount then return end
    local now, r = GetGameTick(), target.KrythResonance
    if not r or now - r.Tick > 80 then r = { Charge = 0 }; target.KrythResonance = r end
    r.Tick = now
    local bonus = r.Charge
    r.Charge = r.Charge + step
    local pos = target:GetPosition()
    if r.Charge >= 1 then
        r.Charge = 0
        Emit(target, source.Army, { 'burst_resonance_a', 'burst_resonance_b' })
        DamageArea(instigator, pos, 3, amount * (step < 0.1 and 8 or 1.5), 'Normal', false)
    elseif bonus > 0 then
        Damage(instigator, pos, target, amount * bonus, 'Normal')
    end
end

local Effects = {}

-- Splitter: bis zu drei weitere Gegner in der Nähe erhalten je 25 %
Effects.Splitter = function(self, tt, te, amount, who, pos)
    if tt == 'Shield' then return end
    local n = 0
    for _, u in Enemies(self, GROUND, pos, 5) do
        if u ~= te and Alive(u) then
            Emit(u, self.Army, { 'hit_splinter' })
            Damage(who, pos, u, amount * 0.25, 'Normal')
            n = n + 1
            if n == 3 then break end
        end
    end
end

-- Kettenblitz: springt vom Ziel auf bis zu drei weitere Gegner, je Sprung 60 %
Effects.Arc = function(self, tt, te, amount, who, pos)
    if not Alive(te) or not IsUnit(te) then return end
    local cat = GROUND
    if EntityCategoryContains(categories.AIR, te) then cat = AIR end
    local hit, from = { [te] = true }, te
    for i = 1, 3 do
        amount = amount * 0.6
        local p, best, bd = from:GetPosition(), nil, 1000
        for _, u in Enemies(self, cat, p, 7) do
            if not hit[u] and Alive(u) then
                local d = VDist3(p, u:GetPosition())
                if d < bd then best, bd = u, d end
            end
        end
        if not best then break end
        hit[best] = true
        local beam = AttachBeamEntityToEntity(from, -1, best, -1, self.Army, E..'arc_beam_emit.bp')
        ForkThread(function() WaitTicks(4) beam:Destroy() end)
        Emit(best, self.Army, { 'hit_arc' })
        Damage(who, p, best, amount, 'Normal')
        from = best
    end
end

-- Kryo: Getroffene und Umstehende bewegen sich und feuern 4 s langsamer
Effects.Kryo = function(self, tt, te, amount, who, pos)
    if tt == 'Shield' then return end
    Emit(self, self.Army, { 'hit_frost' })
    Chill(Enemies(self, CHILLABLE, pos, math.max(self.DamageData.DamageRadius or 0, 2)))
end

Effects.Resonance = function(self, tt, te, amount, who, pos)
    if tt ~= 'Shield' then Resonate(self, te, who, amount, 0.1) end
end

-- Singularität: 2 s lang hält ein Feld Bodeneinheiten fest und verursacht weiteren Schaden (insgesamt 40 %)
Effects.Singularity = function(self, tt, te, amount, who, pos)
    if tt == 'Shield' then return end
    local radius = math.max((self.DamageData.DamageRadius or 0) * 1.2, 3)
    local army, p = self.Army, { pos[1], pos[2], pos[3] }
    local me = { Army = army }
    Emit(self, army, { 'burst_void_a', 'burst_void_b' })
    ForkThread(function()
        for i = 1, 4 do
            WaitTicks(5)
            for _, u in Enemies(me, CHILLABLE, p, radius) do
                if Alive(u) and u:GetFractionComplete() == 1 then ApplyBuff(u, 'KrythGravity') end
            end
            DamageArea(who, p, radius, amount * 0.1, 'Normal', false)
        end
    end)
end

local Data = import('/lua/kryth/rigs.lua').Kinds
local Anhaengen = import('/lua/rassen/geschoss.lua').Anhaengen
-- große Geschosse mit wabernder Hülle (Liste wie in tools/geschosse.py)
local Huelle = { arc_heavy = true, void_heavy = true, voidbomb = true }

-- Trefferbild je Waffenart
function Hit(kind) return { E..'impact_'..kind..'_a_emit.bp', E..'impact_'..kind..'_b_emit.bp', E..'impact_'..kind..'_c_emit.bp' } end

function Make(Base, kind)
    local effect, hit = Effects[Data[kind]], Hit(kind)
    -- manche Basisklassen wählen beim Start eine Gruppe von Spuren aus: ihnen eine leere Gruppe geben
    local groups = type(Base.PolyTrails) == 'table' and type(Base.PolyTrails[1]) == 'table'
    local beam = false
    if type(Base.BeamName) == 'string' and Base.BeamName ~= '' then beam = E..'exhaust_emit.bp' end
    return Class(Base) {
        PolyTrail = false, PolyTrails = groups and { {} } or false, FxTrails = {}, BeamName = beam,
        FxImpactUnit = hit, FxImpactLand = hit, FxImpactProp = hit, FxImpactAirUnit = hit, FxImpactNone = hit, FxImpactShield = hit,

        OnCreate = function(self, inWater)
            Base.OnCreate(self, inWater)
            Anhaengen(self, self.Army, E, kind, Huelle[kind])
        end,

        OnImpact = function(self, tt, te)
            local D = self.DamageData
            local amount = D and D.DamageAmount
            if amount and amount > 0 and not self.KrythDone then
                self.KrythDone = true
                effect(self, tt, te, amount, self:GetLauncher() or self, self:GetPosition())
            end
            Base.OnImpact(self, tt, te)
        end,
    }
end

-- Frostfeld (Frostweaver): bremst alle Bodeneinheiten im Umkreis
function ChillAround(unit, radius)
    Chill(Enemies(unit, CHILLABLE, unit:GetPosition(), radius))
end
