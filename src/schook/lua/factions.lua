
-- ===== KRYTH =====
do
    local n = table.getn(Factions) + 1
    local icon = function(id) return '/icons/units/'..id..'_icon.dds' end
    Factions[n] = {
        Key = 'kryth', Category = 'KRYTH', DisplayName = 'Kryth', SoundPrefix = 'Seraphim', InitialUnit = 'xkl0001',
        CampaignFileDesignator = 'K', TransmissionLogColor = 'fff08a3c',
        Icon = '/widgets/faction-icons-alpha_bmp/kryth_ico.dds', VeteranIcon = '/game/veteran-logo_bmp/kryth-veteran_bmp.dds',
        SmallIcon = '/faction_icon-sm/kryth_ico.dds', LargeIcon = '/faction_icon-lg/kryth_ico.dds',
        TooltipID = 'lob_kryth', DefaultSkin = 'kryth',
        loadingMovie = '/movies/seraphim_load.sfd', loadingColor = 'FFf08a3c', loadingTexture = '/kryth_load.dds',
        IdleEngTextures = { T1 = icon('xkl0105'), T2 = icon('xkl0208'), T2F = icon('xkl0208'), T3 = icon('xkl0309'), SCU = icon('xkl0301') },
        IdleFactoryTextures = {
            LAND = { icon('xkb0101'), icon('xkb0201'), icon('xkb0301') },
            AIR = { icon('xkb0102'), icon('xkb0202'), icon('xkb0302') },
            NAVAL = { icon('xkb0103'), icon('xkb0203'), icon('xkb0303') },
            GATE = { '/faction_icon-sm/kryth_ico.dds', '/faction_icon-sm/kryth_ico.dds', icon('xkb0304') },
        },
    }
    FactionIndexMap.kryth = n
    FactionDesToKey.K = 'kryth'
end

-- ===== VORATH =====
do
    local n = table.getn(Factions) + 1
    local icon = function(id) return '/icons/units/'..id..'_icon.dds' end
    Factions[n] = {
        Key = 'vorath', Category = 'VORATH', DisplayName = 'Vorath', SoundPrefix = 'Cybran', InitialUnit = 'vrl0001',
        CampaignFileDesignator = 'V', TransmissionLogColor = 'ffa3e635',
        Icon = '/widgets/faction-icons-alpha_bmp/vorath_ico.dds', VeteranIcon = '/game/veteran-logo_bmp/vorath-veteran_bmp.dds',
        SmallIcon = '/faction_icon-sm/vorath_ico.dds', LargeIcon = '/faction_icon-lg/vorath_ico.dds',
        TooltipID = 'lob_vorath', DefaultSkin = 'aeon',
        loadingMovie = '/movies/aeon_load.sfd', loadingColor = 'FFa3e635', loadingTexture = '/vorath_load.dds',
        IdleEngTextures = { T1 = icon('vrl0102'), T2 = icon('vrl0207'), T2F = icon('vrl0205'), T3 = icon('vrl0308'), SCU = icon('vrl0309') },
        IdleFactoryTextures = {
            LAND = { icon('vrb0101'), icon('vrb0201'), icon('vrb0301') },
            AIR = { icon('vrb0102'), icon('vrb0202'), icon('vrb0302') },
            NAVAL = { icon('vrb0103'), icon('vrb0203'), icon('vrb0303') },
            GATE = { '/faction_icon-sm/vorath_ico.dds', '/faction_icon-sm/vorath_ico.dds', icon('vrb0313') },
        },
    }
    FactionIndexMap.vorath = n
    FactionDesToKey.V = 'vorath'
end

-- ===== TERRANER =====
do
    local n = table.getn(Factions) + 1
    local icon = function(id) return '/icons/units/'..id..'_icon.dds' end
    Factions[n] = {
        Key = 'terraner', Category = 'TERRANER', DisplayName = 'Terraner', SoundPrefix = 'UEF', InitialUnit = 'trl1001',
        CampaignFileDesignator = 'T', TransmissionLogColor = 'ff78beff',
        Icon = '/widgets/faction-icons-alpha_bmp/terraner_ico.dds', VeteranIcon = '/game/veteran-logo_bmp/terraner-veteran_bmp.dds',
        SmallIcon = '/faction_icon-sm/terraner_ico.dds', LargeIcon = '/faction_icon-lg/terraner_ico.dds',
        TooltipID = 'lob_terraner', DefaultSkin = 'terraner',
        loadingMovie = '/movies/uef_load.sfd', loadingColor = 'FF78beff', loadingTexture = '/terraner_load.dds',
        IdleEngTextures = { T1 = icon('trl1002'), T2 = icon('trl2001'), T2F = icon('trl2001'), T3 = icon('trl3001'), SCU = icon('trl3009') },
        IdleFactoryTextures = {
            LAND = { icon('trb1001'), icon('trb2001'), icon('trb3001') },
            AIR = { icon('trb1002'), icon('trb2002'), icon('trb3002') },
            NAVAL = { icon('trb1003'), icon('trb2003'), icon('trb3003') },
            GATE = { '/faction_icon-sm/terraner_ico.dds', '/faction_icon-sm/terraner_ico.dds', icon('trb3017') },
        },
    }
    FactionIndexMap.terraner = n
    FactionDesToKey.T = 'terraner'
end

-- ===== THYRAX =====
do
    local n = table.getn(Factions) + 1
    local icon = function(id) return '/icons/units/'..id..'_icon.dds' end
    Factions[n] = {
        Key = 'thyrax', Category = 'THYRAX', DisplayName = 'Thyrax', SoundPrefix = 'Cybran', InitialUnit = 'thl0001',
        CampaignFileDesignator = 'Y', TransmissionLogColor = 'ffe9d9b4',
        Icon = '/widgets/faction-icons-alpha_bmp/thyrax_ico.dds', VeteranIcon = '/game/veteran-logo_bmp/thyrax-veteran_bmp.dds',
        SmallIcon = '/faction_icon-sm/thyrax_ico.dds', LargeIcon = '/faction_icon-lg/thyrax_ico.dds',
        TooltipID = 'lob_thyrax', DefaultSkin = 'thyrax',
        loadingMovie = '/movies/aeon_load.sfd', loadingColor = 'FFe9d9b4', loadingTexture = '/thyrax_load.dds',
        IdleEngTextures = { T1 = icon('thl0102'), T2 = icon('thl0207'), T2F = icon('thl0205'), T3 = icon('thl0308'), SCU = icon('thl0309') },
        IdleFactoryTextures = {
            LAND = { icon('thb0101'), icon('thb0201'), icon('thb0301') },
            AIR = { icon('thb0102'), icon('thb0202'), icon('thb0302') },
            NAVAL = { icon('thb0103'), icon('thb0203'), icon('thb0303') },
            GATE = { '/faction_icon-sm/thyrax_ico.dds', '/faction_icon-sm/thyrax_ico.dds', icon('thb0313') },
        },
    }
    FactionIndexMap.thyrax = n
    FactionDesToKey.Y = 'thyrax'
end
