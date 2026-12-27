-- Mechanik der Einheiten aus Runde 2. Start[id] = { Funktion, a, b, c } läuft ab Fertigstellung, Tod[id](self) beim Tod.
local W = import('/lua/rassen/spezial.lua').Werkzeug
local Alive, Done, Around, Emit, Powered, Field = W.Alive, W.Done, W.Around, W.Emit, W.Powered, W.Field
local Geordnet = import('/lua/rassen/spezial.lua').Geordnet
local ApplyBuff = import('/lua/rassen/wirkung.lua').ApplyBuff
local Entity = import('/lua/sim/Entity.lua').Entity
local KE, VE = '/effects/emitters/kryth_', '/effects/emitters/vorath_'
local TE = '/effects/emitters/terraner_'   -- TERRANER

local GROUND = categories.ALLUNITS - categories.AIR - categories.WALL - categories.UNTARGETABLE
local STRATEGIC = categories.STRATEGIC
local ARTILLERY = categories.ARTILLERY * categories.STRUCTURE
local DOMES = categories.SHIELD * categories.STRUCTURE

-- ===== TERRANER: Artillerieschild =====
-- Bogengeschosse erkennt der Schild an der Waffe, die sie verschießt: Die Kategorien der Geschosse sind lückenhaft.
local Arc
local ARCS = categories.INDIRECTFIRE + categories.ARTILLERY + categories.TACTICAL
local function Arcs()
    if Arc then return Arc end
    Arc = {}
    for _, bp in __blueprints do
        if type(bp) == 'table' and bp.Weapon and bp.Physics and bp.Physics.MotionType ~= 'RULEUMT_Air' then
            for _, w in bp.Weapon do
                local p = w.ProjectileId
                if type(p) == 'string' and p ~= '' and w.WeaponCategory ~= 'Death' then
                    if w.RangeCategory == 'UWRC_IndirectFire' or w.BallisticArc == 'RULEUBA_HighArc' or w.WeaponCategory == 'Artillery' or w.WeaponCategory == 'Missile' then Arc[string.lower(p)] = true end
                end
            end
        end
    end
    return Arc
end
Screen = Class(Entity) {
    OnCreate = function(self, spec)
        Entity.OnCreate(self, spec)
        self.Owner, self.Army = spec.Owner, spec.Owner.Army
        self:SetCollisionShape('Sphere', 0, 0, 0, spec.Radius)
        self:SetDrawScale(spec.Radius)
        self:AttachTo(spec.Owner, -1)
    end,
    OnCollisionCheck = function(self, other)
        local o = self.Owner
        if not other or other.SScreen or not IsProjectile(other) or not Alive(o) or not o.SCharge or o.SCharge <= 0 or not IsEnemy(self.Army, other:GetArmy()) then return false end
        local amount = other.DamageData and other.DamageData.DamageAmount or 0
        if amount <= 0 or EntityCategoryContains(STRATEGIC, other) then return false end
        if not Arcs()[string.lower(other:GetBlueprint().BlueprintId or '')] and not EntityCategoryContains(ARCS, other) then return false end
        if not Powered(o) then return false end
        other.SScreen = true
        o.SCharge, o.SStopped = o.SCharge - amount, (o.SStopped or 0) + 1
        CreateEmitterAtEntity(other, self.Army, TE..'schirm_hue_emit.bp')
        CreateEmitterAtEntity(other, self.Army, TE..'bruch_prall_emit.bp')
        if o.SCharge <= 0 then
            o.SCharge, o.SBroken = 0, GetGameTick() + 250
            Emit(o, self.Army, TE..'bruch_hue')
        end
        ForkThread(function() if not other:BeenDestroyed() then other:Destroy() end end)
        return false
    end,
}
local function Ballistic(self, radius, max, regen)
    self.SCharge, self.SBroken = max, 0
    -- innere Schalen fangen, was innerhalb der äußeren abgeschossen wird
    for _, f in { 1, 0.66, 0.36 } do self.Trash:Add(Screen { Owner = self, Radius = radius * f }) end
    local Pulse, t = Field(self, 'bogen', radius), 0
    while Alive(self) do
        t = t + 1
        local on = Powered(self) and not self:IsUnitState('Attached')
        if on and GetGameTick() > self.SBroken then self.SCharge = math.min(max, math.max(self.SCharge, 0) + regen * 2) end
        self:SetShieldRatio(self.SCharge / max)
        Pulse(on and self.SCharge > 0, math.mod(t, 3) == 0)
        WaitTicks(20)
    end
end

-- ===== SPEICHER: Superenergiespeicher =====
BuffBlueprint { Name = 'RasseSpeicherSchild', DisplayName = 'RasseSpeicherSchild', BuffType = 'RASSESPEICHERSCHILD', Stacks = 'REPLACE', Duration = 5, Affects = { ShieldRegeneration = { Add = 0, Mult = 1.4 } } }
BuffBlueprint { Name = 'RasseSpeicherRohr', DisplayName = 'RasseSpeicherRohr', BuffType = 'RASSESPEICHERROHR', Stacks = 'REPLACE', Duration = 5, Affects = { RateOfFire = { Add = 0, Mult = 0.87 } } }
local function Vault(self, radius)
    local Pulse, t = Field(self, 'speicher', radius), 0
    while Alive(self) do
        t = t + 1
        local on = self:GetAIBrain():GetEconomyStoredRatio('ENERGY') > 0.05
        Pulse(on, math.mod(t, 3) == 0)
        if on and math.mod(t, 2) == 1 then
            local p = self:GetPosition()
            for _, u in Around(self, DOMES, p, radius, 'Ally') do if Done(u) and u.MyShield then ApplyBuff(u, 'RasseSpeicherSchild') end end
            for _, u in Around(self, ARTILLERY, p, radius, 'Ally') do if Done(u) then ApplyBuff(u, 'RasseSpeicherRohr') end end
        end
        WaitTicks(20)
    end
