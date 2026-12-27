-- Gemeinsamer Kern der eigenen Rassen: leitet Blueprints aus LOUD-Vorlagen ab. Läuft per doscript in der Blueprint-Phase
-- (kein import möglich). Vorher in dieselbe Umgebung laden: rigs.lua (Map, Rigs) und data.lua der Rasse (RACE, Kinds, Pre, Tweak, Extra).
local lower, find, sub, gsub = string.lower, string.find, string.sub, string.gsub
local function str(v) return type(v) == 'string' end
local Races = { CYBRAN = 1, UEF = 1, AEON = 1, SERAPHIM = 1 }

function vor(c) for r, _ in Races do c = gsub(c, r, RACE.Cat) end return c end
local function mapIds(t, ids)
    for k, v in t do
        if type(v) == 'table' then mapIds(v, ids) elseif str(v) and ids[lower(v)] then t[k] = ids[lower(v)] end
    end
end

---------------------------------------------------------------- Werkzeuge für Pre/Tweak
local function set(list) local r = {} for _, v in list do r[v] = true end return r end
function cats(bp, drop, add)
    local d, t, have = set(drop), {}, {}
    for _, c in bp.Categories do if not d[c] then table.insert(t, c); have[c] = true end end
    for _, c in add do if not have[c] then table.insert(t, c) end end
    bp.Categories = t
end
function swap(bp, from, to) for i, c in bp.Categories do bp.Categories[i] = gsub(c, from, to) end end
function cost(bp, m, e, t) local c = bp.Economy; c.BuildCostMass, c.BuildCostEnergy, c.BuildTime = m, e, t end
function health(bp, h, r) bp.Defense.Health, bp.Defense.MaxHealth, bp.Defense.RegenRate = h, h, r end
function ability(bp, a) bp.Display.Abilities = bp.Display.Abilities or {}; table.insert(bp.Display.Abilities, a) end
-- Grundfläche eines Gebäudes: a = blockierte Felder, s = Fundament
function base(bp, a, s, h)
    local p, o = bp.Physics, (a - s) / 2
    bp.Footprint = bp.Footprint or {}
    bp.Footprint.SizeX, bp.Footprint.SizeZ, p.SkirtSizeX, p.SkirtSizeZ, p.SkirtOffsetX, p.SkirtOffsetZ, p.OccupyRects = a, a, s, s, o, o, nil
    p.MeshExtentsX, p.MeshExtentsY, p.MeshExtentsZ = s * 0.8, h, s * 0.8
    bp.SizeX, bp.SizeY, bp.SizeZ, bp.SelectionSizeX, bp.SelectionSizeZ, bp.LifeBarSize, bp.LifeBarOffset = a, h, a, a * 0.8, a * 0.8, a * 1.1, a * 0.7
end
function size(bp, x, y, z)
    bp.SizeX, bp.SizeY, bp.SizeZ, bp.SelectionSizeX, bp.SelectionSizeZ, bp.LifeBarSize, bp.LifeBarOffset = x, y, z, x * 0.7, z * 0.7, x * 1.2, z * 0.7
    local p = bp.Physics; p.MeshExtentsX, p.MeshExtentsY, p.MeshExtentsZ = x * 1.1, y * 1.1, z * 1.1
end
function experimental(bp, icon)
    local drop = {}
    for _, c in bp.Categories do if find(c, '^BUILTBY') or find(c, '^TECH') or find(c, '^SIZE') then table.insert(drop, c) end end
    cats(bp, drop, { 'EXPERIMENTAL', 'BUILTBYTIER3ENGINEER', 'BUILTBYTIER4COMMANDER', 'NEEDMOBILEBUILD', 'DRAGBUILD' })
    bp.General.UpgradesTo, bp.General.UpgradesFrom, bp.General.UpgradesFromBase = nil, nil, nil
    bp.StrategicIconName, bp.StrategicIconSortPriority = icon or 'icon_experimental_generic', 1
    bp.Defense.ArmorType = bp.Physics.MotionType == 'RULEUMT_None' and 'Structure' or 'Experimental'
    bp.Transport = nil
    if bp.General.CommandCaps then bp.General.CommandCaps.RULEUCC_CallTransport = nil end
