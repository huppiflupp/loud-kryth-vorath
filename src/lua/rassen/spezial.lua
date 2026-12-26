-- Spezialeinheiten der eigenen Rassen: je Kennung eine Mechanik, gestartet aus Make() der Rasse.
local ApplyBuff = import('/lua/sim/Buff.lua').ApplyBuff
local Entity = import('/lua/sim/Entity.lua').Entity
local GetUnitsAroundPoint = moho.aibrain_methods.GetUnitsAroundPoint
local KE, TE, VE = '/effects/emitters/kryth_' , nil, '/effects/emitters/vorath_'

local MOBILE = categories.MOBILE - categories.UNTARGETABLE - categories.SATELLITE
local GROUND = categories.ALLUNITS - categories.AIR - categories.WALL - categories.UNTARGETABLE
local HEALABLE = categories.ALLUNITS - categories.WALL - categories.UNTARGETABLE
local PREY = categories.MOBILE * categories.LAND - categories.UNTARGETABLE
local HEAVY = categories.EXPERIMENTAL + categories.COMMAND
local TROOPS = categories.MOBILE * categories.LAND - categories.EXPERIMENTAL - categories.UNTARGETABLE
local FLOATING = categories.HOVER + categories.AMPHIBIOUS

-- math.sqrt: die Engine quadriert den Tempofaktor (gemessen mit test/tempo); in der Klammer steht das Tempo, das bleibt
BuffBlueprint { Name = 'KrythStasis', DisplayName = 'KrythStasis', BuffType = 'KRYTHSTASIS', Stacks = 'REPLACE', Duration = 2,
    Affects = { MoveMult = { Add = 0, Mult = math.sqrt(0.5) } } }
BuffBlueprint { Name = 'KrythStasisHeavy', DisplayName = 'KrythStasisHeavy', BuffType = 'KRYTHSTASIS', Stacks = 'REPLACE', Duration = 2,
    Affects = { MoveMult = { Add = 0, Mult = math.sqrt(0.75) } } }
local function Alive(u) return u and not u.Dead and not u:BeenDestroyed() end
local function Done(u) return Alive(u) and u:GetFractionComplete() == 1 end
local function Around(self, cat, pos, r, who) return GetUnitsAroundPoint(self:GetAIBrain(), cat, pos, r, who) or {} end
local function Emit(u, army, name) CreateEmitterAtBone(u, 0, army, name..'_emit.bp') end
-- in Betrieb: eingeschaltet und Strom vorhanden
local function Powered(self) return self.MaintenanceConsumption and self:GetAIBrain():GetEconomyStored('ENERGY') > 1 end
local function Cut(beam, ticks) WaitTicks(ticks) beam:Destroy() end

---------------------------------------------------------------- Vorath: Flächenregenerator
-- heilt alle eigenen und verbündeten Einheiten im Umkreis; mehrere Quellen stapeln sich nicht
local function Regenerate(self, radius, share, cap)
    while Alive(self) do
        WaitTicks(20)
        if Alive(self) and Powered(self) and not self:IsUnitState('Attached') then
            local now = GetGameTick()
            Emit(self, self.Army, VE..'shield_idle')
            for _, u in Around(self, HEALABLE, self:GetPosition(), radius, 'Ally') do
                if Done(u) and (u.SHeal or 0) <= now and u:GetHealth() < u:GetMaxHealth() then
                    u.SHeal = now + 18
                    u:AdjustHealth(self, math.min(u:GetMaxHealth() * share, cap))
                    Emit(u, self.Army, VE..'construction_repair_burst')
                end
            end
        end
    end
end