end
local function Blast(self)
    local p, army, id = self:GetPosition(), self.Army, self.BlueprintID
    local full = math.min(1, self:GetAIBrain():GetEconomyStored('ENERGY') / (__blueprints[id].Economy.StorageEnergy or 1))
    local r, d = 14 + 20 * full, 2500 + 15000 * full
    self.SBlast = { r, d }
    ForkThread(function()
        for i = 1, 4 do     -- Druckwelle: außen später und schwächer
            DamageRing(self, p, math.max(0.1, r * (i - 1) / 4), r * i / 4, d * (1.25 - i * 0.25), 'Normal', true)
            WaitTicks(2)
        end
    end)
    local fx = { '/effects/emitters/destruction_explosion_concussion_ring_03_emit.bp', '/effects/emitters/explosion_fire_sparks_02_emit.bp' }
    for _, e in fx do CreateEmitterAtEntity(self, army, e):ScaleEmitter(2 + 5 * full) end
    CreateLightParticle(self, -1, army, r * 2, 16, 'glow_03', 'ramp_flare_02')
    self:ShakeCamera(r * 2, 3 * full + 0.5, 0, 1.5)
    CreateDecal(p, Random() * 6.28, 'nuke_scorch_001_albedo', '', 'Albedo', r * 1.6, r * 1.6, 500, 120, army)
end

-- ===== WERKZEUG für Waffen =====
local AIRBORNE = categories.AIR * categories.MOBILE - categories.UNTARGETABLE - categories.SATELLITE
local WALKERS = categories.MOBILE * categories.LAND - categories.UNTARGETABLE
local SHIPS = categories.MOBILE * categories.NAVAL - categories.UNTARGETABLE
local BIG = categories.EXPERIMENTAL + categories.COMMAND
local function Buffer(name, secs, affects) BuffBlueprint { Name = name, DisplayName = name, BuffType = string.upper(name), Stacks = 'REPLACE', Duration = secs, Affects = affects } end
-- Tempo: die Engine quadriert den Faktor, daher die Wurzel
local function Speed(v) return { Add = 0, Mult = math.sqrt(v) } end
local function Factor(v) return { Add = 0, Mult = v } end
local function Label(self, label, f) for i = 1, self:GetWeaponCount() do local w = self:GetWeapon(i) if w:GetBlueprint().Label == label then f(w) end end end
-- shot(self, waffe) nach jedem Schuss, hit(self, geschoss, art, ziel, ort) beim ersten Einschlag, load(self, geschoss) beim Abschuss
local function Hook(self, label, shot, hit, load)
    Label(self, label, function(w)
        if shot then
            local fired = w.OnWeaponFired
            w.OnWeaponFired = function(x, t) fired(x, t) if Alive(self) then shot(self, x) end end
        end
        if hit or load then
            local make = w.CreateProjectileForWeapon
            w.CreateProjectileForWeapon = function(x, muzzle)
                local p = make(x, muzzle)
                if p and not p:BeenDestroyed() then
                    if load then load(self, p) end
                    if hit then
                        local impact = p.OnImpact
                        p.OnImpact = function(q, kind, target)
                            if not q.SHit and Alive(self) then q.SHit = true; hit(self, q, kind, target, q:GetPosition()) end
                            impact(q, kind, target)
                        end
                    end
                end
                return p
            end
        end
    end)
end
local function Flash(a, b, name, ticks) ForkThread(function() local beam = AttachBeamEntityToEntity(a, -1, b, -1, a.Army, name..'_emit.bp') WaitTicks(ticks) beam:Destroy() end) end
local function Burst(self, p, names, scale) for _, n in names do CreateEmitterAtPoint(self, p, self.Army, n) end end
-- trifft bis zu n weitere Feinde rund um das Ziel
local function Refract(self, target, cat, radius, n, amount, beam)
    if not Alive(target) or not IsUnit(target) then return end
    for _, u in Around(self, cat, target:GetPosition(), radius, 'Enemy') do
        if n > 0 and u ~= target and Done(u) then
            n = n - 1
            Flash(target, u, beam, 4)
            Emit(u, self.Army, KE..'hit_arc')
            Damage(self, target:GetPosition(), u, amount, 'Normal')
        end
    end
end
function CreateEmitterAtPoint(self, p, army, name)
    local e = Entity({ Owner = self })
    e.Army = army
    Warp(e, p)
    CreateEmitterAtEntity(e, army, name..'_emit.bp')
    ForkThread(function() WaitTicks(3) e:Destroy() end)
end
-- Hemmfeld um eine bewegliche Einheit
local function Drag(self, cat, radius, buff, field, fx)
    local Pulse, t = Field(self, field, radius), 0
    while Alive(self) do
        t = t + 1
        Pulse(not self:IsUnitState('Attached'), math.mod(t, 3) == 0)
        for _, u in Around(self, cat, self:GetPosition(), radius, 'Enemy') do if Done(u) then ApplyBuff(u, buff) if math.mod(t, 2) == 0 then Emit(u, self.Army, fx) end end end
        WaitTicks(20)
    end
end

