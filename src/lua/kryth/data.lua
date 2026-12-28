-- Kryth: Stammdaten. Wird per doscript zusammen mit rigs.lua und /lua/rassen/kern.lua in die Blueprint-Phase geladen.
local find, sub, lower = string.find, string.sub, string.lower

-- Waffenart: Schadensfaktor, Name, Wirkung, Fähigkeitstext, Geschossmodell, Größe [, Klang]
Kinds = {
    shard        = { 0.90, 'Shard Cannon',         'Splitter',    'Shard Rounds: splinters hit nearby enemies',         1, 0.9 },
    shard_heavy  = { 0.90, 'Heavy Shard Cannon',   'Splitter',    'Shard Rounds: splinters hit nearby enemies',         1, 1.6 },
    prism        = { 0.88, 'Prism Flak',           'Splitter',    'Shard Rounds: splinters hit nearby enemies',         2, 0.9 },
    arc          = { 0.80, 'Arc Discharger',       'Arc',         'Arc Lightning: jumps to further targets',            3, 0.8 },
    arc_heavy    = { 0.80, 'Storm Discharger',     'Arc',         'Arc Lightning: jumps to further targets',            3, 1.6 },
    cryo         = { 0.85, 'Cryo Projector',       'Kryo',        'Cryo: slows movement and rate of fire',              4, 0.9 },
    icicle       = { 0.85, 'Icicle Missiles',      'Kryo',        'Cryo: slows movement and rate of fire',              5, 1.0 },
    lance        = { 0.85, 'Resonance Lance',      'Resonance',   'Resonance: repeated hits build up and detonate',     6, 1.0 },
    lance_heavy  = { 0.85, 'Grand Resonance Lance','Resonance',   'Resonance: repeated hits build up and detonate',     6, 2.0 },
    beam         = { 0.85, 'Resonance Beam',       'Resonance',   'Resonance: repeated hits build up and detonate',     6, 1.0 },
    echo         = { 0.85, 'Echo Torpedoes',       'Resonance',   'Resonance: repeated hits build up and detonate',     7, 0.9 },
    void         = { 0.85, 'Singularity Mortar',   'Singularity', 'Singularity: implosion field holds and crushes',     8, 1.0 },
    void_heavy   = { 0.85, 'Collapsar Cannon',     'Singularity', 'Singularity: implosion field holds and crushes',     8, 2.2 },
    voidbomb     = { 0.85, 'Singularity Bombs',    'Singularity', 'Singularity: implosion field holds and crushes',     8, 1.5 },
}
-- Energiegeschosse: Farbe des wabernden Kerns (Liste wie in tools/geschosse.py); alle anderen sind feste Körper
Glut = { arc = 'arc', arc_heavy = 'arc', lance = 'lance', lance_heavy = 'lance' }
-- Originalprojektil -> Waffenart. Atomwaffen, Abfangraketen und Torpedoabwehr bleiben unverändert.
local Stem = {
    sdfohcannon01='shard', sdfohcannon02='shard', sdfohcannon03='shard', sdfphasicautogun01='shard', sdfshieeihautocannon01='shard', sifthunthoartilleryshell01='shard',
    sdftaucannon01='arc', sdfheavyphasicautogun02='arc', sdfsinnuntheweapon01='arc_heavy',
    saalosaareautocannon01='arc', saalosaareautocannon02='arc', saalosaareautocannon03='arc', saalosaareautocannon04='arc', saashleoaagatlinggun01='arc', saashleoaagatlinggun02='arc', saashleoaagatlinggun04='arc',
    saaolarisaaartillery02='prism', saaolarisaaartillery03='prism', saaolarisaaartillery04='prism', saaolarisaaartillery05='prism', saaolarisaaartillery06='prism',
    sdfaireaubolter01='cryo', sdfaireaubolter02='lance', sdfaireauweapon01='lance', sdfsnipershot01='lance', sdfsnipershot02='lance_heavy', sdfheavyquarnoncannon01='lance_heavy',
    sdfchronatroncannon01='lance', sdflightchronatroncannon01='lance', sdfchronatroncannon02='void_heavy', sdflightchronatroncannon02='void_heavy', sdfexperimentalphasonproj01='void_heavy',
    sifsuthanusartilleryshell01='void', sifsuthanusartilleryshell02='void_heavy', sifzthuthaamartilleryshell02='void', sboohwallistrategicbomb01='voidbomb', sboothetacticalbomb01='voidbomb', sbozhanaseebomb01='voidbomb',
}

