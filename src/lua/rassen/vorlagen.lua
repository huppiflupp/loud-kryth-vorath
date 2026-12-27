-- Entfernt, was LOUDs Vorlagen an Einheiten der Originalrassen mitbringen (aufgerufen am Ende von Make in units.lua jeder Rasse)
local explosion = import('/lua/defaultexplosions.lua')
function Saubern(Base, spec)
    -- Tempest: sechs Aeon-Drohnen (BAA0001)
    if Base.DroneSetup then
        spec.DroneSetup = function(self)
            self.DroneTable, self.DroneData, self.BuildingDrone = {}, {}, false
            self.HeartBeatThread = self:ForkThread(function() end)
        end
        spec.RecallDrones = function() end
        spec.CleanupDroneMaintenance = function() end
        spec.OnTransportAttach = function(self, bone, unit) unit:SetDoNotTarget(true) end
        spec.OnTransportDetach = function(self, bone, unit) unit:SetDoNotTarget(false) end
    end
    -- Ythotha: das Seraphim-Energiewesen (XSL0402) nach dem Tod; sonst gleicher Ablauf, einschließlich Schaden der Todesexplosion
    if Base.SpawnEffects and Base.DeathThread then
        spec.DeathThread = function(self, overkill, instigator)
            explosion.CreateDefaultHitExplosionAtBone(self, 0, 4)
            WaitSeconds(2)
            for _, w in __blueprints[self.BlueprintID].Weapon or {} do
                if w.Label == 'CollossusDeath' then
                    DamageArea(self, self:GetPosition(), w.DamageRadius, w.Damage, w.DamageType, w.DamageFriendly)
                    break
                end
            end
            WaitSeconds(3.5)
            explosion.CreateDefaultHitExplosionAtBone(self, 0, 5)
            if self.DeathAnimManip then WaitFor(self.DeathAnimManip) end
            self:DestroyAllDamageEffects()
            self:CreateWreckage(overkill)
            self:PlayUnitSound('Destroyed')
            self:Destroy()
        end
    end
end
