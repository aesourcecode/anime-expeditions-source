local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Loadout = require(script.Parent.Loadout)
local State = require(Package.State)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    AssetSelection = require(Package.Components.Prompts.AssetSelection),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

export type Properties = {
    Slot: number,
    EquipmentSlot: number?,
    TeamName: Fusion.UsedAs<string>,
    TeamData: Fusion.UsedAs<{}>,
    UnitData: Fusion.UsedAs<{}>,
    EquipmentData: Fusion.UsedAs<{}>,
    TrainingUnits: Fusion.UsedAs<{}>?,
    CurrentID: string?,
    StackOrder: number?,
    OnChoose: (id: string | boolean) -> (boolean, string?),
    OnClose: () -> ()
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Teams owns compatibility and saving; AssetSelection owns the picker.
    local equipmentSlot = props.EquipmentSlot
    local assetType = if equipmentSlot then "Equipment" else "Unit"
    local saving = scope:Value(false)
    local errorText = scope:Value()
    local alive = true
    local closed = false

    local function close()
        if closed then
            return
        end
        closed = true
        props.OnClose()
        task.defer(function()
            if alive then
                scope:doCleanup()
            end
        end)
    end

    table.insert(scope, function()
        alive = false
        close()
    end)

    -- Only owned, compatible choices that can occupy this team slot are shown.
    local units = scope:Computed(function(use)
        local result = {}
        for id, record in use(props.UnitData) or {} do
            result[id] = use(record)
        end
        return result
    end)
    local equipment = scope:Computed(function(use)
        local result = {}
        for id, record in use(props.EquipmentData) or {} do
            result[id] = use(record)
        end
        return result
    end)
    local inventory = if equipmentSlot then equipment else units
    local choices = scope:Computed(function(use)
        local team = use(props.TeamData) or {}
        local unitRecords = use(units)
        local equipmentRecords = use(equipment)
        local resolved = Loadout.ResolveEquipment(team, unitRecords, equipmentRecords)
        local result = {}
        for id, record in use(inventory) do
            local allowed
            if equipmentSlot then
                allowed = Loadout.CanAssignEquipment(
                    team,
                    unitRecords,
                    equipmentRecords,
                    props.Slot,
                    equipmentSlot,
                    id,
                    Dependencies.Information,
                    resolved
                )
            else
                allowed = Loadout.CanAssignUnit(
                    team,
                    unitRecords,
                    props.Slot,
                    id,
                    Dependencies.Information,
                    use(props.TrainingUnits)
                )
            end
            if allowed then
                result[id] = record
            end
        end
        return result
    end)

    local selected = scope:Value(if peek(choices)[props.CurrentID] then props.CurrentID else nil)
    local disabledIDs = scope:Computed(function(use)
        local result = {}
        if use(saving) then
            for id in use(choices) do
                result[id] = true
            end
        end
        return result
    end)

    local function choose(id)
        if not alive or peek(saving) then
            return false
        end
        saving:set(true)
        errorText:set(nil)
        local success, accepted, reason = pcall(props.OnChoose, id)
        if not alive then
            return false
        end
        if success and accepted == true then
            return true
        end

        saving:set(false)
        errorText:set(if success and type(reason) == "string"
            then reason
            else "Could not save this slot. Please try again.")
        return false
    end

    return scope:AssetSelection({
        Title = `{assetType} · Slot {props.Slot}`,
        AssetType = assetType,
        Assets = choices,
        InventoryData = inventory,
        Selection = selected,
        DisableAutoSelection = equipmentSlot ~= nil,
        SelectionCount = 1,
        DisabledIDs = disabledIDs,
        Busy = saving,
        ButtonHeight = 52,
        ButtonTextSize = 22,
        SelectText = scope:Switch(saving)({
            [true] = "Saving...",
            [false] = "Select"
        }),
        Gradient = Colors.Gradients.BrightPurple,
        StackOrder = props.StackOrder,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        HideUI = false,
        SinkInput = true,
        ClearOnInput = false,

        FooterChildren = scope:DarkGrayBlock({
            Name = "TeamSlotMessage",
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            CornerRadius = UDim.new(0, 6),
            LayoutOrder = 90,

            Content = {
                scope:New "UIPadding" {
                    PaddingTop = UDim.new(0, 8),
                    PaddingBottom = UDim.new(0, 8),
                    PaddingLeft = UDim.new(0, 12),
                    PaddingRight = UDim.new(0, 12)
                },
                scope:StyledTextLabel({
                    Name = "MessageText",
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Text = scope:Computed(function(use)
                        if use(errorText) then
                            return use(errorText)
                        end
                        if use(saving) then
                            return "Saving this slot..."
                        end
                        if next(use(choices)) == nil then
                            return if equipmentSlot
                                then "No available equipment fits this slot."
                                else "No available units for this slot."
                        end
                        return `Editing {use(props.TeamName)}.\nUse Team to equip your changes.`
                    end),
                    TextColor3 = scope:Switch(scope:IsValid(errorText))({
                        [true] = Colors.Red,
                        [false] = Colors.White
                    }),
                    TextSize = 18,
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextWrapped = true
                })
            }
        }),

        OnSelect = choose,
        OnRemove = if props.CurrentID
            then function()
                return choose(false)
            end
            else nil,
        OnClose = close
    })
end
