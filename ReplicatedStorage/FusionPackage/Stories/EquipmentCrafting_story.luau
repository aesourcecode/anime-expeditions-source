local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

local Components = {
    Crafting = require(Package.Components.Menu.Crafting),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, parentScope)
    local scope = if parentScope
        then parentScope:innerScope(Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)
    local recipes = {}
    for _, asset in { "KenpachiEquipment2", "IchigoVastoEquipment", "SpriteRed" } do
        local source = Dependencies.Information.Crafting:GetRecipes(asset, "Crafting")
        recipes[asset] = Utils.deepCopy(source)
        for _, recipe in recipes[asset] do
            for _, requirement in recipe.Requirements do
                requirement.Owned = 100
            end
        end
    end
    local function makeInventory()
        return {
            BellsA = { Asset = "KenpachiEquipment", Stats = { { Type = 1, Value = 0.9 }, { Type = 1, Value = 0.65 } } },
            BellsB = { Asset = "KenpachiEquipment", Stats = { { Type = 1, Value = 0.25 }, { Type = 1, Value = 0.4 } } },
            BladeA = { Asset = "IchigoEquipment", Stats = { { Type = 1, Value = 0.8 }, { Type = 1, Value = 0.7 } } },
            BladeB = { Asset = "IchigoEquipment", Stats = { { Type = 1, Value = 0.3 }, { Type = 1, Value = 0.2 } } }
        }
    end
    local inventory = scope:Value(makeInventory())
    local opened = scope:Value(true)
    local status = scope:Value("Preview only")
    scope:Block({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        Parent = target,
        [Children] = {
            Toolbar = scope:Block({
                Size = UDim2.new(1, 0, 0, 42),
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 8),
                [Children] = {
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(120, 36),
                        Text = "Reset",
                        TextSize = 18,
                        Gradient = Colors.Gradients.Blue,
                        [OnEvent("Activated")] = function()
                            inventory:set(makeInventory())
                            opened:set(true)
                            status:set("Preview only")
                        end
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(120, 36),
                        Text = "Empty",
                        TextSize = 18,
                        Gradient = Colors.Gradients.Grey,
                        [OnEvent("Activated")] = function()
                            inventory:set({})
                        end
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(140, 36),
                        Text = "Protected",
                        TextSize = 18,
                        Gradient = Colors.Gradients.Grey,
                        [OnEvent("Activated")] = function()
                            local data = makeInventory()
                            for _, item in data do
                                item.Locked = true
                            end
                            inventory:set(data)
                        end
                    }),
                    scope:StyledTextLabel({ AutomaticSize = Enum.AutomaticSize.XY, Text = status, TextSize = 16 })
                }
            }),
            Canvas = scope:New "Frame" {
                Size = UDim2.new(1, 0, 1, -50),
                BackgroundTransparency = 1,
                LayoutOrder = 10,
                [Children] = scope:Computed(function(use, scope: typeof(scope))
                    if not use(opened) then
                        return
                    end
                    return scope:Crafting({
                        Recipes = recipes,
                        InventoryData = inventory,
                        InitialAsset = "KenpachiEquipment2",
                        OnClose = function()
                            opened:set(false)
                        end,
                        OnPinRecipe = function()
                            status:set("Preview: pin recipe")
                        end,
                        OnCraft = function(asset, _, amount, id)
                            local data = Utils.deepCopy(peek(inventory))
                            if id then
                                data[id] = nil
                            end
                            inventory:set(data)
                            status:set(`Preview: {amount}x {asset}, source {id or "none"}`)
                        end
                    })
                end)
            }
        }
    })
    scope:TooltipController({})
    return function()
        scope:doCleanup()
    end
end
