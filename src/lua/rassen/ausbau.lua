-- Ausbau Runde 2 für alle eigenen Rassen: Blueprint-Änderungen (Pre vor, Tweak nach der Ableitung), geladen nach data.lua und kern.lua.
-- Kennungen der Schwarmrassen stehen mit vr; id() setzt die Vorsilbe der gerade angelegten Rasse ein. Mechanik dazu: ausbau_sim.lua.
local sub, find = string.sub, string.find
local P = sub(next(Rigs), 1, 2)
local function id(s) return P..sub(s, 3) end

local BIO = P == 'vr' or P == 'th'
local function icon(a, b) return BIO and b or a end    -- strategisches Symbol: Kristall- und Stahlrasse, Schwarmrassen

local UPGRADE = '<LOC ability_upgradable>Upgradeable'
-- to: nächste Stufe; rate: Baukraft des Gebäudes beim Selbstausbau
local function upgrade(bp, to, rate, all)
    bp.General.UpgradesTo, bp.Economy.BuildableCategory, bp.Economy.BuildRate = id(to), { id(to) }, rate
    bp.General.CommandCaps = bp.General.CommandCaps or table.deepcopy(all.Unit.ueb1102.General.CommandCaps)
    cats(bp, {}, { 'SHOWQUEUE' })
    local t = {}
    for _, a in bp.Display.Abilities or {} do if not find(a, 'pgradeable') then table.insert(t, a) end end
    table.insert(t, UPGRADE)
    bp.Display.Abilities = t
end
-- nur durch Ausbau zu bekommen
local function stage(bp, tier, from, base_)
    local drop = { 'TECH1', 'TECH2', 'TECH3', 'SHOWQUEUE' }
    for _, c in bp.Categories do if find(c, '^BUILTBY') then table.insert(drop, c) end end
    cats(bp, drop, { 'TECH'..tier })
    bp.General.UpgradesFrom, bp.General.UpgradesFromBase = id(from), id(base_)
    bp.General.UpgradesTo, bp.Economy.BuildableCategory, bp.Economy.BuildRate = nil, nil, nil
    bp.Economy.RebuildBonusIds = { bp.BlueprintId }
    local t = {}
    for _, a in bp.Display.Abilities or {} do if not find(a, 'pgradeable') then table.insert(t, a) end end
    bp.Display.Abilities = t
end
-- Kosten der Ableitung enthalten den Rassenfaktor; hier auf eine Vorgabe zum Grundpreis setzen
local function price(bp, all, tpl, m, e, t)
    local a, c = all.Unit[tpl].Economy, bp.Economy
    cost(bp, math.ceil(m * c.BuildCostMass / a.BuildCostMass), math.ceil(e * c.BuildCostEnergy / a.BuildCostEnergy), math.ceil(t * c.BuildTime / a.BuildTime))
end

---------------------------------------------------------------- Hydrokraftwerk T1 -> T2 -> T3
-- 100 / 300 / 900 Energie. Zuwachs je Masse rund 20 % günstiger als neue Generatoren, weil es nur wenige Plätze gibt.
local function hydro(a, b, c, tpl)
    Tweak[a] = function(bp, all) upgrade(bp, b, 10, all) end
    Tweak[b] = function(bp, all)
        price(bp, all, tpl, 700, 7000, 900)
        stage(bp, 2, a, a); upgrade(bp, c, 15, all)
        health(bp, bp.Defense.MaxHealth * 2, (bp.Defense.RegenRate or 0) * 2)
        bp.Economy.ProductionPerSecondEnergy, bp.Economy.StorageEnergy = 300, 1000
        bp.Defense.EconomyThreatLevel, bp.StrategicIconName, bp.Adjacency = 60, icon('icon_structure2_energy', 'icon_vorath_structure_energy_t2'), 'T2PowerGeneratorAdjacencyBuffs'
    end
    Tweak[c] = function(bp, all)
        price(bp, all, tpl, 2100, 21000, 2700)
        stage(bp, 3, b, a)
        health(bp, bp.Defense.MaxHealth * 4.5, (bp.Defense.RegenRate or 0) * 4)
        bp.Economy.ProductionPerSecondEnergy, bp.Economy.StorageEnergy = 900, 2000
        bp.Defense.EconomyThreatLevel, bp.StrategicIconName, bp.Adjacency = 150, icon('icon_structure3_energy', 'icon_vorath_structure_energy_t3'), 'T3PowerGeneratorAdjacencyBuffs'
    end
