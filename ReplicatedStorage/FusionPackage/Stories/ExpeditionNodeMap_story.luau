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
    NodeMapMenu = require(Package.Components.Gamemodes.Expedition.NodeMapMenu),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local _isEnabled = scope:Value(true)
    local map = Dependencies.Information.Expeditions:GenerateGrid(nil, {
        DifficultyLevel = 2
    })
    local nodeQueue = scope:Value()
    -- printGrid(generateNodes())

    local gameState = Dependencies.CreateMockGame(scope)
    peek(gameState).CurrentNode = map.Nodes[3]
    peek(gameState).NodeQueue = nodeQueue
    peek(gameState).Grid = map.Grid
    peek(gameState).GridNodes = map.Nodes

    local function prompt()
        scope:NodeMapMenu({
            Map = map
        })
    end

    scope:BindAction("Expedition_SetNodeQueue", function(...)
        nodeQueue:set(...)
    end)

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
        end)
    )

    return function()
        scope:doCleanup()
    end
end
