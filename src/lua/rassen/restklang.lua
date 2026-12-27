-- Ersetzt nach dem Anlegen der Rassen die Klänge, die noch aus den Vorlagen stammen:
-- Atomraketen (Start und Einschlag), Raketenabwehr, Wasserbomben, Überladung, Ein- und Auspacken.
-- Sprachansagen (Bank XGG) und allgemeine Wassereinschläge bleiben wie bei allen Fraktionen.
local lower, find, sub = string.lower, string.find, string.sub
local R = {
    xk = { Mesh = '/meshes/kryth/krp0005_', Bank = 'KrythSounds', P = 'kr_', nuke = 'void_heavy_fire', nukehit = 'voidbomb_impact', abwehr = 'shard_fire', anti = 'icicle_fire', tief = 'echo_fire', ueber = 'shard_heavy_fire', um = 'activate' },
    vr = { Mesh = '/meshes/vorath/vrp0006_', Bank = 'VorathSounds', P = 'vr_', nuke = 'strategic_launch', nukehit = 'strategic_detonation', abwehr = 'interceptor_fire', anti = 'missile_heavy_fire', tief = 'torpedo_fire', ueber = 'heavy_plasma_fire', um = 'construction_hatch' },
    th = { Mesh = '/meshes/vorath/vrp0006_', Bank = 'ThyraxSounds', P = 'th_', nuke = 'strategic_launch', nukehit = 'strategic_detonation', abwehr = 'interceptor_fire', anti = 'missile_heavy_fire', tief = 'torpedo_fire', ueber = 'heavy_plasma_fire', um = 'construction_hatch' },   -- THYRAX
    tr = { Mesh = '/meshes/terraner/trp0003_', Bank = 'TerranerSounds', P = 'tr_', nuke = 'strategic_launch', nukehit = 'strategic_detonation', abwehr = 'interceptor_fire', anti = 'missile_heavy_fire', tief = 'torpedo_fire', ueber = 'disintegrator_fire', um = 'construction_deploy' },
}

function Create(all)
    local n = 0
    for id, bp in all.Unit do
        local r = R[sub(id, 1, 2)]
        if r and bp.Audio then
            local function snd(cue, cut) return Sound { Bank = r.Bank, Cue = r.P..cue, LodCutoff = cut or 'Weapon_LodCutoff' } end
            for _, k in { 'Landing', 'Pack', 'Unpack' } do
                if bp.Audio[k] then bp.Audio[k] = snd(r.um, 'UnitMove_LodCutoff') end
            end
            for _, w in bp.Weapon or {} do
                if w.WeaponCategory ~= 'Death' and not w.VKind and w.Audio and w.Audio.Fire then
                    local p, c, cue = lower(w.ProjectileId or ''), w.RangeCategory, r.ueber
                    if w.NukeWeapon and not find(p, 'antimissile') and w.TargetRestrictOnlyAllow ~= 'STRATEGIC MISSILE' then cue = r.nuke
                    elseif find(p, 'depthcharge') then cue = r.tief
                    elseif c == 'UWRC_Countermeasure' or find(lower(w.TargetRestrictOnlyAllow or ''), 'missile') then cue = w.CountedProjectile and r.anti or r.abwehr end
                    w.Audio.Fire = snd(cue)
                    n = n + 1
                    -- eigener Einschlag: Kopie der Rakete mit dem Skript der Vorlage
                    if cue == r.nuke then
                        local _, _, stem = find(p, '^/projectiles/([%w_]+)/')
                        local src = stem and all.Projectile['/projectiles/'..stem..'/'..stem..'_proj.bp']
                        if src then
                            local pid = '/projectiles/nuke_'..r.P..stem..'/nuke_'..r.P..stem..'_proj.bp'
                            if not all.Projectile[pid] then
                                local q = table.deepcopy(src)
                                q.BlueprintId, q.Source = pid, pid
                                q.ScriptModule = src.ScriptModule or '/projectiles/'..stem..'/'..stem..'_script.lua'
                                q.ScriptClass = src.ScriptClass
                                q.Audio = { ExistLoop = src.Audio and src.Audio.ExistLoop, Impact = snd(r.nukehit), NukeExplosion = snd(r.nukehit) }
                                q.Display = q.Display or {}
                                q.Display.MeshBlueprint, q.Display.UniformScale = nil, 2.8
                                q.Display.Mesh = { IconFadeInZoom = 200, LODs = { { LODCutoff = 500, ShaderName = 'Unit', MeshName = r.Mesh..'lod0.scm', AlbedoName = r.Mesh..'albedo.dds', SpecularName = r.Mesh..'specteam.dds' } } }
                                all.Projectile[pid] = q
                            end
                            w.ProjectileId = pid
                        end
                    end
                end
            end
        end
    end
    LOG('KRYTH: Restklaenge '..n)
end