end
-- Spezialgebäude ohne Waffe aus der Vorlage des Tarnfeldgenerators
function special(bp, tier, icon, power)
    cats(bp, { 'COUNTERINTELLIGENCE', 'OVERLAYCOUNTERINTEL', 'SORTINTEL' }, { 'SORTDEFENSE' })
    if tier == 3 then cats(bp, { 'TECH2', 'BUILTBYTIER2ENGINEER', 'BUILTBYTIER2COMMANDER' }, { 'TECH3', 'BUILTBYTIER3ENGINEER', 'BUILTBYTIER3COMMANDER' }) end
    bp.Intel = { VisionRadius = 20 }
    bp.General.ToggleCaps, bp.General.OrderOverrides = { RULEUTC_ProductionToggle = true }, {}
    bp.General.UpgradesTo, bp.General.UpgradesFrom = nil, nil
    bp.Economy.MaintenanceConsumptionPerSecondEnergy, bp.Economy.RebuildBonusIds = power, { bp.BlueprintId }
    bp.StrategicIconName, bp.StrategicIconSortPriority, bp.Weapon, bp.Display.Abilities = icon, 120, nil, {}
end
function station(bp, tier, other)
    if tier == 3 then
        cats(bp, {}, { 'BUILTBYTIER3ENGINEER', 'BUILTBYTIER3COMMANDER', 'SELECTABLE' })
        bp.General.UpgradesFrom, bp.General.UpgradesTo, bp.StrategicIconName = other, nil, 'icon_structure3_engineer'
        bp.Economy.BuildCostMass, bp.Economy.BuildCostEnergy, bp.Economy.BuildTime = 1500, 9500, 760
    else
        bp.General.UpgradesTo, bp.Economy.BuildableCategory = other, { other }
    end
    bp.Economy.RebuildBonusIds = { bp.BlueprintId }
    bp.Display.Abilities = { 'Engineering Suite: assists, repairs and reclaims nearby' }
    if tier == 2 then ability(bp, 'Upgradeable') end
end
-- Fahrwerk durch Schweben ersetzen (Werte vom Schwebepanzer der Vorlagenrasse)
function hover(bp, src, elev)
    local p, a = bp.Physics, src.Physics
    p.MotionType, p.Elevation, p.BankingSlope, p.RotateBodyWhileMoving = a.MotionType, elev or a.Elevation, a.BankingSlope, a.RotateBodyWhileMoving
    p.TurnFacingRate = math.max(p.TurnFacingRate or 0, p.TurnRate or 0, 45)      -- ohne diesen Wert behalten Schweber ihre Blickrichtung und gleiten seitwärts
    p.BuildOnLayerCaps, bp.Footprint = table.deepcopy(a.BuildOnLayerCaps), table.deepcopy(src.Footprint)
    cats(bp, {}, { 'HOVER', 'AMPHIBIOUS' })
end
function weapon(all, id, label) for _, w in all.Unit[id].Weapon do if w.Label == label then return table.deepcopy(w) end end end
-- Waffe auf eigene, noch gedachte Knochen setzen; turrets() legt sie der Reihe nach auf die Geschütze des Modells
function mount(w, label)
    w.Label, w.TurretBoneYaw, w.TurretBonePitch, w.TurretBoneMuzzle, w.TurretYawRange, w.TurretPitchRange = label, label..'_Y', label..'_P', label..'_M', 180, 70
    w.RackBones = { { RackBone = label..'_P', MuzzleBones = { label..'_M' } } }
    w.MuzzleSalvoSize = math.min(w.MuzzleSalvoSize or 1, 4)
    return w
end

