-- Terraner-Einheiten: Verhalten der Vorlage plus Eigenschirme, Hyperwaffen, Laufwerk
local P = import('/lua/terraner/projectiles.lua')
local D = import('/lua/terraner/rigs.lua')
local Neigung = import('/lua/terraner/neigung.lua')
local Spezial = import('/lua/rassen/spezial.lua')
local Bauarm = import('/lua/rassen/bauarm.lua')
local Strahlzahl = import('/lua/rassen/strahlzahl.lua')
local BaseBeam = import('/lua/defaultcollisionbeams.lua').UltraChromaticBeamGeneratorCollisionBeam
local ApplyBuff = import('/lua/rassen/wirkung.lua').ApplyBuff
local E = '/effects/emitters/terraner_'
local Alive = P.Alive
local GetEconomyStored = moho.aibrain_methods.GetEconomyStored
local TakeResource = moho.aibrain_methods.TakeResource

local COMMANDERTIERS = categories.TERRANER * (categories.BUILTBYTIER2COMMANDER + categories.BUILTBYTIER3COMMANDER + categories.BUILTBYTIER4COMMANDER)
local RESETS = { AdvancedEngineeringRemove = true, T3EngineeringRemove = true, T4EngineeringRemove = true }
local BUILDERS = categories.ENGINEER + categories.FACTORY

BuffBlueprint { Name = 'TerranerOverseer', DisplayName = 'TerranerOverseer', BuffType = 'TERRANEROVERSEER', Stacks = 'REPLACE', Duration = 12,
    Affects = { BuildRate = { Add = 0, Mult = 1.25 } } }

local function Emit(unit, bone, name) return CreateEmitterAtBone(unit, bone, unit.Army, E..name..'_emit.bp') end

---------------------------------------------------------------- Waffen
local function Beam(kind)
    return Class(BaseBeam) {
        FxBeam = { E..'beam_'..kind..'_emit.bp' },
        FxBeamStartPoint = { E..'muzzle_'..kind..'_a_emit.bp' },
        FxBeamEndPoint = { E..'impact_beam_'..kind..'_a_emit.bp', E..'impact_beam_'..kind..'_b_emit.bp' },
        OnImpact = function(self, impactType, target)
            BaseBeam.OnImpact(self, impactType, target)
            if target and impactType ~= 'Shield' and IsUnit(target) then P.Burn(target, self:GetLauncher() or self, self.Army, self.DamageTable.DamageAmount or 0) end
        end,
    }
end
ThermoBeam, ParaBeam = Beam('thermo'), Beam('paratrans')

local function full(t) return type(t) == 'table' and table.getn(t) > 0 end
local Bombe = import('/lua/rassen/zielen.lua').Bombe
local function Weapon(w, tier)
    local spec = {}
    if w.BeamType then spec.BeamType = tier > 3 and ParaBeam or ThermoBeam end
    if full(w.FxMuzzleFlash) or full(w.FxChargeMuzzleFlash) or full(w.FxRackChargeMuzzleFlash) then
        spec.OnCreate = function(self)
            local kind = self:GetBlueprint().VKind
            if kind then
                self.FxMuzzleFlash = { E..'muzzle_'..kind..'_a_emit.bp', E..'muzzle_'..kind..'_b_emit.bp' }
                if full(w.FxChargeMuzzleFlash) then self.FxChargeMuzzleFlash = { E..'charge_'..D.Kinds[kind]..'_emit.bp' } end
                if full(w.FxRackChargeMuzzleFlash) then self.FxRackChargeMuzzleFlash = { E..'charge_'..D.Kinds[kind]..'_emit.bp' } end
            end
            w.OnCreate(self)
        end
    end
    if w.CreateProjectileAtMuzzle then
        -- Hyperwaffen ziehen je Schuss Energie aus dem Speicher; ohne Energie nur 60 % Wirkung
        spec.CreateProjectileAtMuzzle = function(self, muzzle)
            local p = w.CreateProjectileAtMuzzle(self, muzzle)
            local bp = self:GetBlueprint()
            if p and bp.THyper then
                local brain, need = self.unit:GetAIBrain(), (bp.Damage or 0) * 0.35
                if GetEconomyStored(brain, 'ENERGY') > need then TakeResource(brain, 'ENERGY', need) else p.TWeak = true end
            end
            return p
        end
    end
    return Class(w)(spec)
end

-- Waffenklasse einer Vorlage übernehmen
function WeaponOf(path, label) return import(path).TypeClass.Weapons[label] end

---------------------------------------------------------------- Eigenschirm: Prall (T2), HÜ (T3), Phasenschirm (T4)
local HULL = { false, { 0.14, 'prall' }, { 0.22, 'hue' }, { 0.28, 'para' } }

