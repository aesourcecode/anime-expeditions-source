local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PotentialGradient = require(Package.Components.Processors.Colors.PotentialGradient),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer)
}

type Properties = {
    StackOrder: number?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local orderedGrades = Dependencies.Information.StatPotential:GetOrderedGrades()
    local filters = scope:Output(
        Utils.Table.Reconcile,
        scope:KeyOf(Dependencies.PlayerData, "Settings", "StatFiltering"),
        Dependencies.Information.Settings.Default.StatFiltering
    )

    local buttonsPerRow = 7
    local layout = scope:Computed(function(use, scope: typeof(scope))
        local output = {}

        for _, statName in { "Damage", "SPA", "Range" } do
            table.insert(output, { Type = "Label", Value = statName })
            table.insert(output, { Type = "Row", Value = {} })

            local currentRow = output[#output]
            for _, statGrade in orderedGrades do
                if #currentRow.Value >= buttonsPerRow then
                    currentRow = { Type = "Row", Value = {} }
                    table.insert(output, currentRow)
                end

                table.insert(currentRow.Value, statGrade)
            end
        end
        return output
    end)

    -- Styling
    local _intro = scope:Intro(12)

    return scope:PromptWindow({
        Size = UDim2.fromOffset(640, 0),
        Gradient = props.Gradient,
        Padding = UDim.new(0, 12),
        HideCloseButton = true,
        StackOrder = props.StackOrder,

        [Children] = {
            Header = scope:PromptHeader({
                Text = "Stat Filters",
                Icon = Images.Icons_26px.Filter
            }),
            Filters = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 16),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 16),
                        PaddingRight = UDim.new(0, 16)
                    },
                    scope:ForPairs(
                        { "Damage", "SPA", "Range" },
                        function(use, scope: typeof(scope), index: number, statName: string)
                            local statGradient = Colors.Gradients[`{statName}Stat`]

                            return index,
                                scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Padding = UDim.new(0, 8),

                                    [Children] = {
                                        scope:FlowLabel({
                                            Text = `{statName} Filters`,
                                            TextSize = 22,
                                            TextGradient = statGradient,
                                            Icon = scope:Switch(statName)(Images.StatIcons),
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                        }),
                                        scope:DarkGrayBlock({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            VerticalAlignment = Enum.VerticalAlignment.Top,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                            Padding = UDim.new(0, 12),
                                            Wraps = true,

                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingTop = UDim.new(0, 12),
                                                    PaddingBottom = UDim.new(0, 12),
                                                    PaddingLeft = UDim.new(0, 12),
                                                    PaddingRight = UDim.new(0, 12)
                                                },
                                                scope:ForPairs(orderedGrades, function(
                                                    use,
                                                    scope: typeof(scope),
                                                    index: number,
                                                    statGrade: string
                                                )
                                                    local isSelected = scope:KeyOf(filters, statName, statGrade)
                                                    local gradient = scope:PotentialGradient({
                                                        Potential = statGrade
                                                    })
                                                    local multiplier = scope:KeyOf(
                                                        Dependencies.Information.StatPotential.Stats,
                                                        statName,
                                                        statGrade,
                                                        "Multiplier"
                                                    )

                                                    return index,
                                                        scope:PrimaryButton({
                                                            Size = UDim2.new(
                                                                1 / buttonsPerRow,
                                                                (-13 * (buttonsPerRow - 1)) / buttonsPerRow,
                                                                0,
                                                                52
                                                            ),
                                                            Text = statGrade,
                                                            TextSize = 24,
                                                            Gradient = scope:Switch(isSelected)({
                                                                Default = Colors.Gradients.DarkGrey,
                                                                [true] = gradient
                                                            }),
                                                            LayoutOrder = index,

                                                            [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                                            [Keys.Tooltip] = scope:Computed(function(
                                                                use,
                                                                scope: typeof(scope)
                                                            )
                                                                local multiplier = use(multiplier) or {}
                                                                return `{multiplier[1]}% to {multiplier[2]}%`
                                                            end),

                                                            [OnEvent("Activated")] = function()
                                                                Actions.ToggleStatFilter(
                                                                    statName,
                                                                    statGrade,
                                                                    not peek(isSelected)
                                                                )
                                                            end
                                                        })
                                                end)
                                            }
                                        })
                                    }
                                })
                        end
                    )
                }
            }),
            Footer = scope:PromptFooter({
                Content = {
                    Close = scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 56),
                        Text = "Close",
                        Color = Colors.Gray,
                        TextSize = 22,
                        LayoutOrder = 3,

                        [OnEvent("Activated")] = function()
                            scope:doCleanup()
                        end
                    }),
                    Reset = scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 56),
                        Text = "Reset Filters",
                        Color = Colors.Red,
                        TextSize = 22,
                        LayoutOrder = 2,

                        [OnEvent("Activated")] = function()
                            Actions.ClearStatFilters()
                        end
                    })
                }
            })
        }
    })
end
