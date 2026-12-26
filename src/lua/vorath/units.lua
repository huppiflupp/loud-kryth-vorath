-- Vorath-Einheiten: Verhalten der Vorlage plus lebendige Eigenschaften
local P = import('/lua/vorath/projectiles.lua')
local D = import('/lua/vorath/rigs.lua')
local Spezial = import('/lua/rassen/spezial.lua')
local Bauarm = import('/lua/rassen/bauarm.lua')
local E = '/effects/emitters/vorath_'
local Alive = P.Alive
local GetUnitsAroundPoint = moho.aibrain_methods.GetUnitsAroundPoint

local HEALABLE = categories.VORATH * categories.MOBILE
local STRUCTURE, FACTORY = categories.STRUCTURE, categories.FACTORY
local COMMANDERTIERS = categories.VORATH * (categories.BUILTBYTIER2COMMANDER + categories.BUILTBYTIER3COMMANDER + categories.BUILTBYTIER4COMMANDER)
local TIER = { categories.TECH1 + categories.TECH2 + categories.TECH3, categories.TECH2 + categories.TECH3, categories.TECH3 }
local RESETS = { AdvancedEngineeringRemove = true, T3EngineeringRemove = true, T4EngineeringRemove = true }

local function Emit(unit, bone, name) return CreateEmitterAtBone(unit, bone, unit.Army, E..name..'_emit.bp') end

---------------------------------------------------------------- Waffen
local function Beam(Base)
    return Class(Base) {
        FxBeam = { E..'beam_acid_emit.bp' }, FxBeamStartPoint = { E..'muzzle_acid_emit.bp' }, FxBeamEndPoint = { E..'impact_acid_emit.bp' },
        OnImpact = function(self, impactType, target)
            Base.OnImpact(self, impactType, target)
            local a = self.DamageTable and self.DamageTable.DamageAmount
            if a and target and impactType ~= 'Shield' then P.Corrode(target, self:GetLauncher() or self, self.Army, a * 0.15) end
        end,
    }
end

local function Weapon(w)
    local spec = {}
    if w.BeamType then spec.BeamType = Beam(w.BeamType) end
    if type(w.FxMuzzleFlash) == 'table' and table.getn(w.FxMuzzleFlash) > 0 then
        spec.OnCreate = function(self)
            local kind = self:GetBlueprint().VKind
            if kind then self.FxMuzzleFlash = { E..'muzzle_'..kind..'_emit.bp' } end
            w.OnCreate(self)
        end
    end
    return Class(w)(spec)
end

---------------------------------------------------------------- Lebensfunktionen
-- Synapse: heilt verletzte Vorath im Umkreis; mehrere Quellen stapeln sich nicht
local function SynapseThread(self, radius)
    while Alive(self) do
        WaitTicks(30)
        if not Alive(self) then return end
        local now = GetGameTick()
        for _, u in GetUnitsAroundPoint(self:GetAIBrain(), HEALABLE, self:GetPosition(), radius, 'Ally') do
            if Alive(u) and (u.VSynapse or 0) < now and u:GetHealth() < u:GetMaxHealth() and u:GetFractionComplete() == 1 then
                u.VSynapse = now + 25
                u:AdjustHealth(self, u:GetMaxHealth() * 0.012)
                Emit(u, 0, 'construction_repair_burst')
            end
        end
    end
end

-- Brutkammer: legt gegen halbe Kosten regelmäßig Nachwuchs, solange Masse da ist
local function BroodThread(self, B)
    local id, wait, max = B[1], B[2], B[3]
    local eco, kids, brain = __blueprints[id].Economy, {}, self:GetAIBrain()
    local m, e = eco.BuildCostMass * 0.5, eco.BuildCostEnergy * 0.5
    local air = EntityCategoryContains(categories.AIR, id)
    while Alive(self) do
        WaitSeconds(wait)
        if not Alive(self) then return end
        local n = 0
        for i, k in kids do if Alive(k) then n = n + 1 else kids[i] = nil end end
        local layer = self:GetCurrentLayer()
        if n < max and (air or layer == 'Land') and not self:IsUnitState('Attached') and brain:GetEconomyStored('MASS') > m * 2 and brain:GetEconomyStored('ENERGY') > e * 2
            and GetArmyUnitCostTotal(self.Army) + 1 < GetArmyUnitCap(self.Army) then
            brain:TakeResource('Mass', m)
            brain:TakeResource('Energy', e)
            local p, a = self:GetPosition(), Random() * 6.28
            local r = (self:GetBlueprint().SizeX or 1) * 0.6 + 1
            local x, z = p[1] + math.sin(a) * r, p[3] + math.cos(a) * r
            local u = CreateUnitHPR(id, self.Army, x, GetTerrainHeight(x, z), z, 0, a, 0)
            if u then
                table.insert(kids, u)
                Emit(u, 0, 'construction_hatch')
                Emit(self, 0, 'destruction_bio_cloud')
                if ArmyBrains[self.Army].BrainType == 'Human' then IssueGuard({ u }, self) end
            end
        end
    end
