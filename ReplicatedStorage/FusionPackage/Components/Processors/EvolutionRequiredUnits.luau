local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Selection = require(ReplicatedStorage.Shared.EvolutionSelection)
local State = require(Package.State)
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    UnitSelectionPrompt = require(Package.Components.Prompts.UnitSelection)
}

return function(scope: Fusion.Scope, props)
    local scope = innerScope(scope, Fusion, State, Components)
    local additionalIDs = scope:Value({})
    local inventory = props.InventoryData

    local recipe = scope:Computed(function(use)
        local evolvedUnit = use(props.EvolvedUnit)
        if props.GetRecipe then
            return props.GetRecipe(evolvedUnit)
        end
        return Dependencies.Information.Evolutions:GetRecipe(evolvedUnit)
    end)
    local recipeRequirements = scope:Computed(function(use)
        local recipe = use(recipe)
        local slots, materials, requirements = Selection.GetRequirements(
            recipe and recipe.Requirements or {},
            function(asset)
                return Dependencies.Information:GetAssetType(asset)
            end
        )
        return { Slots = slots, Materials = materials, Requirements = requirements }
    end)
    local slots = scope:KeyOf(recipeRequirements, "Slots")
    local selectedIDs = scope:Computed(function(use)
        local output = table.clone(use(additionalIDs))
        output[1] = use(props.UnitID)
        return output
    end)
    local selectionState = scope:Computed(function(use)
        local valid, shiny = Selection.Validate(use(inventory) or {}, use(slots), use(selectedIDs), 1, use)
        return { Valid = valid, Shiny = shiny }
    end)

    local function clearSelections()
        additionalIDs:set({})
    end
    scope:Observer(props.UnitID):onChange(clearSelections)
    scope:Observer(props.EvolvedUnit):onChange(clearSelections)

    local requirements = scope:Computed(function(use, scope: typeof(scope))
        local output = {}
        for _, requirement in use(recipeRequirements).Requirements do
            local index = requirement.UnitSlot
            if not index then
                table.insert(output, requirement)
            elseif index ~= 1 then
                -- The base copy is already selected in the left-hand preview.
                local unitID = scope:Computed(function(use)
                    local selected = use(selectedIDs)
                    local id = selected[index]
                    local valid = Selection.CanSelect(use(inventory) or {}, use(slots), selected, index, id, use)
                    return if valid then id else nil
                end)
                local item = table.clone(requirement)
                item.UnitID = unitID
                item.Owned = scope:Computed(function(use)
                    return if use(unitID) then 1 else 0
                end)
                table.insert(output, item)
            end
        end
        return output
    end)

    local function chooseUnit(index)
        local slot = peek(slots)[index]
        if not slot then
            return
        end
        local candidates = Selection.GetCandidates(peek(inventory) or {}, peek(slots), peek(selectedIDs), index, peek)
        local assetInfo = Dependencies.Information:GetAsset(slot.Asset)
        local recipeName = peek(props.EvolvedUnit)
        local baseID = peek(props.UnitID)

        scope:UnitSelectionPrompt({
            Title = `Choose {assetInfo and assetInfo.DisplayName or slot.Asset}`,
            Assets = candidates,
            InventoryData = candidates,
            DisableAutoSelection = true,
            Gradient = Colors.Gradients.Evolve,
            OnSelect = function(id)
                if peek(props.EvolvedUnit) ~= recipeName or peek(props.UnitID) ~= baseID then
                    return
                end
                if not Selection.CanSelect(peek(inventory) or {}, peek(slots), peek(selectedIDs), index, id, peek) then
                    return
                end

                local output = table.clone(peek(additionalIDs))
                output[index] = id
                additionalIDs:set(output)
            end,
            OnRemove = function()
                if peek(props.EvolvedUnit) ~= recipeName or peek(props.UnitID) ~= baseID then
                    return
                end
                local output = table.clone(peek(additionalIDs))
                output[index] = nil
                additionalIDs:set(output)
            end
        })
    end

    return {
        Requirements = requirements,
        MaterialRequirements = scope:KeyOf(recipeRequirements, "Materials"),
        HasSufficient = scope:Computed(function(use)
            return #use(slots) <= 1 or use(selectionState).Valid
        end),
        Shiny = scope:KeyOf(selectionState, "Shiny"),

        ChooseNextUnit = function()
            for _, requirement in peek(requirements) do
                if requirement.UnitSlot and not peek(requirement.UnitID) then
                    chooseUnit(requirement.UnitSlot)
                    return
                end
            end
        end,
        GetSlotProps = function(scope, requirement)
            if not requirement or not requirement.UnitSlot then
                return
            end

            local unit = scope:KeyOf(inventory, requirement.UnitID)
            return {
                ID = requirement.UnitID,
                Data = unit,
                Label = scope:Computed(function(use)
                    return if use(unit) then "Change" else "Select"
                end),
                Outlined = scope:IsValid(unit),
                Disabled = scope:IsInvalid(unit),
                ShowObtainments = false,

                [OnEvent("Activated")] = function()
                    chooseUnit(requirement.UnitSlot)
                end
            }
        end,
        GetSelectedIDs = function()
            return table.clone(peek(selectedIDs))
        end,
        GetConfirmationText = function()
            if #peek(slots) <= 1 then
                return ""
            end
            local lines = {}
            for _, id in peek(selectedIDs) do
                local unit = peek(peek(inventory)[id])
                local info = Dependencies.Information:GetAsset(unit.Asset)
                table.insert(
                    lines,
                    `{info and info.DisplayName or unit.Asset} · Lv. {unit.Level} · {if unit.Shiny
                        then "Shiny"
                        else "Normal"}`
                )
            end
            return "\n\nSelected units:\n" .. table.concat(lines, "\n")
        end
    }
end
