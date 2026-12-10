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
    GameResultsPrompt = require(Package.Components.Prompts.GameResults),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local _playerData = peek(Dependencies.PlayerData)

    local function createPrompt()
        scope:GameResultsPrompt({
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),

            ResultData = {
                Victory = true,

                Rewards = {
                    { Asset = "Gem", Amount = 100 },
                    { Asset = "Gold", Amount = 100 },
                    { Asset = "UnitEXP", Amount = 100 },
                    { Asset = "Sabo" },
                    { Asset = "Hinata" },
                    { Asset = "TestSkin" },
                    { Asset = "Hinata" },
                    { Asset = "TestSkin" },
                    { Asset = "Hinata" },
                    { Asset = "TestSkin" },
                    { Asset = "Hinata" },
                    { Asset = "TestSkin" },
                    { Asset = "Hinata" },
                    { Asset = "TestSkin" },
                    { Asset = "Hinata" },
                    { Asset = "TestSkin" },
                    { Asset = "Hinata" },
                    { Asset = "TestSkin" },
                    { Asset = "Hinata" },
                    { Asset = "TestSkin" },
                    { Asset = "Hinata" },
                    { Asset = "TestSkin" }
                },
                TotalTime = 60 * 5.5,
                EquippedUnits = {
                    ["1"] = {
                        UnitID = "1"
                    },
                    ["2"] = {
                        UnitID = "2"
                    },
                    ["3"] = {
                        UnitID = "3"
                    },
                    ["4"] = {
                        UnitID = "4"
                    },
                    ["5"] = {
                        UnitID = "5"
                    },
                    ["6"] = {
                        UnitID = "6"
                    }
                },

                MapName = "FlowerForest",
                ActName = "Act 1",
                Difficulty = "Normal",
                Gamemode = "Portal"
            }
        })
    end
    task.spawn(createPrompt)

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
                Text = "Test",

                [OnEvent("Activated")] = function()
                    task.spawn(createPrompt)
                end
            })
        }
    }

    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
