-- Vorath: Stammdaten und Ableitung der Blueprints aus LOUD-Vorlagen.
-- Läuft per doscript in der Blueprint-Phase (kein import möglich) und liefert Create(all).
-- Dieselbe Datei legt jede Rasse an, die in Rassen steht: welche, sagt das zuvor geladene rigs.lua (Anfang der Kennungen).
-- Alle Tabellen hier sind mit Vorath-Kennungen geschrieben; vr() und own() rechnen um.

local lower, find, sub, gsub = string.lower, string.find, string.sub, string.gsub

local Rassen = {   -- Fraktionsname, Kategorie, Texturordner
    vr = { 'Vorath', 'VORATH', '/textures/vorath/' },
    th = { 'Thyrax', 'THYRAX', '/textures/thyrax/' },   -- THYRAX
}
local K = sub(next(Rigs), 1, 2)
local NAME, KAT = Rassen[K][1], Rassen[K][2]
local function vr(id) return 'vr'..sub(id, 3) end     -- Kennung der Rasse -> Vorath-Kennung
local function own(id) return K..sub(id, 3) end       -- Vorath-Kennung -> Kennung der Rasse

Morph = {   -- Metamorphose: Einheit -> Zielform, nötige Fabrikstufe
    vrl0104 = { 'vrl0101', 1 }, vrl0101 = { 'vrl0201', 2 }, vrl0107 = { 'vrl0206', 2 }, vrl0105 = { 'vrl0203', 2 }, vrl0106 = { 'vrl0208', 2 },
    vrl0201 = { 'vrl0301', 3 }, vrl0208 = { 'vrl0304', 3 }, vrl0202 = { 'vrl0302', 3 }, vrl0204 = { 'vrl0305', 3 },
    vra0102 = { 'vra0204', 2 }, vra0204 = { 'vra0301', 3 }, vra0105 = { 'vra0201', 2 }, vra0201 = { 'vra0303', 3 }, vra0103 = { 'vra0302', 3 },
}
Synapse = { vrl0001 = 22, vrl0309 = 26, vrl0306 = 26, vrl0402 = 34, vrb0108 = 24, vrb0208 = 34, vrb0308 = 46, vrb0406 = 90 }
Brood = {   -- Brutkammern: Nachkomme, Sekunden, höchstens gleichzeitig
    vrl0306 = { 'vrl0104', 14, 8 }, vrl0402 = { 'vrl0101', 12, 10 }, vrn0302 = { 'vra0102', 20, 6 }, vra0402 = { 'vra0102', 9, 12 },
}

Kinds = {
    acid              = { 0.86, 'Acid Gland',        'acid',      'Corrosive Acid: keeps dissolving armor',            1, 1.0 },
    acid_heavy        = { 0.86, 'Heavy Acid Gland',  'acid',      'Corrosive Acid: keeps dissolving armor',            1, 1.7 },
    plasma            = { 0.92, 'Bioplasma Gland',   'plasma',    'Bioplasma: burns units next to the target',         2, 1.0 },
    plasma_rapid      = { 0.92, 'Rapid Plasma Gland','plasma',    'Bioplasma: burns units next to the target',         2, 0.9 },
    heavy_plasma      = { 0.92, 'Heavy Plasma Maw',  'heavy',     'Bioplasma: burns units next to the target',         3, 1.3 },
    plasma_experimental={ 0.92, 'Titan Plasma Maw',  'heavy',     'Bioplasma: burns units next to the target',         3, 2.6 },
    bone              = { 0.88, 'Bone Spines',       'bone',      'Bone Splinters: shards hit further enemies',        4, 1.2 },
    flak              = { 0.88, 'Bone Flak',         'bone',      'Bone Splinters: shards hit further enemies',        8, 1.4 },
    interceptor       = { 0.92, 'Stinger Bolts',     'plasma',    'Bioplasma: burns units next to the target',        10, 0.8 },
    spore             = { 0.80, 'Spore Mortar',      'spore',     'Spore Cloud: poisons the impact area',              5, 1.2 },
    spore_heavy       = { 0.80, 'Heavy Spore Mortar','spore',     'Spore Cloud: poisons the impact area',              5, 2.2 },
    bomb              = { 0.80, 'Spore Bombs',       'spore',     'Spore Cloud: poisons the impact area',              9, 1.5 },
    siege             = { 0.86, 'Siege Spore',       'heavy',     'Spore Cloud: poisons the impact area',             11, 2.0 },
    missile           = { 0.88, 'Living Missiles',   'missile',   'Corrosive Acid: keeps dissolving armor',            6, 0.9 },
    missile_heavy     = { 0.88, 'Living Missiles',   'missile',   'Corrosive Acid: keeps dissolving armor',            6, 1.5 },
    torpedo           = { 0.88, 'Lamprey Torpedoes', 'torpedo',   'Corrosive Acid: keeps dissolving armor',            7, 0.9 },
    torpedo_heavy     = { 0.88, 'Lamprey Torpedoes', 'torpedo',   'Corrosive Acid: keeps dissolving armor',            7, 1.4 },
}
-- Energiegeschosse: Farbe des wabernden Kerns (Liste wie in tools/geschosse.py); alle anderen sind feste Körper
Glut = { acid = 'acid', acid_heavy = 'acid', plasma = 'plasma', plasma_rapid = 'plasma', heavy_plasma = 'heavy', plasma_experimental = 'heavy', siege = 'heavy', interceptor = 'plasma' }
local Direct = { acid=1, acid_heavy=1, plasma=1, plasma_rapid=1, heavy_plasma=1, plasma_experimental=1, bone=1 }
local ByTier = { 'acid', 'plasma', 'heavy_plasma', 'plasma_experimental' }

