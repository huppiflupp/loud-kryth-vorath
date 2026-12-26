
-- ===== SICHTBARKEIT: fertig aufgestellte Einheiten (Kommandeur, Startbasen) bekommen ihr Modell von der Engine; auf dunklen Karten hier tauschen (siehe simInit.lua) =====
do
    local Alt = Unit
    Unit = Class(Alt) {
        OnCreate = function(self)
            Alt.OnCreate(self)
            local D = self:GetBlueprint().Display
            if D.MeshDunkel and D.MeshBlueprint == D.MeshDunkel then self:SetMesh(D.MeshDunkel, true) end
        end,
    }
end
