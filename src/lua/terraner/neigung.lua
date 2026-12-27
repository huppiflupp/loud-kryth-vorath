-- Flak: Rohre stehen in Ruhe steil. Der Höhenknochen selbst muss in Ruhe waagerecht liegen, sonst zielt die Engine zu hoch;
-- ein Drehgeber hebt ihn darum nur, solange keine Waffe ein Ziel hat.
local Winkel = {
    trb1012 = { 'T_Flak_Barrel', 52 },
    trb2012 = { 'T_Flak_Barrel', 48 },
    trb3012 = { 'T_Flak_Barrel', 36 },
    trb4014 = { 'T_Flak_Barrel', 36 },
    trl1007 = { 'T_Flak_Barrel', 50 },
    trl2007 = { 'T_Flak_Barrel', 44 },
}
local function Hat(self)
    for i = 1, self:GetWeaponCount() do if self:GetWeapon(i):WeaponHasTarget() then return true end end
end
function Heben(self)
    local N = Winkel[self.BlueprintID]
    if not N then return end
    local r = CreateRotator(self, N[1], 'x', 0, 240)
    self.Trash:Add(r)
    self.TNeig = self:ForkThread(function(self)
        local oben
        while not self.Dead do
            local o = not Hat(self)
            if o ~= oben then oben = o r:SetSpeed(o and 60 or 240) r:SetGoal(o and -N[2] or 0) end
            WaitTicks(o and 2 or 6)
        end
    end)
end
