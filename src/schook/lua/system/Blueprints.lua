
-- Klänge der Originalrassen: Kopien ihrer Bänke mit höherer Klanggrenze benutzen, falls das Paket sie enthält (tools/klanggrenze.py; nur auf dem eigenen Rechner)
do
    local datei = '/lua/rassen/klangbank.lua'
    if DiskGetFileInfo and DiskGetFileInfo(datei) then
        local ok, err = pcall(function()
            local D = {}
            doscript(datei, D)
            local Alt, lower = Sound, string.lower
            Sound = function(t)
                local b = type(t) == 'table' and t.Bank and D.Bank[lower(t.Bank)]
                if b then t.Bank = b end
                return Alt(t)
            end
            LOG('KLANGGRENZE: Umleitung aktiv')
        end)
        if not ok then WARN('KLANGGRENZE: '..tostring(err)) end
    end
end

-- Steht vorn, läuft dadurch zuletzt: die Schilde werden nicht in die neuen Rassen kopiert
-- ===== T4-SCHILDE für die vier Originalrassen (Daten in /lua/t4schild/data.lua) =====
do
    local OldExtractAll = ExtractAllMeshBlueprints
    function ExtractAllMeshBlueprints()
        local ok, err = pcall(function()
            local D = setmetatable({}, { __index = _G })
            doscript('/lua/t4schild/data.lua', D)
            D.Create(original_blueprints)
        end)
        if not ok then WARN('T4SCHILD: nicht angelegt: '..tostring(err)) end
        ok, err = pcall(function()
            local D = setmetatable({}, { __index = _G })
            doscript('/lua/rassen/restklang.lua', D)
            D.Create(original_blueprints)
        end)
        if not ok then WARN('RESTKLANG: '..tostring(err)) end
        ok, err = pcall(function()      -- nach allen Rassen: Zusatzeinheiten nur, soweit Mods auch den Originalrassen welche geben
            local D = setmetatable({}, { __index = _G })
            doscript('/lua/rassen/umfang.lua', D)
            D.Create(original_blueprints)
        end)
        if not ok then WARN('UMFANG: '..tostring(err)) end
        OldExtractAll()
    end
end

-- ===== KRYTH =====
-- Leitet die Rassen mit gemeinsamem Kern beim Laden aus LOUD-Vorlagen ab (Kern /lua/rassen/kern.lua, Werte in /lua/<rasse>/data.lua).
do
    local Races = { { 'kryth', 'Kryth', 'Seraphim' }, { 'terraner', 'Terraner', 'UEF' } }

    local OldExtractAll = ExtractAllMeshBlueprints
    function ExtractAllMeshBlueprints()
        for _, r in Races do
            local ok, err = pcall(function()
                local D = setmetatable({}, { __index = _G })
                doscript('/lua/'..r[1]..'/rigs.lua', D)
                doscript('/lua/'..r[1]..'/data.lua', D)
                doscript('/lua/rassen/bauarm.lua', D)
                doscript('/lua/rassen/kern.lua', D)
                doscript('/lua/rassen/ausbau.lua', D)
                D.Create(original_blueprints)
            end)
            if not ok then WARN(r[2]..': Blueprints nicht angelegt: '..tostring(err)) end
        end
        OldExtractAll()
    end

    local function race(bp)
        for _, r in Races do if bp.General and bp.General.FactionName == r[2] then return r end end
    end

    -- Bauvorschau- und Tarnmodell kennen nur die vier Originalfraktionen
    local OldBuildMesh = ExtractBuildMeshBlueprint
    function ExtractBuildMeshBlueprint(bp)
        local r = race(bp)
        if r then bp.General.FactionName = r[3] end
        OldBuildMesh(bp)
        if r then bp.General.FactionName = r[2] end
    end

    local OldCloakMesh = ExtractCloakMeshBlueprint
    function ExtractCloakMeshBlueprint(bp)
        OldCloakMesh(bp)
        if race(bp) and bp.Display.CloakMeshBlueprint then
            local m = original_blueprints.Mesh[bp.Display.CloakMeshBlueprint]
            for _, l in (m and m.LODs) or {} do l.ShaderName = 'ShieldAeon' end
        end
    end
end