-- ===== KRYTH: Stellungen und Experimentals =====
Buffer('KrythFrost1', 2, { MoveMult = Speed(0.75) }) Buffer('KrythFrost2', 2, { MoveMult = Speed(0.5) }) Buffer('KrythFrost3', 2, { MoveMult = Speed(0.3), RateOfFire = Factor(1.35) })
Buffer('KrythWake', 3, { MoveMult = Speed(0.6) })
-- Prismenrelais: Wer selbst kein Ziel hat, schickt seinen Strahl über höchstens drei Relais zu einem, das eines hat
local Relays = {}
local function Prey(self) local w = self:GetWeapon(1) local t = w and w:GetCurrentTarget() if t and IsBlip(t) then t = t:GetSource() end if t and Alive(t) and IsUnit(t) then return t end end
local function Relay(self, reach, jumps, amount)
    local army, next_ = self.Army, 0
    Relays[army] = Relays[army] or {}
    table.insert(Relays[army], self)
    while Alive(self) do
        WaitTicks(5)
        if not Alive(self) then return end
        if GetGameTick() >= next_ and not Prey(self) and self:GetAIBrain():GetEconomyStored('ENERGY') > 100 then
            local front, seen, path = { { self } }, { [self] = true }, nil
            for j = 1, jumps do
                local new = {}
                for _, way in front do
                    local p = way[table.getn(way)]:GetPosition()
                    for k, o in Relays[army] do
                        if not Alive(o) then Relays[army][k] = nil
                        elseif not path and not seen[o] and VDist3(p, o:GetPosition()) <= reach then
                            seen[o] = true
                            local w = table.copy(way)
                            table.insert(w, o)
                            table.insert(new, w)
                            if Prey(o) then path = w end
                        end
                    end
                end
                if path then break end
                front = new
            end
            if path then
                local n = table.getn(path)
                local target = Prey(path[n])
                for i = 1, n - 1 do Flash(path[i], path[i + 1], KE..'beam_lance', 5) end
                Flash(path[n], target, KE..'beam_lance', 5)
                Emit(target, army, KE..'impact_beam_a')
                self.SRelayed = (self.SRelayed or 0) + 1
                self.SJumps = n - 1
                Damage(self, path[n]:GetPosition(), target, amount * (1 + 0.15 * (n - 1)), 'Normal')
                next_ = GetGameTick() + 30
            end
        end
    end
end
-- Frostlanze: je länger auf demselben Ziel, desto stärker
local function Lance(self)
    local target, stack, last = nil, 0, 0
    self.SBeam = function(_, kind, u, amount)
        local now = GetGameTick()
        if kind == 'Shield' or not IsUnit(u) or not Alive(u) or now - last < 4 then return end
        if u ~= target or now - last > 60 then target, stack = u, 0 end
        stack, last = math.min(stack + 1, 40), now
        self.SFrost = stack
        Damage(self, self:GetPosition(), u, 150 * (1 + stack * 0.15), 'Normal')
        local k = 1
        if stack > 24 then k = 3 elseif stack > 10 then k = 2 end
        ApplyBuff(u, 'KrythFrost'..k)
        Emit(u, self.Army, KE..'hit_frost')
        if k == 3 and math.mod(stack, 4) == 0 then Emit(u, self.Army, KE..'hit_frostfield') end
    end
end
-- Splitterminen: wachsen rund um das Gebäude nach
local function Mines(self, radius, max, wait)
    local Pulse, t, mines, count, grow = Field(self, 'minen', radius), 0, {}, 0, 0
    local slots, p = {}, self:GetPosition()
    for i = 1, max do
        local a, r = i * 2.4, radius * (0.35 + 0.6 * math.mod(i * 0.618, 1))
        local x, z = p[1] + math.sin(a) * r, p[3] + math.cos(a) * r
        if GetSurfaceHeight(x, z) - GetTerrainHeight(x, z) < 0.1 then table.insert(slots, { x, GetTerrainHeight(x, z) + 0.15, z }) end
    end
    while Alive(self) do
        t = t + 1
        local on = Powered(self)
        if math.mod(t, 5) == 1 then Pulse(on, math.mod(t, 15) == 1) end
        if on then grow = grow + 4 end
        if grow >= wait then
            for i, s in slots do
                if not mines[i] then
                    local e = Entity({ Owner = self })
                    Warp(e, s)
                    e:SetMesh('/units/xkb2212/mine_mesh')
                    e:SetDrawScale(0.8)
                    e:SetVizToAllies('Intel') e:SetVizToEnemies('Never') e:SetVizToNeutrals('Never')
                    self.Trash:Add(e)
                    mines[i], grow = e, 0
                    CreateEmitterAtEntity(e, self.Army, KE..'grow_emit.bp')
                    break
                end
            end
        end
        local foes = Around(self, WALKERS, p, radius + 3, 'Enemy')
        for i, e in mines do
            local s, hit = slots[i], false
            for _, u in foes do if Alive(u) then local q = u:GetPosition() if VDist2(q[1], q[3], s[1], s[3]) < 2.4 then hit = true break end end end
            if hit then
                self.SMines = (self.SMines or 0) + 1
                Burst(self, s, { KE..'impact_cryo_a', KE..'burst_resonance_a', KE..'burst_resonance_b' })
                DamageArea(self, s, 3.5, 900, 'Normal', false)
                for _, u in foes do if Alive(u) then local q = u:GetPosition() if VDist2(q[1], q[3], s[1], s[3]) < 4.5 then ApplyBuff(u, 'KrythFrost2') end end end
                e:Destroy()
                mines[i] = nil
            end
        end
        WaitTicks(4)
    end
end
local function Faults(self)
    Hook(self, 'MainGun', nil, function(_, p, kind, target, at)
        local d, a = p.DamageData and p.DamageData.DamageAmount or 6000, Random() * 6.28
        ForkThread(function()
            for i = 1, 5 do
                WaitTicks(3)
                local x, z = at[1] + math.sin(a + i * 1.2566) * 10, at[3] + math.cos(a + i * 1.2566) * 10
                if self:BeenDestroyed() then return end
                Burst(self, { x, GetSurfaceHeight(x, z) + 0.5, z }, { KE..'impact_void_heavy_a', KE..'burst_void_a', KE..'burst_void_b' })
                DamageArea(self, { x, GetSurfaceHeight(x, z), z }, 6, d * 0.35, 'Normal', false)
            end
        end)
    end)
