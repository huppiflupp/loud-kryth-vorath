-- Baustrahlen addieren ihr Licht. Damit viele Bauer an einem Ziel keine weiße Fläche ergeben, bekommen nur der erste
-- VOLL den ganzen Strahl mit Funken, alle weiteren einen dünnen, schwachen Leitstrahl (tools/leitstrahl.py).
VOLL = 1

-- true: voller Strahl. Die Marke gibt ihren Platz frei, sobald bag aufgeräumt wird.
function Platz(target, bag)
    local T = target.RStrahl
    if not T then T = {} target.RStrahl = T end
    local n = 0
    for m, _ in T do if m.Voll then n = n + 1 end end
    -- TrashBag hält nur schwache Verweise, deshalb bleibt die Marke zusätzlich am Ziel hängen
    local marke = { Voll = n < VOLL }
    marke.Destroy = function(self) T[self] = nil end
    T[marke] = true
    bag:Add(marke)
    return marke.Voll
end
