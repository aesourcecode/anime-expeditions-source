local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    UICorner = require(Package.Components.Base.UICorner),
    UIShadow = require(Package.Components.Base.UIShadow),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    Chain = require(Package.Components.Decals.Chain),
    DarkTag = require(Package.Components.Labels.DarkTag),
    BaseTooltip = require(Package.Components.Tooltips.Base),
    KeywordTooltip = require(Package.Components.Tooltips.Base.Keyword),
    Hotbar = require(Package.Components.HUD.BottomHUD.Hotbar),
    HighlightInput = require(Package.Components.Effects.HighlightInput),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    UIParticles = require(Package.Components.UIParticles.UIParticles),
    BossRushPortalOrb = require(Package.Components.Gamemodes.BossRush.BossRushPortalOrb)
}

type Properties = StyledBlock.Properties & {}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(160, 160),
    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 4)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    -- States
    local gameSettings = scope:TKeyOf(Shared.GameStates.Parameters, { "Settings" })
    local bossModelName = scope:TKeyOf(gameSettings, { "BossModelName" }, "Cursed Summoner (Boss)")
    local maxPortalCount = scope:TKeyOf(gameSettings, { "GateCount" }, 6)
    local minGatesBeforeBoss = scope:TKeyOf(gameSettings, { "MinGatesBeforeBoss" }, 2)
    local portalCount = scope:TKeyOf(Dependencies.GameState, { "ActiveGateCount" }, maxPortalCount)

    local portalsCleared = scope:Computed(function(use)
        local portalCount = use(portalCount) or 0
        local maxPortalCount = use(maxPortalCount) or 1
        return maxPortalCount - portalCount
    end)
    local isBossLocked = scope:IsGreaterThan(minGatesBeforeBoss, portalsCleared)

    -- Styling
    local gradient = Colors.Gradients.EclipseCorruption

    return scope:StyledBlock(Utils.merge(props, {
        [Keys.TooltipPosition] = Vector2.new(0, 0.5),
        [Keys.Tooltip] = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)

            return scope:KeywordTooltip({
                Keyword = "BossRushIndicator"
            })
        end,

        Content = {},
        Styling = {
            scope:UIParticles({
                Preset = "BossRushPortalIndicator",
                Gradient = gradient,
                ZIndex = 2
            }),
            scope:AssetIcon({
                Size = UDim2.fromScale(0.75, 0.75),
                Position = UDim2.fromScale(0.5, 0.4),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Asset = bossModelName,
                CameraDistance = 12,
                CameraRotation = 0.25,
                ImageColor3 = scope:Switch(isBossLocked)({
                    Default = Colors.Gray,
                    [false] = Colors.White
                }),
                GradientTransparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0),
                    NumberSequenceKeypoint.new(0.75, 0),
                    NumberSequenceKeypoint.new(1, 1)
                }),
                HasShadow = false,
                ZIndex = 3
            }),
            scope:Frame({
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0,
                BackgroundColor3 = Colors.Black,
                ZIndex = -10,

                [Children] = scope:New "UICorner" {
                    CornerRadius = UDim.new(1, 0)
                }
            }),
            scope:Stroke({
                Thickness = 8,
                Inset = 6,
                Color = Colors.Black,
                Transparency = 0.25,
                CornerRadius = UDim.new(1, 0),
                ZIndex = 5
            }),
            scope:Stroke({
                Thickness = 4,
                Inset = 4,
                Color = Colors.White,
                CornerRadius = UDim.new(1, 0),
                ZIndex = 5,

                [Children] = scope:New "UIGradient" {
                    Color = gradient,
                    Rotation = 45
                }
            }),
            Locked = scope:Computed(function(use, scope: typeof(scope))
                if not use(isBossLocked) then
                    return
                end

                return scope:Icon_26px({
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Icon = Images.Icons_26px.Locked,
                    ImageGradient = gradient,
                    ZIndex = 30
                })
            end),
            scope:ForPairs(
                scope:Output(table.create, maxPortalCount, true),
                function(use, scope: typeof(scope), index: number)
                    local isFilled = scope:IsGreaterThan(index, portalsCleared)
                    local angle = scope:Computed(function(use)
                        local maxPortalCount = use(maxPortalCount) or 1
                        return -math.pi - (index - 1) * math.pi * 2 / maxPortalCount
                    end)
                    local hasChain = scope:IsLessThan(index - 1, minGatesBeforeBoss)

                    return index,
                        {
                            scope:Computed(function(use, scope: typeof(scope))
                                if not use(hasChain) or not use(isFilled) then
                                    return
                                end

                                return scope:Chain({
                                    Size = UDim2.new(0, 48, 1 / 0.25, 0),
                                    Rotation = scope:Computed(function(use)
                                        local angle = use(angle) or 0
                                        return -math.deg(angle)
                                    end),
                                    ImageScale = 0.25,
                                    -- ImageGradient = gradient,
                                    ZIndex = 4
                                })
                            end),
                            scope:BossRushPortalOrb({
                                Size = UDim2.fromScale(0.3, 0.3),
                                Position = scope:Computed(function(use)
                                    local angle = use(angle) or 0
                                    local x, y = (math.sin(angle) + 1) / 2, (math.cos(angle) + 1) / 2
                                    return UDim2.fromScale(x, y)
                                end),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Index = index,
                                IsFilled = isFilled,
                                ZIndex = 10,

                                [Keys.TooltipPosition] = Vector2.new(0, 0.5),
                                [Keys.Tooltip] = function(scope: Fusion.Scope)
                                    local scope = innerScope(scope, Fusion, State, Components)

                                    return scope:KeywordTooltip({
                                        Keyword = "BossRushIndicatorPortal"
                                    })
                                end
                            })
                        }
                end
            )
        }
    }))
end
