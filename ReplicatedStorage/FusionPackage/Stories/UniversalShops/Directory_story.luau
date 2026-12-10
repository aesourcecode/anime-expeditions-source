local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fixtures = require(script.Parent.Fixtures)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    Shops = require(Package.Components.Menu.Shops),
    ShopPrompt = require(Package.Components.Shop.ShopPrompt),
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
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
        local size = use(canvasSize) or Vector2.new(1400, 860)
        return math.max(math.min((size.X - 160) / 1200, (size.Y - 80) / 760, 1), 0.2)
    end)

    local function openShop(entry)
        open:set(false)
        fixtures.Status:set(`Selected {entry.DataKey} / {entry.ShopKey}`)
        scope:ShopPrompt({
            DataKey = entry.DataKey,
            ShopKey = entry.ShopKey,
            AllowShopSelection = true,
            DirectoryEntries = fixtures.Entries,
            ShopData = fixtures.ShopData,
            PlayerData = fixtures.PlayerData,
            ItemProcessor = fixtures.ItemProcessor,
            OnAllShops = function()
                open:set(true)
            end,
            OnClose = function()
                open:set(true)
            end,
            OnPurchase = function(index, amount)
                fixtures.Status:set(`Fixture item request: {index} × {amount or 1}`)
                return true
            end
        })
    end

    scope:New "Frame" {
        Name = "UniversalShopsStory",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(15, 16, 20),
        Parent = target,

        [Children] = {
            scope:Block({
                Size = UDim2.new(1, -32, 0, 40),
                Position = UDim2.fromOffset(16, 12),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 10),

                [Children] = scope:ForPairs({ "Normal", "Empty", "Long List", "Future Event", "Both Timers", "Reopen" }, function(
                    use,
                    scope,
                    index,
                    mode
                )
                    return mode,
                        scope:PrimaryButton({
                            Size = UDim2.fromOffset(148, 40),
                            Text = mode,
                            TextSize = 18,
                            Gradient = Colors.Gradients.DarkGrey,
                            LayoutOrder = index,

                            [OnEvent("Activated")] = function()
                                if mode ~= "Reopen" then
                                    fixtures.Reset(mode)
                                end
                                open:set(true)
                            end
                        })
                end)
            }),
            canvas:set(scope:New "Frame" {
                Name = "Canvas",
                Size = UDim2.new(1, 0, 1, -104),
                Position = UDim2.fromOffset(0, 64),
                BackgroundTransparency = 1,

                [Children] = scope:Computed(function(use, scope)
                    if use(open) then
                        return scope:Shops({
                            Entries = fixtures.Entries,
                            DeviceScale = scale,
                            OnOpen = openShop,
                            OnFavorite = fixtures.Favorite,
                            ItemProcessor = fixtures.ItemProcessor,
                            OnPurchase = fixtures.Purchase,
                            OnClose = function()
                                open:set(false)
                            end
                        })
                    end
                end)
            }),
            scope:StyledTextLabel({
                Size = UDim2.new(1, -32, 0, 24),
                Position = UDim2.new(0, 16, 1, -30),
                Text = fixtures.Status,
                TextSize = 14,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
            })
        }
    }

    return function()
        scope:doCleanup()
    end
end
