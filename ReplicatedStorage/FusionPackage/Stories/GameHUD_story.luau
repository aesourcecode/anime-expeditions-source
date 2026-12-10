local Package = script:FindFirstAncestor("FusionPackage")

local ClientData = require(Package.ClientData)
local ClientDataMock = require(Package.ClientData.Mock)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local UILabs = require("./ui-labs")
local Utils = require(Package.Utils)
local peek = Fusion.peek
local scoped = Fusion.scoped

local Components = {
    TopHUD = require(Package.Components.HUD.Game.TopHUD),
    RightHUD = require(Package.Components.HUD.Game.RightHUD),
    IntermissionDisplay = require(Package.Components.HUD.Game.TopHUD.IntermissionDisplay),
    LeftHUD = require(Package.Components.HUD.LeftHUD),
    BottomHUD = require(Package.Components.HUD.BottomHUD),
    PlacementControls = require(Package.Components.Game.PlacementControls),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local gamemodes = Utils.Table.Keys(Dependencies.Information.Gamemodes)
local defaultIndex = table.find(gamemodes, "Story")

local story = {}
story.fusion = Fusion

story.controls = {
    Gamemode = UILabs.Choose(gamemodes, defaultIndex)
}

story.story = function(props)
    local scope = scoped(Fusion, State, Components)
    table.insert(
        scope,
        task.spawn(function()
            Dependencies.CreateMockGame(scope, {
                Gamemode = props.controls.Gamemode,
                Difficulty = "Hard"
            })

            local enemies = {
                [1] = {
                    Health = 180000,
                    MaxHealth = 200000,
                    Overhealth = 100000,
                    Shield = 2,
                    Type = "Boss",
                    GameID = "Preview",

                    StatusEffects = {
                        Fire = 2,
                        Bleed = 2
                    },
                    Modifiers = {},
                    Resistances = {
                        Flame = -54,
                        Gale = 54,
                        Hydro = 54
                    },

                    Name = "Test Enemy"
                }
            }

            peek(Dependencies.GameState).Wave:set(19)

            for index = 1, 3 do
                table.insert(enemies, table.clone(enemies[1]))
            end

            ClientDataMock.BindCollection(scope, ClientData.Enemies, enemies)

            Dependencies.InputActions = {
                PlaceGameUnit = {
                    KeyboardBinding = scope:New "InputBinding" {
                        KeyCode = Enum.KeyCode.MouseLeftButton
                    }
                }
            }

            scope:PlacementControls({})
            scope:TopHUD({
                Parent = props.target
            })
            scope:RightHUD({
                Parent = props.target
            })
            scope:BottomHUD({
                Parent = props.target
            })
            scope:LeftHUD({
                Parent = props.target
            })
            scope:TooltipController({})

            -- Mock Nodes
            local mockNodes = {
                FISHING_SET_ACTIVE = {
                    FireSelf = function(value: boolean)
                        Shared.IsFishingRodEquipped:set(value)
                    end
                }
            }

            scope:BindAction("MockFireNode", function(nodeName: string, methodName: string, ...)
                local node = mockNodes[nodeName]
                local method = node and node[methodName]
                return method and method(...)
            end)
        end)
    )

    return function()
        scope:doCleanup()
    end
end

return story