end
local function Citadel(self)
    local last = 0
    self.SBeam = function(_, kind, u, amount)
        local now = GetGameTick()
        if now - last < 4 or not IsUnit(u) then return end
        last = now
        Refract(self, u, GROUND, 13, 4, 420, KE..'beam_lance')
    end
end
local function Sovereign(self)
    Hook(self, 'Turret', nil, function(_, p, kind, target) if target and IsUnit(target) then Refract(self, target, SHIPS, 22, 3, (p.DamageData and p.DamageData.DamageAmount or 500) * 0.4, KE..'arc_beam') end end)
    Drag(self, SHIPS, 30, 'KrythWake', 'frost', KE..'hit_frost')
end
local function Aurora(self)
    Hook(self, 'AutoCannon1', nil, function(_, p, kind, target, at)
        for _, u in Around(self, AIRBORNE, at, 7, 'Enemy') do if Alive(u) then ApplyBuff(u, 'KrythFrost2') Emit(u, self.Army, KE..'hit_frost') end end
    end)
    Drag(self, AIRBORNE, 34, 'KrythWake', 'frost', KE..'hit_frost')
end

-- ===== TERRANER: Stellungen und Experimentals =====
Buffer('TerranerDruck', 5, { MoveMult = Speed(0.55), RateOfFire = Factor(1.4) })
Buffer('TerranerStoerung', 3, { MaxRadius = Factor(0.8) })
Buffer('TerranerStellung', -1, { MaxRadius = Factor(1.3), RateOfFire = Factor(0.8) })
-- Schienengeschoss: alles auf der Schusslinie wird getroffen
local function Rail(self, label, reach, amount)
    Hook(self, label, function(_, w)
        local muzzle = w:GetBlueprint().TurretBoneMuzzle
        local a, target, b = self:GetPosition(muzzle), w:GetCurrentTarget(), w:GetCurrentTargetPos()
        if target and IsBlip(target) then target = target:GetSource() end
        if not b and target then b = target:GetPosition() end
        if not b then return end
        -- schnelle Geschosse fliegen manchmal durch ihr Ziel hindurch: dann trifft es nachträglich die Schusslinie; ein Schild hält sie auf
        local mark, gun = { target }, w:GetBlueprint()
        local reach = math.max(reach, (gun.MaxRadius or 0) + 2)     -- Mods des Nutzers strecken Reichweiten
        self.SMark = mark
        if target and IsUnit(target) then
            ForkThread(function()
                WaitTicks(4 + math.floor(math.sqrt((b[1] - a[1]) * (b[1] - a[1]) + (b[3] - a[3]) * (b[3] - a[3])) / (gun.MuzzleVelocity or 60) * 10))
                if not mark.hit and Alive(target) and Alive(self) then Emit(target, self.Army, TE..'hit_ion') Damage(self, a, target, gun.Damage, 'Normal') end
            end)
        end
        local dx, dy, dz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
        local len = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
        dx, dy, dz = dx / len, dy / len, dz / len
        local tail = Entity({ Owner = self })
        Warp(tail, { a[1] + dx * reach, a[2] + math.max(dy, -0.05) * reach, a[3] + dz * reach })
        ForkThread(function()
            local beam = AttachBeamEntityToEntity(self, muzzle, tail, -1, self.Army, TE..'beam_paratrans_emit.bp')
            WaitTicks(4)
            beam:Destroy()
            tail:Destroy()
        end)
        for _, u in Around(self, GROUND, { a[1] + dx * reach / 2, a[2], a[3] + dz * reach / 2 }, reach / 2 + 4, 'Enemy') do
            if Done(u) then
                local q = u:GetPosition()
                local f = (q[1] - a[1]) * dx + (q[3] - a[3]) * dz
                local wide = 0.6 + (__blueprints[u.BlueprintID].SizeX or 1) * 0.5
                if f > 0 and f < reach and math.abs((q[1] - a[1]) * dz - (q[3] - a[3]) * dx) < wide then
                    local d = 0
                    if u ~= target then d = amount end
                    if EntityCategoryContains(categories.EXPERIMENTAL, u) then d = d + amount end
                    if d > 0 then
                        self.SPierced = (self.SPierced or 0) + 1
                        Emit(u, self.Army, TE..'hit_ion')
                        Damage(self, a, u, d, 'Normal')
                    end
                end
            end
        end
    end, function(_, p, kind, struck, at)
        local m = self.SMark
        if m and (kind == 'Shield' or struck == m[1]) then m.hit = true end
    end)
end
local function Barrage(self)
    Hook(self, 'MainGun', nil, function(_, p, kind, target, at)
        for _, u in Around(self, GROUND, at, 5, 'Enemy') do if Done(u) and not EntityCategoryContains(BIG, u) then ApplyBuff(u, 'TerranerDruck') end end
    end)
