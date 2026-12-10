local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local GamemodeProcessor = require(Package.Components.Gamemodes.Expedition.GamemodeProcessor)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Bar = require(Package.Components.Base.Bar),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    PlayerIcon = require(Package.Components.Icons.Player),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    NodeIcon = require(Package.Components.Gamemodes.Expedition.NodeIcon)
}

type Properties = StyledBlock.Properties & {
    GamemodeStates: GamemodeProcessor.State,
    DisplayCount: number?,
    PreviousCount: number?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 10),
    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    DisplayCount = 5,
    PreviousCount = 1
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local gamemodeStates: GamemodeProcessor.State = props.GamemodeStates
    -- local nodeProgress = scope:Computed(function(use, scope: typeof(scope)) local
    -- status = use(gamemodeStates.Status)

    --  if status == "Travel" then local timeUntilCheckpoint =
    --  use(gamemodeStates.TimeUntilCheckpoint) or 1 local nodeStartTime =
    --  use(gamemodeStates.CheckpointStartTime) or 0 local gameTime =
    --  use(gamemodeStates.GameTime) or 0 local elapsed = gameTime - nodeStartTime return
    --  math.clamp(elapsed / timeUntilCheckpoint, 0, 1)

    --  elseif status == "Defense" then

    --  end return 0 end) local liveIndex = scope:Tween(scope:Computed(function(use,
    --  scope: typeof(scope)) local currentIndex = use(gamemodeStates.CurrentIndex) or 0
    --  local nodeProgress = use(nodeProgress) or 0 return currentIndex + nodeProgress
    --  end), TweenInfo.new(1, Enum.EasingStyle.Linear))
    local displayIndex = scope:Computed(function(use, scope: typeof(scope))
        local currentIndex = use(gamemodeStates.CurrentIndex) or 0
        return math.max(math.floor(currentIndex) - props.PreviousCount, 0)
    end)
    local barProgress = scope:Spring(
        scope:Computed(function(use, scope: typeof(scope))
            local currentIndex = use(gamemodeStates.CurrentIndex) or 0
            local displayIndex = use(displayIndex) or 0
            local count = use(props.DisplayCount)
            return (currentIndex - displayIndex) / count
        end),
        8
    )
    local displayedNodeX = scope:Computed(function(use, scope: typeof(scope))
        local currentIndex = use(gamemodeStates.CurrentIndex) or 0
        local displayIndex = use(displayIndex) or 0
        local count = use(props.DisplayCount)
        local output = {}

        for index = 1, count do
            output[index] = displayIndex + index - 1
        end
        return output
    end)
    local nodeXLookup = scope:Computed(function(use)
        local nodeQueue = use(gamemodeStates.NodeQueue) or {}
        local nodes = use(gamemodeStates.Nodes) or {}
        local output = {}

        for _, nodeIndex in nodeQueue do
            local node = nodes[nodeIndex]
            if not node then
                continue
            end

            output[node.X] = node
        end
        return output
    end)
    -- local isCheckpointReached = scope:IsEqual(nodeProgress, 1)

    -- Node Info
    local nodeInfo = scope:Computed(function(use, scope: typeof(scope))
        local nodeType = use(gamemodeStates.CurrentNodeType)
        return Dependencies.Information.Expeditions:GetNodeInfo(nodeType)
    end)

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = scope:Fallback(scope:KeyOf(nodeInfo, "Gradient"), Colors.Gradients.BrightBlue)

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            scope:Bar({
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0.5,
                Divisions = 0,
                Gradient = gradient,
                Progress = barProgress,
                ShineOnProgress = false,
                IdleShine = false,
                UseSpring = false
            })
        },
        Styling = {},
        Overlay = {
            scope:PlayerIcon({
                Size = UDim2.fromOffset(32, 32),
                Player = Players.LocalPlayer,
                Position = scope:Computed(function(use, scope: typeof(scope))
                    local barProgress = use(barProgress)
                    return UDim2.new(barProgress, 0, 1, 8)
                end),
                AnchorPoint = Vector2.new(0.5, 0),
                BackgroundTransparency = 0.5,
                BackgroundColor3 = Colors.Black,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(1, 0)
                    },
                    scope:Stroke({
                        Thickness = 2,
                        Inset = 2,
                        Transparency = 0.5,
                        CornerRadius = UDim.new(1, 0)
                    })
                }
            }),
            scope:ForPairs(scope:StableKeys(displayedNodeX), function(use, scope: typeof(scope), index: number)
                local nodeX = scope:KeyOf(displayedNodeX, index)
                local queuedNode = scope:KeyOf(nodeXLookup, nodeX)

                local isCurrent = scope:IsEqual(gamemodeStates.CurrentIndex, nodeX)
                local isNextCheckpoint = scope:Computed(function(use, scope: typeof(scope))
                    local currentIndex = use(gamemodeStates.CurrentIndex) or 0
                    local nodeX = use(nodeX)
                    return nodeX == currentIndex + 1
                end)
                local position = scope:Computed(function(use, scope: typeof(scope))
                    local count = use(props.DisplayCount)
                    return UDim2.fromScale((index - 1) / count, 0.5)
                end)

                return index,
                    scope:NodeIcon({
                        Position = position,
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Node = scope:Switch(isCurrent)({
                            Default = queuedNode,
                            [true] = gamemodeStates.CurrentNode
                        }),
                        Index = nodeX,
                        -- Reached = scope:And(isNextCheckpoint, isCheckpointReached),
                        Current = isCurrent,
                        Next = isNextCheckpoint,
                        GamemodeStates = gamemodeStates,

                        [Children] = scope:New "UIScale" {
                            Scale = scope:Intro(12)
                        }
                    })
            end)
        }
    }))
end
