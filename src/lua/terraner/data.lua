-- Terraner: Stammdaten. Wird per doscript zusammen mit rigs.lua und /lua/rassen/kern.lua in die Blueprint-Phase geladen.
local find, sub = string.find, string.sub

local ION, BURN = 'Impulse: +35% damage to shields', 'Thermo: sets targets on fire'
local DECAY = 'Disintegration: burns through heavy armor'
local PULSE, TRANS = 'Pulse Field: shock pulses in the area', 'Phase: shell materializes at the target'
local VORTEX = 'Vortex: gravity vortex slows and crushes'
-- Waffenart: Schadensfaktor, Name, Wirkung, Fähigkeitstext, Geschossmodell, Größe, Klang, Einschlagklang
Kinds = {
    impulse             = { 0.92, 'Impulse Cannon',           'Ion',       ION,    1, 0.9, 'impulse', 'impulse' },
    impulse_heavy       = { 0.92, 'Heavy Impulse Cannon',     'Ion',       ION,    1, 1.7, 'impulse', 'impulse' },
    interceptor         = { 0.95, 'Rapid Impulse Cannon',     'Ion',       ION,    1, 0.6, 'interceptor', 'interceptor' },
    thermo              = { 0.90, 'Thermo Beamer',            'Burn',      BURN,   1, 0.9, 'impulse_rapid', 'impulse_rapid' },
    disintegrator       = { 0.90, 'Disintegrator',            'Decay',     DECAY,  6, 1.0, 'disintegrator', 'disintegrator' },
    disintegrator_heavy = { 0.90, 'Heavy Disintegrator',      'Decay',     DECAY,  6, 2.0, 'disintegrator', 'disintegrator' },
    interval            = { 0.90, 'Pulse Cannon',          'Pulse',     PULSE,  7, 1.0, 'interval', 'interval' },
    interval_heavy      = { 0.90, 'Heavy Pulse Cannon',    'Pulse',     PULSE,  7, 2.0, 'interval', 'interval' },
    paratrans           = { 0.95, 'Vortex Cannon',         'Vortex',    VORTEX, 5, 1.6, 'paratrans', 'paratrans' },
    shell               = { 0.95, 'Impulse Mortar',           'Burn',      BURN,   2, 0.8, 'shell', 'shell' },
    transgun            = { 0.92, 'Phase Gun',            'Transform', TRANS,  5, 0.8, 'transform', 'transform' },
    transform           = { 0.90, 'Phase Cannon',         'Transform', TRANS,  5, 1.2, 'transform_artillery', 'transform_artillery' },
    transform_heavy     = { 0.90, 'Heavy Phase Cannon',   'Transform', TRANS,  5, 2.4, 'transform_artillery', 'transform_artillery' },
    transbomb           = { 0.95, 'Phase Bombs',          'Transform', TRANS,  8, 1.6, 'transform', 'transform_artillery' },
    bomb                = { 0.95, 'Fusion Bombs',             'Burn',      BURN,   8, 0.7, 'bomb', 'bomb' },
    flak                = { 0.95, 'GroundSpace Flak',         'Ion',       ION,    9, 1.0, 'flak', 'flak' },
    missile             = { 0.95, 'GroundSpace Missiles',     'Burn',      BURN,   3, 0.8, 'missile', 'missile' },
    missile_heavy       = { 0.95, 'Fusion Missiles',          'Burn',      BURN,   3, 1.5, 'missile_heavy', 'missile_heavy' },
    torpedo             = { 0.95, 'Impulse Torpedoes',        'Ion',       ION,    4, 0.9, 'torpedo', 'torpedo' },
}
-- Energiegeschosse: Farbe des wabernden Kerns (Liste wie in tools/geschosse.py); alle anderen sind feste Körper
Glut = { impulse = 'impuls', impulse_heavy = 'impuls', interceptor = 'impuls', thermo = 'thermo', disintegrator = 'desi', disintegrator_heavy = 'desi', interval = 'inter', interval_heavy = 'inter', paratrans = 'para', transgun = 'trans', transform = 'trans', transform_heavy = 'trans' }
-- Hauptwaffe je Einheit; { erste, weitere } nach Reihenfolge der Direktfeuerwaffen
local Main = {
    trl1001 = { 'impulse_heavy' }, trl1003 = { 'interceptor' }, trl1004 = { 'impulse' }, trl1005 = { 'impulse' }, trl2002 = { 'transgun' }, trl2003 = { 'thermo' }, trl2004 = { 'disintegrator' },
    trl3002 = { 'impulse_heavy', 'impulse' }, trl3003 = { 'disintegrator' }, trl3005 = { 'interval_heavy' }, trl3009 = { 'impulse_heavy' }, trl4001 = { 'impulse_heavy' }, trl4002 = { 'paratrans', 'disintegrator_heavy', 'transgun' },
    tra2001 = { 'impulse' }, tra2003 = { 'impulse' }, tra3001 = { 'disintegrator' }, tra3003 = { 'impulse_heavy' }, tra4001 = { 'transgun', 'transgun', 'impulse_heavy' }, tra4004 = { 'transgun' },
    trn1001 = { 'impulse' }, trn2001 = { 'impulse_heavy' }, trn2004 = { 'thermo' }, trn3001 = { 'transgun' }, trn4001 = { 'transgun' },
    trb1011 = { 'impulse' }, trb2011 = { 'disintegrator' }, trb3011 = { 'interval' }, trb4006 = { 'interval_heavy', 'transgun' },
    trb2033 = { 'shell' }, trb3034 = { 'impulse_heavy' }, trl4003 = { 'transform_heavy' }, trl4004 = { 'impulse_heavy', 'disintegrator_heavy', 'transgun' }, trl4005 = { 'impulse' },
}
local count = {}

