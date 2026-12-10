local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local Out = Fusion.Out
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    Frame = require(Package.Components.Base.Frame),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Prompt = require(Package.Components.Base.Prompt),
    ScreenFooter = require(Package.Components.Base.ScreenFooter),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    ScreenRays = require(Package.Components.Decals.ScreenRays),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Noise = require(Package.Components.Patterns.Noise),
    NodeMapButton = require(Package.Components.Gamemodes.Expedition.NodeMapMenu.NodeMapButton),
    NodeMapBackground = require(Package.Components.Gamemodes.Expedition.NodeMapMenu.NodeMapBackground)
}

export type Node = {
    Node: string,
    X: number,
    Y: number,
    Targets: { Node }
}

export type Nodes = { Node }
export type Grid = {
    [number]: {
        [number]: Node
    }
}

type Properties = {
    Map: Fusion.UsedAs<{
        Nodes: Nodes,
        Grid: Grid
    }>,
    OnClose: () -> (),
    [any]: any
}

local Parameters = {
    MaxNodeOffset = 0, --16,
    NodeSize = 48,
    MapPadding = 64,
    TopPadding = 160
}

local function getNodePosition(x: number, y: number, mapWidth: number, heightRange: NumberRange)
    local rangeHeight = heightRange.Max - heightRange.Min
    local xScale = if mapWidth > 1 then (x - 1) / (mapWidth - 1) else 0.5
    local yScale = if rangeHeight > 0 then (y - heightRange.Min) / rangeHeight else 0.5
    local position = UDim2.fromScale(xScale, yScale)

    if x ~= 1 then
        local random = Random.new(x * 100 + y)
        local xOffset = random:NextInteger(-Parameters.MaxNodeOffset, Parameters.MaxNodeOffset)
        local yOffset = random:NextInteger(-Parameters.MaxNodeOffset, Parameters.MaxNodeOffset)
        position += UDim2.fromOffset(xOffset, yOffset)
    end

    return position
end

local function getScreenPosition(
    position: UDim2,
    containerSize: Vector2,
    deviceScale: number,
    zoomScale: number
): Vector2
    return Vector2.new(
        position.X.Scale * containerSize.X / deviceScale / zoomScale + position.X.Offset,
        position.Y.Scale * containerSize.Y / deviceScale / zoomScale + position.Y.Offset
    )
end

