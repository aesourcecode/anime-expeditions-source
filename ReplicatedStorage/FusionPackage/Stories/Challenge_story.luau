local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    Challenge = require(Package.Components.Menu.Challenge)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local currentDaily = Dependencies.Information.ChallengeInfo:GetResetKey(nil, "Daily")

    peek(Dependencies.PlayerData).ChallengeData = {
        ClearHistory = {
            Regular = {
                ["1"] = os.time()
            },
            Daily = {
                ["1"] = os.time()
            }
        },
        DailyClearHistory = {
            Regular = {
                ["1"] = {
                    [currentDaily] = 1
                },
                ["3"] = {
                    [currentDaily] = 1
                },
                ["Shared"] = {
                    [currentDaily] = 1
                }
            }
        }
    }

    Dependencies.ChallengeData = {
        Regular = {},
        Daily = {},
        Weekly = {}
    }

    for index = 1, 3 do
        table.insert(Dependencies.ChallengeData.Regular, {
            MapName = "FlowerForest",
            ActName = `Act {index}`,
            Difficulty = "Hard",
            Modifiers = {
                UpgradeCap = 25
            }
        })
    end
    for index = 1, 1 do
        table.insert(Dependencies.ChallengeData.Daily, {
            MapName = "FlowerForest",
            ActName = `Act {index}`,
            Difficulty = "Hard",
            Modifiers = {
                UpgradeCap = 25
            }
        })
    end
    for index = 1, 1 do
        table.insert(Dependencies.ChallengeData.Weekly, {
            MapName = "FlowerForest",
            ActName = `Act {index}`,
            Difficulty = "Hard",
            Modifiers = {
                UpgradeCap = 25
            }
        })
    end

    scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Parent = target,

        [Children] = {
            scope:Challenge({
                OnSelect = function() end,
                OnMatchmake = function() end
            })
        }
    }

    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