end
local GUIDED = categories.TACTICAL + categories.TORPEDO + categories.MISSILE
Jammer = Class(Entity) {
    OnCreate = function(self, spec)
        Entity.OnCreate(self, spec)
        self.Owner, self.Army = spec.Owner, spec.Owner.Army
        self:SetCollisionShape('Sphere', 0, 0, 0, spec.Radius)
        self:SetDrawScale(spec.Radius)
        self:AttachTo(spec.Owner, -1)
    end,
    OnCollisionCheck = function(self, other)
        local o = self.Owner
        if not other or other.SJam or not IsProjectile(other) or not Alive(o) or not IsEnemy(self.Army, other:GetArmy()) then return false end
        if EntityCategoryContains(STRATEGIC, other) or not EntityCategoryContains(GUIDED, other) or not Powered(o) then return false end
        other.SJam = true
        o.SJammed = (o.SJammed or 0) + 1
        CreateEmitterAtEntity(other, self.Army, TE..'bruch_prall_emit.bp')
        ForkThread(function()
            local a, v = o:GetPosition(), Random() * 6.28
            if other:BeenDestroyed() then return end
            local q = other:GetPosition()
            -- zur Seite weg, auf freies Feld am Rand des Störkreises
            local dx, dz = q[1] - a[1], q[3] - a[3]
            local len, side = math.max(math.sqrt(dx * dx + dz * dz), 1), Random() < 0.5 and 1 or -1
            local x, z = q[1] + (dx * 0.4 - dz * side) / len * 22, q[3] + (dz * 0.4 + dx * side) / len * 22
            other:SetNewTargetGround({ x, GetSurfaceHeight(x, z), z })
            other:TrackTarget(true)
            other:SetTurnRate(240)
        end)
        return false
    end,
}
local function Jam(self, radius)
    for _, f in { 1, 0.7 } do self.Trash:Add(Jammer { Owner = self, Radius = radius * f }) end
    local Pulse, t = Field(self, 'stoerung', radius), 0
    while Alive(self) do
        t = t + 1
        local on = Powered(self)
        Pulse(on, math.mod(t, 2) == 0)
        if on then for _, u in Around(self, categories.ALLUNITS - categories.WALL, self:GetPosition(), radius, 'Enemy') do if Done(u) and u:GetWeaponCount() > 0 then ApplyBuff(u, 'TerranerStoerung') end end end
        WaitTicks(20)
    end
end
local function Stance(self)
    local still, on, last = 0, false, self:GetPosition()
    while Alive(self) do
        WaitTicks(5)
        if not Alive(self) then return end
        local p = self:GetPosition()
        if VDist2(p[1], p[3], last[1], last[3]) < 0.1 then still = still + 1 else still = 0 end
        last = { p[1], p[2], p[3] }
        if still >= 6 and not on then
            on = true
            ApplyBuff(self, 'TerranerStellung')
            Emit(self, self.Army, TE..'schirm_hue')
        elseif still == 0 and on then
            on = false
            import('/lua/sim/Buff.lua').RemoveBuff(self, 'TerranerStellung', true)
        end
        self.SStance = on
    end
end
local function Workshop(self, radius)
    local Pulse, t = Field(self, 'werk', radius), 0
    while Alive(self) do
        t = t + 1
        local on = self:GetAIBrain():GetEconomyStored('ENERGY') > 1
        Pulse(on, math.mod(t, 3) == 0)
        if on then
            for _, u in Around(self, categories.MOBILE, self:GetPosition(), radius, 'Ally') do
                if u ~= self and Done(u) and u:GetHealth() < u:GetMaxHealth() and (u.SHeal or 0) <= GetGameTick() then
                    u.SHeal = GetGameTick() + 18
                    u:AdjustHealth(self, math.min(u:GetMaxHealth() * 0.02, 260))
                    Emit(u, self.Army, TE..'build_burst')
                end
            end
        end
        WaitTicks(20)
    end
end
local function Ambush(self)
    local last, strong = GetGameTick(), 0
    Hook(self, 'Torpedo', nil, function(_, p, kind, target, at)
        for _, u in Around(self, categories.NAVAL, at, 6, 'Enemy') do if u ~= target and Alive(u) then Damage(self, at, u, (p.DamageData and p.DamageData.DamageAmount or 500) * 0.4, 'Normal') end end
    end, function(_, p)
        local now = GetGameTick()
        if now - last > 80 then strong = now + 20 end
        last = now
        if now <= strong and p.DamageData then
            self.SAmbush = (self.SAmbush or 0) + 1
            p.DamageData = table.copy(p.DamageData)
            p.DamageData.DamageAmount = p.DamageData.DamageAmount * 3
        end
    end)
end

-- ===== VORATH: Stellungen und Experimentals =====
Buffer('VorathSchleim', 2, { MoveMult = Speed(0.6) })
Buffer('VorathGriff', 2, { MoveMult = Speed(0.0004) })
Buffer('VorathGriffSchwer', 2, { MoveMult = Speed(0.4) })
Buffer('VorathWut1', -1, { RateOfFire = Factor(0.8) }) Buffer('VorathWut2', -1, { RateOfFire = Factor(0.62) }) Buffer('VorathWut3', -1, { RateOfFire = Factor(0.45) })
local function Race(self) return string.sub(self.BlueprintID, 1, 2) end
local function Pool(self, p, radius, secs, amount)
    self.SPools = (self.SPools or 0) + 1
    if (self.SOpen or 0) >= 6 then return end
    self.SOpen = (self.SOpen or 0) + 1
    local q = { p[1], GetSurfaceHeight(p[1], p[3]), p[3] }
    local decal = CreateDecal(q, Random() * 6.28, '/textures/vorath/fx/feld_saeure.dds', '', 'Albedo', radius * 2.1, radius * 2.1, 420, secs, self.Army, 0)
    ForkThread(function()
        for i = 1, secs * 2 do
            if self:BeenDestroyed() then break end
            if math.mod(i, 3) == 1 then Burst(self, q, { VE..'impact_acid' }) end
            for _, u in Around(self, GROUND, q, radius, 'Enemy') do
                if Alive(u) then Damage(self, q, u, amount, 'Normal') if not EntityCategoryContains(BIG, u) then ApplyBuff(u, 'VorathSchleim') end end
            end
            WaitTicks(5)
        end
        decal:Destroy()
        self.SOpen = self.SOpen - 1
    end)
