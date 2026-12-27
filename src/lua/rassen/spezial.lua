-- Spezialeinheiten der eigenen Rassen: je Kennung eine Mechanik, gestartet aus Make() der Rasse.
local ApplyBuff = import('/lua/rassen/wirkung.lua').ApplyBuff
local Entity = import('/lua/sim/Entity.lua').Entity
local GetUnitsAroundPoint = moho.aibrain_methods.GetUnitsAroundPoint
local KE, TE, VE = '/effects/emitters/kryth_', '/effects/emitters/terraner_', '/effects/emitters/vorath_'

local MOBILE = categories.MOBILE - categories.UNTARGETABLE - categories.SATELLITE
local GROUND = categories.ALLUNITS - categories.AIR - categories.WALL - categories.UNTARGETABLE
local HEALABLE = categories.ALLUNITS - categories.WALL - categories.UNTARGETABLE
local PREY = categories.MOBILE * categories.LAND - categories.UNTARGETABLE
local HEAVY = categories.EXPERIMENTAL + categories.COMMAND
local TROOPS = categories.MOBILE * categories.LAND - categories.EXPERIMENTAL - categories.UNTARGETABLE
local FLOATING = categories.HOVER + categories.AMPHIBIOUS
local TERRAN = categories.TERRANER * categories.MOBILE

-- math.sqrt: die Engine quadriert den Tempofaktor (gemessen mit test/tempo); in der Klammer steht das Tempo, das bleibt
BuffBlueprint { Name = 'KrythStasis', DisplayName = 'KrythStasis', BuffType = 'KRYTHSTASIS', Stacks = 'REPLACE', Duration = 2,
    Affects = { MoveMult = { Add = 0, Mult = math.sqrt(0.5) } } }
BuffBlueprint { Name = 'KrythStasisHeavy', DisplayName = 'KrythStasisHeavy', BuffType = 'KRYTHSTASIS', Stacks = 'REPLACE', Duration = 2,
    Affects = { MoveMult = { Add = 0, Mult = math.sqrt(0.75) } } }
BuffBlueprint { Name = 'TerranerTractor', DisplayName = 'TerranerTractor', BuffType = 'TERRANERTRACTOR', Stacks = 'REPLACE', Duration = 2,
    Affects = { MoveMult = { Add = 0, Mult = math.sqrt(0.15) }, RateOfFire = { Add = 0, Mult = 1.4 } } }
BuffBlueprint { Name = 'TerranerTractorHeavy', DisplayName = 'TerranerTractorHeavy', BuffType = 'TERRANERTRACTOR', Stacks = 'REPLACE', Duration = 2,
    Affects = { MoveMult = { Add = 0, Mult = math.sqrt(0.45) }, RateOfFire = { Add = 0, Mult = 1.4 } } }

local function Alive(u) return u and not u.Dead and not u:BeenDestroyed() end
local function Done(u) return Alive(u) and u:GetFractionComplete() == 1 end
local function Around(self, cat, pos, r, who) return GetUnitsAroundPoint(self:GetAIBrain(), cat, pos, r, who) or {} end
local function Emit(u, army, name) CreateEmitterAtBone(u, 0, army, name..'_emit.bp') end
-- in Betrieb: eingeschaltet und Strom vorhanden
local function Powered(self) return self.MaintenanceConsumption and self:GetAIBrain():GetEconomyStored('ENERGY') > 1 end
-- Wirkungskreis sichtbar machen (tools/strahlen.py): Bodenbild in der Reichweite bei Gebäuden, mitlaufender Ring bei beweglichen Einheiten, dazu Funken.
-- Rückgabe: Pulse(an, welle), etwa alle zwei Sekunden aufrufen; die Reichweite muss dort in FELD stehen
local function Field(self, name, radius)
    local decal, sparks
    local still = EntityCategoryContains(categories.STRUCTURE, self)
    local function Off()
        if decal then decal:Destroy(); decal = nil end
        if sparks then sparks:Destroy(); sparks = nil end
    end
    -- Trash hält seine Einträge nur schwach: ohne eigenen Verweis an der Einheit räumt der Speicherbereiniger den Eintrag weg, und das Bodenbild bliebe nach der Zerstörung liegen
    self.SFelder = self.SFelder or {}
    local weg = { Destroy = Off }
    table.insert(self.SFelder, weg)
    self.Trash:Add(weg)
    return function(on, wave)
        if not on then Off() return end
        if still and not decal then
            decal = CreateDecal(self:GetPosition(), Random() * 6.28, '/textures/vorath/fx/feld_'..name..'.dds', '', 'Albedo', radius * 2 / 0.955, radius * 2 / 0.955, 420, 0, self.Army, 0)
        end
        if not sparks then sparks = CreateAttachedEmitter(self, 0, self.Army, VE..'funken_'..name..'_'..radius..'_emit.bp') end
        if not still then CreateAttachedEmitter(self, 0, self.Army, VE..'rand_'..name..'_'..radius..'_emit.bp') end
        if wave then CreateAttachedEmitter(self, 0, self.Army, VE..'welle_'..name..'_'..radius..'_emit.bp') end
    end