end
hydro('xkb1102', 'xkb1212', 'xkb1312', 'xsb1102')
hydro('trb1015', 'trb2031', 'trb3031', 'ueb1102')   -- TERRANER
hydro('vrb0115', 'vrb0225', 'vrb0323', 'urb1102')

---------------------------------------------------------------- T2-Generator -> kompakter T3-Generator
-- Der freistehende T3-Generator steht auf 8x8 Feldern, der T2 auf 6x6. Die Ausbaustufe behält 6x6: Nachbarn bleiben Nachbarn.
local function reactor(a, b)
    Tweak[a] = function(bp, all) upgrade(bp, b, 20, all) end
    Tweak[b] = function(bp)
        local c = bp.Economy
        cost(bp, math.ceil(c.BuildCostMass * 0.78), math.ceil(c.BuildCostEnergy * 0.78), math.ceil(c.BuildTime * 0.78))
        stage(bp, 3, a, a)
        base(bp, 3, 6, 4)
        cats(bp, { 'SIZE16' }, { 'SIZE12' })
        ability(bp, 'Compact: keeps the footprint and all adjacency of the tier 2 generator')
    end
end
reactor('xkb1201', 'xkb1311')
reactor('trb2005', 'trb3032')   -- TERRANER
reactor('vrb0205', 'vrb0324')

---------------------------------------------------------------- Superenergiespeicher
local STORAGE = 400000
local function vault(a)
    Tweak[a] = function(bp, all)
        experimental(bp, icon('icon_structure4_mass', 'icon_experimental_generic'))
        cats(bp, {}, { 'SORTECONOMY', 'SIZE20' })
        bp.General.CapCost = 5
        health(bp, 14000, 20); cost(bp, 16000, 320000, 24000); base(bp, 5, 10, 7)
        bp.Economy.StorageEnergy, bp.Economy.RebuildBonusIds = STORAGE, { bp.BlueprintId }
        bp.Defense.EconomyThreatLevel = 400
        bp.BuildIconSortPriority = 145
        bp.Display.Abilities = {}
        ability(bp, 'Experimental')
        ability(bp, 'Stores 400000 energy: buffer for artillery, shields and overcharge')
        ability(bp, 'Surge Supply: shields recharge 40% faster and artillery fires 15% faster (range 30)')
        ability(bp, 'Volatile: explodes with the stored energy when destroyed (radius up to 34)')
    end
end
vault('xkb1411'); vault('vrb0407')
vault('trb4010')   -- TERRANER

---------------------------------------------------------------- Ressourcengenerator (Gegenstück zum Paragon) und T4-Schild: auch für den T3-Ingenieur, klar beschrieben
local function after(a, f) local old = Tweak[a]; Tweak[a] = function(bp, all) if old then old(bp, all) end f(bp, all) end end
local list = { 'xkb1401', 'vrb0401' }
table.insert(list, 'trb4002')   -- TERRANER
for _, a in list do
    after(a, function(bp)
        cats(bp, {}, { 'BUILTBYTIER3ENGINEER', 'NEEDMOBILEBUILD', 'DRAGBUILD' })
        local c = bp.Economy
        bp.Display.Abilities = {}
        ability(bp, 'Experimental')
        ability(bp, 'Endless Supply: +'..c.ProductionPerSecondMass..' mass and +'..c.ProductionPerSecondEnergy..' energy per second')
        ability(bp, 'Volatile: large explosion when destroyed')
    end)
end
list = { 'xkb4401', 'vrb0403' }
table.insert(list, 'trb4004')   -- TERRANER
for _, a in list do
    after(a, function(bp)
        cats(bp, {}, { 'SORTDEFENSE' })
        bp.BuildIconSortPriority = 16
        local s = bp.Defense.Shield
        ability(bp, 'Shield Dome: '..s.ShieldMaxHealth..' hit points, radius '..math.floor(s.ShieldSize / 2))
    end)
end

-- ===== TERRANER: Artillerieschilde =====
local function ballistic(bp, r, max, regen)
    ability(bp, 'Ballistic Screen: destroys incoming shells, mortar rounds and missiles (range '..r..')')
    ability(bp, 'Absorbs '..max..' damage, recovers '..regen..' per second')
    ability(bp, 'Direct fire, bombs and strategic missiles pass through')