local function str(v) return type(v) == 'string' end

local function kindOf(id, tier, w, stem, first, primary)
    if find(stem, 'antitorp') or find(stem, 'decoy') or find(stem, 'warhead') or find(stem, 'antinuke') or find(stem, 'strategicmissile') or find(stem, 'null') or find(stem, 'depthcharge') then return nil end
    local heavy = ''
    if tier > 2 then heavy = '_heavy' end
    if find(stem, 'torpedo') then return 'torpedo'..heavy end
    if first and primary and Kinds[primary] and not find(primary, 'torpedo') then return primary end
    local air = w.RangeCategory == 'UWRC_AntiAir' or find(stem, '^caa') or find(stem, '^saa')
    if find(stem, 'bomb') then return 'bomb' end
    if find(stem, 'missile') or find(stem, 'rocket') then
        if air then return 'interceptor' end
        return 'missile'..heavy
    end
    if air then
        if sub(id, 3, 3) == 'a' then return 'interceptor' end
        return 'flak'
    end
    if find(stem, 'artillery') or find(stem, 'grenade') or find(stem, 'shell') then return 'spore'..heavy end
    if primary and Direct[primary] then return primary end
    return ByTier[tier]
end

local function set(list) local r = {} for _, v in list do r[v] = true end return r end
local function cats(bp, drop, add)
    local d, t = set(drop), {}
    for _, c in bp.Categories do if not d[c] then table.insert(t, c) end end
    for _, c in add do table.insert(t, c) end
    bp.Categories = t
end
local function swap(bp, from, to)
    for i, c in bp.Categories do bp.Categories[i] = gsub(c, from, to) end
end
local function cost(bp, m, e, t)
    local c = bp.Economy
    c.BuildCostMass, c.BuildCostEnergy, c.BuildTime = m, e, t
end
local function health(bp, h, r)
    bp.Defense.Health, bp.Defense.MaxHealth, bp.Defense.RegenRate = h, h, r
end
local function grow(bp, f)
    for _, k in { 'SizeX', 'SizeY', 'SizeZ', 'SelectionSizeX', 'SelectionSizeZ', 'LifeBarSize', 'LifeBarOffset' } do if bp[k] then bp[k] = bp[k] * f end end
    local p = bp.Physics
    for _, k in { 'MeshExtentsX', 'MeshExtentsY', 'MeshExtentsZ' } do if p[k] then p[k] = p[k] * f end end
    if p.MotionType == 'RULEUMT_None' and bp.Footprint then
        local a = math.floor(bp.Footprint.SizeX * f + 0.5)
        local s = math.max(a, math.floor((p.SkirtSizeX or bp.Footprint.SizeX) * f / 2 + 0.5) * 2)
        if math.mod(s - a, 2) == 1 then s = s + 1 end
        bp.Footprint.SizeX, bp.Footprint.SizeZ, p.SkirtSizeX, p.SkirtSizeZ, p.SkirtOffsetX, p.SkirtOffsetZ = a, a, s, s, (a - s) / 2, (a - s) / 2
        p.OccupyRects = nil
    end