end
local function Geyser(self) Hook(self, 'MainGun', nil, function(_, p, kind, target, at) Pool(self, at, 6, 14, 22) end) end
-- Fangarme: halten und zerdrücken
local function Arms(self, radius, max, cat, amount)
    local held, Pulse, t, hidden = {}, Field(self, 'fang', radius), 0, false
    local trap = EntityCategoryContains(categories.STRUCTURE, self)
    if trap then self:InitIntel(self.Army, 'Cloak') self:InitIntel(self.Army, 'RadarStealth') end
    local function Drop(u) for _, b in held[u] do b:Destroy() end held[u] = nil end
    while Alive(self) do
        t = t + 1
        local p, n, on = self:GetPosition(), 0, not trap or Powered(self)
        if math.mod(t, 4) == 1 then Pulse(on and (not trap or not hidden), math.mod(t, 12) == 1) end
        for _, u in Geordnet(held) do
            if not on or not Alive(u) or VDist3(p, u:GetPosition()) > radius + 4 then Drop(u) else n = n + 1 end
        end
        if on and n < max then
            for _, u in Around(self, cat, p, radius, 'Enemy') do
                if n < max and not held[u] and Done(u) and (u.SGrip or 0) < GetGameTick() then
                    held[u] = {}
                    for _, s in { 'a', 'b' } do local b = AttachBeamEntityToEntity(self, 0, u, -1, self.Army, VE..'beam_build_'..Race(self)..'_'..s..'_emit.bp') self.Trash:Add(b) table.insert(held[u], b) end
                    n = n + 1
                    self.SGrabs = (self.SGrabs or 0) + 1
                end
            end
        end
        for _, u in Geordnet(held) do
            u.SGrip = GetGameTick() + 8
            ApplyBuff(u, EntityCategoryContains(BIG, u) and 'VorathGriffSchwer' or 'VorathGriff')
            Damage(self, p, u, amount, 'Normal')
            if math.mod(t, 3) == 0 then Emit(u, self.Army, VE..'damage_chitin') end
        end
        if trap and hidden ~= (n == 0 and on) then
            hidden = n == 0 and on
            for _, i in { 'Cloak', 'RadarStealth' } do if hidden then self:EnableIntel(i) else self:DisableIntel(i) end end
        end
        WaitTicks(5)
    end
end
-- Nervenbahn: übernimmt schwache Einheiten
local WEAK = categories.MOBILE * (categories.TECH1 + categories.TECH2) - categories.UNTARGETABLE - categories.COMMAND - categories.EXPERIMENTAL
local function Nerves(self, radius, max)
    local Pulse, t, slaves, target, beam, need, done = Field(self, 'nerven', radius), 0, {}, nil, nil, 1, 0
    while Alive(self) do
        t = t + 1
        local p, on, n = self:GetPosition(), Powered(self), 0
        if math.mod(t, 4) == 1 then Pulse(on, math.mod(t, 8) == 1) end
        for i, u in slaves do if Alive(u) then n = n + 1 else slaves[i] = nil end end
        if target and (not on or not Alive(target) or target.Army == self.Army or VDist3(p, target:GetPosition()) > radius + 3) then
            target = nil
            if beam then beam:Destroy(); beam = nil end
            self:SetWorkProgress(0)
        end
        if on and not target and n < max and GetArmyUnitCostTotal(self.Army) + 1 < GetArmyUnitCap(self.Army) then
            local best = 1e9
            for _, u in Around(self, WEAK, p, radius, 'Enemy') do
                if Done(u) and not u:IsUnitState('Attached') and (u.SNerve or 0) < GetGameTick() then local d = VDist3(p, u:GetPosition()) if d < best then best, target = d, u end end
            end
            if target then
                need, done = math.max(4, math.min(22, (__blueprints[target.BlueprintID].Economy.BuildCostMass or 100) / 22)), 0
                beam = AttachBeamEntityToEntity(self, -1, target, -1, self.Army, VE..'beam_neural_emit.bp')
                self.Trash:Add(beam)
            end
        end
        if target then
            target.SNerve = GetGameTick() + 10
            done = done + 0.5
            self:SetWorkProgress(math.min(1, done / need))
            if math.mod(t, 2) == 0 then Emit(target, self.Army, VE..'shield_hit') end
            if done >= need then
                beam:Destroy()
                local u = target
                target, beam = nil, nil
                self:SetWorkProgress(0)
                local new = import('/lua/SimUtils.lua').TransferUnitsOwnership({ u }, self.Army)
                self.STaken = (self.STaken or 0) + 1
                for _, x in new or {} do table.insert(slaves, x) Emit(x, self.Army, VE..'construction_hatch') end
            end
        end
        WaitTicks(5)
    end
end
local function Heads(self)
    local level, next_ = 0, 0
    while Alive(self) do
        WaitTicks(10)
        if not Alive(self) then return end
        local h = self:GetHealth() / self:GetMaxHealth()
        if h < 0.25 and GetGameTick() > next_ then
            next_ = GetGameTick() + 900
            self:AdjustHealth(self, self:GetMaxHealth() * 0.25)
            Emit(self, self.Army, VE..'construction_hatch')
            Emit(self, self.Army, VE..'destruction_bio_cloud')
        end
        local l = math.min(3, math.floor((1 - h) * 4))
        if l ~= level then
            if level > 0 then import('/lua/sim/Buff.lua').RemoveBuff(self, 'VorathWut'..level, true) end
            level = l
            if l > 0 then ApplyBuff(self, 'VorathWut'..l) end
        end
        self.SRage = level
    end
