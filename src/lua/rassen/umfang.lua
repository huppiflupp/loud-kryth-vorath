-- Umfang der eigenen Rassen: ohne Erweiterungsmods so viele Einheiten wie die Originalrassen, mit Mods entsprechend mehr.
-- Blueprint-Phase: doscript und Create(all). Simulation (KI-Listen): import, dann Offen(id) und Ersatz(id).
-- Je Gruppe stehen die Zusatzeinheiten in der Reihenfolge, in der sie freigegeben werden: so viele, wie der Originalrasse mit dem größten Zuwachs
-- von Mods hinzugefügt werden. vr gilt auch für th.
Zusatz = {
    LANDTECH1 = { vr = { 'vrl0107' } },
    LANDTECH2 = { xk = { 'xkl0204' }, },
    LANDTECH3 = { xk = { 'xkl0319' }, vr = { 'vrl0311', 'vrl0310', 'vrl0304', 'vrl0306' }, tr = { 'trl3012', 'trl3011', 'trl3008', 'trl3010', 'trl3007' } },
    LANDEXPERIMENTAL = { xk = { 'xkl0403' }, vr = { 'vrl0402', 'vrl0406', 'vrl0405', 'vrl0403', 'vrl0404' }, tr = { 'trl4001', 'trl4004', 'trl4005', 'trl4003' } },
    AIREXPERIMENTAL = { xk = { 'xka0403' }, vr = { 'vra0402' }, tr = { 'tra4002', 'tra4003', 'tra4004' } },
    NAVALEXPERIMENTAL = { vr = { 'vrn0402' }, tr = { 'trn4002' } },
    STRUCTURETECH1 = { tr = { 'trb1013', 'trb1006' } },
    STRUCTURETECH2 = { xk = { 'xkb6202', 'xkb2211', 'xkb2212' }, vr = { 'vrb0224', 'vrb0227', 'vrb0226' }, tr = { 'trb2032', 'trb2023', 'trb2033', 'trb2034', 'trb2016' } },
    STRUCTURETECH3 = { xk = { 'xkb2310', 'xkb6303', 'xkb6302', 'xkb2311' }, vr = { 'vrb0322', 'vrb0325', 'vrb0314' }, tr = { 'trb3033', 'trb3034', 'trb3019' } },
    STRUCTUREEXPERIMENTAL = { xk = { 'xkb4402', 'xkb1412', 'xkb2413', 'xkb1411', 'xkb2412', 'xkb2411' }, vr = { 'vrb0408', 'vrb0410', 'vrb0411', 'vrb0407', 'vrb0404', 'vrb0405', 'vrb0406' }, tr = { 'trb4011', 'trb4013', 'trb4014', 'trb4010', 'trb4006', 'trb4003', 'trb4008', 'trb4001', 'trb4009' } },
}
-- Ausbaustufen, die Originalrassen nur mit Mods haben: Kennungen der Mod-Einheiten, dann die eigenen Gebäude, deren Ausbau daran hängt
local Stufen = {
    { { 'bab1202', 'beb1202', 'brb1202', 'bsb1202' }, { 'xkb1102', 'xkb1212', 'trb1015', 'trb2031', 'vrb0115', 'vrb0225', 'thb0115', 'thb0225' } },
    { { 'uab1203', 'ueb1203', 'urb1203', 'xsb1203' }, { 'xkb1201', 'trb2005', 'vrb0205', 'thb0205' } },
}
-- Sperrt ein Mod die Speicher der Stufe 1 (LOUD Integrated Storage), baut der T3-Ingenieur die der Stufe 3 direkt
local Speicher = { xkb1105 = 'xkb3105', xkb1106 = 'xkb3106', trb1007 = 'trb3007', trb1008 = 'trb3008', vrb0107 = 'vrb0317', vrb0106 = 'vrb0316', thb0107 = 'thb0317', thb0106 = 'thb0316' }
-- KI: wen sie statt einer gesperrten Einheit baut
local Statt = { xkl0403 = 'xkl0401', xka0403 = 'xka0402', xkb2310 = 'xkb2301', vrl0402 = 'vrl0401', vrl0406 = 'vrl0401', vrl0403 = 'vrl0401', vrl0404 = 'vrb0402', vra0402 = 'vra0401', vrn0402 = 'vrn0401',
    trl4001 = 'trl4002', trl4003 = 'trl4002', trl4004 = 'trl4002', tra4002 = 'tra4001', tra4003 = 'tra4001', trn4002 = 'trn4001', trb4006 = 'trb3011', vrl0310 = 'vrl0305',
    xkl0319 = 'xkl0209', trl3012 = 'trl2009', vrl0311 = 'vrl0205', xkb4402 = 'xkb4401', trb4011 = 'trb4004', vrb0408 = 'vrb0403', xkb2413 = 'xkb2304', trb4014 = 'trb3012', vrb0411 = 'vrb0309' }