RACE = {
    ShieldRamp = '/textures/terraner/fx/schild_ramp.dds',
    Key = 'terraner', Name = 'Terraner', Cat = 'TERRANER', Pre = 'tr', Pp = 'tr_', TierPos = 4, Probe = 'uel0001', Commander = 'trl1001', Body = 'T_Rumpf', Arm = { trl1001 = 'T_ArmL_Barrel', trl3009 = 'T_ArmL_Barrel' }, Tex = '/textures/terraner/', Bank = 'TerranerSounds', Cue = 'tr_',
    -- Eigenschirme ersetzen einen Teil der Panzerung; wenig Selbstreparatur, etwas teurer
    Cost = { 1.05, 1.12, 1.05 }, Health = { 0.88, 0.5, 0, 0 }, ShieldImpact = 'UEFShieldHit01',
    ShieldMesh = function(id, tier)
        local n = 3
        if tier == 1 then n = 1 elseif tier == 2 then n = 2 end
        return '/effects/entities/terranershield0'..n..'/terranershield0'..n..'_mesh'
    end,
    Shields = {
        ['/effects/entities/terranershield01/terranershield01_mesh'] = '/textures/terraner/fx/shield1',
        ['/effects/entities/terranershield02/terranershield02_mesh'] = '/textures/terraner/fx/shield2',
        ['/effects/entities/terranershield03/terranershield03_mesh'] = '/textures/terraner/fx/shield3',
    },
    ProjMesh = function(n) return string.format('/meshes/terraner/trp%04d_', n) end,
    Kind = function(id, tier, w, stem, first)
        if find(stem, 'antitorp') or find(stem, 'antimissile') or find(stem, 'missileintercept') or find(stem, 'antinuke') or find(stem, 'nuke0') or find(stem, 'depthcharge') or find(stem, 'phalanx') or find(stem, 'decoy') or find(stem, 'overcharge')
            or w.RangeCategory == 'UWRC_Countermeasure' then return nil end
        if find(stem, 'torpedo') then return 'torpedo' end
        local air = w.RangeCategory == 'UWRC_AntiAir' or w.WeaponCategory == 'Anti Air'
        if find(stem, 'missile') or find(stem, 'rocket') then
            if air then return 'missile' end
            return 'missile_heavy'
        end
        if air then
            if find(stem, 'fragment') or find(stem, 'flak') or id == 'tra4002' or id == 'tra4003' or id == 'tra4004' then return 'flak' end
            return 'interceptor'
        end
        if find(stem, 'bomb') then return tier > 2 and 'transbomb' or 'bomb' end
        local own = Main[id]
        if own then
            count[id] = (count[id] or 0) + 1
            return own[math.min(count[id], table.getn(own))]
        end
        if w.RangeCategory == 'UWRC_IndirectFire' or w.BallisticArc == 'RULEUBA_HighArc' or find(stem, '^.if') then
            if tier == 1 then return 'shell' elseif tier == 2 then return 'transform' end
            return 'transform_heavy'
        end
        return tier > 2 and 'impulse_heavy' or 'impulse'
    end,
    Beam = function(id, tier) return tier > 3 and 'paratrans' or 'thermo' end,
    Sounds = {
        Select = { land = 'select_land', air = 'select_air', naval = 'select_naval', structure = 'select_structure' },
        Move = { land = 'move_land_loop', air = 'move_air_loop', naval = 'move_naval_loop', structure = 'move_structure_loop' }, MoveT4 = 'move_experimental_loop', MoveSub = 'move_sub_loop',
        Death = { 'death_t1', 'death_t2', 'death_t3', 'death_t4' }, DeathCommander = 'death_commander', Step = 'damage_minor', Construct = 'construction_weld', Reclaim = 'construction_reclaim', Activate = 'construction_deploy', Ready = 'construction_deploy',
        ShieldOn = 'shield_activate', ShieldOff = 'shield_collapse', BeamLoop = 'paratrans_impact',
    },
    Common = function(bp, id, tier, all)
        local k = sub(id, 3, 3)
        local robot = Rigs[id].Walk
        -- Antigrav: Gleiter und Panzer schweben über Land und Wasser
        if k == 'l' and not robot and bp.Physics.MotionType ~= 'RULEUMT_Hover' then
            if id ~= 'trl4001' then hover(bp, all.Unit.uel0203, tier > 2 and 0.22 or 0.14) end
        end
        if k == 'l' and not robot then ability(bp, 'Antigrav: moves over land and water') end
        if k ~= 'b' and tier > 1 then
            local n = { 'Repulsor', 'Repulsor', 'High-Energy', 'Aegis' }
            ability(bp, n[tier]..' Hull Shield: collapses under fire, then hull is vulnerable')
        end
        for _, w in bp.Weapon or {} do
            if w.VKind and (find(w.VKind, '^dis') or find(w.VKind, '^tran') or find(w.VKind, '^inter') and w.VKind ~= 'interceptor' or w.VKind == 'paratrans') then w.THyper = true end
        end
        -- Mehrstufige Schirme: stärker, aber nach dem Zusammenbruch lange verwundbar
        local s = bp.Defense and bp.Defense.Shield
        if s and s.ShieldMaxHealth then
            s.ShieldMaxHealth, s.ShieldRechargeTime = math.ceil(s.ShieldMaxHealth * 1.25), math.ceil((s.ShieldRechargeTime or 20) * 1.4)
            if s.ShieldRegenRate then s.ShieldRegenRate = s.ShieldRegenRate * 0.85 end
        end
    end,
}