end

-- für ausbau_sim.lua (Einheiten aus Runde 2)
Werkzeug = { Alive = Alive, Done = Done, Around = Around, Emit = Emit, Powered = Powered, Field = Field }
local Neu
local function Mehr() Neu = Neu or import('/lua/rassen/ausbau_sim.lua') return Neu end

-- Einheiten als Tabellenschlüssel haben auf jedem Rechner eine andere Reihenfolge: vor jeder Wirkung auf das Spiel ordnen, sonst laufen Mehrspielerpartien auseinander
function Geordnet(t)
    local l = {}
    for schluessel, _ in t do table.insert(l, schluessel) end
    table.sort(l, function(a, b) return (tonumber(a.EntityID) or 0) < (tonumber(b.EntityID) or 0) end)
    return l
end

local function Cut(beam, ticks) WaitTicks(ticks) beam:Destroy() end

---------------------------------------------------------------- Vorath: Flächenregenerator
-- heilt alle eigenen und verbündeten Einheiten im Umkreis; mehrere Quellen stapeln sich nicht
local function Regenerate(self, radius, share, cap)
    local Pulse, t = Field(self, 'heilung', radius), 0
    while Alive(self) do
        WaitTicks(20)
        if not Alive(self) then return end
        local on = Powered(self) and not self:IsUnitState('Attached')
        t = t + 1
        Pulse(on, math.mod(t, 2) == 0)
        if on then
            local now = GetGameTick()
            Emit(self, self.Army, VE..'heilstoss')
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
    local Pulse, t = Field(self, 'parasit', radius), 0
    while Alive(self) do
        WaitTicks(5)
        if not Alive(self) then return end
        t = t + 1
        Pulse(Powered(self), math.mod(t, 10) == 0)
        local born = {}
        for _, u in Geordnet(seen) do
            local s = seen[u]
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
    local Pulse, t = Field(self, 'stasis', radius), 0
    while Alive(self) do
        Pulse(Powered(self), math.mod(t, 4) == 0)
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
            for _, o in Geordnet(links) do if not keep[o] then links[o]:Destroy(); links[o] = nil end end
            for _, o in Geordnet(keep) do
                if not links[o] then
                    links[o] = AttachBeamEntityToEntity(self, bone, o, bone, army, KE..'beam_web_emit.bp')
                    self.Trash:Add(links[o])
                end
            end
            self.SLinks = links
        end
        t = t + 1
        for _, o in Geordnet(links) do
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