end
local function Drip(self)
    while Alive(self) do
        WaitTicks(4)
        if Alive(self) and self:GetCurrentLayer() == 'Air' then
            local p, hit = self:GetPosition(), false
            local t, best = nil, 99
            for _, u in Around(self, GROUND, p, 30, 'Enemy') do if Done(u) then local q = u:GetPosition() local d = VDist2(p[1], p[3], q[1], q[3]) if d < best then t, best = q, d end end end
            if t then Pool(self, t, 6, 8, 26) hit = true end
            if hit then WaitTicks(21) end
        end
    end
end
local function Say(self, text) FloatingEntityText(self.EntityID, text) end
-- eigene Emitter; Burst hängt _emit.bp selbst an
local FE = '/effects/emitters/rassen_'
local ERDE = { FE..'erdstaub' }
local ERDE_VIEL = { FE..'erdstaub', FE..'erdbrocken' }
-- Wühler: wühlt sich mit der Nase voran ein, gräbt zum Ziel, dort bebt fünf Sekunden lang der Boden immer stärker, dann bricht er hervor
local function Dig(self, x, z)
    local from = self:GetPosition()
    local tief = (self:GetBlueprint().SizeY or 3) * 1.25
    -- Reichweite: ganze Karte. Die ersten 160 Einheiten mit 14 je Sekunde, darüber hinaus mit 60, sonst wäre er auf großen Karten minutenlang unterwegs
    local weg = VDist2(from[1], from[3], x, z)
    local secs = math.max(1, math.ceil(math.min(weg, 160) / 14 + math.max(weg - 160, 0) / 60) - 1)
    local function Boden(a, b) return { a, GetSurfaceHeight(a, b), b } end
    IssueClearCommands({ self })
    self:SetImmobile(true)
    local hub, nick = CreateSlider(self, 0, 0, 0, 0, tief / 2.4, true), CreateRotator(self, 0, 'x', 0, 14)
    self.Trash:Add(hub) self.Trash:Add(nick)
    -- eingraben
    Emit(self, self.Army, VE..'destruction_t3_debris')
    hub:SetGoal(0, -tief, 0) nick:SetGoal(22)
    for i = 1, 5 do
        self:ShakeCamera(26, 0.9, 0, 0.5)
        local w = Random() * 6.28
        Burst(self, Boden(from[1] + math.cos(w) * 2.5, from[3] + math.sin(w) * 3.5), ERDE_VIEL)
        WaitTicks(6)      -- WaitTicks(n) wartet n-1 Takte
        if not Alive(self) then return end
    end
    self:HideBone(0, true)
    self:SetCanTakeDamage(false) self:SetDoNotTarget(true)
    self:SetWeaponEnabled_(false)
    CreateDecal(from, Random() * 6.28, 'nuke_scorch_001_albedo', '', 'Albedo', 9, 9, 300, 60, self.Army)
    -- unterwegs
    for i = 1, secs * 2 do
        WaitTicks(6)
        if not Alive(self) then return end
        local f = i / (secs * 2)
        self:SetWorkProgress(f * secs / (secs + 5))
        Burst(self, Boden(from[1] + (x - from[1]) * f, from[3] + (z - from[3]) * f), ERDE)
    end
    -- Vorwarnung am Ziel: fünf Sekunden Beben
    Warp(self, { x, GetTerrainHeight(x, z), z }, self:GetOrientation())
    for i = 1, 10 do
        self:ShakeCamera(30 + i * 2, 0.25 + i * 0.17, 0, 0.6)
        for n = 1, 1 + math.floor(i / 3) do
            local w, r = Random() * 6.28, (0.4 + Random() * 0.6) * (1.5 + i * 0.45)
            Burst(self, Boden(x + math.cos(w) * r, z + math.sin(w) * r), i > 5 and ERDE_VIEL or ERDE)
        end
        self:SetWorkProgress((secs + i / 2) / (secs + 5))
        WaitTicks(6)
        if not Alive(self) then return end
    end
    -- Durchbruch
    nick:SetSpeed(60) nick:SetGoal(-16) hub:SetSpeed(tief / 0.6)
    self:ShowBone(0, true)
    hub:SetGoal(0, 0, 0)
    local p = self:GetPosition()
    Emit(self, self.Army, VE..'destruction_t4_debris') Emit(self, self.Army, VE..'destruction_t4_flash')
    self:ShakeCamera(40, 3, 0, 1.5)
    for n = 1, 8 do Burst(self, Boden(x + math.cos(n * 0.785) * 3.5, z + math.sin(n * 0.785) * 3.5), ERDE_VIEL) end
    CreateDecal(p, Random() * 6.28, 'nuke_scorch_001_albedo', '', 'Albedo', 15, 15, 400, 90, self.Army)
    self:SetCanTakeDamage(true) self:SetDoNotTarget(false)
    self.SQuakes = (self.SQuakes or 0) + 1
    DamageArea(self, p, 6, 4500, 'Normal', false)
    for _, u in Around(self, GROUND, p, 13, 'Enemy') do if Alive(u) then Damage(self, p, u, 1500, 'Normal') if not EntityCategoryContains(BIG, u) then ApplyBuff(u, 'VorathSchleim') end end end
    WaitTicks(7)
    if not Alive(self) then return end
    nick:SetGoal(0)
    WaitTicks(5)
    if not Alive(self) then return end
    hub:Destroy() nick:Destroy()
    self:SetWeaponEnabled_(true)
    self:SetImmobile(false)
    for i = 1, 30 do WaitTicks(10) if not Alive(self) then return end self:SetWorkProgress(i / 30) end
    self:SetWorkProgress(0)
    self.SBusy = nil
