local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local GamemodeProcessor = require(Package.Components.Gamemodes.Expedition.GamemodeProcessor)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    ScreenGui = require(Package.Components.Base.ScreenGui),
    Billboards = require(Package.Components.Base.Billboards),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Bar = require(Package.Components.Base.Bar),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    HealthBarBackground = require(Package.Components.Base.Bar.ImageHealthBar.Background),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    SettingProcessor = require(Package.Components.Processors.Setting),
    GamemodeProcessor = require(Package.Components.Gamemodes.Expedition.GamemodeProcessor)
}

type Properties = StyledBlock.Properties & {
    GamemodeStates: GamemodeProcessor.State
}
local DefaultProperties: Properties = {
    AnchorPoint = Vector2.new(0.5, 1),
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    Padding = UDim.new(0, 4)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local isVisible = scope:Value(false)
    local component = scope:Value()

    local billboards = scope:Billboards()
    local gamemodeStates: GamemodeProcessor.State = props.GamemodeStates or scope:GamemodeProcessor()
    local primaryPart = scope:PropertyOf(gamemodeStates.PayloadModel, "PrimaryPart")

    local formattedHealth = scope:Output(Utils.formatNumber, gamemodeStates.BaseHealth)
    local formattedMaxHealth = scope:Output(Utils.formatNumber, gamemodeStates.MaxBaseHealth)

    local progress = scope:Computed(function(use, scope: typeof(scope))
        local maxHealth = use(gamemodeStates.MaxBaseHealth) or 1
        local health = use(gamemodeStates.BaseHealth) or 0
        return health / maxHealth
    end)

    -- Styling
    local gradient = Colors.Gradients.Health

    -- Component
    scope:ScreenGui({
        Name = "PayloadHealth",
        DisplayOrder = -10,

        [Children] = {
            scope:Computed(function(use, scope: typeof(scope))
                if use(isVisible) then
                    return component:set(scope:Block(Utils.merge(props, {
                        [Children] = {
                            scope:New "UIScale" {
                                Name = "DeviceScale",
                                Scale = scope:DeviceScale()
                            },
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 64),
                                PaddingRight = UDim.new(0, 64),
                                PaddingTop = UDim.new(0, 4),
                                PaddingBottom = UDim.new(0, 4)
                            },
                            Header = scope:Block({
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 8),

                                [Children] = {
                                    scope:Icon_26px({
                                        Icon = Images.Icons_26px.Wagon,
                                        ImageColor3 = Colors.NeonGreen,
                                        ImageGradient = Colors.Gradients.White
                                    }),
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromOffset(0, 20),
                                        AutomaticSize = Enum.AutomaticSize.X,
                                        Text = "Payload",
                                        TextColor3 = Colors.NeonGreen,
                                        TextGradient = Colors.Gradients.White,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                        RichText = false
                                    })
                                }
                            }),
                            scope:StyledBlock({
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                LayoutOrder = 10,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 64),
                                        PaddingRight = UDim.new(0, 64),
                                        PaddingTop = UDim.new(0, 6),
                                        PaddingBottom = UDim.new(0, 6)
                                    },
                                    scope:Bar({
                                        Size = UDim2.fromOffset(320, 8),
                                        Progress = progress,
                                        Gradient = gradient,
                                        VisualizeDecrease = true,
                                        Divisions = scope:Computed(function(use, scope: typeof(scope))
                                            local maxHealth = use(gamemodeStates.MaxBaseHealth) or 1000
                                            return math.floor(maxHealth / 200) - 1
                                        end),

                                        [Children] = {
                                            Health = scope:StyledTextLabel({
                                                Size = UDim2.new(1, 0, 0, 20),
                                                Position = UDim2.fromScale(0, 0.5),
                                                AnchorPoint = Vector2.new(0, 0.5),
                                                TextSize = 20,
                                                Text = scope:Output(
                                                    string.format,
                                                    "%s / %s",
                                                    formattedHealth,
                                                    formattedMaxHealth
                                                ),
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                                RichText = false,
                                                ZIndex = 10
                                            })
                                        }
                                    })
                                },
                                Styling = {
                                    scope:Frame({
                                        Size = UDim2.fromScale(1, 1),
                                        BackgroundColor3 = Colors.Black,
                                        BackgroundTransparency = 0.5,

                                        [Children] = {
                                            scope:New "UIGradient" {
                                                Transparency = NumberSequence.new({
                                                    NumberSequenceKeypoint.new(0, 1),
                                                    NumberSequenceKeypoint.new(0.25, 0),
                                                    NumberSequenceKeypoint.new(0.75, 0),
                                                    NumberSequenceKeypoint.new(1, 1)
                                                })
                                            }
                                        }
                                    })
                                }
                            })
                        }
                    })))
                end
            end)
        }
    })

    billboards[primaryPart] = {
        Gui = component,
        Offset = Vector3.new(0, 4, 0),
        Visible = isVisible,
        MaxVisibleDistance = 200
    }
    table.insert(scope, function()
        billboards[primaryPart] = nil
    end)

    return component
end
