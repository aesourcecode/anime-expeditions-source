local Players = game:GetService("Players")
local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local Tag = Fusion.Tag
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Prompt = require(Package.Components.Base.Prompt),
    Block = require(Package.Components.Base.Block),
    ButtonBase = require(Package.Components.Base.Button),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ViewportGui = require(Package.Components.Base.ViewportGui),
    UnitViewportDisplay = require(Package.Components.Base.ViewportGui.ViewportModel.Unit),
    LockCamera = require(Package.Components.Camera.LockCamera),
    DisableDepthOfField = require(Package.Components.Camera.DisableDepthOfField),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    UnitTooltip = require(Package.Components.Tooltips.AssetTooltip.Unit)
}

export type Properties = {
    Units: Fusion.UsedAs<{ string }>,
    OnSelect: ((unit: string) -> ())?,
    [any]: any
}
local Parameters = {
    RotationSpeed = math.pi * 1,
    InitialRotation = math.pi / 2,
    Offset = Vector3.zero,
    ScrollSpeed = 1.5,
    Distance = 7,
    Scale = 0.1,
    IntroScale = 0.005
}

return function(scope: Fusion.Scope, props: Properties)
    local promptScope = innerScope(scope, Fusion, State, Components)

    promptScope:Prompt({
        BackgroundTransparency = 1,
        -- HideUI = true,
        SinkInput = false,
        StackOrder = 5,

        Constructor = function(scope: Fusion.Scope)
            local scope = scope:innerScope(Fusion, State, Components)

            local selectedUnit = scope:Value()

            local lookCFrame = scope:Value(workspace.CurrentCamera.CFrame)
            local function updateLookCFrame(character: Model)
                local hrp = character:WaitForChild("HumanoidRootPart", 8)
                if not hrp then
                    return
                end

                lookCFrame:set(
                    CFrame.new(hrp.Position + Vector3.new(0, 3, 0)) * CFrame.Angles(0, hrp.CFrame.Rotation.Y, 0)
                )
            end

            local localPlayer = Players.LocalPlayer

            if localPlayer.Character then
                updateLookCFrame(localPlayer.Character)
            end

            table.insert(scope, localPlayer.CharacterAdded:Connect(updateLookCFrame))

            scope:LockCamera(lookCFrame)
            scope:DisableDepthOfField()
            table.insert(scope, Actions.ToggleControls(false))
            table.insert(scope, Actions.HideHUD() or {})

            scope:New "DepthOfFieldEffect" {
                InFocusRadius = 2.5,
                Parent = workspace.CurrentCamera,
                [Tag("Whitelisted")] = true
            }

            -- Styling
            local intro = scope:Intro(12)

            -- Background
            scope:ViewportGui({
                Transparency = 1,
                Distance = 3,

                [Children] = {
                    Dim = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.DarkerGray,
                        BackgroundTransparency = scope:Lerp(1, 0.35, intro)
                    }
                }
            })

            return {
                scope:Block({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,

                    [Children] = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = scope:InsetPadding("Top", UDim.new(0, 32), true),
                                PaddingBottom = scope:InsetPadding("Bottom", UDim.new(0, 32), true)
                            },
                            Header = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,

                                [Children] = {
                                    Name = scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = "Pick a Starter Unit!",
                                        TextSize = 48,
                                        StrokeThickness = 4
                                    })
                                }
                            }),
                            Content = scope:Block({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                }
                            }),
                            scope:PrimaryButton({
                                Size = UDim2.fromOffset(280, 64),
                                Text = scope:Switch(scope:IsEqual(selectedUnit), nil)({
                                    [true] = "Select a Unit",
                                    [false] = "Select Unit"
                                }),
                                TextSize = 28,
                                Color = Colors.Green,
                                Disabled = scope:IsEqual(selectedUnit, nil),
                                LayoutOrder = 20,

                                [OnEvent("Activated")] = function()
                                    promptScope:doCleanup()

                                    if props.OnSelect then
                                        props.OnSelect(peek(selectedUnit))
                                    end
                                end
                            })
                        },
                        Overlay = scope:Block({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 32),

                            [Children] = {
                                scope:ForPairs(
                                    scope:Fallback(props.Units, {}),
                                    function(use, scope: typeof(scope), index: number, unitName: string)
                                        local unitStates = scope:UnitProcessor({
                                            Asset = unitName
                                        })

                                        local button = scope:Value()
                                        local buttonStates = scope:ButtonStates(button, 25, 1)
                                        local textTransparency = scope:Lerp(1, 0, buttonStates.HoverSelectionSpring)
                                        local isSelected = scope:IsEqual(selectedUnit, unitName)

                                        local introScale = scope:Lerp(Parameters.IntroScale, Parameters.Scale, intro)
                                        local buttonScale =
                                            scope:Lerp(introScale, Parameters.Scale * 1.1, buttonStates.Spring)
                                        local scale = scope:Lerp(
                                            buttonScale,
                                            Parameters.Scale * 1.2,
                                            buttonStates.SelectionSpring
                                        )

                                        return index,
                                            scope:UnitViewportDisplay({
                                                Size = UDim2.fromOffset(480, 480),
                                                AssetStates = unitStates,
                                                Offset = scope:Computed(function(use, scope: typeof(scope))
                                                    local intro = use(intro)
                                                    return CFrame.new(0, Parameters.Scale / 2 * intro, 0)
                                                end),
                                                RarityAuraEnabled = buttonStates.Selected,
                                                OutlineColor = Colors.White,
                                                OutlineTransparency = scope:Lerp(1, 0, buttonStates.SelectionSpring),

                                                Scale = scale,
                                                MaxScale = Parameters.Scale,
                                                Distance = Parameters.Distance,

                                                Styling = {
                                                    button:set(scope:ButtonBase({
                                                        Size = UDim2.fromScale(1, 1),
                                                        Selected = isSelected,

                                                        [Keys.Tooltip] = function(scope: Fusion.Scope)
                                                            local scope = innerScope(scope, Fusion, State, Components)

                                                            return scope:UnitTooltip({
                                                                UnitStates = unitStates,
                                                                HidePreview = true
                                                            })
                                                        end,

                                                        [OnEvent("Activated")] = function()
                                                            selectedUnit:set(unitName)
                                                        end
                                                    })),
                                                    scope:Block({
                                                        Size = UDim2.fromScale(1, 1),
                                                        AutomaticSize = Enum.AutomaticSize.None,
                                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                        VerticalAlignment = Enum.VerticalAlignment.Center,

                                                        [Children] = {
                                                            scope:New "UIPadding" {
                                                                PaddingTop = scope:Lerp(
                                                                    UDim.new(0, 64),
                                                                    UDim.new(),
                                                                    buttonStates.HoverSelectionSpring
                                                                )
                                                            },
                                                            Name = scope:StyledTextLabel({
                                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                                Text = unitStates.Name,
                                                                TextSize = 48,
                                                                TextTransparency = textTransparency,
                                                                StrokeTransparency = textTransparency,
                                                                StrokeThickness = 4
                                                            }),
                                                            Rarity = scope:GlowTextLabel({
                                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                                Text = scope:Computed(function(
                                                                    use,
                                                                    scope: typeof(scope)
                                                                )
                                                                    local rarity = use(unitStates.Rarity)
                                                                    return `{rarity} Unit`
                                                                end),
                                                                TextSize = 32,
                                                                TextGradient = scope:ScrollingGradient({
                                                                    ColorSequence = unitStates.Gradient
                                                                }),
                                                                GradientRotation = 0,
                                                                TextTransparency = textTransparency,
                                                                StrokeTransparency = textTransparency,
                                                                StrokeThickness = 4,
                                                                FontFace = Font.fromName(
                                                                    "Montserrat",
                                                                    Enum.FontWeight.ExtraBold
                                                                )
                                                            })
                                                        }
                                                    })
                                                }
                                            })
                                    end
                                )
                            }
                        }),
                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill,
                                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                            },
                            scope:New "UIScale" {
                                Scale = scope:DeviceScale()
                            }
                        }
                    })
                })
            }
        end
    })

    return promptScope
end
