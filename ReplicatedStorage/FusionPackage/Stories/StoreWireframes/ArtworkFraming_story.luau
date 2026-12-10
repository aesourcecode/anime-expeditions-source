local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    BundleArtwork = require(Package.Components.Menu.Store.Wireframes.BundleArtwork)
}

local Assets = {
    "KenpachiAztecSkin",
    "BenimaruCyborgSkin",
    "JumpingSideEmote",
    "FireForceHatAccessory",
    "AngelWingsAccessory",
    "JabbaEmote"
}

return function(target, parentScope)
    local scope = if parentScope
        then innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)
    local mode = scope:Value("Banner")
    local canvas = scope:Value()
    local canvasSize = scope:PropertyOf(canvas, "AbsoluteSize")
    local scale = scope:Computed(function(use)
        local size = use(canvasSize) or Vector2.new(1200, 800)
        return math.max(math.min((size.X - 48) / 1152, (size.Y - 48) / 792, 1), 0.2)
    end)

    local root = scope:New "Frame" {
        Name = "ArtworkFramingStory",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(14, 14, 18),
        Parent = target,

        [Children] = {
            scope:Block({
                Size = UDim2.new(1, -32, 0, 44),
                Position = UDim2.fromOffset(16, 16),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),

                [Children] = {
                    scope:ForPairs({ "Banner", "Card" }, function(_, buttonScope, index, label)
                        return label,
                            buttonScope:PrimaryButton({
                                Name = "Mode_" .. label,
                                Size = UDim2.fromOffset(136, 42),
                                Text = label,
                                TextSize = 20,
                                Gradient = Colors.Gradients.Purple,
                                LayoutOrder = index,

                                [OnEvent("Activated")] = function()
                                    mode:set(label)
                                end
                            })
                    end),
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = "Store artwork · real assets · body-relative framing",
                        TextSize = 20,
                        LayoutOrder = 10
                    })
                }
            }),
            canvas:set(scope:New "Frame" {
                Size = UDim2.new(1, 0, 1, -76),
                Position = UDim2.fromOffset(0, 76),
                BackgroundTransparency = 1,

                [Children] = scope:New "Frame" {
                    Size = UDim2.fromOffset(1152, 792),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 1,

                    [Children] = {
                        scope:New "UIScale" { Scale = scale },
                        scope:New "UIGridLayout" {
                            CellSize = UDim2.fromOffset(368, 384),
                            CellPadding = UDim2.fromOffset(24, 24),
                            SortOrder = Enum.SortOrder.LayoutOrder
                        },
                        scope:ForPairs(Assets, function(_, assetScope, index, asset)
                            local info = Dependencies.Information:GetAsset(asset)
                            local product = {
                                FeaturedRewards = assetScope:Value({ { Asset = asset } }),
                                BackgroundRewards = {},
                                AssetGradient = Colors.Gradients[info.Rarity] or Colors.Gradients.Purple,
                                Info = {}
                            }
                            return asset,
                                assetScope:Block({
                                    Name = asset,
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    Padding = UDim.new(0, 10),
                                    LayoutOrder = index,

                                    [Children] = {
                                        assetScope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = info.DisplayName or asset,
                                            TextSize = 24
                                        }),
                                        assetScope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = info.Type,
                                            TextSize = 18,
                                            TextTransparency = 0.25,
                                            LayoutOrder = 10
                                        }),
                                        assetScope:Computed(function(use, artScope)
                                            local featured = use(mode) == "Banner"
                                            return artScope:New "Frame" {
                                                Size = UDim2.fromOffset(
                                                    if featured then 350 else 230,
                                                    if featured then 268 else 304
                                                ),
                                                BackgroundTransparency = 1,
                                                ClipsDescendants = true,
                                                LayoutOrder = 20,

                                                [Children] = artScope:BundleArtwork({
                                                    ProductStates = product,
                                                    Featured = featured,
                                                    Size = UDim2.fromScale(1, 1),
                                                    Interactable = false
                                                })
                                            }
                                        end)
                                    }
                                })
                        end)
                    }
                }
            })
        }
    }

    return function()
        scope:doCleanup()
    end, { Mode = mode, Root = root }
end