local function getConnectionLayout(
    origin: UDim2,
    target: UDim2,
    containerSize: Vector2,
    deviceScale: number,
    zoomScale: number
)
    local originScreen = getScreenPosition(origin, containerSize, deviceScale, zoomScale)
    local targetScreen = getScreenPosition(target, containerSize, deviceScale, zoomScale)
    local delta = targetScreen - originScreen

    return {
        Rotation = math.deg(math.atan2(delta.Y, delta.X)),
        Size = UDim2.fromOffset(delta.Magnitude, 2),
        Position = origin:Lerp(target, 0.5)
    }
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local promptScope = scope

    return promptScope:Prompt({
        BackgroundTransparency = 1,
        StackOrder = props.StackOrder,
        HideUI = true,
        SinkInput = true,

        Constructor = function(scope: Fusion.Scope)
            local scope = scope:innerScope(Fusion, State, Components)

            -- States
            local nodes = scope:KeyOf(Dependencies.GameState, "GridNodes")
            local grid = scope:Computed(function(use)
                local nodes = use(nodes) or {}
                local output = {}

                for _, node in nodes do
                    local x, y = node.X, node.Y

                    if not output[x] then
                        output[x] = {}
                    end
                    output[x][y] = node
                end
                return output
            end)

            local mapWidth = scope:Length(grid)
            local heightRange = scope:Computed(function(use)
                local gridData = use(grid) or {}
                local minY, maxY = math.huge, -math.huge

                for _, column in gridData do
                    for y in column do
                        minY = math.min(y, minY)
                        maxY = math.max(y, maxY)
                    end
                end

                return NumberRange.new(minY, maxY)
            end)
            local heightKeys = scope:Computed(function(use)
                local range: NumberRange = use(heightRange)
                local output = {}

                for y = range.Min, range.Max do
                    output[y] = true
                end

                return output
            end)
            local nodeLookup = scope:Computed(function(use)
                return Dependencies.Information.Expeditions:BuildNodeLookup(use(nodes) or {})
            end)

            local currentPath = scope:KeyOf(Dependencies.GameState, "NodeQueue")
            local currentNode = scope:KeyOf(Dependencies.GameState, "CurrentNode")
            local nodeIndex = scope:Fallback(scope:KeyOf(currentNode, "X"), 1)
            local navigatingNode = scope:Computed(function(use)
                local path = use(currentPath) or {}
                local nodeList = use(nodes)
                local index = path[#path]
                return if index then nodeList[index] else nil
            end)
            local rewardPreview = scope:Computed(function(use)
                local currentPath = use(currentPath) or {}
                local nodes = use(nodes) or {}
                local output = {}

                for _, nodeIndex in currentPath do
                    local node = nodes[nodeIndex] or {}
                    local rewards = node.Rewards or {}
                    Utils.Table.MutExtend(output, rewards)
                end
                return output
            end)

            -- Styling
            local intro = scope:Intro(8)
            local gradient = Constants.GamemodeGradients.Expedition
            local absoluteContainerSize = scope:Value()
            local deviceScale = scope:DeviceScale()
            local osClock = scope:OsClock()
            local zoomInput = scope:Value()
            local zoomStates = scope:ZoomStates(zoomInput)
            local zoomScale = scope:Lerp(1.5, scope:Spring(zoomStates.Scale, 45), intro)
            local navigationAlpha = scope:Computed(function(use)
                local clock = use(osClock)
                return math.sin(math.abs(1 - clock % 2) * math.pi)
            end)
            local mapPadding = Parameters.MaxNodeOffset + Parameters.NodeSize + Parameters.MapPadding

            -- Functions
            local function onNodeActivated(clickedNode: Node)
                local nodeList = peek(nodes)
                local lookup = peek(nodeLookup)
                local gameCurrent = peek(currentNode)
                if not nodeList or not lookup or not gameCurrent or not clickedNode then
                    return
                end

                local currentIdx = Dependencies.Information.Expeditions:GetNodeIndex(lookup, gameCurrent)
                local clickedIdx = Dependencies.Information.Expeditions:GetNodeIndex(lookup, clickedNode)
                if not currentIdx or not clickedIdx then
                    return
                end

                local path = peek(currentPath) or {}
                local existingIndex = table.find(path, clickedIdx)
                if existingIndex then
                    Actions.Expedition_SetNodeQueue(table.move(path, 1, existingIndex, 1, table.create(existingIndex)))
                    return
                end

                Actions.Expedition_SetNodeQueue(
                    Dependencies.Information.Expeditions:GetPathToNode(nodeList, lookup, path, currentIdx, clickedIdx)
                )
            end

            local function renderConnection(
                scope: typeof(scope),
                origin: Fusion.UsedAs<UDim2>,
                targetPosition: Fusion.UsedAs<UDim2>,
                isAvailable: Fusion.UsedAs<boolean?>,
                fromIndex: Fusion.UsedAs<number?>,
                toIndex: Fusion.UsedAs<number?>
            )
                local layout = scope:Computed(function(use)
                    local originPosition = use(origin) or UDim2.new()
                    local target = use(targetPosition) or UDim2.new()
                    local containerSize = use(absoluteContainerSize) or Vector2.one
                    return getConnectionLayout(originPosition, target, containerSize, use(deviceScale), use(zoomScale))
                end)
                local rotation = scope:KeyOf(layout, "Rotation")
                local size = scope:KeyOf(layout, "Size")
                local connectionPosition = scope:KeyOf(layout, "Position")
                local isNavigating = scope:Computed(function(use)
                    if not use(isAvailable) then
                        return
                    end

                    local path = use(currentPath) or {}
                    local from = use(fromIndex)
                    local to = use(toIndex)
                    if not path or not from or not to then
                        return
                    end

                    return Dependencies.Information.Expeditions:IsEdgeInPath(path, from, to)
                end)

                return {
                    Connection = scope:Image({
                        Size = size,
                        Position = connectionPosition,
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Rotation = rotation,
                        Image = "rbxassetid://104502633686062",
                        ImageColor3 = Colors.Black,
                        ImageTransparency = 0.5
                    }),
                    Navigation = scope:Computed(function(use, scope: typeof(scope))
                        if use(isNavigating) then
                            return scope:Frame({
                                Size = scope:Computed(function(use)
                                    local lineSize = use(size) or UDim2.new()
                                    return lineSize + UDim2.fromOffset(0, 4)
                                end),
                                Position = connectionPosition,
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Rotation = rotation,
                                BackgroundTransparency = scope:Lerp(0.75, 0.25, navigationAlpha),
                                BackgroundColor3 = scope:KeyOf(gradient, "Keypoints", 1, "Value"),
                                ZIndex = -10
                            })
                        end
                    end)
                }
            end

            return {
                scope:Block({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,

                    [Children] = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,

                        Content = {
                            zoomInput:set(scope:Frame({
                                Size = UDim2.fromScale(1, 1),

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    scope:New "UIPadding" {
                                        PaddingLeft = scope:InsetPadding("Left", UDim.new(0, mapPadding), true),
                                        PaddingRight = scope:InsetPadding("Right", UDim.new(0, mapPadding), true),
                                        PaddingTop = UDim.new(0, mapPadding + Parameters.TopPadding),
                                        PaddingBottom = UDim.new(0, mapPadding)
                                    },
                                    scope:StyledBlock({
                                        Size = UDim2.fromScale(1, 1),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        Position = scope:Computed(function(use)
                                            local offset = use(zoomStates.Offset) or Vector2.zero
                                            return UDim2.new(0.5, offset.X, 0.5, offset.Y)
                                        end),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                        VerticalAlignment = Enum.VerticalAlignment.Top,

                                        Content = {
                                            scope:Frame({
                                                Size = UDim2.fromScale(1, 1),

                                                [Out("AbsoluteSize")] = absoluteContainerSize,

                                                [Children] = scope:ForPairs(scope:StableKeys(grid), function(
                                                    use,
                                                    scope: typeof(scope),
                                                    x: number
                                                )
                                                    local columnNodes = scope:KeyOf(grid, x)

                                                    return x,
                                                        scope:ForPairs(
                                                            heightKeys,
                                                            function(use, scope: typeof(scope), y: number)
                                                                local node = scope:KeyOf(columnNodes, y)
                                                                local hasNode = scope:IsValid(node)

                                                                return y,
                                                                    scope:Computed(function(use, scope: typeof(scope))
                                                                        if not use(hasNode) then
                                                                            return
                                                                        end

                                                                        local targets = scope:KeyOf(node, "Targets")
                                                                        local position = scope:Computed(function(use)
                                                                            return getNodePosition(
                                                                                x,
                                                                                y,
                                                                                use(mapWidth) or 1,
                                                                                use(heightRange)
                                                                            )
                                                                        end)
                                                                        local cellIndex = scope:Computed(function(use)
                                                                            local cellNode = use(node)
                                                                            local lookup = use(nodeLookup)
                                                                            if not cellNode or not lookup then
                                                                                return
                                                                            end
                                                                            return Dependencies.Information.Expeditions:GetNodeIndex(
                                                                                lookup,
                                                                                cellNode
                                                                            )
                                                                        end)

                                                                        local isCurrent = scope:Output(
                                                                            Dependencies.Information.Expeditions.IsNodeEqual,
                                                                            Dependencies.Information.Expeditions,
                                                                            currentNode,
                                                                            node
                                                                        )
                                                                        local isGoal = scope:Output(
                                                                            Dependencies.Information.Expeditions.IsNodeEqual,
                                                                            Dependencies.Information.Expeditions,
                                                                            navigatingNode,
                                                                            node
                                                                        )
                                                                        local isAvailable = scope:Computed(function(use)
                                                                            local gameCurrent = use(currentNode)
                                                                            if not gameCurrent then
                                                                                return true
                                                                            end
                                                                            local cellNode = use(node)
                                                                            return cellNode ~= nil
                                                                                and Dependencies.Information.Expeditions:IsNodeConnected(
                                                                                    gameCurrent,
                                                                                    cellNode
                                                                                )
                                                                        end)
                                                                        local isNext = scope:Computed(function(use)
                                                                            local gameCurrent = use(currentNode)
                                                                            if not gameCurrent then
                                                                                return
                                                                            end
                                                                            local cellNode = use(node)
                                                                            return cellNode ~= nil
                                                                                and Dependencies.Information.Expeditions:IsNodeNext(
                                                                                    cellNode,
                                                                                    gameCurrent
                                                                                )
                                                                        end)
                                                                        local isNavigating = scope:Computed(
                                                                            function(use)
                                                                                local currentPath = use(currentPath)
                                                                                    or {}
                                                                                local cellIndex = use(cellIndex)
                                                                                return table.find(
                                                                                    currentPath,
                                                                                    cellIndex
                                                                                ) ~= nil
                                                                            end
                                                                        )

                                                                        return {
                                                                            scope:NodeMapButton({
                                                                                Size = UDim2.fromOffset(
                                                                                    Parameters.NodeSize,
                                                                                    Parameters.NodeSize
                                                                                ),
                                                                                Position = position,
                                                                                AnchorPoint = Vector2.new(0.5, 0.5),
                                                                                Node = node,
                                                                                IsCurrent = isCurrent,
                                                                                IsAvailable = isAvailable,
                                                                                IsGoal = isGoal,
                                                                                IsNavigating = isNavigating,
                                                                                IsNext = isNext,
                                                                                ZIndex = 10,

                                                                                [OnEvent("Activated")] = function()
                                                                                    onNodeActivated(peek(node))
                                                                                end
                                                                            }),
                                                                            Targets = scope:ForPairs(
                                                                                scope:StableKeys(targets),
                                                                                function(
                                                                                    use,
                                                                                    scope: typeof(scope),
                                                                                    index: number
                                                                                )
                                                                                    local targetNode =
                                                                                        scope:KeyOf(targets, index)
                                                                                    local targetX =
                                                                                        scope:KeyOf(targetNode, "X")
                                                                                    local targetY =
                                                                                        scope:KeyOf(targetNode, "Y")
                                                                                    local targetIndex = scope:Computed(
                                                                                        function(use)
                                                                                            local target =
                                                                                                use(targetNode)
                                                                                            local lookup =
                                                                                                use(nodeLookup)
                                                                                            if
                                                                                                not target or not lookup
                                                                                            then
                                                                                                return
                                                                                            end
                                                                                            return Dependencies.Information.Expeditions:GetNodeIndex(
                                                                                                lookup,
                                                                                                target
                                                                                            )
                                                                                        end
                                                                                    )
                                                                                    local targetPosition = scope:Computed(
                                                                                        function(use)
                                                                                            return getNodePosition(
                                                                                                use(targetX) or 1,
                                                                                                use(targetY) or 1,
                                                                                                use(mapWidth) or 1,
                                                                                                use(heightRange)
                                                                                            )
                                                                                        end
                                                                                    )

                                                                                    return index,
                                                                                        renderConnection(
                                                                                            scope,
                                                                                            position,
                                                                                            targetPosition,
                                                                                            isAvailable,
                                                                                            cellIndex,
                                                                                            targetIndex
                                                                                        )
                                                                                end
                                                                            )
                                                                        }
                                                                    end)
                                                            end
                                                        )
                                                end)
                                            })
                                        },
                                        [Children] = {
                                            scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            },
                                            scope:New "UIScale" {
                                                Scale = zoomScale
                                            }
                                        }
                                    })
                                }
                            })),
                            Footer = scope:ScreenFooter({
                                ContentAutomaticSize = Enum.AutomaticSize.XY,
                                HorizontalFlex = Enum.UIFlexAlignment.None,
                                PaddingLeft = UDim.new(0, 48),
                                PaddingRight = UDim.new(0, 48),
                                Padding = UDim.new(0, 32),

                                Actions = {
                                    Back = {
                                        Text = "Back",
                                        Gradient = Colors.Gradients.Grey,
                                        ContentType = "LeftContent",

                                        [OnEvent("Activated")] = function()
                                            promptScope:doCleanup()
                                        end
                                    }
                                },
                                Content = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    RewardPreview = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Padding = UDim.new(0, 8),

                                        [Children] = {
                                            Label = scope:StyledTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = "Route Rewards",
                                                TextSize = 20,
                                                TextGradient = gradient,
                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                            }),
                                            scope:StyledVirtualScroller({
                                                ScrollingDirection = Enum.ScrollingDirection.X,
                                                Rewards = rewardPreview,

                                                Theme = "Outlined",
                                                Gradient = Colors.Gradients.GeoBrown,
                                                ScrollingFrameConstructor = Components.RewardScroller,
                                                StyledBlockConstructor = Components.ThemedBlock,
                                                PaddingLeft = UDim.new(0, 16),
                                                PaddingRight = UDim.new(0, 16),
                                                PaddingTop = UDim.new(0, 16),
                                                PaddingBottom = UDim.new(0, 16),
                                                LayoutOrder = 10
                                            })
                                        }
                                    })
                                },
                                Styling = {
                                    Gradient = scope:ThemedBlock({
                                        Size = UDim2.fromScale(1, 1),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        Theme = "Wood",
                                        BackgroundColor3 = Colors.Gray,
                                        ZIndex = 10
                                    })
                                }
                            })
                        },
                        Styling = {
                            Dim = scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.DarkerGray,
                                BackgroundTransparency = 0.5
                            },
                            scope:ScreenRays({
                                Size = UDim2.fromScale(1.05, 1.05),
                                Intro = intro,
                                BackgroundColor3 = Colors.Black,
                                BackgroundTransparency = 0.85,
                                ZIndex = 15,

                                [Keys.Parallax] = true
                            }),
                            scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 0.25,
                                BackgroundColor3 = Colors.Black,
                                ZIndex = 25,

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Transparency = NumberSequence.new(1, 0),
                                        Rotation = 90
                                    }
                                }
                            },

                            scope:Frame({
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.PaperTan,
                                BackgroundTransparency = 0.5,

                                [Children] = scope:New "UICorner" {
                                    CornerRadius = Constants.CornerRadius.Block
                                }
                            }),
                            scope:Stroke({
                                Thickness = 4,
                                Inset = 4,
                                Color = Colors.DarkerGray,
                                Transparency = 0.5,
                                CornerRadius = Constants.CornerRadius.Block,
                                ZIndex = 20
                            }),
                            scope:Stroke({
                                Thickness = 4,
                                Transparency = 0.25,
                                CornerRadius = Constants.CornerRadius.Block,
                                ZIndex = 20
                            }),
                            scope:Image({
                                Size = UDim2.fromScale(1, 1),
                                ImageTransparency = 0,
                                Image = Images.VignetteOverlay,
                                ImageColor3 = Colors.Black,
                                ScaleType = Enum.ScaleType.Stretch,
                                ZIndex = 30,

                                [Children] = scope:New "UICorner" {
                                    CornerRadius = Constants.CornerRadius.Block
                                }
                            }),
                            scope:Noise({
                                Size = UDim2.fromScale(1, 1),
                                ImageTransparency = 0.9,
                                ZIndex = 35,

                                [Children] = scope:New "UICorner" {
                                    CornerRadius = Constants.CornerRadius.Block
                                }
                            }),
                            scope:NodeMapBackground({
                                Gradient = Colors.Gradients.DarkGrey,
                                ImageTransparency = 0.75,
                                ZIndex = 40
                            })
                        },
                        Overlay = {
                            Dim = scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.Black,
                                BackgroundTransparency = intro,
                                ZIndex = 10
                            },
                            Header = scope:Block({
                                Size = UDim2.fromOffset(640, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, 16),
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 64), true),
                                        PaddingRight = scope:InsetPadding("Right", UDim.new(0, 64), true),
                                        PaddingTop = scope:InsetPadding("Top", UDim.new(0, 0), true),
                                        PaddingBottom = scope:InsetPadding("Bottom", UDim.new(0, 16), true)
                                    },
                                    scope:MenuHeader({
                                        Text = "Expedition Map",
                                        Gradient = gradient
                                    }),
                                    scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Padding = UDim.new(0, 16),
                                        LayoutOrder = 10,

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 32),
                                                PaddingRight = UDim.new(0, 32)
                                            },
                                            scope:StyledTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = "Select nodes to map out your expedition route! Challenge harder nodes for greater rewards!",
                                                TextSize = 18,
                                                TextTransparency = 0.25,
                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                TextWrapped = true,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
                                            }),
                                            scope:StyledIconLabel({
                                                Icon = Images.Icons_26px.Compass,
                                                Label = "Map Progress",
                                                Text = scope:Output(string.format, "%i / %i", nodeIndex, mapWidth),
                                                LayoutOrder = 10
                                            })
                                        }
                                    })
                                }
                            })
                        },
                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill,
                                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                            },
                            scope:New "UIScale" {
                                Scale = deviceScale
                            }
                        }
                    })
                })
            }
        end
    })
end