end
function Tunnel(self, to)
    if self.SBusy then Say(self, 'Digging claws recover') return end
    if GetSurfaceHeight(to[1], to[3]) - GetTerrainHeight(to[1], to[3]) > 0.1 or self:GetCurrentLayer() ~= 'Land' then Say(self, 'Needs solid ground') return end
    self.SBusy = true
    self:ForkThread(Dig, to[1], to[3])
end
local function Digger(self) self.SetWeaponEnabled_ = function(s, on) for i = 1, s:GetWeaponCount() do s:GetWeapon(i):SetWeaponEnabled(on) end end end

-- ===== SCHILDE: eckige Form =====
-- LOUD formt Schilde immer als Kugel; hier Würfel samt Einschlagbild auf der getroffenen Seite
local function Quader(self)
    local s = self.MyShield
    if not s then WARN('RASSEN eckiger Schild ohne Schild: '..self.BlueprintID) return end
    local function form(x) local h = x.Size / 2 x:SetCollisionShape('Box', 0, 0, 0, h, h, h) end
    local mk = s.CreateShieldMesh
    s.CreateShieldMesh = function(x) mk(x) form(x) end
    s.CreateImpactEffect = function(x, v)
        if x.Dead then return end
        local p, a, h = x:GetPosition(), { math.abs(v[1]), math.abs(v[2]), math.abs(v[3]) }, x.Size / 2
        local m = math.max(a[1], a[2], a[3])
        if m < 0.01 then return end
        local f, n = h / m, { 0, 0, 0 }        -- Strahlen melden einen Punkt im Inneren: auf die Seitenfläche hinausschieben
        local i = m == a[1] and 1 or m == a[2] and 2 or 3
        n[i] = v[i] > 0 and -1 or 1
        local e = Entity { Owner = x.Owner }
        Warp(e, Vector(p[1] - v[1] * f, p[2] - v[2] * f, p[3] - v[3] * f))
        if x.ImpactMeshBp then
            e:SetMesh(x.ImpactMeshBp) e:SetDrawScale(x.Size)
            e:SetOrientation(OrientFromDir(Vector(n[1], n[2], n[3])), true)
        end
        for _, k in x.ImpactEffects or {} do CreateEmitterAtBone(e, -1, x.Army, k) end
        WaitTicks(17)
        e:Destroy()
    end
    if s:IsOn() then form(s) end
end

-- ===== FLUGABWEHR T4 =====
Buffer('RasseSporen', 5, { MoveMult = Speed(0.7), RateOfFire = Factor(1.35) })
local function Bogen(self)      -- Kryth: springt auf weitere Flugzeuge
    Hook(self, self.SLabel, nil, function(s, q, kind, target) Refract(s, target, AIRBORNE, 16, 3, (q.DamageData and q.DamageData.DamageAmount or 300) * 0.5, KE..'beam_lance') end)
end
local function Sporen(self) Hook(self, self.SLabel, nil, function(s, q, kind, target) if Alive(target) and IsUnit(target) and not EntityCategoryContains(BIG, target) then ApplyBuff(target, 'RasseSporen') end end) end
local function Flugabwehr(f) return function(self)
    local L = {}
    for i = 1, self:GetWeaponCount() do local b = self:GetWeapon(i):GetBlueprint() if b.WeaponCategory ~= 'Death' and b.Label and not L[b.Label] then L[b.Label] = true; self.SLabel = b.Label; f(self) end end
end end

-- ===== ZUORDNUNG =====
Start = {
    xkb4402 = { Quader }, xkb4403 = { Quader }, vrb0408 = { Quader }, vrb0409 = { Quader }, xkb2413 = { Flugabwehr(Bogen) }, vrb0411 = { Flugabwehr(Sporen) },
    trb4011 = { Quader }, trb4012 = { Quader },   -- TERRANER
    trb2032 = { Ballistic, 24, 24000, 480 }, trb3033 = { Ballistic, 38, 90000, 1800 }, trl3011 = { Ballistic, 20, 16000, 320 },   -- TERRANER
    trb4010 = { Vault, 30 }, trb2033 = { Barrage }, trb2034 = { Jam, 34 }, trb3034 = { Rail, 'Gauss01', 76, 3600 },   -- TERRANER
    trl4003 = { Stance }, trl4004 = { Rail, 'EyeWeapon', 60, 5200 }, trl4005 = { Workshop, 24 }, trn4002 = { Ambush },   -- TERRANER
    xkb1411 = { Vault, 30 }, xkb2211 = { Relay, 32, 3, 420 }, xkb2212 = { Mines, 22, 8, 80 }, xkb2311 = { Lance },
    xkb2411 = { Faults }, xkb2412 = { Citadel }, xks0401 = { Sovereign }, xka0403 = { Aurora },
    vrb0407 = { Vault, 30 }, vrb0226 = { Geyser }, vrb0227 = { Arms, 14, 3, WALKERS - BIG, 55 }, vrb0325 = { Nerves, 30, 12 },
    vrl0405 = { Heads }, vrl0406 = { Digger }, vra0402 = { Drip }, vrn0402 = { Arms, 34, 4, SHIPS, 180 },
}
Tod = {
    xkb1411 = Blast, vrb0407 = Blast, xkb1412 = Blast, vrb0410 = Blast,
    trb4010 = Blast, trb4013 = Blast,   -- TERRANER
}
-- Die Schwesterrasse benutzt die Einheiten der Vorath
for _, T in { Start, Tod } do
    local t = {}
    for k, v in T do if string.sub(k, 1, 2) == 'vr' then t['th'..string.sub(k, 3)] = v end end
    for k, v in t do T[k] = v end
end