-- Trefferkasten der Modelle, die mit den reicheren Kristallen deutlich höher geworden sind
HOEHE = { xka0102 = 0.25, xka0107 = 1.4, xkb2204 = 2, xkb2304 = 1.05, xkb3304 = 2.1, xkl0205 = 0.95, xkl0303 = 0.4 }
RACE = {
    Arm = { xkl0209 = 'K_Bauarm', xkl0319 = 'K_Bauarm' }, Key = 'kryth', Name = 'Kryth', Cat = 'KRYTH', Pre = 'xk', Pp = 'kr_', TierPos = 5, Probe = 'xsl0001', Commander = 'xkl0001', Tex = '/textures/kryth/', Bank = 'KrythSounds', Cue = 'kr_',
    Cost = { 1, 1, 1 }, Health = { 0.88, 2, 0.001, 0.5 }, ShieldImpact = 'SeraphimShieldHit01',
    ShieldMesh = function(id, tier) return tier == 4 and '/effects/entities/krythshield02/krythshield02_mesh' or '/effects/entities/krythshield01/krythshield01_mesh' end,
    Shields = {
        ['/effects/entities/krythshield01/krythshield01_mesh'] = '/textures/kryth/fx/shield1',
        ['/effects/entities/krythshield02/krythshield02_mesh'] = '/textures/kryth/fx/shield2',
    },
    ProjMesh = function(n) return string.format('/meshes/kryth/krp%04d_', n) end,
    Kind = function(id, tier, w, stem)
        if find(stem, 'antitorp') or find(stem, 'antimissile') or find(stem, 'antinuke') or find(stem, 'strategicmissile') or find(stem, 'depthcharge') then return nil end
        if find(stem, 'torpedo') then return 'echo' end
        if find(stem, 'missile') then return 'icicle' end
        return Stem[stem]
    end,
    Beam = function() return 'beam' end,
    Sounds = {
        Select = { land = 'select_land', air = 'select_air', naval = 'select_naval', structure = 'select_structure' },
        Move = { land = 'move_land', air = 'move_air', naval = 'move_naval', structure = 'hum' }, MoveT4 = 'move_t4', MoveSub = 'move_naval',
        Death = { 'death_t1', 'death_t2', 'death_t3', 'death_t4' }, DeathCommander = 'death_commander', Step = 'damage', Construct = 'construct', Reclaim = 'reclaim', Activate = 'activate', Ready = 'ready',
        ShieldOn = 'shield_on', ShieldOff = 'shield_off', BeamLoop = 'beam',
    },
    Common = function(bp, id, tier, all)
        local kind = sub(id, 3, 3)
        bp.SizeY = HOEHE[id] or bp.SizeY
        if kind == 'l' and bp.Physics.MotionType == 'RULEUMT_Land' then hover(bp, all.Unit.xsl0203, 0.15); ability(bp, 'Hover') end
        if kind ~= 'b' and kind ~= 'm' then ability(bp, 'Facet Armor: absorbs the first hit every 12 s') else ability(bp, 'Crystal Growth: gains health over time') end
    end,
}

Pre = {
    -- T4: schwebender Obelisk, bewaffnet aus fünf Vorlagen
    xkl0403 = function(bp, all)
        local lance, l = mount(weapon(all, 'xsb2301', 'MainGun'), 'Lance'), mount(weapon(all, 'xsl0203', 'TauCannon01'), 'ArcLeft')
        lance.Damage, lance.MaxRadius, lance.BeamLifetime, lance.RateOfFire = 390, 50, 1.0, 0.33
        l.Damage, l.MaxRadius, l.RateOfFire, l.ProjectileLifetime = 525, 42, 1, 2
        local r = mount(table.deepcopy(l), 'ArcRight')
        local m, a = mount(weapon(all, 'xsl0304', 'MainGun'), 'Mortar'), mount(weapon(all, 'xsl0205', 'AAGun'), 'AA')
        m.Damage, m.DamageRadius, m.DamageFriendly, m.EnergyRequired, m.EnergyDrainPerSecond, m.RateOfFire = 1650, 6, false, nil, nil, 0.1
        a.Damage, a.MaxRadius = 110, 44
        bp.Weapon = { lance, l, r, m, a }
    end,
    xkl0204 = function(bp) bp.Weapon = nil end,
    -- Der zweiten Raketenabwehr der Vorlage fehlt die Abwehrkennung. Sie nahm der Flak ein Geschütz weg, und die letzte Flak schoss aus einem Vorlagenknochen.
    xks0302 = function(bp) for _, w in bp.Weapon do if w.Label == 'AntiMissile' then w.RangeCategory = 'UWRC_Countermeasure' end end end,
}