---------------------------------------------------------------- Terraner: Traktorturm
local function Tractor(self, radius)
    local target, beam
    while Alive(self) do
        local on = Powered(self)
        if not on or not Alive(target) or VDist3(self:GetPosition(), target:GetPosition()) > radius + 4 then
            if beam then beam:Destroy(); beam = nil end
            target = nil
            if on then
                local best, now = 0, GetGameTick()
                for _, u in Around(self, MOBILE, self:GetPosition(), radius, 'Enemy') do
                    if Done(u) then
                        local v = u:GetMaxHealth()
                        if (u.STractor or 0) > now then v = v * 0.1 end    -- schon gehalten: lieber ein anderes Ziel
                        if v > best then best, target = v, u end
                    end
                end
                if target then
                    beam = AttachBeamEntityToEntity(self, 'T_Traktor', target, -1, self.Army, TE..'beam_tractor_emit.bp')
                    self.Trash:Add(beam)
                end
            end
        end
        if target then
            target.STractor = GetGameTick() + 15
            ApplyBuff(target, EntityCategoryContains(HEAVY, target) and 'TerranerTractorHeavy' or 'TerranerTractor')
            Emit(target, self.Army, TE..'schirm_prall')
        end
        WaitTicks(10)
    end
end

---------------------------------------------------------------- Terraner: HÜ-Projektor
-- umgibt Terraner in der Nähe mit einem zusätzlichen Schirm; Guard() wird aus OnDamage der Einheit gerufen
local function Project(self, radius)
    while Alive(self) do
        WaitTicks(20)
        if Alive(self) and Powered(self) and not self:IsUnitState('Attached') then
            local now = GetGameTick()
            for _, u in Around(self, TERRAN, self:GetPosition(), radius, 'Ally') do
                if u ~= self and Done(u) and (not u.SGuard or u.SGuard.Next <= now) then
                    local g = u.SGuard
                    if not g then g = { Now = 0, Flash = 0 }; u.SGuard = g end
                    if g.Now <= 0 then Emit(u, self.Army, TE..'schirm_hue') end
                    g.Max = math.min(u:GetMaxHealth() * 0.2 + 200, 3000)
                    g.Now, g.Until, g.Next = math.min(g.Max, g.Now + g.Max * 0.25), now + 150, now + 18
                end
            end
        end
    end
end
function Guard(self, amount)
    local g, now = self.SGuard, GetGameTick()
    if now > g.Until then g.Now = 0 end
    if g.Now <= 0 then return amount end
    local a = math.min(g.Now, amount)
    g.Now = g.Now - a
    if g.Now <= 0 then Emit(self, self.Army, TE..'bruch_hue') elseif now - g.Flash > 4 then g.Flash = now; Emit(self, self.Army, TE..'schirm_hue') end
    return amount - a
end

---------------------------------------------------------------- Terraner: Fiktivtransmitter
-- Teleportbefehl auf das Gebäude: versetzt die Truppen auf und um die Plattform ans Ziel
local function Say(self, text) FloatingEntityText(self.EntityID, text) end
local function Shift(self, location)
    local GATHER, REACH, LIMIT = 10, 320, 24
    local p, brain = self:GetPosition(), self:GetAIBrain()
    if VDist2(p[1], p[3], location[1], location[3]) > REACH then Say(self, 'Out of range ('..REACH..')') return end
    local group, mass = {}, 0
    for _, u in Around(self, TROOPS, p, GATHER, 'Ally') do
        if u.Army == self.Army and Done(u) and not u:IsUnitState('Attached') and table.getn(group) < LIMIT then
            table.insert(group, u)
            mass = mass + (__blueprints[u.BlueprintID].Economy.BuildCostMass or 100)
        end
    end
    if table.getn(group) == 0 then Say(self, 'No troops on the platform') return end
    if import('/lua/loudutilities.lua').TeleportLocationBlocked(self, location) then Say(self, 'Destination scrambled') return end
    self:PlayUnitSound('Activate')
    local fx = CreateAttachedEmitter(self, 'T_Tor', self.Army, TE..'ambient_tor_emit.bp')
    self.SEvent = CreateEconomyEvent(self, 2500 + mass * 4, 0, 6, function(unit, v) unit:SetWorkProgress(v) end)
    WaitFor(self.SEvent)
    fx:Destroy()
    if not Alive(self) then return end
    RemoveEconomyEvent(self, self.SEvent)
    self.SEvent = nil
    self:SetWorkProgress(0)
    Emit(self, self.Army, TE..'jump_in_b')
    local ring, slot, moved = 0, 0, 0
    for _, u in group do
        if Alive(u) and VDist3(p, u:GetPosition()) < GATHER + 8 then
            local x, z = location[1] + math.sin(slot * 1.0472 * 1 / math.max(ring, 1)) * ring * 3, location[3] + math.cos(slot * 1.0472 * 1 / math.max(ring, 1)) * ring * 3
            slot = slot + 1
            if slot >= math.max(ring * 6, 1) then ring, slot = ring + 1, 0 end
            local ground, surface = GetTerrainHeight(x, z), GetSurfaceHeight(x, z)
            if surface - ground < 0.1 or EntityCategoryContains(FLOATING, u) then
                CreateEmitterAtEntity(u, u.Army, TE..'jump_out_emit.bp')
                IssueClearCommands({ u })
                Warp(u, { x, surface, z }, u:GetOrientation())
                Emit(u, u.Army, TE..'jump_in_a')
                Emit(u, u.Army, TE..'jump_in_b')
                moved = moved + 1
            end
        end
    end
    Say(self, moved == 0 and 'No solid ground there' or 'Transition complete, recharging')
    for i = 1, 40 do
        WaitTicks(10)
        if not Alive(self) then return end
        self:SetWorkProgress(i / 40)
    end
    self:SetWorkProgress(0)
