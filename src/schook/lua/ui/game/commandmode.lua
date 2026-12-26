
-- ===== NEUE RASSEN: Experimentals aus T4-Fabriken =====
-- Experimentals tragen NEEDMOBILEBUILD. Baumenü und Tastenkürzel starten dafür immer den Platziermodus der Ingenieure,
-- eine Fabrik kann damit nichts anfangen. Sind nur T4-Fabriken gewählt, geht der Auftrag in deren Bauschlange.
do
    local OldStart = StartCommandMode
    function StartCommandMode(mode, data)
        local id = mode == 'build' and data and data.name
        local bp = id and __blueprints[id]
        if bp and bp.Physics.MotionType and bp.Physics.MotionType ~= 'RULEUMT_None' then
            local sel = GetSelectedUnits() or {}
            local t4 = EntityCategoryFilterDown(categories.FACTORY * categories.STRUCTURE * categories.EXPERIMENTAL, sel)
            if sel[1] and table.getn(t4) == table.getn(sel) then
                IssueBlueprintCommand('UNITCOMMAND_BuildFactory', id, (IsKeyDown('Shift') or IsKeyDown('Control')) and 5 or 1)
                return
            end
        end
        return OldStart(mode, data)
    end
end