Tweak = {
    -- sonst fliegt das Schiff bei nahem Ziel rund 1000 Felder davon, statt zu wenden (auch die LOUD-Vorlage)
    xka0402 = function(bp) bp.Air.BreakOffIfNearNewTarget = false end,
    xkb6201 = function(bp) station(bp, 2, 'xkb6301'); base(bp, 2, 2, 3) end,
    xkb6301 = function(bp) station(bp, 3, 'xkb6201'); base(bp, 2, 2, 5) end,
    xkb6202 = function(bp)
        special(bp, 2, 'icon_structure2_counterintel', 110); base(bp, 3, 4, 5)
        health(bp, 1900, 4); cost(bp, 480, 6200, 720)
        ability(bp, 'Stasis Field: halves enemy speed on land, sea and air (range 24)')
    end,
    xkb6302 = function(bp)
        special(bp, 3, 'icon_structure3_shield', 380); base(bp, 4, 4, 6)
        health(bp, 5200, 8); cost(bp, 1650, 24000, 2100)
        ability(bp, 'Mirror Field: returns enemy projectiles to the shooter (range 13)')
        ability(bp, 'Beams and strategic missiles pass through')
    end,
    xkb6303 = function(bp)
        special(bp, 3, 'icon_structure3_directfire', 90); base(bp, 2, 2, 5)
        health(bp, 3400, 6); cost(bp, 620, 7800, 850)
        bp.Defense.SurfaceThreatLevel = 40
        ability(bp, 'Resonance Web: links with up to 3 pylons (range 34) and cuts everything between them')
    end,
    xkl0403 = function(bp)
        experimental(bp)
        cats(bp, { 'TANK' }, { 'INDIRECTFIRE', 'ANTIAIR', 'OVERLAYANTIAIR', 'OVERLAYINDIRECTFIRE' })
        bp.General.CapCost = 5
        health(bp, 52000, 60); cost(bp, 21000, 440000, 44000)
        bp.Defense.SurfaceThreatLevel, bp.Defense.AirThreatLevel = 560, 40
        local p = bp.Physics
        p.Elevation, p.MaxSpeed, p.MaxSpeedReverse, p.MaxAcceleration, p.MaxBrake, p.TurnRate, p.TurnFacingRate = 0.4, 2.2, 1.6, 1.0, 1.4, 30, 30
        size(bp, 3, 7, 3)
        bp.Intel.VisionRadius = 48
        bp.AI = { GuardScanRadius = 48, GuardReturnRadius = 60 }
        bp.Veteran = { Level1 = 25, Level2 = 50, Level3 = 75, Level4 = 100, Level5 = 125 }
        ability(bp, 'Anti-Air')
    end,
    xkb2310 = function(bp)
        cats(bp, { 'BUILTBYTIER2ENGINEER', 'BUILTBYTIER2COMMANDER', 'TECH2' }, { 'TECH3', 'BUILTBYTIER3ENGINEER', 'BUILTBYTIER3COMMANDER', 'BUILTBYTIER4COMMANDER' })
        health(bp, 7400, 14); cost(bp, 2100, 26000, 2100)
        bp.Defense.SurfaceThreatLevel, bp.Economy.RebuildBonusIds, bp.Intel.VisionRadius = 75, { 'xkb2310' }, 40
        bp.SizeX, bp.SizeY, bp.SizeZ = 1.4, 3.6, 1.4
        local w = bp.Weapon[1]
        w.Damage, w.MaxRadius, w.TurretPitchRange, w.TurretYawRange, w.BeamLifetime = 165, 56, 60, 180, 0.7
    end,
    xkl0204 = function(bp)
        cats(bp, { 'DIRECTFIRE', 'TANK', 'SHOWATTACKRETICLE', 'OVERLAYDIRECTFIRE' }, {})
        health(bp, 1100, 4); cost(bp, 320, 3200, 1600)
        bp.Defense.SurfaceThreatLevel = 4
        ability(bp, 'Cryo Field: slows enemies within range 14')
        bp.General.CommandCaps.RULEUCC_Attack, bp.General.CommandCaps.RULEUCC_RetaliateToggle = false, false
    end,
    xkb4401 = function(bp)
        experimental(bp, 'icon_structure4_shield')
        bp.General.CapCost = 5
        health(bp, 12000, 40); cost(bp, 14000, 420000, 26000)
        bp.Economy.MaintenanceConsumptionPerSecondEnergy, bp.Economy.RebuildBonusIds = 2600, { 'xkb4401' }
        local s = bp.Defense.Shield
        s.ShieldMaxHealth, s.ShieldSize, s.ShieldRegenRate, s.ShieldVerticalOffset, s.ShieldRechargeTime = 98000, 90, 440, -9, 45
        base(bp, 5, 12, 7)
        bp.BuildIconSortPriority = 16
        ability(bp, 'Experimental')
    end,
}
