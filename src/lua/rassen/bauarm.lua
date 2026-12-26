-- Bauarm: dreht das sichtbare Modell zum Bauplatz und lässt den Baustrahl erst los, wenn der Emitter dort hinzeigt.
-- Die Vorlage dreht sonst nur ihre eigenen, unsichtbaren Knochen (siehe Bones, gesetzt in der Blueprint-Phase).

-- Blueprint-Phase: R = Eintrag aus rigs.lua, body = Rumpfknochen (nil: der ganze Körper dreht), arm = Knochen für die Neigung
function Bones(bp, id, R, body, arm)
    local B = bp.General.BuildBones
    if not B or not R.Build then return end
    B.BuildEffectBones = { R.Build }
    if B.YawBone and B.PitchBone and bp.Physics.MotionType ~= 'RULEUMT_None' then
        B.YawBone, B.PitchBone, B.AimBone = body or string.upper(id), arm or R.Build, R.Build
    end
end

-- Sim: Fx(self, target, bag) erzeugt Strahl und Funken
function Install(Base, spec, opt, Fx)
    if opt.Mobile then
        spec.SetupBuildBones = function(self)
            Base.SetupBuildBones(self)
            local m = self.BuildArmManipulator
            if m then m:SetAimingArc(-180, 180, opt.BuildSlew or 240, -50, 50, 180) end
        end
        spec.CreateBuildEffects = function(self, target, order)
            local bag = self.BuildEffectsBag
            bag:Add(self:ForkThread(function(self)
                local b = (__blueprints[self.BlueprintID].General.BuildBones.BuildEffectBones or { 0 })[1]
                local still, p = 0, self:GetPosition(b)
                local x, y, z = p[1], p[2], p[3]
                for i = 1, self.BuildArmManipulator and 15 or 0 do
                    WaitTicks(1)
                    if self.Dead or not target or target:BeenDestroyed() then return end
                    p = self:GetPosition(b)
                    if math.abs(p[1] - x) + math.abs(p[2] - y) + math.abs(p[3] - z) < 0.02 then still = still + 1 else still = 0 end
                    if still > 1 then break end
                    x, y, z = p[1], p[2], p[3]
                end
                Fx(self, target, bag)
            end))
        end
    else
        spec.CreateBuildEffects = function(self, target, order) Fx(self, target, self.BuildEffectsBag) end
    end
end
