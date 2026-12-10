local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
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
    DropdownWindowPrompt = require(Package.Components.Prompts.DropdownWindow)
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

            local isVFXDisabled = scope:KeyOf(Dependencies.PlayerData, "Settings", "DisabledVFX", unitStates.Asset)

            return {
                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    Upgrades = scope:Computed(function(use, scope: typeof(scope))
                        if not use(unitStates.IsUnupgradeable) then
                            return {
                                scope:StyledTextLabel({
                                    Size = UDim2.fromOffset(360, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = "Upgrades",
                                    TextSize = 20,
                                    TextTransparency = 0.25,
                                    TextXAlignment = Enum.TextXAlignment.Left,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                }),
                                scope:UpgradeBar({
                                    Size = UDim2.new(1, 0, 0, 28),
                                    UnitStates = unitStates,
                                    Yen = scope:KeyOf(Dependencies.GamePlayerState, "Yen"),
                                    LayoutOrder = 10,

                                    OnUpgrade = function(upgrade: number)
                                        Actions.UnitManagerUpgrade(peek(unitStates.GameUnitID), upgrade)
                                        promptScope:doCleanup()
                                    end
                                })
                            }
                        end
                    end),
                    scope:StyledTextLabel({
                        Size = UDim2.fromOffset(360, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = "VFX Visibility",
                        TextSize = 20,
                        TextTransparency = 0.25,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        LayoutOrder = 20
                    }),
                    ToggleVFX = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                        LayoutOrder = 30,

                        [Children] = scope:DarkGrayButton({
                            Size = UDim2.fromOffset(160, 48),
                            Icon = scope:Switch(isVFXDisabled)({
                                Default = Images.Icons_26px.Check,
                                [true] = Images.Icons_26px.Close
                            }),
                            Text = scope:Switch(isVFXDisabled)({
                                Default = "Enabled",
                                [true] = "Disabled"
                            }),
                            Gradient = scope:Switch(isVFXDisabled)({
                                Default = Colors.Gradients.Green,
                                [true] = Colors.Gradients.Red
                            }),
                            UnitStates = unitStates,
                            Selected = isVFXDisabled,

                            [OnEvent("Activated")] = function(upgrade: number)
                                Actions.UnitManagerToggleVFX(peek(unitStates.GameUnitID))
                                promptScope:doCleanup()
                            end
                        })
                    })
                }
            }
        end
    })
end