local function tier3from2(bp)
    cats(bp, { 'TECH2', 'BUILTBYTIER2FACTORY', 'BUILTBYTIER2ENGINEER', 'BUILTBYTIER2COMMANDER' }, { 'TECH3', 'BUILTBYTIER3FACTORY' })
end
local function every(bp, f) for _, w in bp.Weapon or {} do f(w) end end

Pre = {
    -- Raketenabwehr auf Gleiter
    trl2008 = function(bp, all)
        local w = mount(weapon(all, 'ueb4201', 'Turret01'), 'AbwehrA')
        if (w.ProjectileLifetimeUsesMultiplier or 0) > 0 then w.ProjectileLifetimeUsesMultiplier = 1.15 end
        bp.Weapon = { w }
    end,
    -- trl4001: vier Impulstürme, zwei Flaks, Torpedos
    trl3010 = function(bp) bp.Weapon = nil end,
    trl4001 = function(bp)
        local t = {}
        for _, w in bp.Weapon do if w.Label ~= 'Riotgun' then table.insert(t, w) end end
        bp.Weapon = t
    end,
    tra4004 = function(bp, all)
        for _, l in { 'TransV', 'TransH' } do
            local w = mount(weapon(all, 'ues0302', 'Turret'), l)
            w.Damage, w.MaxRadius, w.FireTargetLayerCapsTable, w.TurretPitch, w.TurretPitchRange = 1400, 90, { Air = 'Land|Water|Seabed' }, -30, 80
            table.insert(bp.Weapon, w)
        end
    end,
    -- Der zweiten Raketenabwehr der Vorlage fehlt die Abwehrkennung: Sie landete unter den Geschützen und schoss aus einem Vorlagenknochen (ebenso trn4001)
    trn3001 = function(bp) for _, w in bp.Weapon do if w.Label == 'PhalanxGun' then w.RangeCategory = 'UWRC_Countermeasure' end end end,
    -- POSEIDON: ein Transformgeschütz, zwei Nebentürme, zwei Flaktürme
    trn4001 = function(bp)
        local t, aa = {}, 0
        for _, w in bp.Weapon do
            if w.Label == 'PhalanxGun' then w.RangeCategory = 'UWRC_Countermeasure' end
            if w.Label == 'AAGun' then
                aa = aa + 1
                if aa < 3 then w.Damage = w.Damage * 3; table.insert(t, w) end
            else table.insert(t, w) end
        end
        bp.Weapon = t
    end,
    trb4006 = function(bp, all)
        for i = 1, 4 do
            local w = mount(weapon(all, 'ueb2301', 'Gauss01'), 'Neben')
            w.TurretBoneYaw, w.TurretBonePitch, w.TurretBoneMuzzle = 'N'..i..'_Y', 'N'..i..'_P', 'N'..i..'_M'
            w.RackBones = { { RackBone = 'N'..i..'_P', MuzzleBones = { 'N'..i..'_M' } } }
            w.Damage, w.MaxRadius = 420, 70
            table.insert(bp.Weapon, w)
        end
    end,
}

