-- Kryth-Einheiten: Verhalten der Vorlage plus Kristalleigenschaften
local P = import('/lua/kryth/projectiles.lua')
local D = import('/lua/kryth/rigs.lua')
local Spezial = import('/lua/rassen/spezial.lua')
local Bauarm = import('/lua/rassen/bauarm.lua')
local Strahlzahl = import('/lua/rassen/strahlzahl.lua')
local BaseBeam = import('/lua/defaultcollisionbeams.lua').UltraChromaticBeamGeneratorCollisionBeam
local E = '/effects/emitters/kryth_'
local Alive = P.Alive
local GetUnitsAroundPoint = moho.aibrain_methods.GetUnitsAroundPoint

local STRUCTURE, WALL = categories.STRUCTURE, categories.WALL
local COMMANDERTIERS = categories.KRYTH * (categories.BUILTBYTIER2COMMANDER + categories.BUILTBYTIER3COMMANDER + categories.BUILTBYTIER4COMMANDER)
local RESETS = { AdvancedEngineeringRemove = true, T3EngineeringRemove = true, T4EngineeringRemove = true }
local SHATTER = categories.ALLUNITS - categories.AIR - categories.WALL - categories.UNTARGETABLE

local function Emit(unit, bone, name) return CreateEmitterAtBone(unit, bone, unit.Army, E..name..'_emit.bp') end

---------------------------------------------------------------- Waffen
KrythBeam = Class(BaseBeam) {
    FxBeam = { E..'beam_lance_emit.bp' },
    FxBeamStartPoint = { E..'muzzle_lance_a_emit.bp' },
    FxBeamEndPoint = { E..'impact_beam_a_emit.bp', E..'impact_beam_b_emit.bp' },

    OnImpact = function(self, impactType, target)
        BaseBeam.OnImpact(self, impactType, target)
        local u = self:GetLauncher()
        if u and u.SBeam and target then u.SBeam(u, impactType, target, self.DamageTable.DamageAmount) end
        if target and impactType ~= 'Shield' then
            P.Resonate(self, target, self:GetLauncher() or self, self.DamageTable.DamageAmount, 0.03)
        end
    end,
}

local function full(t) return type(t) == 'table' and table.getn(t) > 0 end
local Bombe = import('/lua/rassen/zielen.lua').Bombe
local function Weapon(w)
    local spec = {}
    if w.BeamType then spec.BeamType = KrythBeam end
    if full(w.FxMuzzleFlash) or full(w.FxChargeMuzzleFlash) or full(w.FxRackChargeMuzzleFlash) then
        spec.OnCreate = function(self)
            local kind = self:GetBlueprint().VKind
            if kind then
                if kind == 'beam' then kind = 'lance' end
                self.FxMuzzleFlash = { E..'muzzle_'..kind..'_a_emit.bp', E..'muzzle_'..kind..'_b_emit.bp' }
                if full(w.FxChargeMuzzleFlash) then self.FxChargeMuzzleFlash = { E..'charge_'..D.Kinds[kind]..'_emit.bp' } end
                if full(w.FxRackChargeMuzzleFlash) then self.FxRackChargeMuzzleFlash = { E..'charge_'..D.Kinds[kind]..'_emit.bp' } end
            end
            w.OnCreate(self)
        end
    end
    return Class(w)(spec)
end

-- Waffenklasse einer Vorlage übernehmen
function WeaponOf(path, label) return import(path).TypeClass.Weapons[label] end

---------------------------------------------------------------- Kristalleigenschaften
-- Kristallwachstum: Gebäude gewinnen über fünf Minuten bis zu 30 % Trefferpunkte
local function GrowThread(self)
    local base = self:GetMaxHealth()
    for i = 1, 15 do
        WaitTicks(200)
        if not Alive(self) then return end
        self:SetMaxHealth(self:GetMaxHealth() + base * 0.02)
        self:AdjustHealth(self, base * 0.02)
        if math.mod(i, 5) == 0 then Emit(self, 0, 'grow') end
    end