---------------------------------------------------------------- Klang
function snd(cue, weapon_) return Sound { Bank = RACE.Bank, Cue = RACE.Cue..cue, LodCutoff = weapon_ and 'Weapon_LodCutoff' or 'UnitMove_LodCutoff' } end
local Layer = { l = 'land', a = 'air', n = 'naval', s = 'naval', b = 'structure', m = 'structure' }
local function audio(bp, id, tier)
    local A, S, l = {}, RACE.Sounds, Layer[sub(id, 3, 3)]
    local move = S.Move[l]
    if tier == 4 then move = S.MoveT4 elseif bp.Physics.MotionType == 'RULEUMT_SurfacingSub' then move = S.MoveSub end
    local death = S.Death[tier]
    if id == RACE.Commander then death = S.DeathCommander end
    for k, v in bp.Audio or {} do
        if k == 'UISelection' then A[k] = snd(S.Select[l])
        elseif k == 'Killed' or k == 'Destroyed' or k == 'DeathExplosion' or k == 'AmphibiousFloatingKilledOnLand' or k == 'AmphibiousFloatingKilledOnWater' or k == 'HoverKilledOnWater' then A[k] = snd(death)
        elseif find(k, 'Move') or find(k, 'Submerge') or find(k, 'Surface') then A[k] = snd(move)
        elseif find(k, 'FootFall') then A[k] = snd(S.Step)
        elseif find(k, 'Construct') then A[k] = snd(S.Construct)
        elseif find(k, 'Reclaim') or find(k, 'Capture') then A[k] = snd(S.Reclaim)
        elseif find(k, 'Activate') or find(k, 'Open') or find(k, 'Close') or k == 'NukeCharge' then A[k] = snd(S.Activate)
        elseif find(k, 'DoneBeingBuilt') or k == 'CommanderArrival' or k == 'EnhanceStart' then A[k] = snd(S.Ready)
        else A[k] = v end
    end
    if bp.Defense.Shield and bp.Defense.Shield.ShieldMaxHealth then A.ShieldOn, A.ShieldOff = snd(S.ShieldOn), snd(S.ShieldOff) end
    bp.Audio = A
    for _, w in bp.Weapon or {} do
        local old, k = w.Audio or {}, w.VKind
        if k and w.WeaponCategory ~= 'Death' then
            local cue = Kinds[k][7] or k
            w.Audio = { Fire = snd(cue..'_fire', true) }
            if old.FireUnderWater then w.Audio.FireUnderWater = w.Audio.Fire end
            if old.BeamStart or old.BeamLoop then w.Audio.BeamStart, w.Audio.BeamLoop = w.Audio.Fire, snd(S.BeamLoop, true) end
        end
    end
end

---------------------------------------------------------------- Modell
-- Detailstufen der Vorlage. Hat sie nur eine: das vorhandene lod1 eintragen, Umschaltweite wie bei den Schwestermodellen
function stufen(id, d)
    local l = d.Mesh and d.Mesh.LODs or { { LODCutoff = 130 }, { LODCutoff = 215 } }
    if table.getn(l) > 1 then return l end
    local weit, k = l[1].LODCutoff, sub(id, 3, 3)
    local nah = weit >= 400 and 200 or weit < 200 and 80 or find(id, '^%a+0?4') and 160 or k == 'a' and 140 or k == 'b' and 120 or 100
    return { { LODCutoff = nah }, { LODCutoff = weit } }
end
local function mesh(bp, id, rig, all)
    local d, lods, f = bp.Display, {}, rig.Platz or id
    if rig.Platz then d.UniformScale = (all.Unit[Rigs[rig.Platz].From].Display.UniformScale or 1) * rig.Faktor end   -- noch ohne eigenes Modell
    for i, l in stufen(id, d) do
        local t = RACE.Tex..rig.Mesh..'_'
        table.insert(lods, { LODCutoff = l.LODCutoff, ShaderName = 'Unit', MeshName = '/units/'..f..'/'..f..'_lod'..(i == 1 and '0' or '1')..'.scm', AlbedoName = t..'albedo.dds', SpecularName = t..'specteam.dds', NormalsName = t..'normalsts.dds' })
    end
    d.Mesh, d.MeshBlueprint = { IconFadeInZoom = d.Mesh and d.Mesh.IconFadeInZoom or 130, LODs = lods }, nil
end

-- Personenschild: leuchtende Hülle aus dem eigenen Modell statt aus dem der Vorlage
local function personal(all, bp, id)
    local name, L = '/units/'..id..'/'..id..'_personalshield_mesh', bp.Display.Mesh.LODs[1]
    local function set(t)
        if type(t) ~= 'table' or not str(t.OwnerShieldMesh) or t.OwnerShieldMesh == '' then return end
        t.OwnerShieldMesh = name
        all.Mesh[name] = all.Mesh[name] or { BlueprintId = name, Source = name, IconFadeInZoom = 130, LODs = { { MeshName = L.MeshName, AlbedoName = L.AlbedoName, NormalsName = L.NormalsName, SpecularName = L.SpecularName,
            LookupName = '/textures/rassen/schild_lookup.dds', ShaderName = 'PhaseShield', LODCutoff = 195 } } }
    end
    set(bp.Defense and bp.Defense.Shield)
    for _, e in bp.Enhancements or {} do set(e) end
