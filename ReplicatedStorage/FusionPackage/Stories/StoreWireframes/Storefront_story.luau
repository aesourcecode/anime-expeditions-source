local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fixtures = require(script.Parent.Fixtures)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    Storefront = require(Package.Components.Menu.Store.Wireframes.Storefront),
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GamepassButton = require(Package.Components.Menu.Store.GamepassButton),
    ProductButton = require(Package.Components.Menu.Store.ProductButton)
}

return function(target, parentScope)
    local scope = if parentScope
        then innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)
    local fixtures = Fixtures(scope)
    local open = scope:Value(true)
    local canvas = scope:Value()
    local canvasSize = scope:PropertyOf(canvas, "AbsoluteSize")
    local scale = scope:Computed(function(use)
        local size = use(canvasSize) or Vector2.new(1600, 1000)
        local compact = use(fixtures.Mode) == "Compact" or use(fixtures.Mode) == "Long Copy"
        return math.max(
            math.min(
                (size.X - 160) / (if compact then 920 else 1400),
                (size.Y - 64) / (if compact then 780 else 880),
                1
            ),
            0.2
        )
    end)

    -- Keep the unchanged Store categories available in the composed preview.
    local function nativePage(pageScope, category)
        local products = if category == "Gamepasses"
            then { "VipGamepass", "ShinyHunterGamepass" }
            else { "TraitRerollPack1", "TraitRerollPack2", "TraitRerollPack3" }
        local constructor = if category == "Gamepasses" then Components.GamepassButton else Components.ProductButton
        return pageScope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalFlex = Enum.UIFlexAlignment.Fill,
            Padding = UDim.new(0, 20),

            [Children] = {
                pageScope:New "UIPadding" {
                    PaddingTop = UDim.new(0, 32),
                    PaddingBottom = UDim.new(0, 24),
                    PaddingLeft = UDim.new(0, 24),
                    PaddingRight = UDim.new(0, 24)
                },
                pageScope:ForPairs(products, function(use, childScope, index, key)
                    return key,
                        constructor(childScope, {
                            Asset = key,
                            Size = UDim2.new(1 / #products, -20, 0, 300),
                            LayoutOrder = index,
                            OnPurchase = fixtures.OnPurchase,
                            OnGift = fixtures.OnGift,
                            OnPreview = fixtures.OnPreview
                        })
                end)
            }
        })
    end

    scope:New "Frame" {
        Name = "StoreWireframesStory",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(14, 14, 18),
        Active = true,
        Parent = target,

        [Children] = {
            scope:New "ScrollingFrame" {
                Name = "StoryControls",
                Size = UDim2.new(1, -32, 0, 54),
                Position = UDim2.fromOffset(16, 12),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                CanvasSize = UDim2.new(),
                AutomaticCanvasSize = Enum.AutomaticSize.X,
                ScrollingDirection = Enum.ScrollingDirection.X,
                ScrollBarThickness = 4,

                [Children] = {
                    scope:New "UIListLayout" {
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 10),
                        SortOrder = Enum.SortOrder.LayoutOrder
                    },
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 4),
                        PaddingLeft = UDim.new(0, 4),
                        PaddingRight = UDim.new(0, 4)
                    },
                    scope:ForPairs({
                        "Normal",
                        "Compact",
                        "Expiring",
                        "Unavailable",
                        "Long Copy",
                        "Empty",
                        "Reopen"
                    }, function(use, scope: typeof(scope), index, mode)
                        return mode,
                            scope:PrimaryButton({
                                Name = "Mode_" .. mode,
                                Size = UDim2.fromOffset(148, 42),
                                Text = mode,
                                TextSize = 20,
                                Gradient = Colors.Gradients.Grey,
                                LayoutOrder = index,

                                [OnEvent("Activated")] = function()
                                    if mode ~= "Reopen" then
                                        fixtures.Reset(mode)
                                    end
                                    open:set(true)
                                end
                            })
                    end)
                }
            },
            canvas:set(scope:New "Frame" {
                Name = "Canvas",
                Size = UDim2.new(1, 0, 1, -140),
                Position = UDim2.fromOffset(0, 78),
                BackgroundTransparency = 1,

                [Children] = scope:Computed(function(use, scope: typeof(scope))
                    if not use(open) then
                        return
                    end
                    return scope:Storefront({
                        Paused = fixtures.Paused,
                        FeaturedOffers = fixtures.FeaturedOffers,
                        Sections = fixtures.Sections,
                        Now = fixtures.Now,
                        Busy = fixtures.Busy,
                        Compact = use(fixtures.Mode) == "Compact" or use(fixtures.Mode) == "Long Copy",
                        DeviceScale = scale,
                        UIScale = scale,
                        OnPurchase = fixtures.OnPurchase,
                        OnGift = fixtures.OnGift,
                        OnPreview = fixtures.OnPreview,
                        OnSelectionChanged = function(key)
                            fixtures.SelectedKey:set(key)
                        end,
                        OnEventShop = function()
                            fixtures.Status:set(
                                "Event Shop requested — connect this callback to the existing event shop directory."
                            )
                        end,
                        OnClose = function()
                            open:set(false)
                        end,
                        Pages = {
                            Gamepasses = function(scope)
                                return nativePage(scope, "Gamepasses")
                            end,
                            Items = function(scope)
                                return nativePage(scope, "Items")
                            end
                        }
                    })
                end)
            }),
            scope:StyledTextLabel({
                Name = "PreviewStatus",
                Size = UDim2.new(1, -32, 0, 48),
                Position = UDim2.new(0, 16, 1, -56),
                Text = fixtures.Status,
                TextSize = 20,
                TextWrapped = true,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
            })
        }
    }

    return function()
        scope:doCleanup()
    end, fixtures
end