---------------------------------------------------------------- Vorath: Parasitenblüte
-- merkt sich Landeinheiten in der Nähe; wer dort fällt, wird zu eigener Brut
local function Parasite(self, radius, brood, max)
    local seen, kids, brain = {}, {}, self:GetAIBrain()
    while Alive(self) do
        WaitTicks(5)
        if not Alive(self) then return end
        local born = {}
        for u, s in seen do
            if u.Dead and not u.SBloom then u.SBloom = true; table.insert(born, s) end
            if u.Dead or u:BeenDestroyed() then seen[u] = nil end
        end
        local n = 0
        for i, k in kids do if Alive(k) then n = n + 1 else kids[i] = nil end end
        if Powered(self) then
            for _, s in born do
                for i = 1, s[3] do
                    if n < max and GetArmyUnitCostTotal(self.Army) + 1 < GetArmyUnitCap(self.Army) then
                        local x, z = s[1] + Random() * 3 - 1.5, s[2] + Random() * 3 - 1.5
                        local u = CreateUnitHPR(brood, self.Army, x, GetTerrainHeight(x, z), z, 0, Random() * 6.28, 0)
                        if u then
                            n = n + 1
                            table.insert(kids, u)
                            u.SBloom = true     -- Brut wird nicht noch einmal zu Brut
                            Emit(u, self.Army, VE..'construction_hatch')
                            Emit(u, self.Army, VE..'destruction_bio_cloud')
                        end
                    end
                end
            end
        end
        local here = {}
        for _, who in { 'Enemy', 'Ally' } do
            for _, u in Around(self, PREY, self:GetPosition(), radius, who) do
                if Done(u) and not u.SBloom then
                    local p, k = u:GetPosition(), 1
                    if EntityCategoryContains(categories.EXPERIMENTAL, u) then k = 6 elseif EntityCategoryContains(categories.TECH3, u) then k = 2 end
                    seen[u], here[u] = { p[1], p[3], k }, true
                end
            end
        end
        for u, _ in seen do if not here[u] and not u.Dead then seen[u] = nil end end    -- lebend hinausgelaufen
    end
end

---------------------------------------------------------------- Kryth: Stasisfeld
local function Stasis(self, radius)
    local t = 0
    while Alive(self) do
        if Powered(self) then
            t = t + 1
            if math.mod(t, 2) == 0 then Emit(self, self.Army, KE..'hit_frostfield') end
            for _, u in Around(self, MOBILE, self:GetPosition(), radius, 'Enemy') do
                if Done(u) then
                    ApplyBuff(u, EntityCategoryContains(HEAVY, u) and 'KrythStasisHeavy' or 'KrythStasis')
                    if math.mod(t, 3) == 0 then Emit(u, self.Army, KE..'hit_frost') end
                end
            end
        end
        WaitTicks(10)
    end
end

---------------------------------------------------------------- Kryth: Spiegelfeld
-- fängt feindliche Geschosse ab und schickt den Schaden zum Schützen zurück, solange Ladung da ist
local function Return(owner, shooter, amount)
    WaitTicks(4)
    if not Alive(owner) or not Alive(shooter) then return end
    local beam = AttachBeamEntityToEntity(owner, -1, shooter, -1, owner.Army, KE..'arc_beam_emit.bp')
    Emit(shooter, owner.Army, KE..'hit_arc')
    Damage(owner, owner:GetPosition(), shooter, amount, 'Normal')
    WaitTicks(3)
    beam:Destroy()
end
local function Vanish(p) if not p:BeenDestroyed() then p:Destroy() end end