end

local function put(w, r)
    w.TurretBoneYaw, w.TurretBonePitch, w.TurretBoneMuzzle = r..'_Turret', r..'_Barrel', r..'_Muzzle'
    w.TurretDualManipulators, w.TurretBoneDualYaw, w.TurretBoneDualPitch, w.TurretBoneDualMuzzle, w.TurretBoneAimControl2 = nil, nil, nil, nil, nil
    w.WeaponUnpacks, w.WeaponUnpackAnimation, w.WeaponUnpackAnimationRate, w.WeaponUnpackAnimatorPrecedence, w.WeaponUnpackLocksMotion, w.WeaponRepackTimeout = nil, nil, nil, nil, nil, nil
    w.RackRecoilDistance, w.RackSlavedToTurret, w.AnimationReload = 0, nil, nil
    for _, rack in w.RackBones or {} do
        rack.RackBone, rack.TelescopeBone, rack.HideMuzzle = r..'_Barrel', nil, nil
        for i, _ in rack.MuzzleBones do rack.MuzzleBones[i] = r..'_Muzzle' end
    end
end
-- Geschütze der Vorlage der Reihe nach auf die Geschützknochen des Modells legen; überzählige Geschütze teilen sich den Schaden.
-- Abwehrwaffen (Raketen-, Torpedoabwehr) haben eigene Geschütze.
local function turrets(bp, rigs, guard)
    local new = {}
    for pass, R in { rigs, guard } do
        local n, keys, nk = table.getn(R), {}, 0
        local function mine(w) return (w.RangeCategory == 'UWRC_Countermeasure') == (pass == 2) and w.TurretBoneMuzzle and (w.TurretBonePitch or w.TurretBoneYaw) end
        if n > 0 then
            -- das Aufklappen der Vorlage entfällt; bleibt der Vermerk stehen, löst die Engine nie einen Schuss aus
            if bp.AI then bp.AI.NeedUnpack = nil end
            for _, w in bp.Weapon or {} do local b = mine(w); if b and not keys[b] then nk = nk + 1; keys[b] = nk end end
            for wi, w in bp.Weapon or {} do
                local k = mine(w) and keys[mine(w)]
                if k and k <= n and not w.VDone then
                    local list = {}
                    for j = 1, n do if math.mod(j - 1, nk) + 1 == k then table.insert(list, R[j]) end end
                    local m, copies = table.getn(list), {}
                    for j, r in list do if j > 1 then copies[r] = table.deepcopy(w) end end
                    put(w, list[1]); w.VDone = true
                    for r, c in copies do put(c, r); c.VDone = true; table.insert(new, c) end
                    if m > 1 and w.Damage then local d = w.Damage / m; w.Damage = d; for r, c in copies do c.Damage = d end end
                end
            end
        end
    end
    for _, c in new do table.insert(bp.Weapon, c) end
    for _, w in bp.Weapon or {} do w.VDone = nil end
end

-- sortieren und takte benutzt auch /lua/vorath/data.lua
-- Attrappen (DummyWeapon, etwa der Absturzschaden) legt die Engine nicht als Waffe an, die Lua-Waffen holen ihr Blueprint aber nach laufender Nummer:
-- Die erste Waffe hinter der Attrappe bekommt deren Werte (Reichweite 0, kein Schuss), jede weitere die ihrer Vorgängerin, und die letzte Mündung feuert nie. Darum ans Ende.
function sortieren(bp)
    if not bp.Weapon then return end
    local echt, attrappen = {}, {}
    for _, w in bp.Weapon do table.insert(w.DummyWeapon and attrappen or echt, w) end
    for _, w in attrappen do table.insert(echt, w) end
    bp.Weapon = echt
end
-- Gemessen: Die Engine rundet 10 / RateOfFire auf den nächsten ganzen Takt, 2,5 auf 2. Fällt der Takt noch in die eigene Salve, vergeht ein zweiter.
-- Hier steht deshalb die Rate, die wirklich herauskommt. Am Verhalten und am Verhältnis zum Original ändert das nichts, aber Daten und Baumenü stimmen.
function takte(bp)
    for _, w in bp.Weapon or {} do
        local r = w.RateOfFire or 0
        if r > 0 and w.WeaponCategory ~= 'Death' then
            local t = math.max(1, math.floor(10 / r + 0.49))
            if math.abs(10 / r / t - 1) > 0.08 then
                if (w.MuzzleSalvoDelay or 0) > 0 and t <= (w.MuzzleSalvoSize or 1) * w.MuzzleSalvoDelay * 10 then t = t * 2 end
                w.RateOfFire = 10 / t
            end
        end
    end
