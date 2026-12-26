-- Skript der T4-Schilde: Teile drehen sich, solange der Schild steht
function Make(Base, spin, axis, fx, scale)
    return Class(Base) {
        OnStopBeingBuilt = function(self, builder, layer)
            self.T4Spin, self.T4Fx = {}, {}
            Base.OnStopBeingBuilt(self, builder, layer)
            for b, v in spin do
                local r = CreateRotator(self, b, axis, nil, 0, 12, v)
                self.Trash:Add(r)
                table.insert(self.T4Spin, { r, v })
            end
            self:T4Run(true)
        end,

        T4Run = function(self, on)
            for _, r in self.T4Spin or {} do r[1]:SetTargetSpeed(on and r[2] or 0) end
            for _, e in self.T4Fx or {} do e:Destroy() end
            self.T4Fx = {}
            if on then
                for _, e in fx do table.insert(self.T4Fx, CreateAttachedEmitter(self, 0, self:GetArmy(), e):ScaleEmitter(scale)) end
            end
        end,

        OnShieldEnabled = function(self) Base.OnShieldEnabled(self) self:T4Run(true) end,
        OnShieldDisabled = function(self) Base.OnShieldDisabled(self) self:T4Run(false) end,
        OnKilled = function(self, i, t, o) self:T4Run(false) Base.OnKilled(self, i, t, o) end,
    }
end