MirrorField = Class(Entity) {
    OnCreate = function(self, spec)
        Entity.OnCreate(self, spec)
        self.Owner, self.Army = spec.Owner, spec.Owner.Army
        self:SetCollisionShape('Sphere', 0, 0, 0, spec.Radius)
        self:SetDrawScale(spec.Radius)
        self:AttachTo(spec.Owner, -1)
    end,

    OnCollisionCheck = function(self, other)
        local o = self.Owner
        if not other or other.SMirror or not IsProjectile(other) or not Alive(o) or not o.SCharge or not IsEnemy(self.Army, other:GetArmy()) then return false end
        if EntityCategoryContains(categories.STRATEGIC, other) then return false end
        local amount = other.DamageData and other.DamageData.DamageAmount or 0
        if amount <= 0 or amount > o.SCharge or not Powered(o) then return false end
        other.SMirror = true
        o.SCharge = o.SCharge - amount
        CreateEmitterAtEntity(other, self.Army, KE..'facet_emit.bp')
        local shooter = other:GetLauncher()
        ForkThread(Vanish, other)
        if shooter and Alive(shooter) then ForkThread(Return, o, shooter, amount * 0.6) end
        return false
    end,
}
local function Mirror(self, radius, max, regen)
    self.SCharge = max
    self.Trash:Add(MirrorField { Owner = self, Radius = radius })
    while Alive(self) do
        WaitTicks(10)
        if Alive(self) and Powered(self) then
            self.SCharge = math.min(max, self.SCharge + regen)
            self:SetShieldRatio(self.SCharge / max)
        end
    end
end

---------------------------------------------------------------- Kryth: Resonanznetz
local Pylons = {}
local function Web(self, reach, damage)
    local army, links, t = self.Army, {}, 0
    Pylons[army] = Pylons[army] or {}
    table.insert(Pylons[army], self)
    local bone = 'K_Netz'
    while Alive(self) do
        if math.mod(t, 4) == 0 then
            -- die drei nächsten Pfeiler; jede Verbindung führt nur der Pfeiler, der sie zuerst knüpft
            local p, near, on = self:GetPosition(), {}, Powered(self)
            for i, o in Pylons[army] do
                if not Alive(o) then Pylons[army][i] = nil
                elseif on and o ~= self and Powered(o) and not (o.SLinks and o.SLinks[self]) then
                    local d = VDist3(p, o:GetPosition())
                    if d <= reach then table.insert(near, { o, d }) end
                end
            end
            table.sort(near, function(a, b) return a[2] < b[2] end)
            local keep = {}
            for i = 1, math.min(3, table.getn(near)) do keep[near[i][1]] = true end
            for o, b in links do if not keep[o] then b:Destroy(); links[o] = nil end end
            for o, _ in keep do
                if not links[o] then
                    links[o] = AttachBeamEntityToEntity(self, bone, o, bone, army, KE..'beam_web_emit.bp')
                    self.Trash:Add(links[o])
                end
            end
            self.SLinks = links
        end
        t = t + 1
        for o, _ in links do
            if Alive(o) then
                local a, b = self:GetPosition(), o:GetPosition()
                local dx, dz = b[1] - a[1], b[3] - a[3]
                local len2 = math.max(dx * dx + dz * dz, 1)
                for _, u in Around(self, GROUND, { (a[1] + b[1]) / 2, a[2], (a[3] + b[3]) / 2 }, math.sqrt(len2) / 2 + 3, 'Enemy') do
                    if Alive(u) then
                        local q = u:GetPosition()
                        local f = math.max(0, math.min(1, ((q[1] - a[1]) * dx + (q[3] - a[3]) * dz) / len2))
                        if VDist2(q[1], q[3], a[1] + dx * f, a[3] + dz * f) < 1.8 then
                            Emit(u, army, KE..'hit_arc')
                            Damage(self, a, u, damage, 'Normal')
                        end
                    end
                end
            end
        end
        WaitTicks(5)
    end
end

---------------------------------------------------------------- Zuordnung
local Start = {
    vrb0224 = { Regenerate, 26, 0.024, 240 }, vrl0310 = { Regenerate, 20, 0.018, 240 }, vrb0322 = { Parasite, 24, 'vrl0101', 24 },
    xkb6202 = { Stasis, 24 }, xkb6302 = { Mirror, 13, 5000, 400 }, xkb6303 = { Web, 34, 110 },
}
function Begin(self)
    local s = Start[self.BlueprintID]
    if not s then return end
    self:SetMaintenanceConsumptionActive()
    if s[1] then self:ForkThread(s[1], s[2], s[3], s[4]) end
end