Tweak = {
    trb2022 = function(bp) station(bp, 2, 'trb3018'); base(bp, 2, 2, 3) end,
    trb3018 = function(bp) station(bp, 3, 'trb2022'); base(bp, 2, 2, 4) end,
    trb2023 = function(bp)
        special(bp, 2, 'icon_structure2_directfire', 160); base(bp, 2, 2, 4)
        health(bp, 2300, 3); cost(bp, 540, 7600, 780)
        ability(bp, 'Tractor Beam: holds the strongest enemy in range 34 and slows its guns')
    end,
    trb3019 = function(bp)
        special(bp, 3, 'icon_structure3_transport', 250); base(bp, 5, 6, 4)
        health(bp, 4800, 5); cost(bp, 2400, 42000, 3000)
        bp.General.CommandCaps = bp.General.CommandCaps or {}
        bp.General.CommandCaps.RULEUCC_Teleport, bp.General.ToggleCaps = true, {}
        ability(bp, 'Jump Field: teleport order sends up to 24 nearby land units (range 320)')
    end,
    trl3010 = function(bp, all)
        cats(bp, { 'DIRECTFIRE', 'BOT', 'TANK', 'OVERLAYDIRECTFIRE', 'SHOWATTACKRETICLE' }, { 'SHIELD', 'OVERLAYSHIELD' })
        hover(bp, all.Unit.uel0203, 0.3)
        local C = bp.General.CommandCaps
        C.RULEUCC_Attack, C.RULEUCC_RetaliateToggle = false, false
        bp.General.ToggleCaps, bp.General.OrderOverrides = { RULEUTC_ProductionToggle = true }, {}
        bp.Defense.SurfaceThreatLevel, bp.Defense.Shield = 5, nil
        health(bp, 2600, 3); cost(bp, 820, 11500, 3600)
        bp.Physics.MaxSpeed, bp.Economy.MaintenanceConsumptionPerSecondEnergy = 2.8, 140
        bp.StrategicIconName = 'icon_land3_shield'
        size(bp, 1.8, 1.8, 2.4)
        ability(bp, 'High-Energy Projector: adds a shield to Terran units nearby (range 18)')
    end,
    trl1001 = function(bp)
        local names = { AdvancedEngineering = 'High-Performance Electronics', T3Engineering = 'Hypertronics', T4Engineering = 'Quantum Link', Shield = 'High-Energy Overload Generator', ShieldGeneratorField = 'Aegis Converter',
            HeavyAntiMatterCannon = 'Phase Cannon', Teleporter = 'Jump Drive', ResourceAllocation = 'Hyper Tap', TacticalMissile = 'Fusion Missile Launcher', TacticalNukeMissile = 'Gravitation Bomb Launcher', DamageStablization = 'Servo Repair System' }
        for k, n in names do if bp.Enhancements[k] then bp.Enhancements[k].Name = n end end
    end,
    trl1003 = function(bp) bp.Physics.MaxSpeed = (bp.Physics.MaxSpeed or 5) * 1.05 end,
    trl2008 = function(bp)
        cats(bp, { 'ANTIAIR', 'OVERLAYANTIAIR', 'OVERLAYDIRECTFIRE' }, { 'ANTIMISSILE', 'TACTICALMISSILEDEFENSE', 'OVERLAYCOUNTERMEASURE' })
        health(bp, 780, 1); cost(bp, 260, 2600, 1400)
        bp.Defense.AirThreatLevel = 0
        ability(bp, 'Tactical Missile Defense')
    end,
    trl3008 = function(bp)
        tier3from2(bp); health(bp, 3100, 3); cost(bp, 780, 8600, 3900)
        every(bp, function(w) w.Damage = w.Damage * 2.6; w.MaxRadius = 46 end)
        bp.Defense.AirThreatLevel = (bp.Defense.AirThreatLevel or 20) * 2.6
    end,
    trl3007 = function(bp)
        tier3from2(bp); health(bp, 1250, 1); cost(bp, 620, 9800, 3600)
        bp.General.CommandCaps.RULEUCC_Teleport = true
        bp.Economy.TeleportEnergyMod, bp.Economy.TeleportMassMod, bp.Economy.TeleportTimeMod = 0.6, 0.6, 0.05
        ability(bp, 'Teleportation')
    end,
    trl3005 = function(bp) every(bp, function(w) if w.VKind then w.DamageRadius = math.max(w.DamageRadius or 0, 2) end end) end,
    trl4001 = function(bp) health(bp, 26000, 20) end,
    trl4002 = function(bp) health(bp, 62000, 30); size(bp, 3.4, 8, 3) end,
    tra3003 = function(bp) health(bp, 6200, 5); size(bp, 3.2, 3.2, 3.2); bp.Physics.Elevation = 12 end,
    tra4001 = function(bp) health(bp, 46000, 30); cost(bp, 36000, 1150000, 48000); size(bp, 7, 6, 7); bp.Physics.Elevation = 14 end,
    tra4002 = function(bp) health(bp, 50000, 30); size(bp, 8, 7, 8); bp.Physics.Elevation = 16; bp.Air.BreakOffIfNearNewTarget = false end,
    tra4003 = function(bp) health(bp, 66000, 40); cost(bp, 62000, 1900000, 76000); size(bp, 9.5, 9, 9.5); bp.Physics.Elevation = 17 end,
    tra4004 = function(bp)
        health(bp, 98000, 60); cost(bp, 118000, 3900000, 140000); size(bp, 8, 7, 16); bp.Physics.Elevation = 18
        every(bp, function(w) if w.WeaponCategory ~= 'Death' and w.Damage and not w.THyper then w.Damage = w.Damage * 1.5 end end)
        bp.Intel.VisionRadius = 60
    end,
    trn4001 = function(bp, all)
        experimental(bp); cats(bp, { 'BATTLESHIP' }, {})
        bp.General.CapCost = 5
        health(bp, 58000, 40); cost(bp, 27500, 560000, 52000)
        bp.Defense.SurfaceThreatLevel = (bp.Defense.SurfaceThreatLevel or 200) * 2.4
        every(bp, function(w) if w.VKind == 'transgun' then w.Damage, w.MaxRadius = w.Damage * 3.2, math.min(w.MaxRadius * 1.25, 140) end end)
        size(bp, 6, 3, 6)
    end,
    trb1013 = function(bp)
        cats(bp, { 'TECH2', 'BUILTBYTIER2ENGINEER', 'BUILTBYTIER2COMMANDER' }, { 'TECH1', 'BUILTBYTIER1ENGINEER', 'BUILTBYTIER2ENGINEER', 'BUILTBYTIER3ENGINEER', 'BUILTBYCOMMANDER' })
        bp.General.UpgradesTo, bp.Economy.BuildableCategory, bp.Economy.BuildRate = nil, nil, nil
        health(bp, 260, 1); cost(bp, 320, 3900, 900)
        bp.Economy.MaintenanceConsumptionPerSecondEnergy, bp.Economy.RebuildBonusIds = 60, { 'trb1013' }
        local s = bp.Defense.Shield
        s.ShieldMaxHealth, s.ShieldSize, s.ShieldRegenRate, s.ShieldRechargeTime = 3600, 17, 32, 26
        s.ShieldVerticalOffset = -2
        base(bp, 3, 4, 3)
        bp.StrategicIconName = 'icon_structure1_shield'
    end,
    trb1006 = function(bp)
        cats(bp, { 'TECH2', 'BUILTBYTIER2ENGINEER', 'BUILTBYTIER2COMMANDER' }, { 'TECH1', 'BUILTBYTIER1ENGINEER', 'BUILTBYTIER2ENGINEER', 'BUILTBYCOMMANDER' })
        bp.General.UpgradesTo, bp.Economy.BuildableCategory, bp.Economy.BuildRate = nil, nil, nil
        health(bp, 300, 1); cost(bp, 90, 2600, 420)
        local c = bp.Economy
        c.ProductionPerSecondMass, c.MaintenanceConsumptionPerSecondEnergy = (c.ProductionPerSecondMass or 1) * 0.6, (c.MaintenanceConsumptionPerSecondEnergy or 150) * 0.7
        c.RebuildBonusIds = { 'trb1006' }
        bp.StrategicIconName = 'icon_structure1_mass'
    end,
    trb3010 = function(bp)
        cats(bp, { 'TECH2', 'BUILTBYTIER2ENGINEER', 'BUILTBYTIER2COMMANDER' }, { 'TECH3', 'BUILTBYTIER3ENGINEER', 'BUILTBYTIER3COMMANDER' })
        bp.General.UpgradesFrom, bp.General.UpgradesTo, bp.Economy.BuildableCategory = 'trb2010', nil, nil
        health(bp, 1300, 2); cost(bp, 1400, 16000, 2000)
        bp.Intel.SonarRadius, bp.Economy.RebuildBonusIds = 420, { 'trb3010' }
        bp.Economy.MaintenanceConsumptionPerSecondEnergy = 320
    end,
    trb2016 = function(bp)
        cats(bp, { 'EXPERIMENTAL', 'BUILTBYTIER4COMMANDER' }, { 'TECH2', 'BUILTBYTIER2ENGINEER', 'BUILTBYTIER3ENGINEER', 'BUILTBYTIER2COMMANDER' })
        health(bp, 2600, 2); cost(bp, 3200, 62000, 5200); base(bp, 3, 4, 3)
        bp.Economy.RebuildBonusIds = { 'trb2016' }
    end,
    trb4007 = function(bp) health(bp, 16000, 10); base(bp, 7, 10, 7); bp.Economy.RebuildBonusIds = { 'trb4007' } end,
    trb4001 = function(bp)
        experimental(bp); bp.General.CapCost = 5
        health(bp, 14000, 10); cost(bp, 42000, 1300000, 52000); base(bp, 7, 10, 7)
        bp.Economy.MaintenanceConsumptionPerSecondEnergy, bp.Economy.RebuildBonusIds = 5200, { 'trb4001' }
        bp.Intel.OmniRadius, bp.Intel.RadarRadius, bp.Intel.VisionRadius = 420, 900, 60
        ability(bp, 'ORACLE: +25% build rate for all own factories and engineers')
    end,
    trb4008 = function(bp)
        experimental(bp); bp.General.CapCost = 3
        health(bp, 6500, 5); cost(bp, 16500, 520000, 24000); base(bp, 5, 8, 7)
        bp.Economy.MaintenanceConsumptionPerSecondEnergy, bp.Economy.RebuildBonusIds = 4200, { 'trb4008' }
        bp.Intel.OmniRadius, bp.Intel.RadarRadius, bp.Intel.SonarRadius, bp.Intel.VisionRadius = 520, 1100, 500, 190
        ability(bp, 'Hyperspace Detection: very wide vision')
    end,
    trb4003 = function(bp)
        experimental(bp); bp.General.CapCost = 5
        health(bp, 15000, 10); cost(bp, 46000, 1500000, 56000); base(bp, 7, 10, 5)
        local c = bp.Economy
        c.ProductionPerSecondMass, c.MaintenanceConsumptionPerSecondEnergy, c.RebuildBonusIds = (c.ProductionPerSecondMass or 16) * 9, (c.MaintenanceConsumptionPerSecondEnergy or 3500) * 6.5, { 'trb4003' }
    end,
    trb4002 = function(bp) base(bp, 7, 10, 8) end,
    trb4004 = function(bp)
        experimental(bp, 'icon_structure4_shield'); bp.General.CapCost = 5
        health(bp, 13000, 10); cost(bp, 15500, 480000, 28000); base(bp, 5, 12, 7)
        bp.Economy.MaintenanceConsumptionPerSecondEnergy, bp.Economy.RebuildBonusIds = 3000, { 'trb4004' }
        local s = bp.Defense.Shield
        s.ShieldMaxHealth, s.ShieldSize, s.ShieldRegenRate, s.ShieldVerticalOffset, s.ShieldRechargeTime = 125000, 92, 380, -9, 65
        bp.BuildIconSortPriority = 16
    end,
    trb4006 = function(bp)
        experimental(bp); bp.General.CapCost = 5
        health(bp, 38000, 25); cost(bp, 21000, 560000, 34000); base(bp, 5, 7, 5)
        bp.Defense.SurfaceThreatLevel, bp.Economy.RebuildBonusIds, bp.Intel.VisionRadius = 900, { 'trb4006' }, 60
        every(bp, function(w)
            if w.Label ~= 'Neben' and w.WeaponCategory ~= 'Death' and w.Damage then w.Damage, w.MaxRadius, w.DamageRadius, w.DamageFriendly = w.Damage * 5, 84, 3, false end
        end)
    end,
    trb4009 = function(bp)
        experimental(bp); bp.General.CapCost = 5
        health(bp, 42000, 20); cost(bp, 24000, 420000, 30000); base(bp, 9, 12, 8)
        cats(bp, { 'SUPPORTFACTORY', 'RESEARCH' }, {})
        bp.Economy.BuildRate, bp.Economy.RebuildBonusIds = 480, { 'trb4009' }
        bp.Economy.BuildableCategory = { 'BUILTBYTIER3FACTORY TERRANER MOBILE AIR', 'EXPERIMENTAL TERRANER MOBILE AIR' }
        ability(bp, 'Builds experimental spherical ships')
    end,
}

-- Gebäude neu (26.12.2026): Die Landfabriken öffnen sich nach vorn, darum fahren die Einheiten nach +z hinaus statt seitlich
for _, id_ in { 'trb1001', 'trb2001', 'trb3001' } do
    local id = id_
    local alt = Tweak[id]
    Tweak[id] = function(bp, all)
        if alt then alt(bp, all) end
        bp.Physics.RollOffPoints = { { UnitSpin = 0, X = 0, Y = 0, Z = 4.4 } }
    end
end