end

local function projectile(all, kind, stem)
    local K = Kinds[kind]
    local n = RACE.Pp..kind..'_'..stem
    local pid = '/projectiles/'..n..'/'..n..'_proj.bp'
    if all.Projectile[pid] then return pid end
    local src = all.Projectile['/projectiles/'..stem..'/'..stem..'_proj.bp']
    if not src then WARN(RACE.Cat..': Projektil fehlt: '..stem) return nil end
    local p, m = table.deepcopy(src), RACE.ProjMesh(K[5])
    p.BlueprintId, p.Source, p.ScriptModule, p.ScriptClass = pid, pid, nil, nil
    p.Display = p.Display or {}
    p.Display.MeshBlueprint, p.Display.UniformScale = nil, K[6]
    p.Display.Mesh = { LODs = { { LODCutoff = 220, ShaderName = 'Unit', MeshName = m..'lod0.scm', AlbedoName = m..'albedo.dds', SpecularName = m..'specteam.dds' } } }
    if Glut[kind] then
        local g = gsub(m, '^/meshes/(%w+)/.*$', '/textures/%1/fx/g_glut_')..Glut[kind]
        p.Display.Mesh.LODs[1] = { LODCutoff = 220, ShaderName = 'OuterCloud', MeshName = m..'lod0.scm', AlbedoName = g..'_a.dds', NormalsName = g..'_b.dds' }
    end
    p.Audio = { Impact = snd((K[8] or K[7] or kind)..'_impact', true) }
    for i, c in p.Categories or {} do if Races[c] then p.Categories[i] = RACE.Cat end end
    all.Projectile[pid] = p
    return pid
end