end
Tweak.trb2032 = function(bp)
    special(bp, 2, 'icon_structure2_shield', 140); base(bp, 3, 6, 4)
    cats(bp, {}, { 'BUILTBYTIER2ENGINEER', 'BUILTBYTIER3ENGINEER', 'BUILTBYTIER2COMMANDER' })
    health(bp, 900, 2); cost(bp, 520, 4600, 560)
    bp.BuildIconSortPriority = 125
    ballistic(bp, 24, 24000, 480)
end
Tweak.trb3033 = function(bp)
    special(bp, 3, 'icon_structure3_shield', 480); base(bp, 3, 6, 6)
    health(bp, 1900, 4); cost(bp, 1450, 15000, 1500)
    bp.BuildIconSortPriority = 125
    ballistic(bp, 38, 90000, 1800)
end
Tweak.trl3011 = function(bp, all)
    Tweak.trl3010(bp, all)
    cats(bp, { 'SHIELD', 'OVERLAYSHIELD' }, {})
    bp.Display.Abilities = { 'Antigrav: moves over land and water' }
    health(bp, 1600, 3); cost(bp, 640, 7200, 3000)
    bp.Economy.MaintenanceConsumptionPerSecondEnergy = 120
    ballistic(bp, 20, 16000, 320)
end
Pre.trl3011 = function(bp) bp.Weapon = nil end

-- ===== KRYTH: Stellungen und Experimentals =====
local function every(bp, f) for _, w in bp.Weapon or {} do if w.WeaponCategory ~= 'Death' then f(w) end end end
local function keep(bp, ok) local t = {} for _, w in bp.Weapon or {} do if ok(w) then table.insert(t, w) end end bp.Weapon = t end
local function threat(bp, s, a, n) local d = bp.Defense; d.SurfaceThreatLevel, d.AirThreatLevel, d.SubThreatLevel = s or 0, a or 0, n or 0 end
local HEAVY = 'EXPERIMENTAL,COMMAND,SUBCOMMANDER,BATTLESHIP,TECH3'
local HEAVYLIST = { 'EXPERIMENTAL -AIR', 'COMMAND', 'SUBCOMMANDER', 'TECH3 MOBILE -AIR', 'TECH3 -AIR' }
local function tier3(bp) cats(bp, { 'BUILTBYTIER2ENGINEER', 'BUILTBYTIER2COMMANDER', 'BUILTBYTIER3ENGINEER', 'BUILTBYTIER3COMMANDER', 'TECH2' }, { 'TECH3', 'BUILTBYTIER3ENGINEER', 'BUILTBYTIER3COMMANDER' }) end
local function own(bp) bp.Economy.RebuildBonusIds = { bp.BlueprintId }; bp.General.UpgradesTo, bp.General.UpgradesFrom, bp.General.UpgradesFromBase = nil, nil, nil end
local function giant(bp, m, e, t, h, r) experimental(bp); bp.General.CapCost = 5; cost(bp, m, e, t); health(bp, h, r); if bp.Physics.MotionType == 'RULEUMT_None' then own(bp) end end

Tweak.xkb2211 = function(bp)
    own(bp); health(bp, 1500, 3); cost(bp, 620, 6200, 620); threat(bp, 14)
    bp.Weapon[1].MaxRadius = 40
    ability(bp, 'Prism Network: idle relays pass their beam through up to 3 relays (link range 32) to a relay with a target')
    ability(bp, 'Every jump adds 15% damage')
end
Tweak.xkb2212 = function(bp, all)
    special(bp, 2, 'icon_structure2_directfire', 60); base(bp, 2, 2, 3); own(bp)
    health(bp, 1100, 3); cost(bp, 420, 4400, 520); threat(bp, 8)
    local m = RACE.ProjMesh(9)
    all.Mesh['/units/xkb2212/mine_mesh'] = { BlueprintId = '/units/xkb2212/mine_mesh', Source = '/units/xkb2212/mine_mesh', IconFadeInZoom = 130,
        LODs = { { LODCutoff = 160, ShaderName = 'Unit', MeshName = m..'lod0.scm', AlbedoName = m..'albedo.dds', SpecularName = m..'specteam.dds' } } }
    ability(bp, 'Shard Mines: grows up to 8 hidden mines around itself (range 22), each regrows')
    ability(bp, 'Mines explode for 900 damage and slow what survives')
