local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BottomHUD = require(Package.Components.HUD.BottomHUD),
    CheckpointShopMenu = require(Package.Components.Gamemodes.Expedition.CheckpointShopMenu),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local _isEnabled = scope:Value(true)

    peek(Dependencies.HotbarState).MaxSlots = 10

    Dependencies.SetYen(1000)
    Dependencies.CreateMockShop("CheckpointShop", "Payload", {
        {
            Name = "Gem",
            Amount = 10,
            Price = 10,
            Stock = 10,
            Discount = 5,
            Currency = "Yen"
        },
        {
            Name = "Gem",
            Price = 200,
            Stock = 0,
            Currency = "Yen"
        },
        {
            Name = "ExpeditionTome",
            Data = {
                Trait = "Unbound"
            },
            Price = 200,
            Stock = 0,
            Currency = "Yen"
        },
        {
            Name = "ExpeditionTome",
            Price = 200,
            Stock = 0,
            Currency = "Yen"
        },
        {
            Name = "ExpeditionTome",
            Price = 200,
            Stock = 0,
            Currency = "Yen"
        },
        {
            Name = "ExpeditionTome",
            Price = 200,
            Stock = 0,
            Currency = "Yen"
        },
        {
            Name = "ExpeditionTome",
            Price = 200,
            Stock = 0,
            Currency = "Yen"
        },
        {
            Name = "ExpeditionTome",
            Price = 200,
            Stock = 0,
            Currency = "Yen"
        },
        {
            Name = "ExpeditionTome",
            Price = 200,
            Stock = 0,
            Currency = "Yen"
        },
        {
            Name = "ExpeditionTome",
            Price = 200,
            Stock = 0,
            Currency = "Yen"
        },
        {
            Name = "ExpeditionTome",
            Price = 200,
            Stock = 0,
            Currency = "Yen"
        }
    })

    local function prompt()
        scope:CheckpointShopMenu({})
    end

    table.insert(
        scope,
        task.spawn(function()
            scope:TooltipController({})
            prompt()

            scope:New "Frame" {
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.X,
                Position = UDim2.new(0, 16, 0.5, 0),
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundTransparency = 1,
                Parent = target,

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:DeviceScale()
                    },
                    scope:New "UIListLayout" {
                        Padding = UDim.new(0, 4),
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        SortOrder = Enum.SortOrder.LayoutOrder
                    },
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(160, 48),
                        Text = "Toggle",

                        [OnEvent("Activated")] = prompt
                    })
                }
            }
            scope:BottomHUD({
                Parent = target
            })
        end)
    )

    return function()
        scope:doCleanup()
    end
end
