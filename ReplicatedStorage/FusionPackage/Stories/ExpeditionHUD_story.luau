local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    TopHUD = require(Package.Components.HUD.Game.TopHUD),
    RightHUD = require(Package.Components.HUD.Game.RightHUD),
    LeftHUD = require(Package.Components.HUD.LeftHUD),
    BottomHUD = require(Package.Components.HUD.BottomHUD),
    PlacementControls = require(Package.Components.Game.PlacementControls),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    Dependencies.Information.Expeditions.GetBaseCheckpointTime = function()
        return 5
    end

    local _playerData = peek(Dependencies.PlayerData)
    local checkpointTime = Dependencies.Information.Expeditions:GetBaseCheckpointTime()
    local nodeMap = Dependencies.Information.Expeditions:GenerateGrid()
    local nodeLookup = Dependencies.Information.Expeditions:BuildNodeLookup(nodeMap.Nodes)
    local nodePath = Dependencies.Information.Expeditions:GetPathToNode(nodeMap.Nodes, nodeLookup, {}, 1, #nodeMap.Grid)

    local currentIndex = 1
    local currentNode = scope:Value(nodeMap.Nodes[nodePath[currentIndex]])

    local gameTime = scope:Value(0)
    local checkpoint = scope:Value(0)
    local checkpointStartTime = scope:Value(0)
    local health = scope:Value(500)

    local map = scope:New "Model" {
        Name = "Map",
        Archivable = false,
        Parent = workspace
    }

    table.insert(
        scope,
        task.spawn(function()
            local character = Actions.GetAssetModel("Sabo"):Clone()
            character.Name = "PayloadModel"
            character:PivotTo(
                CFrame.lookAt(
                    workspace.CurrentCamera.CFrame * CFrame.new(0, 0, -8).Position,
                    workspace.CurrentCamera.CFrame.Position
                )
            )
            character.Parent = map
            table.insert(scope, character)

            Dependencies.CreateMockGame(scope)

            local gameState = peek(Dependencies.GameState)
            gameState = {
                GameTime = gameTime,
                Parameters = {
                    MapName = "Dressrosa",
                    ActName = "Act One",
                    Gamemode = "Expedition",
                    Difficulty = "Hard"
                },
                BaseHealth = health,
                BaseMaxHealth = 1000,
                BaseShield = 1,
                Wave = 8,
                EnemyCount = 14,

                CurrentNode = currentNode,
                NodeQueue = nodePath,
                Grid = nodeMap.Grid,
                GridNodes = nodeMap.Nodes,

                -- Checkpoint = checkpoint, CheckpointStartTime = checkpointStartTime,
                Status = "Travel",

                Cards = {
                    FollowUp3 = true,
                    Economy1 = true,
                    DOT1 = true,
                    DOT2 = true,
                    ElementTerra2 = true,
                    ElementLight2 = true,
                    ElementFlame2 = true
                },
                PayloadModel = character
            }
            Dependencies.GameState:set(gameState)

            local hotbar = peek(Dependencies.HotbarState)
            hotbar.Slots["1"] = {
                Data = {
                    Asset = "ExpeditionTome",
                    Trait = "Unbound"
                }
            }

            scope:Observer(gameTime):onChange(function()
                if peek(gameTime) - peek(checkpointStartTime) >= checkpointTime then
                    checkpoint:set(peek(checkpoint) + 1)
                    checkpointStartTime:set(peek(gameTime))
                    warn(peek(checkpoint))
                end
            end)

            Dependencies.InputActions = {
                PlaceGameUnit = {
                    KeyboardBinding = scope:New "InputBinding" {
                        KeyCode = Enum.KeyCode.MouseLeftButton
                    }
                }
            }

            table.insert(
                scope,
                task.spawn(function()
                    while true do
                        local nodeIndex = nodePath[currentIndex + 1]
                        if not nodeIndex then
                            break
                        end

                        currentNode:set(nodeMap.Nodes[nodeIndex])
                        currentIndex += 1
                        task.wait(1)
                    end
                end)
            )

            scope:PlacementControls({})
            scope:TooltipController({})

            scope:TopHUD({
                Parent = target
            })
            scope:RightHUD({
                Parent = target
            })
            scope:BottomHUD({
                Parent = target
            })
            scope:LeftHUD({
                Parent = target
            })
        end)
    )

    return function()
        scope:doCleanup()
    end
end