end
Tweak.xkb2311 = function(bp)
    tier3(bp); own(bp); health(bp, 5200, 10); cost(bp, 3400, 46000, 3400); threat(bp, 90)
    bp.SizeX, bp.SizeY, bp.SizeZ = 1.5, 4, 1.5
    bp.StrategicIconName, bp.Intel.VisionRadius = 'icon_structure3_directfire', 40
    local w = bp.Weapon[1]
    w.Damage, w.MaxRadius, w.BeamLifetime, w.TurretPitchRange = 60, 66, 0.9, 60
    w.TargetRestrictOnlyAllow, w.TargetPriorities = HEAVY, HEAVYLIST
    ability(bp, 'Frost Lance: fires only at tier 3, commanders and experimentals')
    ability(bp, 'Deep Freeze: damage and slowdown grow the longer the beam stays on one target')
end
Tweak.xkb2411 = function(bp)
    giant(bp, 142000, 3400000, 120000, 17000, 20); base(bp, 6, 12, 9)
    cats(bp, {}, { 'SORTSTRATEGIC' }); threat(bp, 900)
    every(bp, function(w) w.Damage, w.DamageRadius, w.MaxRadius, w.DamageFriendly, w.MuzzleVelocity, w.MuzzleVelocityReduceDistance = 9000, 7, 1600, false, 92, 1600 end)
    ability(bp, 'Fault Line: every impact tears open five more implosions around it')
end
Tweak.xkb2412 = function(bp)
    giant(bp, 22000, 520000, 34000, 37000, 40); base(bp, 4, 6, 9); threat(bp, 900)
    bp.Intel.VisionRadius = 60
    local w = bp.Weapon[1]
    w.Damage, w.MaxRadius, w.BeamLifetime, w.TurretPitchRange, w.RateOfFire = 480, 84, 1.0, 70, 0.5
    ability(bp, 'Refraction: the beam splits to up to 4 more enemies near the target')
end
Pre.xks0401 = function(bp) keep(bp, function(w) return w.Label ~= 'InainoMissiles' end) end
Tweak.xks0401 = function(bp)
    giant(bp, 31000, 520000, 52000, 84000, 60); threat(bp, 620, 60, 60)
    cats(bp, { 'NUKE', 'SILO' }, {})
    local C = bp.General.CommandCaps
    C.RULEUCC_Nuke, C.RULEUCC_SiloBuildNuke, bp.Economy.BuildableCategory = nil, nil, nil
    bp.Display.Abilities = { 'Facet Armor: absorbs the first hit every 12 s', 'Anti-Air', 'Torpedo and missile defense' }
    every(bp, function(w)
        if w.Label == 'Turret' then w.Damage, w.MaxRadius = w.Damage * 2.4, 124 elseif w.Label == 'AntiAir' then w.Damage = w.Damage * 2.5 end
    end)
    size(bp, 4.2, 4, 11); bp.Physics.MaxSpeed = 2.9
    ability(bp, 'Refraction Salvo: hits jump to up to 3 more ships')
    ability(bp, 'Glacial Wake: slows enemy ships within range 30')
end
Tweak.xka0403 = function(bp)
    cats(bp, {}, { 'CANNOTUSEAIRSTAGING' })
    giant(bp, 29000, 940000, 42000, 27000, 40); threat(bp, 0, 420)
    size(bp, 6, 3, 6); bp.Physics.Elevation, bp.Physics.FuelUseTime, bp.Physics.FuelRechargeRate = 20, 0, 0
    bp.Air.MaxAirspeed = 17
    bp.Intel.VisionRadius, bp.Intel.RadarRadius = 60, 180
    every(bp, function(w) w.Damage, w.MaxRadius = w.Damage * 7, 64; if w.ProjectileLifetime and w.ProjectileLifetime > 0 then w.ProjectileLifetime = math.max(w.ProjectileLifetime, 0.9) end end)
    ability(bp, 'Northern Light: slows enemy aircraft within range 34')
    ability(bp, 'Cold Burst: hits chill everything flying near the target')
end

-- ===== TERRANER: Stellungen und Experimentals =====
Tweak.trb2033 = function(bp)
    own(bp); health(bp, 1700, 1); cost(bp, 980, 9000, 1000); threat(bp, 30)
    local w = bp.Weapon[1]
    w.Damage, w.DamageRadius, w.MaxRadius, w.MinRadius, w.MuzzleSalvoSize, w.MuzzleSalvoDelay, w.RateOfFire, w.FiringRandomness = 190, 3, 68, 12, 6, 0.3, 0.12, 3.2
    w.DamageFriendly, w.EnergyRequired, w.EnergyDrainPerSecond = false, nil, nil
    ability(bp, 'Suppression: enemies under the barrage move 45% slower and fire 40% slower for 5 s')
