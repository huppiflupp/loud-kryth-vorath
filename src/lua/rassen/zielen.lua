-- Bombe mit Ladezeit (Ahwassa-Vorlage: Meridian-Klasse, Event Horizon). LOUD merkt sich den Feuerbefehl während des Ladens und wirft danach sofort,
-- egal wo das Schiff gerade ist. Hier fällt die Bombe erst, wenn sie geladen ist und das Ziel in Wurfweite vor dem Bug liegt.
local HasTarget = moho.weapon_methods.WeaponHasTarget
local sqrt, max, min = math.sqrt, math.max, math.min

-- Zielpunkt, waagerechter Abstand und Fluggeschwindigkeit (Felder je Sekunde)
local function Lage(w, p)
    local e = w:GetCurrentTarget()
    if e and e.BeenDestroyed and e:BeenDestroyed() then e = nil end
    local t = e and e.GetPosition and e:GetPosition() or w:GetCurrentTargetPos()
    if not t or not t[1] then return end
    local vx, _, vz = w.unit:GetVelocity()
    vx, vz = vx * 10, vz * 10
    local zx, zz = 0, 0
    if e and e.GetVelocity then local a, _, b = e:GetVelocity(); zx, zz = (a or 0) * 10, (b or 0) * 10 end
    return t, t[1] - p[1], t[3] - p[3], vx, vz, zx, zz
end

local function Wurf(w)
    if not HasTarget(w) then return false end
    local t, dx, dz, vx, vz = Lage(w, w.unit:GetPosition())
    if not t then return false end
    local d, v = sqrt(dx * dx + dz * dz), sqrt(vx * vx + vz * vz)
    if d < 3 then return true end
    return v > 1 and d < max(1.6 * v, 5) and (dx * vx + dz * vz) / (d * v) > 0.94     -- 20 Grad
end

function Bombe(w)
    local Ready = w.RackSalvoFireReadyState
    return {
        RackSalvoFireReadyState = State(Ready) {
            Main = function(self)
                self.WeaponCanFire = false
                if self.EconDrain then
                    WaitFor(self.EconDrain)
                    RemoveEconomyEvent(self.unit, self.EconDrain)
                    self.EconDrain = nil
                end
                self.WeaponCharged, self.WeaponCanFire = true, true
                while not self.unit.Dead do
                    if Wurf(self) then ChangeState(self, self.RackSalvoFiringState) return end
                    WaitTicks(1)
                end
            end,
            OnFire = function(self) end,        -- den Zeitpunkt bestimmt allein Main
        },
        -- genau auf den Zielpunkt richten: Flugzeit aus Abstand und Tempo, Fallbeschleunigung aus Höhe und Flugzeit
        CheckBallisticAcceleration = function(self, proj)
            local p = proj:GetPosition()
            local t, dx, dz, vx, vz, zx, zz = Lage(self, p)
            if not t then return w.CheckBallisticAcceleration(self, proj) end
            local v = max(sqrt(vx * vx + vz * vz), 6)
            local s = min(max(sqrt(dx * dx + dz * dz) / v, 0.5), 2)
            dx, dz = dx + zx * s, dz + zz * s
            local d, h = sqrt(dx * dx + dz * dz), max(p[2] - GetSurfaceHeight(t[1] + zx * s, t[3] + zz * s), 1)
            if d > 0.05 then proj:SetVelocity(dx / d, 0, dz / d) else proj:SetVelocity(vx, 0, vz) end
            proj:SetVelocity(max(d / s, 0.01))
            proj:SetBallisticAcceleration(-2 * h / (s * s))
        end,
    }
end