local function Recharge(self)
    local S = self.TShield
    while Alive(self) and S.Now < S.Max do
        WaitTicks(10)
        local now = GetGameTick()
        if now > S.Broken and now - S.Last > 60 then S.Now = math.min(S.Max, S.Now + S.Max * 0.06) end
        if S.Bar and Alive(self) then self:SetShieldRatio(S.Now / S.Max) end
    end
    S.Thread = nil
end

-- liefert den Schaden, der durchkommt
local function Absorb(self, amount)
    local S, now = self.TShield, GetGameTick()
    S.Last = now
    if S.Now > 0 then
        local a = math.min(S.Now, amount)
        S.Now, amount = S.Now - a, amount - a
        if S.Now <= 0 then
            S.Broken = now + 200
            Emit(self, 0, 'bruch_'..S.Kind)
            Emit(self, 0, 'bruch_'..S.Kind..'_b')
        elseif now - S.Flash > 4 then
            S.Flash = now
            Emit(self, 0, 'schirm_'..S.Kind)
        end
        if S.Bar then self:SetShieldRatio(S.Now / S.Max) end
        if not S.Thread then S.Thread = self:ForkThread(Recharge) end
    elseif now < S.Broken then
        amount = amount * 1.15
    end
    return amount
end

-- OVERSEER steuert Werften und Servos
local function OverseerThread(self)
    while Alive(self) do
        for _, u in self:GetAIBrain():GetListOfUnits(BUILDERS, false) do
            if Alive(u) and u:GetFractionComplete() == 1 then ApplyBuff(u, 'TerranerOverseer') end
        end
        WaitTicks(100)
    end
end

-- Bauen: Gitterträger aus Licht mit laufenden Pfeilmarken, Abtastebene über dem Grundriss, Schweißfunken
-- (die Ebene hängt am entstehenden Bau selbst, siehe StartBeingBuiltEffects)
local function Baustrahl(unit, bone, target)
    local t = {}
    for i, n in { 'beam_build', 'beam_build_b' } do t[i] = AttachBeamEntityToEntity(unit, bone, target, -1, unit.Army, E..n..'_emit.bp') end
    return t
end
local function Grundriss(target)
    local p = __blueprints[target.BlueprintID or ''].Physics or {}
    return math.max(1, p.SkirtSizeX or 1, p.SkirtSizeZ or 1)
end
local function BuildFx(self, target, bag)
    if not target or target:BeenDestroyed() then return end
    local voll = Strahlzahl.Platz(target, bag)
    for _, b in __blueprints[self.BlueprintID].General.BuildBones.BuildEffectBones or { 0 } do
        if voll then for _, s in Baustrahl(self, b, target) do bag:Add(s) end
        else bag:Add(AttachBeamEntityToEntity(self, b, target, -1, self.Army, E..'beam_build_leit_emit.bp')) end
        bag:Add(CreateAttachedEmitter(self, b, self.Army, E..'build_source_emit.bp'))
    end
    if not voll then return end
    local g = Grundriss(target)
    for _, n in { 'spark', 'glow' } do bag:Add(CreateAttachedEmitter(target, 0, self.Army, E..'build_'..n..'_emit.bp'):ScaleEmitter(math.max(1, math.min(3, g * 0.35)))) end
end