end
local function experimental(bp, icon)
    local drop = {}
    for _, c in bp.Categories do if find(c, '^BUILTBY') or find(c, '^TECH') then table.insert(drop, c) end end
    cats(bp, drop, { 'EXPERIMENTAL', 'BUILTBYTIER3ENGINEER', 'BUILTBYTIER4COMMANDER', 'NEEDMOBILEBUILD', 'DRAGBUILD' })
    bp.General.UpgradesTo, bp.General.UpgradesFrom, bp.General.UpgradesFromBase = nil, nil, nil
    bp.StrategicIconName, bp.StrategicIconSortPriority = icon or 'icon_experimental_generic', 1
    bp.Defense.ArmorType = bp.Physics.MotionType == 'RULEUMT_None' and 'Structure' or 'Experimental'
end

local function special(bp, tier, power, name)
    cats(bp, { 'COUNTERINTELLIGENCE', 'OVERLAYCOUNTERINTEL', 'SORTINTEL' }, { 'SORTDEFENSE' })
    if tier == 3 then cats(bp, { 'TECH2', 'BUILTBYTIER2ENGINEER', 'BUILTBYTIER2COMMANDER', 'BUILTBYTIER3ENGINEER', 'BUILTBYTIER3COMMANDER' }, { 'TECH3', 'BUILTBYTIER3ENGINEER', 'BUILTBYTIER3COMMANDER' }) end
    bp.Intel = { VisionRadius = 20 }
    bp.General.ToggleCaps, bp.General.OrderOverrides = { RULEUTC_ProductionToggle = true }, {}
    bp.General.UpgradesTo, bp.General.UpgradesFrom, bp.Weapon = nil, nil, nil
    bp.Economy.MaintenanceConsumptionPerSecondEnergy, bp.Economy.RebuildBonusIds = power, { bp.BlueprintId }
    bp.Display.Abilities = { name }
end

