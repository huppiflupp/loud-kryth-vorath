-- T4-Schilde für die vier Originalrassen. Läuft per doscript in der Blueprint-Phase und liefert Create(all).
-- Werte und Regeln kommen vom schweren Schildgenerator der Rasse, die Modelle liefert LOUD mit (BrewLAN-Ordner, auch ohne aktiven Mod lesbar).
local B, U = '/mods/BrewLAN_LOUD/units/', '/units/'
local function own(n, lod1)      -- eigene Texturen neben dem Modell
    local p = B..n..'/'..n
    return { p..'_albedo.dds', p..'_specteam.dds', p..'_normalsts.dds' }
end

Units = {
    ueb4401 = { From = 'ueb4301', Name = 'Citadel',  Lod = B..'seb4401/seb4401_lod', Tex = own('seb4401'), Scale = 0.115,
        Shield = { 90000, 90, 420, -8 },  Spin = { Rotator_001 = 15, Rotator_002 = -30, Rotator_003 = 45, Tower_001 = -45 }, Axis = 'z' },
    uab4401 = { From = 'uab4301', Name = 'Sanctuary', Lod = B..'sab4401/sab4401_lod', Tex = own('sab4401'), Scale = 0.135,
        Shield = { 100000, 82, 400, -8 }, Spin = { Ring_1 = 45, Ring_3 = -45, Gem = 60 }, Axis = 'z' },
    urb4401 = { From = 'urb4207', Name = 'Iron Dome', Lod = B..'srb4401/srb4401_lod', Tex = { U..'urb4207/urb4207_albedo.dds', U..'urb4207/urb4207_specteam.dds', B..'srb4401/srb4401_normalsts.dds' }, Scale = 0.38,
        Shield = { 80000, 86, 520, -6 },  Spin = { Shaft02 = 40 }, Axis = 'z' },
    xsb4401 = { From = 'xsb4301', Name = 'Uttha-Ioz', Lod = B..'ssb4401/ssb4401_lod', Lod1 = B..'ssb4401/ssb4401_lod0.scm', Tex = own('ssb4401'), Scale = 0.12,
        Shield = { 105000, 94, 400, -10 }, Spin = {}, Axis = 'y' },
}

local Drop = { BUILTBYTIER3ENGINEER = 1, BUILTBYTIER3COMMANDER = 1, BUILTBYTIER2ENGINEER = 1, BUILTBYTIER2COMMANDER = 1, TECH2 = 1, TECH3 = 1, SIZE12 = 1 }

function Create(all)
    local n = 0
    for id, d in Units do
        local src = all.Unit[d.From]
        if src and not all.Unit[id] then
            local bp = table.deepcopy(src)
            bp.BlueprintId, bp.Source = id, '/units/'..id..'/'..id..'_unit.bp'
            local c = { 'EXPERIMENTAL', 'BUILTBYTIER3ENGINEER', 'BUILTBYTIER4COMMANDER', 'NEEDMOBILEBUILD', 'SIZE20' }
            for _, v in bp.Categories do if not Drop[v] and v ~= 'NEEDMOBILEBUILD' then table.insert(c, v) end end
            bp.Categories = c
            local g, e, p, s = bp.General, bp.Economy, bp.Physics, bp.Defense.Shield
            g.UnitName, g.UpgradesFrom, g.UpgradesFromBase, g.UpgradesTo, g.CapCost = d.Name, nil, nil, nil, 5
            bp.Display.IconName = ({ ueb4401 = 'SEB4401', uab4401 = 'SAB4401', urb4401 = 'SRB4401', xsb4401 = 'SSB4401' })[id]
            bp.Description = 'Experimental Shield Generator'
            if bp.Interface then bp.Interface.HelpText = bp.Description end
            e.BuildCostMass, e.BuildCostEnergy, e.BuildTime, e.MaintenanceConsumptionPerSecondEnergy, e.RebuildBonusIds = 14000, 420000, 26000, 2600, { id }
            bp.Defense.Health, bp.Defense.MaxHealth, bp.Defense.RegenRate = 12000, 12000, 30
            s.ShieldMaxHealth, s.ShieldSize, s.ShieldRegenRate, s.ShieldVerticalOffset, s.ShieldRechargeTime = d.Shield[1], d.Shield[2], d.Shield[3], d.Shield[4], 45
            -- Grundfläche 5 x 5, Fundament 12 x 12
            bp.Footprint.SizeX, bp.Footprint.SizeZ = 5, 5
            p.SkirtSizeX, p.SkirtSizeZ, p.SkirtOffsetX, p.SkirtOffsetZ, p.OccupyRects = 12, 12, -3.5, -3.5, nil
            p.MeshExtentsX, p.MeshExtentsY, p.MeshExtentsZ = 8, 7, 8
            bp.SizeX, bp.SizeY, bp.SizeZ, bp.SelectionSizeX, bp.SelectionSizeZ, bp.LifeBarSize, bp.LifeBarOffset = 5, 6, 5, 5.2, 5.2, 6, 3.5
            for _, t in (bp.Display.Tarmacs or {}) do t.Length, t.Width = 16, 16 end
            local m = bp.Display
            m.Mesh, m.MeshBlueprint, m.UniformScale, m.AnimationDeath, m.AnimationOpen, m.AnimationActivate = { IconFadeInZoom = 160, LODs = {} }, nil, d.Scale, nil, nil, nil
            for i, cut in { 220, 420 } do
                table.insert(m.Mesh.LODs, { LODCutoff = cut, ShaderName = 'Unit', MeshName = i == 2 and d.Lod1 or d.Lod..(i - 1)..'.scm', AlbedoName = d.Tex[1], SpecularName = d.Tex[2], NormalsName = d.Tex[3] })
            end
            m.Abilities = { 'Shield Dome', 'Experimental' }
            bp.StrategicIconName, bp.StrategicIconSortPriority, bp.BuildIconSortPriority = 'icon_structure4_shield', 100, 16
            all.Unit[id] = bp
            n = n + 1
        end
    end
    LOG('T4SCHILD: '..n..' Schilde angelegt')
end