---------------------------------------------------------------- Einheitenklasse
function Make(Base, opt)
    opt = opt or {}
    local contrail = { E..'contrail_emit.bp' }
    local spec = {
        ContrailEffects = contrail, BeamExhaustCruise = E..'exhaust_emit.bp', BeamExhaustIdle = E..'exhaust_emit.bp', AmbientEffects = false,

        OnStopBeingBuilt = function(self, builder, layer)
            Base.OnStopBeingBuilt(self, builder, layer)
            if self.TAlive or self.Dead then return end
            self.TAlive = true
            local bp = __blueprints[self.BlueprintID]
            local R = D.Rigs[self.BlueprintID]
            if R.Walk then
                local a = CreateAnimator(self)
                a:PlayAnim('/units/'..(R.Platz or self.BlueprintID)..'/'..(R.Platz or self.BlueprintID)..'_lauf.sca', true):SetRate(0)
                self.Trash:Add(a)
                self.TWalk, self.TWalkRate = a, math.max(0.4, math.min(2.6, (bp.Physics.MaxSpeed or 2) / R.Walk))
            elseif R.Idle then
                local a = CreateAnimator(self)
                a:PlayAnim('/units/'..(R.Platz or self.BlueprintID)..'/'..(R.Platz or self.BlueprintID)..'_ruhe.sca', true):SetRate(0.6 + Random() * 0.3)
                a:SetAnimationFraction(Random())
                self.Trash:Add(a)
            end
            for i, b in R.Spin do
                local v = 26 + 11 * math.mod(i, 4)
                if string.find(b, 'DrehL') then v = -v end
                self.Trash:Add(CreateRotator(self, b, string.find(b, 'Dreh%az') and 'z' or 'y', nil, 0, 12, v))
            end
            Neigung.Heben(self)
            if opt.Ambient then self.Trash:Add(CreateAttachedEmitter(self, R.Core or 0, self.Army, E..'ambient_'..opt.Ambient..'_emit.bp')) end
            local h = opt.Mobile and HULL[opt.Tier]
            if h then
                local m = self:GetMaxHealth() * h[1]
                self.TShield = { Max = m, Now = m, Kind = h[2], Last = 0, Broken = 0, Flash = 0, Bar = not (bp.Defense.Shield and bp.Defense.Shield.ShieldMaxHealth) and not opt.Enhanced }
                if self.TShield.Bar then self:SetShieldRatio(1) end
            end
            if opt.Overseer then self:ForkThread(OverseerThread) end
            Spezial.Begin(self)
            if not opt.Mobile then Emit(self, 0, 'done') end
        end,

        StartBeingBuiltEffects = function(self, builder, layer)
            Base.StartBeingBuiltEffects(self, builder, layer)
            if self.OnBeingBuiltEffectsBag then
                self.OnBeingBuiltEffectsBag:Add(CreateAttachedEmitter(self, 0, self.Army, E..'build_target_emit.bp'):ScaleEmitter(Grundriss(self)))
            end
        end,

        OnKilled = function(self, instigator, type, overkill)
            if self:GetFractionComplete() == 1 and not self.TKilled then
                self.TKilled = true
                Spezial.Fall(self)
                for _, n in { '_fire', '_smoke', '_spark', '_flash', '_ring' } do Emit(self, 0, 'death_t'..opt.Tier..n) end
            end
            Base.OnKilled(self, instigator, type, overkill)
        end,
    }
    if opt.Mobile then
        spec.OnDamage = function(self, instigator, amount, vector, damageType)
            if amount > 0 and not self.Dead then
                if self.SGuard then amount = Spezial.Guard(self, amount) end
                if self.TShield and amount > 0 then amount = Absorb(self, amount) end
                if amount <= 0 then return end
            end
            Base.OnDamage(self, instigator, amount, vector, damageType)
        end
        spec.OnMotionHorzEventChange = function(self, new, old)
            Base.OnMotionHorzEventChange(self, new, old)
            if self.TWalk and not self.Dead then
                if new == 'Stopped' then self.TWalk:SetRate(0); self.TWalk:SetAnimationFraction(0.27) elseif old == 'Stopped' then self.TWalk:SetRate(self.TWalkRate) end
            end
        end
    end
    if opt.Teleporter then spec.OnTeleportUnit = Spezial.Teleport end
    if opt.Builder then
        Bauarm.Install(Base, spec, opt, BuildFx)
    end
    if opt.Factory then
        spec.StartBuildFx = function(self, target) BuildFx(self, target, self.BuildEffectsBag) end
        spec.CreateRollOffEffects = function(self)
            self.ReleaseEffectsBag = {}
            if Alive(self.UnitBeingBuilt) then
                for _, s in Baustrahl(self, D.Rigs[self.BlueprintID].Build or 0, self.UnitBeingBuilt) do
                    self.Trash:Add(s)
                    table.insert(self.ReleaseEffectsBag, s)
                end
            end
        end
        -- die Vorlage UEB0302 greift beim Anhalten auf Schieber zu, die es ohne vorherigen Bau noch nicht gibt
        if Base.StopArmsMoving then spec.StopArmsMoving = function(self) pcall(Base.StopArmsMoving, self) end end
        spec.DestroyRollOffEffects = function(self)
            for _, v in self.ReleaseEffectsBag or {} do v:Destroy() end
            self.ReleaseEffectsBag = {}
        end
    end
    local W = Base.Weapons or (opt.Extra and {})
    if W then
        spec.Weapons = {}
        for label, w in W do spec.Weapons[label] = Weapon(label == 'Bomb' and opt.Tier == 4 and Class(w)(Bombe(w)) or w, opt.Tier) end
        for label, w in opt.Extra or {} do spec.Weapons[label] = Weapon(w, opt.Tier) end
    end
    if opt.Commander then
        -- Technologiestufen auch für TERRANER sperren, bis sie freigeschaltet sind
        spec.OnCreate = function(self)
            Base.OnCreate(self)
            self:AddBuildRestriction(COMMANDERTIERS)
        end
        spec.CreateEnhancement = function(self, enh)
            Base.CreateEnhancement(self, enh)
            if RESETS[enh] then self:AddBuildRestriction(COMMANDERTIERS) end
        end
        -- Ankunft: Transition aus dem Hyperraum
        spec.WarpInEffectThread = function(self)
            self:PlayUnitSound('CommanderArrival')
            for i = 1, 4 do
                Emit(self, 0, 'build_burst')
                Emit(self, 0, 'jump_in_a')
                WaitTicks(5)
            end
            self:ShowBone(0, true)
            self:SetUnSelectable(false)
            self:SetBusy(false)
            self:SetBlockCommandQueue(false)
            Emit(self, 0, 'jump_in_b')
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