local function clone(all, id, R, ids)
    local old = all.Unit[R.From]
    if not old then WARN(RACE.Cat..': Vorlage fehlt: '..R.From) return end
    local bp, tier = table.deepcopy(old), tonumber(sub(id, RACE.TierPos, RACE.TierPos))
    if tier == 0 then tier = 1 end
    local pre = RACE.Pre
    bp.Interface, bp.Display, bp.General = bp.Interface or {}, bp.Display or {}, bp.General or {}
    if Pre[id] then Pre[id](bp, all) end
    local G, D, C = bp.General, bp.Display, bp.Economy
    bp.BlueprintId, bp.Source = id, '/units/'..id..'/'..id..'_unit.bp'
    G.FactionName, G.UnitName = RACE.Name, R.Name
    if R.Desc then bp.Description, bp.Interface.HelpText = R.Desc, R.Desc end
    local bones = G.BuildBones
    G.BuildBones = nil
    mapIds(G, ids)
    G.BuildBones = bones
    for i, c in bp.Categories do if Races[c] then bp.Categories[i] = RACE.Cat end end
    for _, k in { 'UpgradesTo', 'UpgradesFrom', 'UpgradesFromBase' } do
        local v = G[k]
        if str(v) and v ~= '' and v ~= 'none' and sub(lower(v), 1, 2) ~= pre then G[k] = nil end
    end
    if C then
        mapIds(C, ids)
        if C.BuildableCategory then
            local t = {}
            for _, c in C.BuildableCategory do
                c = vor(c)
                if not find(lower(c), '^%a%a%a%d%d%d%d$') or sub(lower(c), 1, 2) == pre then table.insert(t, c) end
            end
            C.BuildableCategory = t
        end
        local f = RACE.Cost
        if C.BuildCostMass then C.BuildCostMass, C.BuildCostEnergy, C.BuildTime = math.ceil(C.BuildCostMass * f[1]), math.ceil(C.BuildCostEnergy * f[2]), math.ceil(C.BuildTime * f[3]) end
    end
    for _, e in bp.Enhancements or {} do
        if type(e) == 'table' and str(e.BuildableCategoryAdds) then e.BuildableCategoryAdds = vor(e.BuildableCategoryAdds) end
    end
    mesh(bp, id, R, all)
    personal(all, bp, id)
    D.Abilities = D.Abilities or {}
    D.Tarmacs, D.AnimationDeath, D.AnimationWalk, D.IdleEffects = nil, nil, nil, nil
    for _, l in D.MovementEffects or {} do if type(l) == 'table' then l.Treads = nil end end
    Bones(bp, id, R, RACE.Body, RACE.Arm and RACE.Arm[id])

    local F, H = bp.Defense, RACE.Health
    if F and F.MaxHealth then
        F.MaxHealth = math.ceil(F.MaxHealth * H[1])
        F.Health = F.MaxHealth
        F.RegenRate = math.max((F.RegenRate or 0) * H[2], F.MaxHealth * H[3], H[4])
    end
    turrets(bp, R.Rigs, R.Guard)
    local seen, first = {}, true
    for _, w in bp.Weapon or {} do
        local kind
        if str(w.ProjectileId) and w.ProjectileId ~= '' and w.WeaponCategory ~= 'Death' then
            local _, _, stem = find(lower(w.ProjectileId), '^/projectiles/([%w_]+)/')
            kind = stem and RACE.Kind(id, tier, w, stem, first, R.Weapon)
            if kind then
                local pid = projectile(all, kind, stem)
                if pid then w.ProjectileId = pid else kind = nil end
            end
        elseif w.BeamLifetime and w.RangeCategory ~= 'UWRC_Countermeasure' and (w.Damage or 0) > 0 then
            kind = RACE.Beam(id, tier, w, R.Weapon)
        end
        if kind then
            local K = Kinds[kind]
            first = false
            if w.Damage then w.Damage = w.Damage * K[1] end
            w.DisplayName, w.VKind = K[2], kind
            if not seen[K[4]] then seen[K[4]] = true; table.insert(D.Abilities, K[4]) end
        end
    end
    if RACE.Common then RACE.Common(bp, id, tier, all) end
    if Tweak[id] then Tweak[id](bp, all) end
    sortieren(bp); takte(bp)
    if F and F.Shield and F.Shield.ShieldMaxHealth then
        F.Shield.Mesh, F.Shield.MeshZ, F.Shield.ImpactMesh, F.Shield.ImpactEffects = RACE.ShieldMesh(id, tier), '/effects/entities/Shield01/Shield01z_mesh', nil, RACE.ShieldImpact
        if F.Shield.Eckig then eckig(all, F.Shield, id, all.Mesh[F.Shield.Mesh]) end
    end
    -- Hintergrund des Bausymbols: Schwebende und Amphibische zeigen Land und Wasser
    if bp.General.Icon == 'land' and bp.Physics and (bp.Physics.MotionType == 'RULEUMT_Hover' or bp.Physics.MotionType == 'RULEUMT_Amphibious' or bp.Physics.MotionType == 'RULEUMT_AmphibiousFloating') then bp.General.Icon = 'amph' end
    if str(bp.StrategicIconName) then bp.StrategicIconName = gsub(lower(bp.StrategicIconName), '^icon_', 'icon_'..RACE.Key..'_') end
    audio(bp, id, tier)
    return bp
end

function Create(all)
    if not all.Unit[RACE.Probe] then return end     -- z. B. ReloadBlueprint mit nur einer Datei
    for id, s in RACE.Shields or {} do
        all.Mesh[id] = { BlueprintId = id, Source = id, IconFadeInZoom = 4, SortOrder = 1000, StraddleWater = true,
            LODs = { { MeshName = '/effects/Entities/Sphere01/Sphere01_lod0.scm', AlbedoName = s..'_albedo.dds', NormalsName = s..'_normals.dds', SpecularName = s..'_specular.dds', LookupName = RACE.ShieldRamp or '/effects/Entities/SeraphimShield01/ramp_yellow_to_purple_01.dds', ShaderName = 'ShieldSeraphim', LODCutoff = 1000 } } }
    end
    local U, n = {}, 0
    for id, R in Rigs do
        local ok, bp = pcall(clone, all, id, R, Map)
        if ok then U[id] = bp else WARN(RACE.Cat..': '..id..' ('..R.From..'): '..tostring(bp)) end
    end
    for id, bp in U do all.Unit[id] = bp; n = n + 1 end
    LOG(RACE.Cat..': '..n..' Einheiten angelegt')
end
