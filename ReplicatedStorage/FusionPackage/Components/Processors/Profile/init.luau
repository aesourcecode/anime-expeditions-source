local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    PlayerProcessor = require(Package.Components.Processors.Player),
    GuildProcessor = require(Package.Components.Processors.Guild),
    TitleProcessor = require(Package.Components.Processors.Asset.Title),
    ProfileBannerProcessor = require(Package.Components.Processors.Asset.ProfileBanner)
}

type Properties = {
    Username: Fusion.UsedAs<string>?,
    Data: Fusion.UsedAs<{
        PlayerData: {},
        GuildData: {}
    }?>,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local localPlayer = Players.LocalPlayer
    local playerStates = scope:PlayerProcessor(props)

    local guildData = scope:Switch(props.Username)({
        [localPlayer.Name] = Dependencies.GuildData,
        Default = scope:KeyOf(props.Data, "GuildData")
    })
    local playerData = scope:Switch(props.Username)({
        [localPlayer.Name] = Dependencies.PlayerData,
        Default = scope:KeyOf(props.Data, "PlayerData")
    })
    local profileData = scope:KeyOf(playerData, "ProfileData")

    -- Titles
    local equippedTitle = scope:KeyOf(playerData, "ProfileData", "EquippedTitle")
    local isTitleEquipped = scope:IsValid(equippedTitle)

    local titleStates = scope:TitleProcessor({
        ID = equippedTitle,
        PlayerData = playerData
    })

    -- Banner
    local equippedBanner = scope:KeyOf(playerData, "ProfileData", "EquippedBanner")
    local isBannerEquipped = scope:IsValid(equippedBanner)

    local bannerStates = scope:ProfileBannerProcessor({
        Asset = equippedBanner,
        PlayerData = playerData
    })

    -- Stats
    local profileStats = scope:KeyOf(playerData, "Stats")
    local orderedStats = scope:Computed(function(use, scope: typeof(scope))
        local profileStats = use(profileStats) or {}
        local output = {}

        for stat, value in profileStats do
            if string.lower(stat) == "level" then
                continue
            end
            table.insert(output, stat)
        end

        table.sort(output)
        return output
    end)

    -- Player Accessory Model
    local accessories = scope:TKeyOf(
        profileData,
        { "PlayerAccessories" },
        scope:Computed(function(use)
            local accessoryInventory = use(Dependencies.AccessoryData) or {}
            local output = {}

            for assetId, assetData in accessoryInventory do
                if not assetData.PlayerEquipped then
                    continue
                end

                table.insert(output, { Id = assetId, Name = assetData })
            end
            return output
        end)
    )

    return Utils.merge(playerStates, {
        PlayerData = playerData,
        Level = scope:KeyOf(playerData, "Level"),
        Exp = scope:KeyOf(playerData, "Exp"),
        HotbarData = scope:KeyOf(playerData, "HotbarData"),
        UnitData = scope:KeyOf(playerData, "UnitData"),
        EquipmentData = scope:KeyOf(playerData, "EquipmentData"),
        CosmeticData = scope:KeyOf(playerData, "CosmeticData"),
        ProfileData = profileData,
        UnitShowcase = scope:KeyOf(profileData, "UnitShowcase"),

        Banners = scope:KeyOf(playerData, "Banners"),
        Gradient = bannerStates.AssetGradient,
        EquippedBanner = equippedBanner,
        IsBannerEquipped = isBannerEquipped,
        BannerStates = bannerStates,

        Titles = scope:KeyOf(playerData, "TitleData"),
        EquippedTitle = equippedTitle,
        IsTitleEquipped = isTitleEquipped,
        TitleStates = titleStates,

        Stats = profileStats,
        OrderedStats = orderedStats,

        GuildData = guildData,
        GuildStates = scope:GuildProcessor({
            GuildData = guildData
        }),

        SetupModelAccessories = function(scope: typeof(scope), model: Model)
            return scope:Hydrate(model) {
                [Children] = {
                    scope:Computed(function(use, scope: typeof(scope))
                        local accessories = use(accessories)
                        local accessoryFolder = Dependencies.UnitUtils:SetupPlayerAccessories(model, accessories)
                        table.insert(scope, accessoryFolder)
                    end)
                }
            }
        end
    })
end

export type State = typeof(processor())
return processor