Pre = {}     -- vor der Ableitung (ausbau.lua)
-- Einheiten, die mehr als nur neue Gestalt und Waffen bekommen
Tweak = {
    vrb0224 = function(bp)
        special(bp, 2, 90, 'Healing Pool: regenerates all friendly units and buildings nearby (range 26)')
        health(bp, 1700, 12); cost(bp, 420, 5200, 640)
        bp.StrategicIconName = 'icon_structure2_engineer'
    end,
    vrb0322 = function(bp)
        special(bp, 3, 180, 'Parasite Spores: land units dying nearby hatch as your brood (range 24)')
        health(bp, 4200, 18); cost(bp, 1500, 19000, 1900)
        bp.StrategicIconName = 'icon_structure3_generic'
    end,
    vrl0310 = function(bp, all)
        local a = all.Unit.xsl0203
        bp.Weapon = nil
        cats(bp, { 'DIRECTFIRE', 'BOT', 'TANK', 'OVERLAYDIRECTFIRE', 'SHOWATTACKRETICLE', 'STEALTH' }, { 'HOVER', 'AMPHIBIOUS' })
        local P = bp.Physics
        P.MotionType, P.Elevation, P.BankingSlope, P.RotateBodyWhileMoving = a.Physics.MotionType, 0.5, a.Physics.BankingSlope, a.Physics.RotateBodyWhileMoving
        P.BuildOnLayerCaps, bp.Footprint = table.deepcopy(a.Physics.BuildOnLayerCaps), table.deepcopy(a.Footprint)
        bp.General.CommandCaps.RULEUCC_Attack, bp.General.CommandCaps.RULEUCC_RetaliateToggle = false, false
        bp.General.ToggleCaps, bp.General.OrderOverrides = { RULEUTC_ProductionToggle = true }, {}
        bp.Defense.SurfaceThreatLevel = 5
        health(bp, 3400, 24); cost(bp, 880, 9800, 3400)
        P.MaxSpeed = 2.6
        P.TurnFacingRate = math.max(P.TurnFacingRate or 0, P.TurnRate or 0, 45)
        bp.Intel.RadarStealth, bp.Economy.MaintenanceConsumptionPerSecondEnergy = nil, 70
        bp.StrategicIconName = 'icon_land3_engineer'
        table.insert(bp.Display.Abilities, 'Nurturing Glands: regenerates all friendly units nearby (range 20)')
        table.insert(bp.Display.Abilities, 'Hover')
        grow(bp, 1.4)
    end,
    vrl0107 = function(bp, all)
        local a = all.Unit.url0203
        bp.Physics.MotionType, bp.Footprint = a.Physics.MotionType, table.deepcopy(a.Footprint)
        bp.Physics.BuildOnLayerCaps = table.deepcopy(a.Physics.BuildOnLayerCaps)
        bp.Physics.MaxSpeed = bp.Physics.MaxSpeed * 0.92
        cats(bp, {}, { 'AMPHIBIOUS' })
        cost(bp, bp.Economy.BuildCostMass * 1.15, bp.Economy.BuildCostEnergy * 1.15, bp.Economy.BuildTime * 1.1)
        bp.StrategicIconSortPriority = (bp.StrategicIconSortPriority or 100) + 1
        table.insert(bp.Display.Abilities, 'Amphibious')
    end,
    vrl0205 = function(bp)
        bp.Economy.MaxBuildDistance = 14
        table.insert(bp.Display.Abilities, 'Biomass: devours wrecks nearby and heals')
    end,
    vrl0304 = function(bp)
        swap(bp, 'TIER2', 'TIER3'); swap(bp, 'TECH2', 'TECH3')
        health(bp, bp.Defense.MaxHealth * 2.6, bp.Defense.RegenRate * 2.6)
        cost(bp, bp.Economy.BuildCostMass * 2.8, bp.Economy.BuildCostEnergy * 2.8, bp.Economy.BuildTime * 2.8)
        for _, w in bp.Weapon do w.Damage, w.MaxRadius = w.Damage * 2.6, w.MaxRadius + 8 end
        bp.Defense.AirThreatLevel = (bp.Defense.AirThreatLevel or 10) * 2.6
        bp.StrategicIconName = 'icon_land3_antiair'
        grow(bp, 1.3)
    end,
    vrl0306 = function(bp)
        bp.Weapon = nil
        cats(bp, { 'DIRECTFIRE', 'BOT', 'TANK', 'OVERLAYDIRECTFIRE', 'SHOWATTACKRETICLE', 'STEALTH' }, {})
        bp.General.CommandCaps.RULEUCC_Attack, bp.General.CommandCaps.RULEUCC_RetaliateToggle = false, false
        bp.General.ToggleCaps = {}
        bp.Defense.SurfaceThreatLevel = 10
        health(bp, 6200, 22); cost(bp, 1350, 15000, 5200)
        bp.Physics.MaxSpeed = 2.1
        bp.Intel.RadarStealth, bp.Economy.MaintenanceConsumptionPerSecondEnergy = nil, nil
        bp.StrategicIconName = 'icon_land3_generic'
        grow(bp, 1.4)
    end,
    vrl0403 = function(bp)
        experimental(bp)
        health(bp, 21000, 60); cost(bp, 15000, 330000, 32000)
        local s = bp.Defense.Shield
        s.ShieldMaxHealth, s.ShieldSize, s.ShieldRegenRate, s.ShieldVerticalOffset = 52000, 46, 260, -6
        bp.Physics.MaxSpeed = 1.7
        bp.Economy.MaintenanceConsumptionPerSecondEnergy = 1400
        bp.General.CapCost = 5; bp.Transport = nil
        grow(bp, 2.4)
    end,
    vrb0314 = function(bp)
        swap(bp, 'TIER2', 'TIER3'); swap(bp, 'TECH2', 'TECH3'); swap(bp, 'TECH1', 'TECH3')
        health(bp, bp.Defense.MaxHealth * 3, 15)
        cost(bp, bp.Economy.BuildCostMass * 2.5, bp.Economy.BuildCostEnergy * 2.5, bp.Economy.BuildTime * 2)
    end,
    vrb0403 = function(bp)
        experimental(bp, 'icon_experimental_generic')
        health(bp, 14000, 60); cost(bp, 14000, 420000, 26000)
        local s = bp.Defense.Shield
        s.ShieldMaxHealth, s.ShieldSize, s.ShieldRegenRate, s.ShieldVerticalOffset = 95000, 92, 420, -10
        bp.Economy.MaintenanceConsumptionPerSecondEnergy = 2600
        grow(bp, 1.9)
    end,
    vrb0404 = function(bp)
        experimental(bp)
        health(bp, 42000, 90); cost(bp, 12000, 240000, 24000)
        bp.Economy.BuildRate = bp.Economy.BuildRate * 3.2
        -- Die Vorlage (T3-Landfabrik) kennt nur BUILTBYTIER3FACTORY, Experimentals tragen BUILTBYTIER3ENGINEER oder BUILTBYTIER4COMMANDER
        for _, c in { 'LAND', 'AIR' } do table.insert(bp.Economy.BuildableCategory, 'EXPERIMENTAL '..KAT..' MOBILE '..c) end
        grow(bp, 1.2)
    end,
    vrb0406 = function(bp)
        experimental(bp, 'icon_experimental_generic')
        health(bp, 12000, 60); cost(bp, 9000, 280000, 20000)
        for _, k in { 'OmniRadius', 'RadarRadius', 'VisionRadius' } do if bp.Intel[k] then bp.Intel[k] = bp.Intel[k] * 1.5 end end
        bp.Economy.MaintenanceConsumptionPerSecondEnergy = (bp.Economy.MaintenanceConsumptionPerSecondEnergy or 2000) * 1.4
        grow(bp, 1.5)
    end,
}

