local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local innerScope = Fusion.innerScope

export type Properties = {
    Choices: Fusion.UsedAs<{ Types.DialogueBlock }>?,
    Helpers: Fusion.UsedAs<{ [string]: { [any]: any } }>?
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    -- Offer Selection
    local helpers = props.Helpers or scope:KeyOf(Dependencies.GameState, "Helpers")
    local helperId = scope:Computed(function(use)
        for _, choice in use(props.Choices) or {} do
            for _, action in choice.Actions or {} do
                if typeof(action) ~= "table" or action.Action ~= "SendGameRequest" then
                    continue
                end

                local arguments = action.Arguments
                if typeof(arguments) == "table" and arguments[1] == "HireUnit" and typeof(arguments[2]) == "string" then
                    return arguments[2]
                end
            end
        end
        return nil
    end)
    local helperInfo = scope:KeyOf(helpers, helperId)

    -- Unit Preview Data
    local unitData = scope:Computed(function(use)
        local helper = use(helperInfo)
        if not helper or not helper.Asset then
            return nil
        end

        local information = Dependencies.Information
        local unitInfo = information:GetAsset(helper.Asset)
        if not unitInfo then
            return nil
        end

        -- Match ExpeditionPlayer.GetMockUnitData without changing the replicated offer.
        local statPotential = {}
        for _, stat in { "Damage", "Range", "SPA" } do
            local potential = (helper.StatPotential or {})[stat] or {}
            local success, value = pcall(
                information.StatPotential.GetStatValue,
                information.StatPotential,
                stat,
                potential.Potential,
                potential.Range
            )
            if not success or not value then
                potential = information.StatPotential:GetPotentialFromValue(stat, 0)
            end
            statPotential[stat] = {
                Potential = potential.Potential,
                Range = potential.Range
            }
        end

        local isEvolved = information.Evolutions:IsEvolvedUnit(helper.Asset)
        local slotCount = information.Equipment:GetTotalSlots(unitInfo.Rarity, isEvolved)
        local equipmentData = {}
        for index = 1, slotCount do
            equipmentData[tostring(index)] = helper[`Equipment{index}`]
        end

        return {
            Asset = helper.Asset,
            Level = helper.Level or 1,
            MaxPlacements = helper.MaxPlacements,
            Shiny = helper.Shiny == true,
            Trait = if information.Traits:GetTraitInfo(helper.Trait) then helper.Trait else nil,
            Ascension = helper.Ascension,
            EquipmentData = equipmentData,
            StatPotential = statPotential,
            IsHelper = true
        }
    end)

    return {
        HelperID = helperId,
        HelperInfo = helperInfo,
        UnitData = unitData,
        HasOffer = scope:IsValid(unitData),
        Price = scope:KeyOf(helperInfo, "Price")
    }
end

export type State = typeof(processor())
return processor