end

-- Beim Zerspringen treffen Splitter die Feinde ringsum
local function Shatter(self, t)
    local p, r = self:GetPosition(), 1.5 + t
    local amount = math.min(self:GetMaxHealth() * 0.06, 2500)
    for _, u in GetUnitsAroundPoint(self:GetAIBrain(), SHATTER, p, r, 'Enemy') do
        if Alive(u) and u:GetFractionComplete() == 1 then Damage(self, p, u, amount, 'Normal') end
    end
end

local function FieldThread(self)
    while Alive(self) do
        if not self:IsUnitState('Attached') then
            Emit(self, 0, 'hit_frostfield')
            P.ChillAround(self, 14)
        end
        WaitTicks(20)
    end
end

-- Bauen: Lichtfäden, aus denen das Ziel kristallisiert
local function BuildFx(self, target, bag)
    if not target or target:BeenDestroyed() then return end
    local voll = Strahlzahl.Platz(target, bag)
    for _, b in __blueprints[self.BlueprintID].General.BuildBones.BuildEffectBones or { 0 } do
        bag:Add(AttachBeamEntityToEntity(self, b, target, -1, self.Army, E..(voll and 'beam_build_emit.bp' or 'beam_build_leit_emit.bp')))
        bag:Add(CreateAttachedEmitter(self, b, self.Army, E..'build_source_emit.bp'))
    end
    if voll then bag:Add(CreateAttachedEmitter(target, 0, self.Army, E..'build_target_emit.bp')) end
end