-- Klänge: alle Schlüssel der Vorlage auf die eigene Klangbank legen, Durchsagen bleiben
local function snd(cue, weapon) return Sound { Bank = NAME..'Sounds', Cue = K..'_'..cue, LodCutoff = weapon and 'Weapon_LodCutoff' or 'UnitMove_LodCutoff' } end
local Layer = { l = 'land', a = 'air', n = 'naval', b = 'structure' }
local function audio(bp, id, tier)
    local A, l = {}, Layer[sub(id, 3, 3)]
    local move = 'move_'..l..'_loop'
    if tier == 4 then move = 'move_experimental_loop' elseif bp.Physics.MotionType == 'RULEUMT_SurfacingSub' then move = 'move_sub_loop' end
    local death = 'death_t'..tier
    if vr(id) == 'vrl0001' then death = 'death_commander' end
    for k, v in bp.Audio or {} do
        if k == 'UISelection' then A[k] = snd('select_'..l)
        elseif k == 'Killed' or k == 'Destroyed' or k == 'DeathExplosion' or k == 'AmphibiousFloatingKilledOnLand' then A[k] = snd(death)
        elseif find(k, 'Move') or find(k, 'Submerge') or find(k, 'Surface') then A[k] = snd(move)
        elseif find(k, 'FootFall') then A[k] = snd('damage_minor')
        elseif find(k, 'Construct') then A[k] = snd('construction_grow')
        elseif find(k, 'Reclaim') or find(k, 'Capture') then A[k] = snd('construction_reclaim')
        elseif find(k, 'Activate') or find(k, 'Open') or find(k, 'Close') or k == 'NukeCharge' then A[k] = snd('shield_recharge')
        elseif find(k, 'DoneBeingBuilt') or k == 'CommanderArrival' or k == 'EnhanceStart' then A[k] = snd('construction_hatch')
        else A[k] = v end
    end
    if bp.Defense.Shield and bp.Defense.Shield.ShieldMaxHealth then A.ShieldOn, A.ShieldOff = snd('shield_activate'), snd('shield_collapse') end
    bp.Audio = A
    for _, w in bp.Weapon or {} do
        local old, k = w.Audio or {}, w.VKind
        if not k and str(w.ProjectileId) and find(lower(w.ProjectileId), 'strategic') then k = 'strategic' end
        if k and w.WeaponCategory ~= 'Death' then
            w.Audio = { Fire = snd(k..'_fire', true) }
            if old.FireUnderWater then w.Audio.FireUnderWater = w.Audio.Fire end
            if old.BeamStart or old.BeamLoop then w.Audio.BeamStart, w.Audio.BeamLoop = w.Audio.Fire, snd('move_structure_looped', true) end
        end
    end
end

local Race = { CYBRAN = 1, UEF = 1, AEON = 1, SERAPHIM = 1 }
local function vor(c) return gsub(gsub(gsub(gsub(c, 'CYBRAN', KAT), 'UEF', KAT), 'AEON', KAT), 'SERAPHIM', KAT) end
local function mapIds(t, ids)
    for k, v in t do
        if type(v) == 'table' then mapIds(v, ids) elseif str(v) and ids[lower(v)] then t[k] = ids[lower(v)] end
    end
end

