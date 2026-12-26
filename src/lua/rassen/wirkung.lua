-- Zeitlich begrenzte Wirkungen, die immer wieder aufgefrischt werden (Felder, Strahlen).
-- LOUDs ApplyBuff startet je Auftrag einen eigenen Ablauf und löscht nach dessen Ende auch die aufgefrischte
-- Wirkung: In Feldern war sie dadurch rund die Hälfte der Zeit aus. Hier verlängert ein neuer Auftrag nur die Frist.
local Buff = import('/lua/sim/Buff.lua')
local function Holds(u, def, name) local t = u.Buffs.BuffTable and u.Buffs.BuffTable[def.BuffType] return t and t[name] end
local function Expire(u, def, name)
    while Holds(u, def, name) do
        local rest = u.SBuffEnd[name] - GetGameTick()
        if rest <= 0 then
            if not u.Dead then Buff.RemoveBuff(u, name, true) end
            return
        end
        WaitTicks(rest)
        if u:BeenDestroyed() then return end
    end
end
function ApplyBuff(u, name, from)
    local def = Buffs[name]
    if not def.STicks then
        if not def.Duration or def.Duration <= 0 then return Buff.ApplyBuff(u, name, from) end
        def.STicks, def.Duration = def.Duration * 10, -1
    end
    if not u or u.Dead or not u.Buffs then return end
    u.SBuffEnd = u.SBuffEnd or {}
    u.SBuffEnd[name] = GetGameTick() + def.STicks
    if Holds(u, def, name) then return end
    Buff.ApplyBuff(u, name, from)
    if Holds(u, def, name) then u:ForkThread(Expire, def, name) end
end
