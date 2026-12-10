local Package = script:FindFirstAncestor("FusionPackage")
local RunService = game:GetService("RunService")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    LiveStore = require(Package.Components.Menu.Store.Wireframes.LiveStore),
    Menu = require(Package.Components.Base.Menu),
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    BlackVirtualGrid = require(Package.Components.Base.VirtualGrid.Black),
    RewardGrid = require(Package.Components.Base.VirtualGrid.Rewards),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, parentScope)
    local scope = if parentScope
        then innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)

    -- Story controls never change shared player data or invoke purchases.
    local mode = scope:Value("Normal")
    local open = scope:Value(true)
    local paused = scope:Value(false)
    local selectedCategory = scope:Value("Bundles")
    local selectedKey = scope:Value()
    local previewAsset = scope:Value()
    local status = scope:Value("Real catalog loaded. Buy and Gift show requests without making a purchase.")
    local canvas = scope:Value()
    local canvasSize = scope:PropertyOf(canvas, "AbsoluteSize")
    local scale = scope:Computed(function(use)
        local size = use(canvasSize) or Vector2.new(1600, 1000)
        local compact = use(mode) == "Compact"
        return math.max(
            math.min(
                (size.X - 160) / (if compact then 920 else 1400),
                (size.Y - 64) / (if compact then 780 else 880),
                1
            ),
            0.2
        )
    end)

    -- Callbacks
    local function request(kind, asset, productId)
        local info = Dependencies.Information:GetAsset(asset) or {}
        status:set(`{kind}: {info.DisplayName or info.Name or asset} · Product {productId} · preview only`)
    end
    local function reset(nextMode)
        if nextMode then
            mode:set(nextMode)
        end
        previewAsset:set(nil)
        open:set(false)
        open:set(true)
    end
    local function close()
        previewAsset:set(nil)
        open:set(false)
    end

    scope:New "Frame" {
        Name = "LiveStoreStory",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(14, 14, 18),
        Active = true,
        Parent = target,

        [Children] = {
            scope:Block({
                Name = "StoryControls",
                Size = UDim2.new(1, -32, 0, 48),
                Position = UDim2.fromOffset(16, 16),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 10),

                [Children] = {
                    scope:ForPairs(
                        { "Normal", "Compact", "Reopen" },
                        function(use, buttonScope: typeof(scope), index, label)
                            return label,
                                buttonScope:PrimaryButton({
                                    Name = "Mode_" .. label,
                                    Size = UDim2.fromOffset(136, 42),
                                    Text = label,
                                    TextSize = 20,
                                    Gradient = Colors.Gradients.Grey,
                                    LayoutOrder = index,

                                    [OnEvent("Activated")] = function()
                                        reset(if label == "Reopen" then nil else label)
                                    end
                                })
                        end
                    ),
                    scope:PrimaryButton({
                        Name = "PauseRotation",
                        Size = UDim2.fromOffset(176, 42),
                        Text = scope:Switch(paused)({ [true] = "Resume Rotation", [false] = "Pause Rotation" }),
                        TextSize = 20,
                        Gradient = Colors.Gradients.Grey,
                        LayoutOrder = 10,

                        [OnEvent("Activated")] = function()
                            paused:set(not Fusion.peek(paused))
                        end
                    }),
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = if RunService:IsRunning()
                            then "Real products · live player state"
                            else "Real products · Studio player data",
                        TextSize = 18,
                        TextTransparency = 0.2,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                        LayoutOrder = 20
                    })
                }
            }),
            canvas:set(scope:New "Frame" {
                Name = "Canvas",
                Size = UDim2.new(1, 0, 1, -140),
                Position = UDim2.fromOffset(0, 78),
                BackgroundTransparency = 1,

                [Children] = {
                    Store = scope:Computed(function(use, storeScope: typeof(scope))
                        if not use(open) then
                            return
                        end
                        return storeScope:LiveStore({
                            Compact = use(mode) == "Compact",
                            DeviceScale = scale,
                            SelectedCategory = selectedCategory,
                            Paused = storeScope:Or(paused, storeScope:IsValid(previewAsset)),
                            OnClose = close,
                            OnSelectionChanged = function(key)
                                selectedKey:set(key)
                            end,
                            OnPurchase = function(asset, productId)
                                request("Buy", asset, productId)
                            end,
                            OnGift = function(asset, productId)
                                request("Gift", asset, productId)
                            end,
                            OnPreview = function(asset)
                                previewAsset:set(asset)
                            end,
                            OnEventShop = function()
                                status:set("Event Shop requested · the live component opens the existing Shops menu.")
                            end
                        })
                    end),
                    Contents = scope:Computed(function(use, previewScope: typeof(scope))
                        local asset = use(previewAsset)
                        if not asset then
                            return
                        end
                        local info = Dependencies.Information:GetAsset(asset) or {}
                        return previewScope:New "TextButton" {
                            Name = "ContentsOverlay",
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = Colors.Black,
                            BackgroundTransparency = 0.35,
                            Text = "",
                            AutoButtonColor = false,
                            ZIndex = 2000,

                            [OnEvent("Activated")] = function()
                                previewAsset:set(nil)
                            end,
                            [Children] = previewScope:Menu({
                                Name = "ContentsPreview",
                                Title = "Bundle Contents",
                                Size = UDim2.fromOffset(840, 480),
                                Gradient = Colors.Gradients.BrightPurple,
                                DeviceScale = scale,
                                OnClose = function()
                                    previewAsset:set(nil)
                                end,

                                [Children] = previewScope:Block({
                                    Size = UDim2.fromScale(1, 1),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    Padding = UDim.new(0, 16),

                                    [Children] = {
                                        previewScope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 24),
                                            PaddingBottom = UDim.new(0, 24),
                                            PaddingLeft = UDim.new(0, 24),
                                            PaddingRight = UDim.new(0, 24)
                                        },
                                        previewScope:StyledTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = info.DisplayName or info.Name or asset,
                                            TextSize = 30,
                                            TextXAlignment = Enum.TextXAlignment.Left
                                        }),
                                        previewScope:BlackVirtualGrid({
                                            Size = UDim2.fromScale(1, 1),
                                            Rewards = info.Rewards or {},
                                            SlotSize = 100,
                                            ItemHeight = 112,
                                            ItemPadding = 12,
                                            UIScale = scale,
                                            ScrollingFrameConstructor = Components.RewardGrid,
                                            HorizontalPadding = UDim.new(0, 12),
                                            VerticalPadding = UDim.new(0, 12),
                                            BypassesLimit = true,
                                            LayoutOrder = 10,

                                            [Children] = previewScope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            }
                                        })
                                    }
                                })
                            })
                        }
                    end)
                }
            }),
            scope:StyledTextLabel({
                Name = "PreviewStatus",
                Size = UDim2.new(1, -32, 0, 48),
                Position = UDim2.new(0, 16, 1, -56),
                Text = status,
                TextSize = 18,
                TextWrapped = true,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
            })
        }
    }
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end, {
        Mode = mode,
        Open = open,
        Paused = paused,
        SelectedCategory = selectedCategory,
        SelectedKey = selectedKey,
        PreviewAsset = previewAsset,
        Status = status,
        Reset = reset
    }
end