local function mesh(bp, id, rig, all)
    local d, f = bp.Display, rig.Files or id
    local lods = {}
    for i, l in stufen(id, d) do
        local n = '1'
        if i == 1 then n = '0' end
        local t = Rassen[sub(rig.Mesh, 1, 2)][3]..rig.Mesh..'_'
        table.insert(lods, { LODCutoff = l.LODCutoff, ShaderName = 'Unit', MeshName = '/units/'..f..'/'..f..'_lod'..n..'.scm', AlbedoName = t..'albedo.dds', SpecularName = t..'specteam.dds', NormalsName = t..'normalsts.dds' })
    end
    if rig.Platz then d.UniformScale = (all.Unit[Rigs[rig.Platz].From].Display.UniformScale or 1) * rig.Faktor end   -- noch ohne eigenes Modell
    d.Mesh, d.MeshBlueprint = { IconFadeInZoom = d.Mesh and d.Mesh.IconFadeInZoom or 130, LODs = lods }, nil
end

-- Geschütze der Vorlage auf die Geschützknochen des Modells legen; überzählige Geschütze teilen sich den Schaden
local function turrets(bp, rigs)
    local n = table.getn(rigs)
    if n == 0 or not bp.Weapon then return end
    -- das Aufklappen der Vorlage entfällt; bleibt der Vermerk stehen, löst die Engine nie einen Schuss aus
    if bp.AI then bp.AI.NeedUnpack = nil end
    local keys, nk = {}, 0
    for _, w in bp.Weapon do
        local b = w.TurretBonePitch or w.TurretBoneYaw
        if b and w.TurretBoneMuzzle and not keys[b] and w.RangeCategory ~= 'UWRC_Countermeasure' then nk = nk + 1; keys[b] = nk end
    end
    if nk == 0 then return end
    local new = {}
    for wi, w in bp.Weapon do
        local k = keys[w.TurretBonePitch or w.TurretBoneYaw or '']
        if k and k <= n then
            local mine = {}
            for j = 1, n do if math.mod(j - 1, nk) + 1 == k then table.insert(mine, rigs[j]) end end
            local m = table.getn(mine)
            for j, r in mine do
                local c = w
                if j > 1 then c = table.deepcopy(w) end
                c.TurretBoneYaw, c.TurretBonePitch, c.TurretBoneMuzzle = r..'_Turret', r..'_Barrel', r..'_Muzzle'
                c.TurretDualManipulators, c.TurretBoneDualYaw, c.TurretBoneDualPitch, c.TurretBoneDualMuzzle, c.TurretBoneAimControl2 = nil, nil, nil, nil, nil
                c.WeaponUnpacks, c.WeaponUnpackAnimation, c.WeaponUnpackAnimationRate, c.WeaponUnpackAnimatorPrecedence, c.WeaponUnpackLocksMotion, c.WeaponRepackTimeout = nil, nil, nil, nil, nil, nil
                c.RackRecoilDistance, c.RackSlavedToTurret, c.AnimationReload = 0, nil, nil
                for _, rack in c.RackBones or {} do
                    rack.RackBone, rack.TelescopeBone, rack.HideMuzzle = r..'_Barrel', nil, nil
                    for i, _ in rack.MuzzleBones do rack.MuzzleBones[i] = r..'_Muzzle' end
                end
                if m > 1 then c.VShare = m end
                if K ~= 'vr' then c.VOrig = wi end   -- Kopien derselben Waffe verschießen dasselbe (die Vorath bleiben, wie sie waren)
                table.insert(new, c)
            end
        else
            table.insert(new, w)
        end
    end
    for _, w in new do if w.VShare and w.Damage then w.Damage = w.Damage / w.VShare end end
    bp.Weapon = new
end