end
Tweak.trb2034 = function(bp)
    special(bp, 2, 'icon_structure2_antimissile', 150); base(bp, 2, 2, 5); own(bp)
    health(bp, 1500, 2); cost(bp, 560, 7000, 700)
    ability(bp, 'Guidance Jammer: throws enemy tactical missiles and torpedoes off course (range 34)')
    ability(bp, 'Targeting Jammer: enemies in range lose 20% weapon range')
end
Tweak.trb3034 = function(bp)
    tier3(bp); own(bp); health(bp, 6400, 5); cost(bp, 3700, 52000, 3600); threat(bp, 95)
    bp.StrategicIconName, bp.Intel.VisionRadius = 'icon_structure3_directfire', 40
    bp.SizeX, bp.SizeY, bp.SizeZ = 1.7, 2.6, 1.7
    local w = bp.Weapon[1]
    w.Damage, w.DamageRadius, w.MaxRadius, w.RateOfFire, w.MuzzleSalvoSize, w.MuzzleVelocity, w.FiringRandomness = 3600, 0, 74, 0.14, 1, 110, 0
    w.RackBones = { { RackBone = w.TurretBonePitch, MuzzleBones = { w.TurretBoneMuzzle } } }
    w.TurretYawSpeed, w.TargetPriorities = 25, HEAVYLIST
    table.insert(w.TargetPriorities, 'ALLUNITS -AIR')
    ability(bp, 'Rail Slug: pierces every enemy in its line of fire')
    ability(bp, 'Double damage to experimentals')
end
local function flak(bp) for _, w in bp.Weapon do if w.Label == 'AAGun' then w.RangeCategory = 'UWRC_AntiAir' end end end
Pre.trl4005 = flak
Pre.trl4003 = function(bp, all)
    keep(bp, function(w) return w.Label == 'AAGun' or w.Label == 'DeathWeapon' end)
    flak(bp)
    for i = 1, 4 do
        local w = mount(weapon(all, 'uel0304', 'MainGun'), 'Rohr')
        w.TurretBoneYaw, w.TurretBonePitch, w.TurretBoneMuzzle = 'R'..i..'_Y', 'R'..i..'_P', 'R'..i..'_M'
        w.RackBones = { { RackBone = 'R'..i..'_P', MuzzleBones = { 'R'..i..'_M' } } }
        table.insert(bp.Weapon, i, w)
    end
end
Tweak.trl4003 = function(bp)
    giant(bp, 25000, 560000, 40000, 34000, 20); threat(bp, 420, 30)
    cats(bp, { 'FACTORY', 'AIRSTAGINGPLATFORM', 'SHOWQUEUE' }, { 'ARTILLERY' })
    bp.Economy.BuildableCategory, bp.Economy.BuildRate, bp.General.ConstructionBar = nil, nil, nil
    every(bp, function(w) if w.Label == 'Rohr' then w.Damage, w.DamageRadius, w.MaxRadius, w.DamageFriendly = 1100, 4, 105, false w.MuzzleVelocity, w.MuzzleVelocityReduceDistance = 27.5, 137 end end)
    bp.Physics.MaxSpeed = 2
    ability(bp, 'Siege Stance: after 3 s standing still +30% range and 25% faster fire')
end
Tweak.trl4004 = function(bp)
    giant(bp, 24000, 480000, 40000, 47000, 30); threat(bp, 520, 20)
    size(bp, 2.9, 6.8, 2.6)
    every(bp, function(w) if w.Label == 'EyeWeapon' then w.Damage, w.DamageRadius, w.MaxRadius = 5200, 0, 58; w.ProjectileLifetime = 8 end end)
    ability(bp, 'Rail Slug: pierces every enemy in its line of fire, double damage to experimentals')
end
Tweak.trl4005 = function(bp)
    giant(bp, 27000, 520000, 40000, 40000, 25); threat(bp, 160, 30)
    every(bp, function(w) if w.Label == 'Turret' then w.Damage = w.Damage * 0.4 end end)
    bp.Economy.BuildRate, bp.Physics.MaxSpeed = 360, 2
    bp.Display.Abilities = { 'Antigrav: moves over land and water', 'Mobile Factory: builds land units of all tiers' }
    ability(bp, 'Field Workshop: repairs friendly units nearby (range 24)')
