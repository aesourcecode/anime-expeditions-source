local Package = script:FindFirstAncestor("FusionPackage")
local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Components = {
    Button = require(Package.Components.Base.Button),
    AssetTooltip = require(Package.Components.Tooltips.AssetTooltip),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    AssetIcon = require(Package.Components.Icons.AssetIcon)
}

type CommonState = {
    Item: Fusion.UsedAs<string?>,
    OwnedAmount: Fusion.UsedAs<number>,
    Requirement: Fusion.UsedAs<string>,
    RequirementTooltip: Fusion.UsedAs<string?>?
}
export type EntryState = CommonState & { HasRequirement: Fusion.UsedAs<boolean> }
export type UnlockState = CommonState & {
    HasUnlock: Fusion.UsedAs<boolean>,
    Unlocked: Fusion.UsedAs<boolean>
}
export type Properties = {
    Gradient: Fusion.UsedAs<ColorSequence>?,
    LayoutOrder: Fusion.UsedAs<number>?,
    Parent: Fusion.UsedAs<Instance?>?
} & (
    { RequirementStates: EntryState, UnlockStates: UnlockState? }
    | { RequirementStates: nil, UnlockStates: UnlockState }
)

return function(scope: Fusion.Scope, props: Properties): Instance
    local scope = Fusion.innerScope(scope, Fusion, State, Components)
    local states = props.RequirementStates or props.UnlockStates
    return scope:BlackBlock({
        Name = "ActUnlockHint",
        Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Visible = if props.RequirementStates
            then props.RequirementStates.HasRequirement
            else scope:And(props.UnlockStates.HasUnlock, scope:Not(props.UnlockStates.Unlocked)),
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 12),
        LayoutOrder = props.LayoutOrder,
        Parent = props.Parent,
        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 10),
                PaddingBottom = UDim.new(0, 10),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            },
            props.RequirementStates and scope:Button({
                Name = "EntryItem",
                Size = UDim2.fromOffset(36, 36),
                [Keys.Tooltip] = scope:Computed(function(use, scope)
                    return scope:AssetTooltip({
                        Asset = states.Item,
                        ShowObtainments = true
                    })
                end),
                [Fusion.OnEvent("Activated")] = function()
                    local item = Fusion.peek(states.Item)
                    if item then
                        Actions.PromptObtainments(item)
                    end
                end,
                Content = scope:AssetIcon({
                    Size = UDim2.fromScale(1, 1),
                    Asset = states.Item
                })
            }),
            scope:StyledTextLabel({
                Size = UDim2.fromScale(0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = states.Requirement,
                TextSize = 16,
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Left,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                [Keys.Tooltip] = states.RequirementTooltip,
                [Fusion.Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }),
            scope:StyledTextLabel({
                Size = UDim2.fromOffset(0, 20),
                AutomaticSize = Enum.AutomaticSize.X,
                Text = scope:Computed(function(use)
                    return `{use(states.OwnedAmount)} owned`
                end),
                TextSize = 16,
                TextGradient = scope:Switch(scope:IsGreaterThan(states.OwnedAmount, 0))({
                    [true] = Colors.Gradients.Green
                }),
                TextXAlignment = Enum.TextXAlignment.Right,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Medium),
                LayoutOrder = 10
            })
        }
    })
end