local sub, find = string.sub, string.find
local function gebaut(bp) for _, c in bp.Categories or {} do if find(c, '^BUILTBY') then return true end end end

function Create(all)
    local mehr = {}         -- Gruppe -> Originalrasse -> Zahl der Einheiten aus Mods
    for _, bp in all.Unit do
        if type(bp.Source) == 'string' and find(string.lower(bp.Source), '^/mods/') and gebaut(bp) then
            local h = {}
            for _, c in bp.Categories do h[c] = true end
            local f = h.AEON and 1 or h.UEF and 2 or h.CYBRAN and 3 or h.SERAPHIM and 4
            local a = h.STRUCTURE and 'STRUCTURE' or h.AIR and 'AIR' or h.NAVAL and 'NAVAL' or h.LAND and 'LAND'
            local t = h.EXPERIMENTAL and 'EXPERIMENTAL' or h.TECH1 and 'TECH1' or h.TECH2 and 'TECH2' or h.TECH3 and 'TECH3'
            if f and a and t then
                local g = mehr[a..t] or { 0, 0, 0, 0 }
                g[f], mehr[a..t] = g[f] + 1, g
            end
        end
    end
    local function zu(bp)
        local t = {}
        for _, c in bp.Categories do if not find(c, '^BUILTBY') then table.insert(t, c) end end
        bp.Categories, bp.General.Gesperrt = t, true
    end
    local auf, ges = 0, 0
    for g, rassen in Zusatz do
        local n = mehr[g] and math.max(mehr[g][1], mehr[g][2], mehr[g][3], mehr[g][4]) or 0
        for r, list in rassen do
            for _, p in r == 'vr' and { 'vr', 'th' } or { r } do
                for i, s in list do
                    local bp = all.Unit[p..sub(s, 3)]
                    if bp then
                        ges = ges + 1
                        if i > n then zu(bp) else auf = auf + 1 end
                    end
                end
            end
        end
    end
    local st = 0
    for _, x in Stufen do
        local da = false
        for _, i in x[1] do da = da or all.Unit[i] end
        for _, i in x[2] do
            local bp = all.Unit[i]
            if bp and not da then
                bp.General.UpgradesTo, bp.Economy.BuildableCategory = nil, nil
                local t = {}
                for _, c in bp.Categories do if c ~= 'SHOWQUEUE' then table.insert(t, c) end end
                bp.Categories, t = t, {}
                for _, a in bp.Display.Abilities or {} do if not find(a, 'pgradeable') then table.insert(t, a) end end
                bp.Display.Abilities, st = t, st + 1
            end
        end
    end
    -- Eine Kategorie, die keine Einheit trägt, liest das Spiel als alles: solche Einträge der Field Engineers streichen
    local trag = {}
    for _, bp in all.Unit do for _, c in bp.Categories or {} do if find(c, '^BUILTBYFELD') then trag[c..(table.find(bp.Categories, 'KRYTH') and 'KRYTH' or table.find(bp.Categories, 'TERRANER') and 'TERRANER' or table.find(bp.Categories, 'VORATH') and 'VORATH' or table.find(bp.Categories, 'THYRAX') and 'THYRAX' or '')] = true end end end
    for _, bp in all.Unit do
        local b = bp.Economy.BuildableCategory
        if b and bp.Categories and table.find(bp.Categories, 'FIELDENGINEER') then
            local t = {}
            for _, c in b do
                local _, _, k, r = find(c, '^(BUILTBYFELD%d) (%u+)$')
                if not k or trag[k..r] then table.insert(t, c) end
            end
            bp.Economy.BuildableCategory = t
        end
    end
    for a, b in Speicher do
        local x, y = all.Unit[a], all.Unit[b]
        if x and y and not gebaut(x) then
            for _, c in { 'BUILTBYTIER3ENGINEER', 'BUILTBYTIER3COMMANDER', 'DRAGBUILD' } do if not table.find(y.Categories, c) then table.insert(y.Categories, c) end end
        end
    end
    LOG('UMFANG: '..auf..' von '..ges..' Zusatzeinheiten frei, '..st..' Ausbauten gesperrt')
end

-- ab hier nur Simulation
function Offen(id)
    local bp = __blueprints[id]
    return bp and not bp.General.Gesperrt and true or false
end
function Ersatz(id)
    if type(id) ~= 'string' or not __blueprints[id] or Offen(id) then return id end
    local p = sub(id, 1, 2)
    local e = Statt[p == 'th' and 'vr'..sub(id, 3) or id]
    if not e then return nil end
    return p == 'th' and 'th'..sub(e, 3) or e
end
