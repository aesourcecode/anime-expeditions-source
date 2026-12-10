local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local peek = Fusion.peek

local GameUnitProcessor = require(Package.Components.Processors.GameUnit)
local GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats)

local Components = {
    UpgradeBar = require(Package.Components.Game.UpgradeBar),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    GrayLabel = require(Package.Components.Labels.GrayLabel),
    DropdownWindowPrompt = require(Package.Components.Prompts.DropdownWindow),
    PrimaryButtonProcessor = require(Package.Components.Prompts.DropdownWindow.Actions.ButtonProcessor)
}

return function(scope: Fusion.Scope, unitStates: GameUnitProcessor.State & GameUnitStatsProcessor.State)
    local promptScope
    promptScope = Components.DropdownWindowPrompt(scope, {
        Size = UDim2.new(),
        AutomaticSize = Enum.AutomaticSize.XY,
        Padding = UDim.new(0, 8),
        AnchorPoint = Vector2.new(0.5, 0),
        MouseOffset = Vector2.new(0, 12),

        Constructor = function(scope: typeof(scope))
            local scope = Fusion.innerScope(scope, Fusion, State, Components)

            local actions = {
                {
                    Icon = Images.Icons_26px.Cancel,
                    Color = Colors.Red,
                    Selected = scope:IsEqual(unitStates.AutoUpgradePriority, nil),
                    OnActivated = function()
                        Actions.UnitManagerDisableAutoUpgrade(peek(unitStates.GameUnitID))
                        promptScope:doCleanup()
                    end
                }
            }

            for priority in table.create(6, true) do
                table.insert(actions, {
                    Text = priority,
                    TextSize = 22,
                    Color = Colors.ShieldBlue,
                    Selected = scope:IsEqual(unitStates.AutoUpgradePriority, priority),
                    OnActivated = function()
                        Actions.UnitManagerToggleAutoUpgrade(peek(unitStates.GameUnitID), priority)
                        promptScope:doCleanup()
                    end
                })
            end

            return {
                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:StyledTextLabel({
                        Size = UDim2.fromOffset(360, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = "Auto Upgrade Priority",
                        TextSize = 20,
                        TextTransparency = 0.25,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        LayoutOrder = 20
                    }),
                    scope:Block({
                        Size = UDim2.fromOffset(360, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 8),
                        Wraps = true,
                        LayoutOrder = 30,

                        [Children] = {
                            scope:PrimaryButtonProcessor({
                                Size = UDim2.new(0.25, -6, 0, 52),
                                Actions = actions,
                                Constructor = Components.DarkGrayButton,
                                DisableIntro = true
                            })
                        }
                    })
                }
            }
        end
    })
end