---------------------------------------------------------------- Einheitenklasse
function Make(Base, opt)
    opt = opt or {}
    local contrail = { E..'contrail_emit.bp' }
    local spec = {
        ContrailEffects = contrail, BeamExhaustCruise = E..'exhaust_emit.bp', BeamExhaustIdle = E..'exhaust_emit.bp', AmbientEffects = false,

        OnStopBeingBuilt = function(self, builder, layer)
            Base.OnStopBeingBuilt(self, builder, layer)
            if self.KAlive or self.Dead then return end
            self.KAlive = true
            local id = self.BlueprintID
            local R = D.Rigs[id]
            if R.Idle then      -- frei schwebende Splitter
                local a = CreateAnimator(self)
                a:PlayAnim('/units/'..(R.Platz or id)..'/'..(R.Platz or id)..'_ruhe.sca', true):SetRate(0.8 + Random() * 0.3)
                a:SetAnimationFraction(Random())
                self.Trash:Add(a)
                self.KFloat = a
            end
            for i, b in R.Spin do
                local v = 22 + 9 * math.mod(i, 4)
                if string.find(b, 'DrehL') then v = -v end
                self.Trash:Add(CreateRotator(self, b, string.find(b, 'Dreh%az') and 'z' or 'y', nil, 0, 12, v))
            end
            if opt.Ambient then self.Trash:Add(CreateAttachedEmitter(self, R.Core or 0, self.Army, E..'ambient_'..opt.Ambient..'_emit.bp')) end
            if id == 'xkl0204' then self:ForkThread(FieldThread) end
            Spezial.Begin(self)
            if not opt.Mobile then
                Emit(self, 0, 'grow')
                if not EntityCategoryContains(WALL, self) then self:ForkThread(GrowThread) end
            end
        end,

        StartBeingBuiltEffects = function(self, builder, layer)
            Base.StartBeingBuiltEffects(self, builder, layer)
            if self.OnBeingBuiltEffectsBag then
                self.OnBeingBuiltEffectsBag:Add(CreateAttachedEmitter(self, 0, self.Army, E..'build_target_emit.bp'))
            end
        end,

        OnKilled = function(self, instigator, type, overkill)
            if self:GetFractionComplete() == 1 and not self.KKilled then
                self.KKilled = true
                Spezial.Fall(self)
                local t = opt.Tier
                Emit(self, 0, 'death_t'..t..'_shards')
                Emit(self, 0, 'death_t'..t..'_flash')
                Emit(self, 0, 'death_t'..t..'_ring')
                Shatter(self, t)
            end
            Base.OnKilled(self, instigator, type, overkill)
        end,
    }
    if opt.Mobile then
        -- Facettenpanzer: fängt alle 12 s einen Treffer bis zu 12 % der Trefferpunkte ab
        spec.OnDamage = function(self, instigator, amount, vector, damageType)
            local now = GetGameTick()
            if amount > 1 and (self.KFacet or 0) <= now and self:GetFractionComplete() == 1 and not self.Dead then
                self.KFacet = now + 120
                amount = math.max(0, amount - self:GetMaxHealth() * 0.12)
                Emit(self, 0, 'facet')
                if amount <= 0 then return end
            end
            Base.OnDamage(self, instigator, amount, vector, damageType)
        end
        -- in Fahrt wirbeln die Splitter schneller
        spec.OnMotionHorzEventChange = function(self, new, old)
            Base.OnMotionHorzEventChange(self, new, old)
            if self.KFloat and not self.Dead then
                if new == 'Stopped' then self.KFloat:SetRate(0.9) elseif old == 'Stopped' then self.KFloat:SetRate(2.4) end
            end
        end
    end
    if opt.Builder then
        Bauarm.Install(Base, spec, opt, BuildFx)
    end
    if opt.Factory then
        spec.BuildAttachBone = 'Attachpoint'
        spec.StartBuildFx = function(self, target) BuildFx(self, target, self.BuildEffectsBag) end
        spec.CreateRollOffEffects = function(self)
            self.ReleaseEffectsBag = {}
            if Alive(self.UnitBeingBuilt) then
                local b = AttachBeamEntityToEntity(self, D.Rigs[self.BlueprintID].Build or 0, self.UnitBeingBuilt, -1, self.Army, E..'beam_build_emit.bp')
                self.Trash:Add(b)
                table.insert(self.ReleaseEffectsBag, b)
            end
        end
        spec.DestroyRollOffEffects = function(self)
            for _, v in self.ReleaseEffectsBag or {} do v:Destroy() end
            self.ReleaseEffectsBag = {}
        end
    end
    local W = opt.Weapons or Base.Weapons
    if W then
        spec.Weapons = {}
        for label, w in W do spec.Weapons[label] = Weapon(label == 'Bomb' and opt.Tier == 4 and Class(w)(Bombe(w)) or w) end
    end
    if opt.Commander then
        -- Technologiestufen auch für KRYTH sperren, bis sie freigeschaltet sind
        spec.OnCreate = function(self)
            Base.OnCreate(self)
            self:AddBuildRestriction(COMMANDERTIERS)
        end
        spec.CreateEnhancement = function(self, enh)
            Base.CreateEnhancement(self, enh)
            if RESETS[enh] then self:AddBuildRestriction(COMMANDERTIERS) end
        end
        -- Ankunft: kristallisiert aus einem Lichtsturm
        spec.WarpInEffectThread = function(self)
            self:PlayUnitSound('CommanderArrival')
            for i = 1, 4 do
                Emit(self, 0, 'build_burst')
                Emit(self, 0, 'grow')
                WaitTicks(5)
            end
            self:ShowBone(0, true)
            self:SetUnSelectable(false)
            self:SetBusy(false)
            self:SetBlockCommandQueue(false)
            Emit(self, 0, 'death_t3_flash')
            Emit(self, 0, 'death_t3_ring')
        end
    end
    if opt.Paragon then     -- ohne die Lichteffekte der Vorlage
        local S = import('/lua/defaultunits.lua').StructureUnit
        local B = Base
        Base = setmetatable({ OnStopBeingBuilt = S.OnStopBeingBuilt }, { __index = B })
        return Class(B)(spec)
    end
    import('/lua/rassen/vorlagen.lua').Saubern(Base, spec)
    return Class(Base)(spec)
end
