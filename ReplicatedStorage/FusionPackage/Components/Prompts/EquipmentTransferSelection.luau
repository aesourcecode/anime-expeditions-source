local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    AssetSelection = require(Package.Components.Prompts.AssetSelection),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

export type Properties = {
    SourceAsset: string,
    ResultAsset: string,
    InventoryData: Fusion.UsedAs<{}>?,
    Selection: Fusion.Value<string?>?,
    OnSelect: (string) -> (),
    SelectText: string?,
    SelectionOnly: boolean?,
    OnClose: (() -> ())?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local inventory = props.InventoryData or scope:KeyOf(Dependencies.PlayerData, "EquipmentData")
    local selection = props.Selection or scope:Value()
    local sourceInfo = Dependencies.Information.Equipment:GetInfo(props.SourceAsset) or {}
    local sourceName = sourceInfo.DisplayName or props.SourceAsset
    local resultInfo = Dependencies.Information.Equipment:GetInfo(props.ResultAsset) or {}
    local resultName = resultInfo.DisplayName or props.ResultAsset
    local eligible = scope:Computed(function(use)
        local output = {}
        for id, data in use(inventory) or {} do
            if
                data.Asset == props.SourceAsset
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
    local hasEligible = scope:Computed(function(use)
        return next(use(eligible)) ~= nil
    end)
    local hasSource = scope:Computed(function(use)
        for _, data in use(inventory) or {} do
            if data.Asset == props.SourceAsset then
                return true
            end
        end
        return false
    end)
    local showSummary = scope:Computed(function(use)
        return (not props.SelectionOnly and use(selectedData) ~= nil) or not use(hasEligible)
    end)
    local rollSummary = scope:Computed(function(use)
        local data = use(selectedData)
        if not data then
            return if use(hasSource) then `No Available {sourceName}` else `No {sourceName} Owned`
        end
        local inherited = math.min(#(data.Stats or {}), #(resultInfo.Stats or {}))
        local remaining = math.max(0, #(resultInfo.Stats or {}) - inherited)
        local inheritedSuffix = if inherited == 1 then "Roll" else "Rolls"
        local remainingSuffix = if remaining == 1 then "Roll" else "Rolls"
        if remaining == 0 then
            return `{inherited} Inherited {inheritedSuffix}`
        end
        return `{inherited} Inherited {inheritedSuffix} · {remaining} Random {remainingSuffix}`
    end)
    local consequence = scope:Computed(function(use)
        if use(selectedData) then
            return "Consumes this equipment and the recipe ingredients."
        end
        if use(hasSource) then
            return "Unequip a copy, unlock it, and remove it from favorites."
        end
        return `Requires {sourceName} to craft {resultName}.`
    end)

    -- Functions
    local closed = false
    local disposed = false
    table.insert(scope, function()
        disposed = true
    end)
    local function onClose()
        if closed then
            return
        end
        closed = true
        if props.OnClose then
            props.OnClose()
        end
        task.defer(function()
            if not disposed then
                scope:doCleanup()
            end
        end)
    end

    scope:Observer(eligible):onBind(function()
        local id = peek(selection)
        if id and not peek(eligible)[id] then
            selection:set(nil)
        end
    end)

    scope:AssetSelection({
        Title = `Choose {sourceName}`,
        AssetType = "Equipment",
        Assets = eligible,
        InventoryData = eligible,
        Selection = selection,
        SelectionCount = 1,
        Gradient = Colors.Gradients.Orange,
        SelectText = props.SelectText or "Craft Equipment",
        ButtonTextSize = 22,
        OnSelect = function(id)
            if not peek(eligible)[id] then
                return false
            end
            props.OnSelect(id)
            onClose()
        end,
        OnClose = onClose,

        FooterChildren = scope:DarkGrayBlock({
            Visible = showSummary,
            Padding = UDim.new(0, 6),
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 90,

            Content = {
                scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 12),
                    PaddingRight = UDim.new(0, 12),
                    PaddingTop = UDim.new(0, 10),
                    PaddingBottom = UDim.new(0, 10)
                },
                scope:StyledTextLabel({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Text = rollSummary,
                    TextSize = 18,
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                    TextWrapped = true,
                    TextXAlignment = Enum.TextXAlignment.Left
                }),
                scope:StyledTextLabel({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Text = consequence,
                    TextSize = 16,
                    TextTransparency = 0.15,
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Medium),
                    TextWrapped = true,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    LayoutOrder = 10
                })
            }
        })
    })
    return scope
end
