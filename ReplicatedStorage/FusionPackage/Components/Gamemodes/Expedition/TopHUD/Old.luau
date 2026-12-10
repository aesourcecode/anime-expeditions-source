local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ItemProcessor = require(Package.Components.Processors.Asset.Item)
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local _intro = scope:Intro(12)
    local scale = scope:Spring(scope:Value(1), 15, 0.75)
    local currencyName = "ExpeditionCoin"
    local maxAmount = scope:KeyOf(Dependencies.GameState, "StorageLimit")
    local expeditionShopData = scope:KeyOf(Dependencies.ShopData, "ExpeditionShop")
    local hasShopData = scope:IsValid(expeditionShopData, "table")

    local itemStates = scope:ItemProcessor({
        Asset = currencyName
    })

    scope:Observer(itemStates.OwnedAmount):onChange(function()
        scale:addVelocity(5)
    end)

    return scope:New "Frame" {
        Size = UDim2.fromScale(0, 1),
        AutomaticSize = Enum.AutomaticSize.X,
        Position = UDim2.fromScale(1, 0.5),
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundTransparency = 1,
        Parent = props.Parent,

        [Children] = {
            props[Children],

            scope:New "UIScale" {
                Scale = scope:DeviceScale()
            },
            scope:New "UIPadding" {
                PaddingRight = UDim.new(0, 32)
            },
            scope:Block({
                Size = UDim2.fromOffset(200, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Position = UDim2.fromScale(0, 0.5),
                AnchorPoint = Vector2.new(0, 0.5),
                FillDirection = Enum.FillDirection.Vertical,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),

                [Children] = {
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        Padding = UDim.new(0, 0),

                        [Children] = {
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local displayName = use(itemStates.Name)
                                    return `{displayName}s`
                                end),
                                TextSize = 20,
                                TextTransparency = 0.25,
                                TextXAlignment = Enum.TextXAlignment.Right,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                            }),
                            scope:New "Frame" {
                                Size = UDim2.new(1, 0, 0, 40),
                                BackgroundTransparency = 1,
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:GlowTextLabel({
                                        Size = UDim2.fromOffset(0, 40),
                                        AutomaticSize = Enum.AutomaticSize.X,
                                        Position = UDim2.fromScale(1, 0.5),
                                        AnchorPoint = Vector2.new(1, 0.5),
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local owned = use(itemStates.OwnedAmount) or 0
                                            return Utils.formatNumber(owned)
                                        end),
                                        TextSize = 40,
                                        TextXAlignment = Enum.TextXAlignment.Right,
                                        TextGradient = Colors.Gradients.Gold,
                                        GradientRotation = 90,

                                        [Children] = {
                                            scope:New "UIScale" {
                                                Scale = scale
                                            },
                                            scope:AssetIcon({
                                                Size = UDim2.fromOffset(48, 48),
                                                Position = UDim2.fromScale(0, 0.5),
                                                AnchorPoint = Vector2.new(1, 0.5),
                                                Asset = currencyName
                                            })
                                        }
                                    })
                                }
                            }
                        }
                    }),
                    scope:Block({
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = 0.25,
                        LayoutOrder = 10,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = UDim.new(0, 6)
                            },
                            scope:New "UIPadding" {
                                PaddingRight = UDim.new(0, 8),
                                PaddingLeft = UDim.new(0, 8),
                                PaddingTop = UDim.new(0, 4),
                                PaddingBottom = UDim.new(0, 4)
                            },
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local maxAmount = use(maxAmount) or 0
                                    return `Max Amount: {Utils.formatNumber(maxAmount)}`
                                end),
                                TextSize = 18,
                                TextTransparency = 0.4,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                            })
                        }
                    }),
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 20,

                        [Children] = {
                            Shop = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasShopData) then
                                    return scope:PrimaryButton({
                                        Size = UDim2.new(1, 0, 0, 48),
                                        Text = "Shop",
                                        TextSize = 22,
                                        Icon = Images.Icons_26px.Money,
                                        Gradient = Colors.Gradients.Yellow,

                                        [OnEvent("Activated")] = Actions.ExpeditionOpenShop
                                    })
                                end
                            end),
                            scope:PrimaryButton({
                                Size = UDim2.new(1, 0, 0, 48),
                                Text = "Upgrades",
                                TextSize = 22,
                                Gradient = Colors.Gradients.Green,
                                Icon = Images.Icons_26px.Upgrade,
                                LayoutOrder = 10,

                                [OnEvent("Activated")] = Actions.ExpeditionOpenUpgrades
                            })
                        }
                    })
                }
            })
        }
    }
end
