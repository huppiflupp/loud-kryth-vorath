-- Aussehen fliegender Geschosse aller Rassen. Die Bilder und Effekte erzeugt tools/geschosse.py; Listen dort und in projectiles.lua müssen gleich sein.

-- Die Schleier der großen Kugeln fliegen mit. Ihr Tempo ist ein Wert des Effekts, deshalb hier das wirkliche Tempo nachführen (Felder je Takt).
local function Huelle(self, army, datei)
    WaitTicks(1)
    local e, alt = nil, 0
    while not self:BeenDestroyed() do
        local a = self:GetPosition()
        local x, y, z = a[1], a[2], a[3]
        WaitTicks(1)
        if self:BeenDestroyed() then return end
        a = self:GetPosition()
        local v = VDist3({ x, y, z }, a)
        if v < 12 and math.abs(v - alt) > 0.08 * alt then       -- mehr als 12 Felder: Sprung einer Phasenkanone
            alt = v
            if not e then e = CreateEmitterOnEntity(self, army, datei) end
            e:SetEmitterCurveParam('VELOCITY_CURVE', v, 0)
        end
        WaitTicks(2)
    end
end

function Anhaengen(self, army, E, kind, huelle)
    CreateTrail(self, -1, army, E..'poly_'..kind..'_emit.bp')
    CreateBeamEmitterOnEntity(self, -1, army, E..'kopf_'..kind..'_emit.bp')
    if huelle then self:ForkThread(Huelle, army, E..'huelle_'..kind..'_emit.bp') end
end