end

-- Harvester: frisst Wracks in der Nähe, heilt sich und liefert ihre Masse
local function DevourThread(self)
    local brain = self:GetAIBrain()
    while Alive(self) do
        WaitTicks(20)
        if not Alive(self) then return end
        local p, bite = self:GetPosition(), 40
        for _, r in GetReclaimablesInRect(Rect(p[1] - 9, p[3] - 9, p[1] + 9, p[3] + 9)) or {} do
            if IsProp(r) and not r:BeenDestroyed() and (r.MassReclaim or 0) > 0 and (r.IsWreckage or r.AssociatedBP or string.find(r:GetBlueprint().BlueprintId or '', 'wreck')) then
                local mass = r.MassReclaim
                local got = math.min(bite, mass)
                if got > 0 then
                    bite = bite - got
                    brain:GiveResource('Mass', got * 0.8)
                    self:AdjustHealth(self, got * 4)
                    local beam = AttachBeamEntityToEntity(self, D.Rigs[self.BlueprintID].Build or 0, r, -1, self.Army, E..'beam_neural_emit.bp')
                    ForkThread(function() WaitTicks(8) beam:Destroy() end)
                    if got >= mass - 0.5 then
                        CreateEmitterAtEntity(r, self.Army, E..'destruction_bio_cloud_emit.bp')
                        r:Destroy()
                    else
                        r.MassReclaim = mass - got
                    end
                    if bite <= 0 then break end
                end
            end
        end
    end
end

local function Say(self, text) FloatingEntityText(self.EntityID, text) end

-- Metamorphose: verpuppt sich gegen den Kostenunterschied und schlüpft als stärkere Form
local function MorphThread(self, M)
    local to, tier = M[1], M[2]
    local brain, own, new = self:GetAIBrain(), __blueprints[self.BlueprintID].Economy, __blueprints[to].Economy
    local kind = categories.LAND
    if EntityCategoryContains(categories.AIR, self) then kind = categories.AIR end
    if tier > 1 and brain:GetCurrentUnits(categories.VORATH * FACTORY * STRUCTURE * kind * TIER[tier]) < 1 then
        Say(self, 'Needs a tier '..tier..' nest')
        self:SetScriptBit('RULEUTC_SpecialToggle', false)
        return
    end
    local mass, energy = math.max(new.BuildCostMass - own.BuildCostMass, 10), math.max(new.BuildCostEnergy - own.BuildCostEnergy, 50)
    local secs = math.max(6, math.min(60, mass / 12))
    IssueClearCommands({ self })
    self:SetImmobile(true)
    self.VMorphEvent = CreateEconomyEvent(self, energy, mass, secs, function(unit, v) unit:SetWorkProgress(v) end)
    self.VMorphFx = CreateAttachedEmitter(self, 0, self.Army, E..'construction_factory_emit.bp')
    WaitFor(self.VMorphEvent)
    if not Alive(self) then return end
    RemoveEconomyEvent(self, self.VMorphEvent)
    self.VMorphEvent = nil
    local p, f, army, h = self:GetPosition(), self:GetHealth() / self:GetMaxHealth(), self.Army, self:GetHeading()
    Emit(self, 0, 'destruction_bio_cloud')
    self:Destroy()
    local u = CreateUnitHPR(to, army, p[1], p[2], p[3], 0, h, 0)
    if u then
        u:SetHealth(u, math.max(1, u:GetMaxHealth() * f))
        CreateEmitterAtBone(u, 0, army, E..'construction_hatch_emit.bp')
    end
end

