local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

local Components = {
    EquipmentTransferSelection = require(Package.Components.Prompts.EquipmentTransferSelection),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation)
}

type Properties = {
    Asset: Fusion.UsedAs<string>?,
    Recipe: Fusion.UsedAs<{}>?,
    InventoryData: Fusion.UsedAs<{}>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = scope:innerScope(Fusion, State, Components)
    local inventory = props.InventoryData or scope:KeyOf(Dependencies.PlayerData, "EquipmentData")
    local selection = scope:Value()
    local busy = scope:Value(false)
    local sourceAsset = scope:KeyOf(props.Recipe, "EquipmentTransfer", "SourceAsset")
    local enabled = scope:IsValid(sourceAsset)
    local eligible = scope:Computed(function(use)
        local output = {}
        local source = use(sourceAsset)
        if not source then
            return output
        end
        for id, data in use(inventory) or {} do
            if
                data.Asset == source
                and not data.Equipped
                and not data.Favorited
                and not data.Locked
                and not data.ForceLocked
            then
                output[id] = data
            end
        end
        return output
    end)
    local selectedData = scope:KeyOf(eligible, selection)
    local hasSelection = scope:IsValid(selectedData)
    local disposed = false
    table.insert(scope, function()
        disposed = true
    end)

    scope:Observer(props.Recipe):onChange(function()
        selection:set(nil)
    end)
    scope:Observer(eligible):onChange(function()
        local id = peek(selection)
        if id and not peek(eligible)[id] then
            selection:set(nil)
        end
    end)

    local function choose()
        if peek(busy) or not peek(enabled) then
            return
        end
        local recipe, result = peek(props.Recipe), peek(props.Asset)
        busy:set(true)
        scope:EquipmentTransferSelection({
            SourceAsset = peek(sourceAsset),
            ResultAsset = result,
            InventoryData = inventory,
            Selection = scope:Value(peek(selection)),
            SelectText = "Select Equipment",
            SelectionOnly = true,
            OnSelect = function(id)
                if disposed or peek(props.Recipe) ~= recipe or peek(props.Asset) ~= result then
                    return
                end
                if peek(eligible)[id] then
                    selection:set(id)
                end
            end,
            OnClose = function()
                if not disposed then
                    busy:set(false)
                end
            end
        })
    end

    local function confirm(onCraft)
        if peek(busy) or not peek(hasSelection) then
            return
        end
        local id, recipe, result = peek(selection), peek(props.Recipe), peek(props.Asset)
        local sourceInfo = Dependencies.Information.Equipment:GetInfo(peek(sourceAsset)) or {}
        local resultInfo = Dependencies.Information.Equipment:GetInfo(result) or {}
        busy:set(true)
        local accepted = false
        scope:ConfirmationPrompt({
            Title = "Craft Equipment",
            Text = `Craft {Utils.weight(resultInfo.DisplayName or result, "ExtraBold")} using the selected {Utils.weight(
                sourceInfo.DisplayName or peek(sourceAsset),
                "ExtraBold"
            )}?`,
            SubText = "The selected equipment and recipe ingredients will be consumed. Its existing stat rolls carry over; additional rolls are random.",
            AcceptText = "Craft",
            DelayTime = 0.5,
            OnAccept = function()
                if disposed or accepted then
                    return
                end
                accepted = true
                if
                    peek(props.Recipe) == recipe
                    and peek(props.Asset) == result
                    and peek(selection) == id
                    and peek(eligible)[id]
                then
                    onCraft(id)
                end
            end,
            OnCancel = function() end,
            OnClose = function()
                if not disposed then
                    busy:set(false)
                end
            end
        })
    end

    local function getSlotProps(slotScope, requirement)
        if not requirement or requirement.Asset ~= peek(sourceAsset) then
            return
        end
        return {
            ID = selection,
            Data = selectedData,
            Header = slotScope:Switch(hasSelection)({ [true] = "Selected", [false] = "Choose" }),
            Disabled = busy,
            Selected = hasSelection,
            Outlined = true,
            [OnEvent("Activated")] = choose
        }
    end

    return {
        Enabled = enabled,
        SourceAsset = sourceAsset,
        Selection = selection,
        Data = selectedData,
        HasSelection = hasSelection,
        Busy = busy,
        Choose = choose,
        Confirm = confirm,
        GetSlotProps = getSlotProps
    }
end
