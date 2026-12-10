local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local TrialCopy = require(script.Parent.TrialCopy)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

export type Option = {
    TrialUnit: string,
    Gamemode: string,
    DisplayName: string,
    Description: string?,
    Available: boolean?,
    UnavailableMessage: string?
}

export type Properties = {
    Options: Fusion.UsedAs<{ Option }>,
    Selection: Fusion.Value<string>,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    OnSelect: ((string) -> ())?,
    [any]: any
}

-- Navigation for the existing entry preview; availability belongs to the entry action.
-- Unavailable tabs remain inspectable so players can read their requirements.
return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local gradient = props.Gradient or Colors.Gradients.Yellow
    local selection = props.Selection
    local presentation = scope:Computed(function(use)
        return TrialCopy.GetPresentation(use(props.Options), use(selection))
    end)

    return scope:Block({
        Name = "TrialOptions",
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        Padding = UDim.new(0, 8),
        Parent = props.Parent,

        [Children] = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 4),
                PaddingLeft = UDim.new(0, 4),
                PaddingRight = UDim.new(0, 4),
                PaddingBottom = UDim.new(0, 4)
            },
            Tabs = scope:Computed(function(use, scope: typeof(scope))
                if not use(presentation).HasTabs then
                    return
                end
                return scope:Block({
                    Size = UDim2.new(1, 0, 0, 60),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalFlex = Enum.UIFlexAlignment.Fill,
                    Padding = UDim.new(0, 12),

                    [Children] = scope:ForPairs(props.Options, function(use, scope: typeof(scope), index, option)
                        local selected = scope:IsEqual(selection, option.TrialUnit)
                        return index,
                            scope:PrimaryButton({
                                Name = option.TrialUnit,
                                Size = UDim2.new(0, 0, 1, 0),
                                Text = option.DisplayName,
                                Icon = if option.Available == false then Images.Icons_26px.Locked else nil,
                                TextSize = 20,
                                TextWrapped = true,
                                Gradient = scope:Switch(selected)({
                                    [true] = gradient,
                                    [false] = Colors.Gradients.Grey
                                }),
                                Outlined = selected,
                                LayoutOrder = index,

                                [OnEvent("Activated")] = function()
                                    selection:set(option.TrialUnit)
                                    if props.OnSelect then
                                        props.OnSelect(option.TrialUnit)
                                    end
                                end
                            })
                    end)
                })
            end),
            Notice = scope:Computed(function(use, scope: typeof(scope))
                local notice = use(presentation).Notice
                if not notice then
                    return
                end
                return scope:StyledTextLabel({
                    Name = "TrialNotice",
                    Size = UDim2.new(1, -8, 0, 32),
                    Text = notice,
                    TextSize = 18,
                    TextWrapped = true,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                    LayoutOrder = 10
                })
            end)
        }
    })
end
