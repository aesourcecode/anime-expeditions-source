local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local Nodes = require(ReplicatedStorage.Nodes)
local Utils = require(ReplicatedStorage.Shared.Utils)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Information = require(ReplicatedStorage.Shared.Information)
local Portals = require(ReplicatedStorage.Shared.Information.Portals)
local gameModifiers = TableUtils.Keys(Information.GameModifiers.List)
local elements = TableUtils.Keys(Information.Elements.ElementData)
local archetypes = TableUtils.Keys(Information.Archetypes.ArchetypeData)

local verification = {
    AutoSelectionElements = function(toVerify: unknown)
        assert(typeof(toVerify) == "table")
        assert(#toVerify <= #elements)

        for key, value in toVerify do
            assert(typeof(key) == "number")
            assert(Information.Elements.ElementData[value])
        end
    end,
    AutoSelectionArchetypes = function(toVerify: unknown)
        assert(typeof(toVerify) == "table")
        assert(#toVerify <= #archetypes)

        for key, value in toVerify do
            assert(typeof(key) == "number")
            assert(Information.Archetypes.ArchetypeData[value])
        end
    end,
    AutoSelectionModifiers = function(toVerify: unknown)
        assert(typeof(toVerify) == "table")
        assert(#toVerify <= #gameModifiers)

        for key, value in toVerify do
            assert(typeof(key) == "number")
            assert(Information.GameModifiers.List[value])
        end
    end,

    AutoAugmentEnabled = function(toVerify: unknown)
        assert(typeof(toVerify) == "boolean")
    end,
    AutoAugmentTarget = function(toVerify: unknown)
        assert(Utils:VerifyNumber(toVerify, 1, Portals.MaxAugments, true))
    end,
    AutoAugmentMinGold = function(toVerify: unknown, _, playerClass: PlayerClasses.Class)
        local goldAmount = playerClass:GetAssetAmount("Gold")
        assert(Utils:VerifyNumber(toVerify, 0, goldAmount, true))
    end,
    AutoAugmentMinTier = function(toVerify: unknown, portalAsset: string)
        assert(Utils:VerifyNumber(toVerify, 1, Information.Portals.MaxTier, true))
    end,
    AutoAugmentMaxTier = function(toVerify: unknown, portalAsset: string)
        assert(Utils:VerifyNumber(toVerify, 1, Information.Portals.MaxTier, true))
    end
}

local function setPortalSetting(player: Player, portalAsset: unknown, settingKey: unknown, settingValue: any)
    local assetInfo = Information:GetAsset(portalAsset)
    assert(assetInfo, `invalid portalAsset {portalAsset}`)

    local playerClass = PlayerClasses[player]
    if not playerClass:Debounce("SetPortalSetting") then
        return
    end

    assert(playerClass:HasAsset(portalAsset), `invalid portalAsset {portalAsset}`)
    assert(verification[settingKey], `invalid settingKey {settingKey}`)
    verification[settingKey](settingValue, portalAsset, playerClass)

    playerClass:ReconcileSet({ "Settings", "PortalSettings", portalAsset, settingKey }, settingValue)
end

Nodes.PORTAL_SET_SETTING:Connect(setPortalSetting)