end
Tweak.trn4002 = function(bp)
    giant(bp, 24000, 460000, 40000, 33000, 25); threat(bp, 0, 0, 520)
    size(bp, 3, 2.4, 9)
    every(bp, function(w) w.Damage, w.MaxRadius = w.Damage * 5.5, 78 end)
    bp.Intel.SonarRadius, bp.Intel.VisionRadius = 220, 40
    ability(bp, 'Ambush: after 8 s without firing the next salvo deals triple damage')
    ability(bp, 'Shock Torpedoes: blast around the target')
end

-- ===== VORATH: Stellungen und Experimentals =====
local function living(bp) bp.General.CapCost = 5; bp.Transport = nil end
Tweak.vrb0226 = function(bp)
    own(bp); health(bp, 1500, 8); cost(bp, 900, 8200, 900); threat(bp, 26)
    local w = bp.Weapon[1]
    w.Damage, w.DamageRadius, w.MaxRadius, w.MinRadius, w.RateOfFire, w.FiringRandomness, w.DamageFriendly, w.EnergyRequired, w.EnergyDrainPerSecond = 260, 4, 72, 10, 0.16, 0.35, false, nil, nil
    ability(bp, 'Acid Pool: each hit leaves a pool for 14 s that burns and slows everything in it')
end
Tweak.vrb0227 = function(bp)
    special(bp, 2, 'icon_structure2_directfire', 40); base(bp, 2, 2, 2); own(bp)
    ability(bp, 'Ambush: cloaked until it strikes')
    health(bp, 1600, 14); cost(bp, 460, 4600, 520); threat(bp, 14)
    bp.Intel.Cloak, bp.Intel.RadarStealth = true, true
    ability(bp, 'Grappling Arms: seizes up to 3 land units (range 14), holds and crushes them')
end
Tweak.vrb0325 = function(bp)
    special(bp, 3, 'icon_structure3_intel', 260); base(bp, 3, 4, 5); own(bp)
    ability(bp, 'Nerve Link: slowly takes over tier 1 and 2 units (range 30)')
    health(bp, 3800, 16); cost(bp, 2300, 34000, 2600); threat(bp, 40)
    ability(bp, 'Controls up to 12 units; stronger ones take longer')
end
Tweak.vrl0405 = function(bp)
    experimental(bp); living(bp); cost(bp, 19000, 330000, 32000); health(bp, 43000, 90); threat(bp, 0, 420)
    size(bp, 3.4, 5, 4); bp.Physics.MaxSpeed = 2.2
    every(bp, function(w) w.Damage, w.DamageRadius, w.MaxRadius = w.Damage * 8, 4, 76 end)
    bp.Intel.VisionRadius = 48
    ability(bp, 'Regrowing Heads: fires faster the more it is hurt')
    ability(bp, 'Regrows 25% health once below a quarter (every 90 s)')
end
Tweak.vrl0406 = function(bp)
    experimental(bp); living(bp); cost(bp, 23500, 340000, 38000); health(bp, 61000, 120); threat(bp, 480, 0, 60)
    size(bp, 4, 3.4, 7); bp.Physics.MaxSpeed = 2.6
    every(bp, function(w) w.Damage, w.DamageRadius, w.MaxRadius = w.Damage * 9, 1.5, math.max(w.MaxRadius, 36) end)
    bp.General.CommandCaps.RULEUCC_Teleport = true
    ability(bp, 'Tunnel: teleport order digs to any point on land across the whole map, five seconds of tremors, then it breaks through')
end
Tweak.vra0402 = function(bp)
    cats(bp, {}, { 'CANNOTUSEAIRSTAGING' })
    experimental(bp); living(bp); cost(bp, 37000, 1150000, 52000); health(bp, 47000, 90); threat(bp, 420, 90)
    size(bp, 7, 3, 8); bp.Physics.Elevation, bp.Physics.FuelUseTime, bp.Physics.FuelRechargeRate = 13, 0, 0
    every(bp, function(w) w.Damage, w.MaxRadius = w.Damage * 7, w.MaxRadius + 6 end)
    ability(bp, 'Acid Trail: drips acid pools on enemies below')
end
Tweak.vrn0402 = function(bp)
    experimental(bp); living(bp); cost(bp, 52000, 820000, 70000); health(bp, 122000, 180); threat(bp, 700, 0, 200)
    size(bp, 8, 5, 12); bp.Physics.MaxSpeed = 1.7
    every(bp, function(w) if w.Label == 'MainGun' then w.Damage, w.MaxRadius = w.Damage * 1.5, 150 elseif w.Label == 'Torpedo' then w.Damage = w.Damage * 2 end end)
    ability(bp, 'Grappling Arms: seizes up to 4 ships (range 34), holds and crushes them')
end