local function MorphStop(self)
    if self.VMorph then KillThread(self.VMorph); self.VMorph = nil end
    if self.VMorphEvent then RemoveEconomyEvent(self, self.VMorphEvent); self.VMorphEvent = nil end
    if self.VMorphFx then self.VMorphFx:Destroy(); self.VMorphFx = nil end
    if Alive(self) then self:SetImmobile(false); self:SetWorkProgress(0) end
end

local function Creep(self)
    if self:GetCurrentLayer() ~= 'Land' then return end
    local bp, p = __blueprints[self.BlueprintID], self:GetPosition()
    local s = math.max(bp.Physics.SkirtSizeX or 1, bp.Footprint.SizeX or 1) * 1.55 + 1.5
    self.VCreep = CreateDecal(p, Random() * 6.28, '/textures/vorath/creep_albedo.dds', '', 'Albedo', s, s, 180, 0, self.Army, 0)
    self.Trash:Add(self.VCreep)
end

-- Bauen: Nervenfäden; bei Stationen mit vielen Fangarmen nur die drei, die dem Ziel am nächsten sind
local function BuildFx(self, target, bag)
    if not target or target:BeenDestroyed() then return end
    local bones = __blueprints[self.BlueprintID].General.BuildBones.BuildEffectBones or { 0 }
    if table.getn(bones) > 3 then
        local t, q = {}, target:GetPosition()
        for i, b in bones do
            local p = self:GetPosition(b)
            t[i] = { b, VDist2Sq(p[1], p[3], q[1], q[3]) }
        end
        table.sort(t, function(a, b) return a[2] < b[2] end)
        bones = { t[1][1], t[2][1], t[3][1] }
    end
    for _, b in bones do
        bag:Add(AttachBeamEntityToEntity(self, b, target, -1, self.Army, E..'beam_neural_emit.bp'))
        bag:Add(CreateAttachedEmitter(self, b, self.Army, E..'construction_repair_emit.bp'))
    end
    bag:Add(CreateAttachedEmitter(target, 0, self.Army, E..'construction_grow_emit.bp'))
end

