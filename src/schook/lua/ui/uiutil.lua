
-- Die Mod Supreme Score Board ruft bei Fraktionen außerhalb ihrer Liste diese Funktion auf; LOUD kennt sie nicht.
-- Ohne sie bricht der Spielstart vor dem Zoom auf den Commander ab.
function GetArmyIcon(factionIndex) return GetFactionIcon(factionIndex) end