local function clone(all, id, R, ids)
    local old = all.Unit[R.From]
    if not old then WARN(KAT..': Vorlage fehlt: '..R.From) return end
    local bp, tier = table.deepcopy(old), tonumber(sub(id, 5, 5))
    if tier == 0 then tier = 1 end
    if Pre[vr(id)] then Pre[vr(id)](bp, all) end
    local G, D, C = bp.General, bp.Display, bp.Economy
    bp.BlueprintId, bp.Source = id, '/units/'..id..'/'..id..'_unit.bp'
    G.FactionName, G.UnitName = NAME, R.Name
    bp.Interface = bp.Interface or {}
    if R.Desc then bp.Description, bp.Interface.HelpText = R.Desc, R.Desc end
    local bones = G.BuildBones
    G.BuildBones = nil
    mapIds(G, ids)
    G.BuildBones = bones
    for i, c in bp.Categories do if Race[c] then bp.Categories[i] = KAT end end
    for _, k in { 'UpgradesTo', 'UpgradesFrom', 'UpgradesFromBase' } do
        local v = G[k]
        if str(v) and v ~= '' and v ~= 'none' and sub(lower(v), 1, 3) ~= K..sub(id, 3, 3) then G[k] = nil end
    end
    if C then
        mapIds(C, ids)
        local t = {}
        for _, c in C.BuildableCategory or {} do
            c = vor(c)
            if not find(lower(c), '^%a%a%a%d%d%d%d$') or sub(lower(c), 1, 2) == K then table.insert(t, c) end
        end
        if C.BuildableCategory then C.BuildableCategory = t end
        if C.BuildCostMass then C.BuildCostMass, C.BuildCostEnergy, C.BuildTime = math.ceil(C.BuildCostMass * 0.92), math.ceil(C.BuildCostEnergy * 0.95), math.ceil(C.BuildTime * 0.85) end
    end
    for _, e in bp.Enhancements or {} do
        if type(e) == 'table' and str(e.BuildableCategoryAdds) then e.BuildableCategoryAdds = vor(e.BuildableCategoryAdds) end
    end
    mesh(bp, id, R, all)
    if R.High then      -- eigene Gebäude sind oft höher als die Vorlage: Trefferkasten mitwachsen lassen
        local h = R.High * (D.UniformScale or 1) * 0.85
        bp.SizeY = math.max(bp.SizeY or 0, h)
        if bp.Physics then bp.Physics.MeshExtentsY = math.max(bp.Physics.MeshExtentsY or 0, h) end
    end
    D.Abilities = D.Abilities or {}
    if bp.DroneData then     -- Tempest-Vorlage: Aeon-Drohnen samt Bedienknöpfen weglassen (Skript: rassen/vorlagen.lua)
        bp.DroneData = nil
        for i = table.getn(D.Abilities), 1, -1 do if find(D.Abilities[i], 'Drone') then table.remove(D.Abilities, i) end end
        for _, k in { 'ToggleCaps', 'OrderOverrides' } do
            local c = bp.General[k]
            if c then c.RULEUTC_SpecialToggle, c.RULEUTC_WeaponToggle = nil, nil end
        end
    end
    D.Tarmacs, D.AnimationDeath, D.AnimationWalk = nil, nil, nil
    for _, l in D.MovementEffects or {} do if type(l) == 'table' then l.Treads = nil end end
    if R.Motion then
        D.VorathMotion, D.VorathWalk = '/units/'..(R.Files or id)..'/'..(R.Files or id)..'_motion.sca', R.Stride and true
        D.VorathRate = 0.6
        if R.Stride then
            D.VorathRate = math.max(0.5, math.min(R.Cap or 2.6, (bp.Physics.MaxSpeed or 2) / (2 * R.Stride * (D.UniformScale or 1))))
            D.AnimationWalk, D.AnimationWalkRate = D.VorathMotion, D.VorathRate
        end
    end
    Bones(bp, id, R, R.Body, R.Arm)
    -- Technikstationen haben keinen Emitter: dort bauen die Fangarme (units.lua wählt die nächsten)
    if G.BuildBones and (vr(id) == 'vrb0116' or vr(id) == 'vrb0217' or vr(id) == 'vrb0315') then
        local t = {}
        for i = 0, 7 do t[i + 1] = 'V_Arm'..i..'_2' end
        G.BuildBones.BuildEffectBones = t
    end

    local F = bp.Defense
    if F and F.MaxHealth then
        F.MaxHealth = math.ceil(F.MaxHealth * 0.86)
        F.Health = F.MaxHealth
        F.RegenRate = math.max((F.RegenRate or 0) * 2.5, F.MaxHealth * 0.0025, 1)
        if F.Shield and F.Shield.Mesh then
            F.Shield.Mesh, F.Shield.MeshZ, F.Shield.ImpactEffects = '/effects/entities/AeonShield01/AeonShield01_mesh', '/effects/entities/Shield01/Shield01z_mesh', 'AeonShieldHit01'
        end
    end

    turrets(bp, R.Rigs)
    local seen, first, lead = {}, true, nil
    for _, w in bp.Weapon or {} do
        local kind, orig = nil, w.VOrig
        w.VOrig = nil
        if str(w.ProjectileId) and w.ProjectileId ~= '' and w.WeaponCategory ~= 'Death' then
            local _, _, stem = find(lower(w.ProjectileId), '^/projectiles/([%w_]+)/')
            kind = stem and kindOf(id, tier, w, stem, first or (orig and orig == lead), R.Weapon)
            if kind then
                local pid = '/projectiles/vr_'..kind..'_'..stem..'/vr_'..kind..'_'..stem..'_proj.bp'
                if not all.Projectile[pid] then
                    local src = all.Projectile['/projectiles/'..stem..'/'..stem..'_proj.bp']
                    if src then
                        local p, m = table.deepcopy(src), string.format('/meshes/vorath/vrp%04d_', Kinds[kind][5])
                        p.BlueprintId, p.Source, p.ScriptModule, p.ScriptClass = pid, pid, nil, nil
                        p.Display = p.Display or {}
                        p.Display.MeshBlueprint, p.Display.UniformScale = nil, Kinds[kind][6]
                        p.Display.Mesh = { LODs = { { LODCutoff = 220, ShaderName = 'Unit', MeshName = m..'lod0.scm', AlbedoName = m..'albedo.dds', SpecularName = m..'specteam.dds' } } }
                        if Glut[kind] then local g = '/textures/vorath/fx/g_glut_'..Glut[kind] p.Display.Mesh.LODs[1] = { LODCutoff = 220, ShaderName = 'OuterCloud', MeshName = m..'lod0.scm', AlbedoName = g..'_a.dds', NormalsName = g..'_b.dds' } end
                        p.Audio = { Impact = snd(kind..'_impact', true) }
                        for i, c in p.Categories or {} do if Race[c] then p.Categories[i] = 'VORATH' end end
                        all.Projectile[pid] = p
                    else
                        WARN(KAT..': Projektil fehlt: '..stem); kind = nil
                    end
                end
                if kind then w.ProjectileId = pid end
            end
        elseif w.BeamLifetime and w.RangeCategory ~= 'UWRC_Countermeasure' and (w.Damage or 0) > 0 then
            kind = R.Weapon and Direct[R.Weapon] and R.Weapon or ByTier[tier]
        end
        if kind then
            local K = Kinds[kind]
            if first then lead = orig end
            first = false
            if w.Damage then w.Damage = w.Damage * K[1] end
            w.DisplayName, w.VKind = K[2], kind
            if not seen[K[4]] then seen[K[4]] = true; table.insert(D.Abilities, K[4]) end
        end
    end
    local V = vr(id)
    if Tweak[V] then Tweak[V](bp, all) end
    if F and F.Shield and F.Shield.Eckig then eckig(all, F.Shield, id) end
    sortieren(bp); takte(bp)
    -- Hintergrund des Bausymbols: Schwebende und Amphibische zeigen Land und Wasser
    if bp.General.Icon == 'land' and bp.Physics and (bp.Physics.MotionType == 'RULEUMT_Hover' or bp.Physics.MotionType == 'RULEUMT_Amphibious' or bp.Physics.MotionType == 'RULEUMT_AmphibiousFloating') then bp.General.Icon = 'amph' end
    if R.Icon then bp.StrategicIconName = R.Icon end
    if Synapse[V] then table.insert(D.Abilities, 'Synapse: heals nearby '..NAME..' (range '..Synapse[V]..')') end
    if Brood[V] then table.insert(D.Abilities, 'Brood Chamber: hatches young on its own') end
    audio(bp, id, tier)
    if (tier > 2) and bp.Physics.MotionType ~= 'RULEUMT_None' then table.insert(D.Abilities, 'Adaptive Carapace') end
    if Morph[V] then
        G.ToggleCaps, G.OrderOverrides = G.ToggleCaps or {}, G.OrderOverrides or {}
        G.ToggleCaps.RULEUTC_SpecialToggle = true
        G.OrderOverrides.RULEUTC_SpecialToggle = { bitmapId = 'activate-weapon', helpText = 'vorath_morph' }
        table.insert(D.Abilities, 'Metamorphosis into '..Rigs[own(Morph[V][1])].Name)
    end
    return bp
end

function Create(all)
    if not all.Unit.url0001 then return end     -- z. B. ReloadBlueprint mit nur einer Datei
    local U, n = {}, 0
    for id, R in Rigs do
        local ok, bp = pcall(clone, all, id, R, Map)
        if ok then U[id] = bp else WARN(KAT..': '..id..' ('..R.From..'): '..tostring(bp)) end
    end
    for id, bp in U do all.Unit[id] = bp; n = n + 1 end
    LOG(KAT..': '..n..' Einheiten angelegt')
end