---------------------------------------------------------------- Einheitenklasse
-- opt: Walks (Basis spielt AnimationWalk schon selbst), Extra (weitere Felder)
function Make(Base, opt)
    opt = opt or {}
    local spec = {
        OnStopBeingBuilt = function(self, builder, layer)
            Base.OnStopBeingBuilt(self, builder, layer)
            if self.VAlive or self.Dead then return end
            self.VAlive = true
            Spezial.Begin(self)
            local id = self.BlueprintID
            local R, d = D.Rigs[id], __blueprints[id].Display
            if d.VorathMotion and not d.VorathWalk then
                local a = CreateAnimator(self)
                a:PlayAnim(d.VorathMotion, true):SetRate(d.VorathRate * (0.8 + Random() * 0.4))
                self.Trash:Add(a)
            end
            if R.Idle then      -- Tentakel, Fühler und Eiersäcke
                local a = CreateAnimator(self)
                a:PlayAnim('/units/'..id..'/'..id..'_ruhe.sca', true):SetRate(0.7 + Random() * 0.6)
                a:SetAnimationFraction(Random())
                self.Trash:Add(a)
            end
            for _, b in R.Spin do self.Trash:Add(CreateRotator(self, b, 'y', nil, 18, 6, 18)) end
            if D.Synapse[id] then self:ForkThread(SynapseThread, D.Synapse[id]) end
            if D.Brood[id] then self:ForkThread(BroodThread, D.Brood[id]) end
            if id == 'vrl0205' then self:ForkThread(DevourThread) end
            if EntityCategoryContains(STRUCTURE, self) then
                Creep(self)
                Emit(self, 0, 'construction_hatch')
            end
        end,

        StartBeingBuiltEffects = function(self, builder, layer)
            Base.StartBeingBuiltEffects(self, builder, layer)
            if self.OnBeingBuiltEffectsBag then
                self.OnBeingBuiltEffectsBag:Add(CreateAttachedEmitter(self, 0, self.Army, E..'construction_grow_emit.bp'))
            end
        end,

        OnKilled = function(self, instigator, type, overkill)
            if self:GetFractionComplete() == 1 and not self.VKilled then
                self.VKilled = true
                local t = D.Tier(self.BlueprintID)
                Emit(self, 0, 'destruction_t'..t..'_flash')
                Emit(self, 0, 'destruction_t'..t..'_debris')
                Emit(self, 0, 'damage_major')
                if t > 1 then Emit(self, 0, 'destruction_bio_cloud') end
            end
            Base.OnKilled(self, instigator, type, overkill)
        end,

        -- Biomasse: wer tötet, frisst mit
        OnKilledUnit = function(self, victim)
            Base.OnKilledUnit(self, victim)
            if Alive(self) and victim and not EntityCategoryContains(STRUCTURE, self) then
                local bp = __blueprints[victim.BlueprintID]
                if bp.Defense.MaxHealth then
                    self:AdjustHealth(self, math.min(bp.Defense.MaxHealth * 0.12, self:GetMaxHealth() * 0.2))
                    Emit(self, 0, 'construction_repair_burst')
                end
            end
        end,
    }
    if opt.Tier > 2 and opt.Mobile then
        -- Adaptiver Panzer: wiederholter Schaden durch denselben Einheitentyp wird bis zu 25 % abgeschwächt
        spec.OnDamage = function(self, instigator, amount, vector, damageType)
            local from = instigator and instigator.BlueprintID
            if from and amount > 0 then
                local A = self.VAdapt
                if not A then A = {}; self.VAdapt = A end
                local a = A[from] or 0
                A[from] = math.min(0.25, a + amount / self:GetMaxHealth() * 0.5)
                amount = amount * (1 - a)
            end
            Base.OnDamage(self, instigator, amount, vector, damageType)
        end
    end
    if opt.Walk then
        spec.OnMotionHorzEventChange = function(self, new, old)
            Base.OnMotionHorzEventChange(self, new, old)
            if self.Dead then return end
            if old == 'Stopped' then
                if not self.VWalker then self.VWalker = CreateAnimator(self, true) end
                local d = __blueprints[self.BlueprintID].Display
                self.VWalker:PlayAnim(d.VorathMotion, true):SetRate(d.VorathRate)
            elseif new == 'Stopped' and self.VWalker then
                self.VWalker:Destroy()
                self.VWalker = nil
            end
        end
    end
    if opt.Morph then
        local M = opt.Morph
        spec.OnScriptBitSet = function(self, bit)
            if bit ~= 7 then return Base.OnScriptBitSet(self, bit) end
            if not self.VMorph and self:GetFractionComplete() == 1 then self.VMorph = self:ForkThread(MorphThread, M) end
        end
        spec.OnScriptBitClear = function(self, bit)
            if bit ~= 7 then return Base.OnScriptBitClear(self, bit) end
            ForkThread(MorphStop, self)
        end
    end
    if opt.Builder then
        -- Nervenfäden statt Bauroboter oder Laser
        Bauarm.Install(Base, spec, opt, BuildFx)
    end
    if Base.Weapons then
        spec.Weapons = {}
        for label, w in Base.Weapons do spec.Weapons[label] = Weapon(w) end
    end
    if opt.Commander then
        -- Technologiestufen auch für VORATH sperren, bis sie freigeschaltet sind
        spec.OnCreate = function(self)
            Base.OnCreate(self)
            self:AddBuildRestriction(COMMANDERTIERS)
        end
        -- Die Vorlage erwartet beim Bauende ihre Bauprojektile; ohne sie bliebe die Hauptwaffe abgeschaltet
        spec.OnStopBuild = function(self, target)
            local none = not self.BuildProjectile
            if none then self.BuildProjectile = {} end
            Base.OnStopBuild(self, target)
            if none then self.BuildProjectile = nil end
        end
        -- Ankunft: schlüpft aus einer Sporenwolke (die Vorlage würde kurz ihr eigenes Modell zeigen)
        spec.WarpInEffectThread = function(self)
            self:PlayUnitSound('CommanderArrival')
            for i = 1, 4 do
                Emit(self, 0, 'destruction_bio_cloud')
                Emit(self, 0, 'construction_factory')
                WaitTicks(5)
            end
            self:ShowBone(0, true)
            self:SetUnSelectable(false)
            self:SetBusy(false)
            self:SetBlockCommandQueue(false)
            Emit(self, 0, 'construction_hatch')
            Emit(self, 0, 'destruction_t3_flash')
        end
        spec.CreateEnhancement = function(self, enh)
            Base.CreateEnhancement(self, enh)
            if RESETS[enh] then self:AddBuildRestriction(COMMANDERTIERS) end
        end
    end
    for k, v in opt.Extra or {} do spec[k] = v end
    return Class(Base)(spec)
end