end
local function ShiftThread(self, location) Shift(self, location) self.SBusy = nil end
function Teleport(self, teleporter, location)
    if self.SBusy then Say(self, 'Recharging') return end
    self.SBusy = true
    self:ForkThread(ShiftThread, { location[1], location[2], location[3] })
end

---------------------------------------------------------------- Zuordnung
local Start = {
    vrb0224 = { Regenerate, 26, 0.024, 240 }, vrl0310 = { Regenerate, 20, 0.018, 240 }, vrb0322 = { Parasite, 24, 'vrl0101', 24 },
    thb0224 = { Regenerate, 26, 0.024, 240 }, thl0310 = { Regenerate, 20, 0.018, 240 }, thb0322 = { Parasite, 24, 'thl0101', 24 },   -- THYRAX
    xkb6202 = { Stasis, 24 }, xkb6302 = { Mirror, 13, 5000, 400 }, xkb6303 = { Web, 34, 110 },
    trb2023 = { Tractor, 34 }, trl3010 = { Project, 18 }, trb3019 = {},
}
-- Tarnfelder: Bild und Reichweiten je Rasse (tools/strahlen.py, FELD)
local VEIL = { vr = { 'tarnung', [28] = true, [48] = true }, th = { 'tarnung', [28] = true, [48] = true }, xk = { 'tarnung_xk', [24] = true }, tr = { 'tarnung_tr', [20] = true, [24] = true } }
local function Veil(self, name, radius)
    local Pulse, t = Field(self, name, radius), 0
    while Alive(self) do
        t = t + 1
        Pulse(self:IsIntelEnabled('RadarStealthField') and not self:IsUnitState('Attached'), math.mod(t, 3) == 0)
        WaitTicks(20)
    end
end

function Begin(self)
    local V, I = VEIL[string.sub(self.BlueprintID, 1, 2)], __blueprints[self.BlueprintID].Intel
    local q = I and I.RadarStealthFieldRadius
    if V and q and q > 0 then
        if V[q] then self:ForkThread(Veil, V[1], q) else WARN('RASSEN Tarnfeld ohne Bild: '..self.BlueprintID..' '..q) end
    end
    local s = Start[self.BlueprintID] or Mehr().Start[self.BlueprintID]
    if not s then return end
    self:SetMaintenanceConsumptionActive()
    if s[1] then self:ForkThread(s[1], s[2], s[3], s[4], s[5]) end
end
-- beim Tod einer fertigen Einheit, aus OnKilled der Rasse
function Fall(self)
    local f = Mehr().Tod[self.BlueprintID]
    if f then f(self) end
end
-- Tauchgang des Wühlers (Teleportbefehl)
function Tunnel(self, teleporter, location) Mehr().Tunnel(self, location) end