-- ===== VORATH =====
-- Leitet Vorath und Thyrax beim Laden aus LOUD-Vorlagen ab (Daten und Regeln beider in /lua/vorath/data.lua, eigene Angaben in rigs.lua).
do
    local Races = { { 'vorath', 'Vorath' } }
    table.insert(Races, { 'thyrax', 'Thyrax' })   -- THYRAX
    local function race(bp)
        for _, r in Races do if bp.General and bp.General.FactionName == r[2] then return r[2] end end
    end

    local OldExtractAll = ExtractAllMeshBlueprints
    function ExtractAllMeshBlueprints()
        for _, r in Races do
            local ok, err = pcall(function()
                local D = setmetatable({}, { __index = _G })
                doscript('/lua/'..r[1]..'/rigs.lua', D)
                doscript('/lua/rassen/kern.lua', D)      -- nur die Werkzeuge; Create kommt aus data.lua
                doscript('/lua/vorath/data.lua', D)
                doscript('/lua/rassen/bauarm.lua', D)
                doscript('/lua/rassen/ausbau.lua', D)
                D.Create(original_blueprints)
            end)
            if not ok then WARN(r[2]..': Blueprints nicht angelegt: '..tostring(err)) end
        end
        OldExtractAll()
    end

    -- Bauvorschau: flüssig wachsende Oberfläche
    local OldBuildMesh = ExtractBuildMeshBlueprint
    function ExtractBuildMeshBlueprint(bp)
        local r = race(bp)
        if r then
            bp.General.FactionName = 'Aeon'
            OldBuildMesh(bp)
            bp.General.FactionName = r
        else
            OldBuildMesh(bp)
        end
    end

    local OldCloakMesh = ExtractCloakMeshBlueprint
    function ExtractCloakMeshBlueprint(bp)
        OldCloakMesh(bp)
        if race(bp) and bp.Display.CloakMeshBlueprint then
            local m = original_blueprints.Mesh[bp.Display.CloakMeshBlueprint]
            for _, l in (m and m.LODs) or {} do l.ShaderName = 'ShieldAeon' end
        end
    end
end

-- ===== TREFFERKASTEN =====
-- Die Kästen stammen von den Vorlagen. Wo sie weit unter oder über dem eigenen Modell liegen, fliegen Geschosse durch oder treffen Luft (tools/moddingcheck.py).
do
    local OldExtractAll = ExtractAllMeshBlueprints
    function ExtractAllMeshBlueprints()
        OldExtractAll()
        local ok, err = pcall(function()
            local M = {}
            doscript('/lua/rassen/masse.lua', M)
            for _, bp in original_blueprints.Unit do
                local D = bp.Display
                local n = D and D.Mesh and D.Mesh.LODs and D.Mesh.LODs[1] and D.Mesh.LODs[1].MeshName
                local m = n and M.Masse[string.lower(n)]
                if m then
                    local s, mobil = D.UniformScale or 1, bp.Physics and bp.Physics.MotionType ~= 'RULEUMT_None'
                    for i, k in { 'SizeX', 'SizeY', 'SizeZ' } do
                        local v, g = bp[k] or 1, m[i] * s
                        if mobil and v < g * 0.5 then bp[k] = g * 0.65
                        elseif i == 2 and v > g * 1.8 and v > 0.7 then bp[k] = math.max(g * 1.25, 0.6) end
                    end
                    -- Die Auswahlklammer liegt am Boden: ist das eigene Gebäude breiter als die Vorlage, verschwindet sie darunter
                    if not mobil and m[4] then
                        for i, k in { 'X', 'Z' } do
                            bp['SelectionSize'..k] = math.max(bp['SelectionSize'..k] or 0, m[3 + i] * s * 1.13 + math.abs(bp['SelectionCenterOffset'..k] or 0))
                        end
                    end
                end
            end
        end)
        if not ok then WARN('Rassen: Trefferkasten nicht angepasst: '..tostring(err)) end
    end
end

-- ===== SCHWENKBEREICHE =====
-- Die Engine misst TurretYaw ab der Ruhelage des Turmknochens. Heck- und Seitentürme der Vorlagen ruhen nach außen, die eigenen alle nach vorn: Mit den geerbten
-- Werten stehen sie am Anschlag und schießen daneben. Sie schwenken deshalb rundum und nehmen nur Ziele in ihrem Sektor an. Sektoren: tools/bereiche.py
do
    local OldExtractAll = ExtractAllMeshBlueprints
    function ExtractAllMeshBlueprints()
        OldExtractAll()
        local ok, err = pcall(function()
            local M = {}
            doscript('/lua/rassen/bereiche.lua', M)
            for id, B in M.Bereiche do
                local bp = original_blueprints.Unit[id]
                for _, w in bp and bp.Weapon or {} do
                    local s = w.TurretBoneYaw and B[(w.Label or '')..':'..w.TurretBoneYaw]
                    if s then w.TurretYaw, w.TurretYawRange, w.HeadingArcCenter, w.HeadingArcRange = 0, 180, s[1], s[2] end
                end
            end
        end)
        if not ok then WARN('Rassen: Schwenkbereiche nicht angepasst: '..tostring(err)) end
    end
end

-- ===== STRAHLEN =====
-- LOUD zündet je Mündungsknochen nur einen Strahl zugleich. Liegen die drei Mündungen der Vorlage auf demselben Knochen, fehlen zwei Drittel des Schadens: ein Strahl mit der Summe
do
    local OldExtractAll = ExtractAllMeshBlueprints
    function ExtractAllMeshBlueprints()
        OldExtractAll()
        for id, bp in original_blueprints.Unit do
            local r = string.sub(string.lower(id), 1, 2)
            if r == 'xk' or r == 'vr' or r == 'th' or r == 'tr' then
                for _, w in bp.Weapon or {} do
                    local M = w.RackBones and w.RackBones[1] and w.RackBones[1].MuzzleBones
                    local n = M and table.getn(M) or 0
                    if n > 1 and w.WeaponCategory ~= 'Death' and (w.BeamLifetime or 0) > (w.MuzzleSalvoDelay or 0) and w.MuzzleSalvoSize == n and w.Damage then
                        local gleich = true
                        for i = 2, n do if M[i] ~= M[1] then gleich = false end end
                        if gleich then w.RackBones[1].MuzzleBones, w.MuzzleSalvoSize, w.MuzzleSalvoDelay, w.Damage = { M[1] }, 1, 0, w.Damage * n end
                    end
                end
            end
        end
    end
end

-- ===== SICHTBARKEIT =====
-- Terraner nutzen den Shader der Aeon: Teamfarbe unabhängig vom Licht, auf hellen Karten nicht grell. Alle vier Rassen bekommen ein zweites, kontrastreiches Modell
-- (Display.MeshDunkel), das simInit.lua auf dunklen Karten einsetzt; beim Laden der Blueprints ist die Karte noch nicht bekannt. Karten: tools/sicht.py
do
    local OldExtractAll = ExtractAllMeshBlueprints
    local Rasse = { kryth = 'Aeon', vorath = 'Aeon', thyrax = 'Aeon', terraner = 'Unit' }   -- Shader der Dunkelfassung
    function ExtractAllMeshBlueprints()
        OldExtractAll()
        local ok, err = pcall(function()
            local M, da, n = original_blueprints.Mesh, {}, 0
            local function gibt(f) if da[f] == nil then da[f] = DiskGetFileInfo(f) and true or false end return da[f] end
            for id, bp in original_blueprints.Unit do
                local D = bp.Display
                local m = D and D.MeshBlueprint and M[string.lower(D.MeshBlueprint)]
                if m and m.LODs and bp.General and Rasse[string.lower(bp.General.FactionName or '')] then
                    local neu, gut = table.deepcopy(m), true
                    for i, l in m.LODs do
                        local _, _, r, t = string.find(string.lower(l.AlbedoName or ''), '^/textures/(%a+)/(%w+)_albedo%.dds$')
                        local f = t and '/textures/dunkel/'..t..'_'
                        if l.ShaderName == 'Unit' and r and Rasse[r] and gibt(f..'albedo.dds') then
                            local d = neu.LODs[i]
                            d.AlbedoName, d.SpecularName, d.ShaderName = f..'albedo.dds', f..'specteam.dds', Rasse[r]
                            if r == 'terraner' then l.ShaderName = 'Aeon' end
                        else gut = false end
                    end
                    if gut then
                        local name = '/units/'..string.lower(id)..'/'..string.lower(id)..'_dunkel_mesh'
                        neu.BlueprintId, neu.Source = name, name
                        M[name], D.MeshDunkel, n = neu, name, n + 1
                    end
                end
            end
            LOG('SICHT: '..n..' Dunkelfassungen')
        end)
        if not ok then WARN('SICHT: nicht angelegt: '..tostring(err)) end
    end
end
