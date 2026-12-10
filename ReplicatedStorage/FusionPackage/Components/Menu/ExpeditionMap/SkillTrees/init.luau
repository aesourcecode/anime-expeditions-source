-- Skill Trees tab of the Expedition Map. The selected tree fans out from its mode emblem
-- across the whole screen and can be dragged and zoomed like the research lab. The trees
-- hang from the header's helm in a rail on the left, and the selected node's details
-- slide in on the right. Returns the layers the map places behind and over its header and
-- footer.
const RunService = game:GetService("RunService")
const UserInputService = game:GetService("UserInputService")

const Colors = require("@game/ReplicatedStorage/FusionPackage/Colors")
const Fusion = require("@packages/Fusion")
const Images = require("@game/ReplicatedStorage/FusionPackage/Images")
const ModeInfo = require("@self/ModeInfo")
const NodeDetails = require("@self/NodeDetails")
const NodeIcons = require("@self/NodeIcons")
const NodeTooltip = require("@self/NodeTooltip")
const Rules = require("@game/ReplicatedStorage/Shared/Information/SkillTrees/Rules")
const State = require("@game/ReplicatedStorage/FusionPackage/State")
const TreeLayout = require("@self/TreeLayout")
const TreeNode = require("@self/TreeNode")
const Utils = require("@game/ReplicatedStorage/FusionPackage/Utils")
const Children = Fusion.Children
const OnEvent = Fusion.OnEvent
const peek = Fusion.peek
const innerScope = Fusion.innerScope

const Components = {
    Block = require("@game/ReplicatedStorage/FusionPackage/Components/Base/Block"),
    ButtonBase = require("@game/ReplicatedStorage/FusionPackage/Components/Base/Button"),
    BlackBlock = require("@game/ReplicatedStorage/FusionPackage/Components/Base/StyledBlock/Black"),
    StyledTextLabel = require("@game/ReplicatedStorage/FusionPackage/Components/Base/StyledTextLabel"),
    Icon_26px = require("@game/ReplicatedStorage/FusionPackage/Components/Icons/Icon_26px"),
    NotificationIcon = require("@game/ReplicatedStorage/FusionPackage/Components/Icons/Notification"),
    SoftGlow = require("@game/ReplicatedStorage/FusionPackage/Components/Decals/SoftGlow"),
    CenterSparkles = require("@game/ReplicatedStorage/FusionPackage/Components/Effects/CenterSparkles"),
    DirectionalBurst = require("@game/ReplicatedStorage/FusionPackage/Components/Effects/DirectionalBurst"),
    ScrollingGradient = require("@game/ReplicatedStorage/FusionPackage/Components/Effects/ScrollingGradient"),
    ShineSwipe = require("@game/ReplicatedStorage/FusionPackage/Components/Effects/ShineSwipe"),
    TreeNode = TreeNode,
    NodeDetails = NodeDetails
}

export type Properties = {
    Trees: { Rules.Tree },
    SelectedTree: Fusion.Value<string>,
    TreeStates: Fusion.UsedAs<{ [string]: Rules.TreeState }>,
    SelectedNode: string?,
    OnPurchase: (treeId: string, nodeId: string) -> (),
    OnSetNodeDisabled: (treeId: string, nodeId: string, disabled: boolean) -> ()
}

export type Layers = {
    Tree: Instance,
    Shade: Instance,
    Fade: Instance,
    Rail: Instance,
    Panel: Fusion.Child
}

const HEX_IMAGE = "rbxassetid://94806870923321"
const HEX_SELECTED_IMAGE = "rbxassetid://126295546334321"
const SHINE_IMAGE = "rbxassetid://99743946494417"
const EMBLEM_SIZE = Vector2.new(150, 129)

const NODE_SCALE = 0.84
const HUB_SCALE = 1.35
const MIN_SCALE = 0.85
const MAX_SCALE = 1.25
const ZOOM_MIN = 0.6
const ZOOM_MAX = 1.3
const RAIL_HEX = Vector2.new(92, 79)
const RAIL_ROW_GAP = 22
const RAIL_WIDTH = 270
const RAIL_WHEEL_X = 52
const RAIL_TOP_GAP = 36
const RAIL_INTRO_TIME = 0.3
const INTRO_DELAY = 0.08
const HEADER_HEIGHT = 100
const FOOTER_HEIGHT = 124
const PANEL_WIDTH = 360
-- Room to slide a node out from under the details panel
const PAN_SLACK = Vector2.new(PANEL_WIDTH + 72, 120)
const TITLE_FONT = Font.fromName("FredokaOne")
const LABEL_FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)
const XP_FONT = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)

type Area = { Low: Vector2, High: Vector2 }

const function minVector(a: Vector2, b: Vector2): Vector2
    return Vector2.new(math.min(a.X, b.X), math.min(a.Y, b.Y))
end

const function maxVector(a: Vector2, b: Vector2): Vector2
    return Vector2.new(math.max(a.X, b.X), math.max(a.Y, b.Y))
end

const function dimGradient(gradient: ColorSequence): ColorSequence
    const keypoints = {}
    for i, keypoint in gradient.Keypoints do
        const h, s, v = keypoint.Value:ToHSV()
        keypoints[i] = ColorSequenceKeypoint.new(keypoint.Time, Color3.fromHSV(h, s, v * 0.4))
    end
    return ColorSequence.new(keypoints)
end

-- The owned path carries the mode gradient, scrolling along it
const function linkBar(
    scope: any,
    a: Vector2,
    b: Vector2,
    active: Fusion.UsedAs<boolean>,
    scrolling: Fusion.UsedAs<ColorSequence>,
    appear: Fusion.UsedAs<number>
)
    const delta = b - a
    const middle = (a + b) / 2
    return scope:New "Frame" {
        Size = UDim2.fromOffset(delta.Magnitude, 6),
        Position = UDim2.fromOffset(middle.X, middle.Y),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Rotation = math.deg(math.atan2(delta.Y, delta.X)),
        BackgroundColor3 = Colors.White,
        BackgroundTransparency = scope:Computed(function(use)
            return 1 - (if use(active) then 1 else 0.65) * use(appear)
        end),
        BorderSizePixel = 0,
        ZIndex = -2,

        [Children] = {
            scope:New "UICorner" {
                CornerRadius = UDim.new(1, 0)
            },
            scope:New "UIStroke" {
                Thickness = 1.5,
                Color = Colors.Black,
                Transparency = scope:Computed(function(use)
                    return 1 - 0.7 * use(appear)
                end)
            },
            scope:New "UIGradient" {
                Color = scope:Computed(function(use)
                    return if use(active) then use(scrolling) else ColorSequence.new(Color3.fromRGB(20, 22, 24))
                end)
            }
        }
    }
end

return function(outerScope: Fusion.Scope, props: Properties): Layers
    const scope = innerScope(outerScope, Fusion, State, Components)
    const trees = props.Trees
    const selectedTree = props.SelectedTree
    const tree = scope:Computed(function(use)
        const treeId = use(selectedTree)
        for _, candidate in trees do
            if candidate.Id == treeId then
                return candidate
            end
        end
        return trees[1]
    end)
    const treeState = scope:Computed(function(use)
        return use(props.TreeStates)[use(tree).Id]
    end)
    const treeOff = scope:Computed(function(use)
        return use(treeState).Disabled
    end)
    const selectedNode = scope:Value(props.SelectedNode)
    const osClock = scope:OsClock()
    const pulse = scope:Computed(function(use)
        return (math.sin(use(osClock) * 3) + 1) / 2
    end)

    scope:Observer(selectedTree):onChange(function()
        selectedNode:set(nil)
    end)

    const geometry = scope:Computed(function(use)
        return TreeLayout.build(use(tree))
    end)

    -- The tree fills the screen behind the header and footer, framed in the open area
    -- between them
    const viewport = scope:ViewportSize()
    const deviceScale = scope:DeviceScale()
    const insetLeft = scope:InsetPadding("Left", UDim.new(0, 64), true)
    const insetRight = scope:InsetPadding("Right", UDim.new(0, 64), true)
    const insetTop = scope:InsetPadding("Top", UDim.new(0, 24), true)
    const area = scope:Computed(function(use): Area
        const screen = use(viewport) / use(deviceScale)
        const left = use(insetLeft).Offset + RAIL_WHEEL_X + RAIL_WIDTH
        const right = screen.X - use(insetRight).Offset
        const top = use(insetTop).Offset + HEADER_HEIGHT
        const bottom = screen.Y - FOOTER_HEIGHT
        return { Low = Vector2.new(left, top), High = Vector2.new(right, bottom) }
    end)

    const function fitZoom(g: TreeLayout.Geometry, open: Area): number
        const space = open.High - open.Low
        return math.clamp(math.min(space.X / g.Width, space.Y / g.Height), MIN_SCALE, MAX_SCALE)
    end
    -- A circle opens centred on its emblem, a fan with its XP at the top of the open area
    const function startPan(g: TreeLayout.Geometry, open: Area, zoom: number): Vector2
        const target = Vector2.new(
            (open.Low.X + open.High.X) / 2,
            if g.Circle
                then (open.Low.Y + open.High.Y) / 2
                else open.Low.Y + (TreeLayout.EmblemHeight * 0.75 + 76 + TreeLayout.Margin) * zoom
        )
        return target - g.Center * zoom
    end
    const function clampPan(g: TreeLayout.Geometry, open: Area, zoom: number, pan: Vector2): Vector2
        const size = Vector2.new(g.Width, g.Height) * zoom
        const low = minVector(open.High - size, open.Low) - PAN_SLACK
        const high = maxVector(open.High - size, open.Low) + PAN_SLACK
        return minVector(maxVector(pan, low), high)
    end

    -- zoom and pan are where the view is heading; the springs ease the canvas there
    const zoom = scope:Value(fitZoom(peek(geometry), peek(area)))
    const pan = scope:Value(startPan(peek(geometry), peek(area), peek(zoom)))
    const zoomSpring = scope:Spring(zoom, 14, 1)
    const panSpring = scope:Spring(pan, 14, 1)
    zoomSpring:setPosition(peek(zoom) * 0.82)

    -- Selecting a node behind the details panel or the edges brings it into the clear
    const function focusNode(nodeId: string, instant: boolean)
        const g = peek(geometry)
        const center = g.Centers[nodeId]
        if not center then
            return
        end
        const open = peek(area)
        const z = peek(zoom)
        const low = open.Low + Vector2.new(40, 40)
        const high = Vector2.new(open.High.X - PANEL_WIDTH - 72, open.High.Y - 40)
        const at = peek(pan) + center * z
        if at.X >= low.X and at.X <= high.X and at.Y >= low.Y and at.Y <= high.Y then
            return
        end
        pan:set(clampPan(g, open, z, peek(pan) + (low + high) / 2 - at))
        if instant then
            panSpring:setPosition(peek(pan))
        end
    end
    const function refocus()
        const nodeId = peek(selectedNode)
        if nodeId then
            focusNode(nodeId, true)
        end
    end
    const function reframe(zoomIn: boolean)
        const g = peek(geometry)
        const open = peek(area)
        zoom:set(fitZoom(g, open))
        pan:set(startPan(g, open, peek(zoom)))
        panSpring:setPosition(peek(pan))
        if zoomIn then
            zoomSpring:setPosition(peek(zoom) * 0.88)
        end
        refocus()
    end
    scope:Observer(geometry):onChange(function()
        reframe(true)
    end)
    scope:Observer(area):onChange(function()
        reframe(false)
    end)
    scope:Observer(selectedNode):onChange(function()
        const nodeId = peek(selectedNode)
        if nodeId then
            focusNode(nodeId, false)
        end
    end)
    refocus()

    -- Scale around the middle of the open area while the zoom spring catches up
    const shownPan = scope:Computed(function(use)
        const open = use(area)
        const middle = (open.Low + open.High) / 2
        return middle - (middle - use(panSpring)) * (use(zoomSpring) / use(zoom))
    end)

    local dragInputs = 0
    const function onDragBegan(input: InputObject)
        if not Utils.isValidDragInput(input) then
            return
        end
        const dragScope = innerScope(scope)
        local last = UserInputService:GetMouseLocation()
        dragInputs += 1
        table.insert(dragScope, function()
            dragInputs -= 1
        end)
        table.insert(
            dragScope,
            RunService.RenderStepped:Connect(function()
                const now = UserInputService:GetMouseLocation()
                -- A second finger means a pinch, not a drag
                if dragInputs == 1 and now ~= last then
                    const target = peek(pan) + (now - last) / peek(deviceScale)
                    pan:set(clampPan(peek(geometry), peek(area), peek(zoom), target))
                    panSpring:setPosition(peek(pan))
                end
                last = now
            end)
        )
        table.insert(
            dragScope,
            UserInputService.InputEnded:Connect(function(ended: InputObject)
                if Utils.isValidDragInput(ended) then
                    dragScope:doCleanup()
                end
            end)
        )
    end
    -- Zoom around the middle of the open area
    const function setZoom(value: number)
        const g = peek(geometry)
        const open = peek(area)
        const old = peek(zoom)
        const new = math.clamp(value, ZOOM_MIN, ZOOM_MAX)
        const middle = (open.Low + open.High) / 2
        zoom:set(new)
        pan:set(clampPan(g, open, new, middle - (middle - peek(pan)) * (new / old)))
    end
    local pinchStart = 1
    const function onPinch(_: any, scale: number, _: any, inputState: Enum.UserInputState)
        if inputState == Enum.UserInputState.Begin then
            pinchStart = peek(zoom)
        elseif inputState == Enum.UserInputState.Change then
            setZoom(pinchStart * scale)
        end
    end

    const canvas = scope:Computed(function(use, scope: typeof(scope))
        const g = use(geometry)
        const shownTree = g.Tree
        const info = ModeInfo(shownTree)
        const gradient = info.Gradient
        const tone = gradient.Keypoints[#gradient.Keypoints].Value
        const children: { [string]: any } = {}
        -- One scrolling gradient shared by every owned link
        const scrolling = scope:ScrollingGradient({
            ColorSequence = gradient
        })
        -- Rings pop in from the emblem outwards
        const appearByDepth: { [number]: Fusion.UsedAs<number> } = {}
        const function delayOf(depth: number): number
            return INTRO_DELAY + depth * 0.07
        end
        const function appear(depth: number): Fusion.UsedAs<number>
            if not appearByDepth[depth] then
                appearByDepth[depth] = scope:Intro(10, 1, delayOf(depth))
            end
            return appearByDepth[depth]
        end
        const treeActive = scope:Computed(function(use)
            return not use(treeOff)
        end)

        for index, label in g.Labels do
            children[`Label{index}`] = scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Position = UDim2.fromOffset(label.Position.X, label.Position.Y),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Text = label.Name,
                TextSize = 34,
                FontFace = TITLE_FONT,
                TextGradient = Utils.overlay(gradient),
                StrokeThickness = 3,
                ZIndex = 5
            })
        end

        -- Faint ring guides under the tree, a fan only shows the lower half of its rings
        const guides: { [string]: any } = {}
        const guideTop = if g.Circle then 0 else g.Center.Y
        for depth, radius in g.Rings do
            guides[`Guide{depth}`] = scope:New "Frame" {
                Size = UDim2.fromOffset(radius * 2 * g.Stretch, radius * 2),
                Position = UDim2.fromOffset(g.Center.X, g.Center.Y - guideTop),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(1, 0)
                    },
                    scope:New "UIStroke" {
                        Thickness = 2,
                        Color = tone,
                        Transparency = 0.86
                    }
                }
            }
        end
        children.Guides = scope:New "Frame" {
            Size = UDim2.fromOffset(g.Width, g.Height - guideTop),
            Position = UDim2.fromOffset(0, guideTop),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            ZIndex = -6,

            [Children] = guides
        }

        for nodeId, node in shownTree.Nodes do
            const depth = g.Depths[nodeId]
            for _, parentId in node.Parents do
                const active = scope:Computed(function(use)
                    return Rules.getLevel(use(treeState), parentId) > 0 and not use(treeOff)
                end)
                children[`Link{parentId}_{nodeId}`] =
                    linkBar(scope, g.Centers[parentId], g.Centers[nodeId], active, scrolling, appear(depth))
            end
            if #node.Parents == 0 and nodeId ~= g.Hub then
                children[`Root{nodeId}`] =
                    linkBar(scope, g.Center, g.Centers[nodeId], treeActive, scrolling, appear(depth))
            end

            children[nodeId] = scope:TreeNode({
                Scale = if nodeId == g.Hub then NODE_SCALE * HUB_SCALE else NODE_SCALE,
                Position = UDim2.fromOffset(g.Centers[nodeId].X, g.Centers[nodeId].Y),
                Icon = NodeIcons(nodeId),
                Shape = if TreeLayout.isChoiceNode(shownTree, nodeId) then "Diamond" else "Hex",
                Gradient = gradient,
                State = scope:Computed(function(use)
                    return TreeLayout.getNodeState(shownTree, use(treeState), nodeId)
                end),
                Level = scope:Computed(function(use)
                    return Rules.getLevel(use(treeState), nodeId)
                end),
                MaxLevel = #node.Levels,
                Selected = scope:Computed(function(use)
                    return use(selectedNode) == nodeId
                end),
                Pulse = pulse,
                OnActivated = function()
                    selectedNode:set(if peek(selectedNode) == nodeId then nil else nodeId)
                end,
                -- The selected node already shows this tooltip in its panel
                Tooltip = scope:Computed(function(use)
                    if use(selectedNode) == nodeId then
                        return nil
                    end
                    return function(scope: Fusion.Scope)
                        return NodeTooltip(scope, {
                            Tree = shownTree,
                            TreeState = treeState,
                            NodeId = nodeId,
                            ModeName = info.Name,
                            Gradient = gradient
                        })
                    end
                end),
                Delay = delayOf(depth),
                ZIndex = 2
            })
        end

        -- Starting point: the mode's emblem as a large node, with the XP to spend above
        -- it
        const emblemPop = scope:Intro(10, 0.6)
        children.EmblemGlow = scope:SoftGlow({
            Size = UDim2.fromOffset(EMBLEM_SIZE.Y * 2.4, EMBLEM_SIZE.Y * 2.4),
            Position = UDim2.fromOffset(g.Center.X, g.Center.Y),
            AnchorPoint = Vector2.new(0.5, 0.5),
            ImageGradient = gradient,
            ImageTransparency = scope:Computed(function(use)
                return if use(treeOff) then 1 else 0.45
            end),
            ZIndex = -5
        })
        children.EmblemSparkles = scope:CenterSparkles({
            Count = 8,
            Enabled = treeActive,
            Gradient = gradient,
            MinDistance = 0.3,
            MaxDistance = 0.5,
            MinSize = 10,
            MaxSize = 26,
            Lifetime = 1.4,
            Size = UDim2.fromOffset(EMBLEM_SIZE.Y * 2, EMBLEM_SIZE.Y * 2),
            Position = UDim2.fromOffset(g.Center.X, g.Center.Y),
            ZIndex = 1
        })
        if not g.Hub then
            children.Emblem = scope:New "Frame" {
                Size = UDim2.fromOffset(EMBLEM_SIZE.X, EMBLEM_SIZE.Y),
                Position = UDim2.fromOffset(g.Center.X, g.Center.Y),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                ZIndex = 4,

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:Lerp(0.6, 1, emblemPop)
                    },
                    scope:New "ImageLabel" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        Image = HEX_IMAGE,
                        ScaleType = Enum.ScaleType.Fit,
                        ZIndex = 4,

                        [Children] = scope:New "UIGradient" {
                            Color = gradient,
                            Rotation = 45
                        }
                    },
                    scope:Icon_26px({
                        Size = UDim2.fromOffset(60, 60),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Icon = info.Icon,
                        ImageGradient = Utils.overlay(gradient),
                        ImageTransparency = scope:Computed(function(use)
                            return if use(treeOff) then 0.5 else 0
                        end),
                        ZIndex = 6
                    }),
                    Off = scope:Computed(function(use, scope: typeof(scope))
                        if not use(treeOff) then
                            return nil
                        end
                        return scope:Icon_26px({
                            Size = UDim2.fromOffset(30, 30),
                            Position = UDim2.new(0.5, 0, 1, -10),
                            AnchorPoint = Vector2.new(0.5, 1),
                            Icon = Images.Icons_26px.Blocked,
                            ImageGradient = Colors.Gradients.Red,
                            ZIndex = 8
                        })
                    end)
                }
            }
        end
        children.Exp = scope:Block({
            Size = UDim2.fromOffset(320, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Position = UDim2.fromOffset(g.Center.X, g.Center.Y - EMBLEM_SIZE.Y / 2 - 6),
            AnchorPoint = Vector2.new(0.5, 1),
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            Padding = UDim.new(0, 0),
            ZIndex = 4,

            [Children] = {
                scope:StyledTextLabel({
                    AutomaticSize = Enum.AutomaticSize.XY,
                    Text = scope:Computed(function(use)
                        return `{use(treeState).Exp}`
                    end),
                    TextSize = 40,
                    FontFace = TITLE_FONT,
                    TextGradient = gradient,
                    StrokeThickness = 2.5,
                    LayoutOrder = 1
                }),
                scope:StyledTextLabel({
                    AutomaticSize = Enum.AutomaticSize.XY,
                    Text = `{info.Name} XP`,
                    TextSize = 20,
                    FontFace = LABEL_FONT,
                    TextColor3 = Colors.White,
                    StrokeThickness = 1.5,
                    LayoutOrder = 2
                })
            }
        })

        return scope:New "Frame" {
            Size = UDim2.fromOffset(g.Width, g.Height),
            Position = scope:Computed(function(use)
                const at = use(shownPan)
                return UDim2.fromOffset(at.X, at.Y)
            end),
            BackgroundTransparency = 1,

            [Children] = {
                scope:New "UIScale" {
                    Scale = zoomSpring
                },
                children
            }
        }
    end)

    -- Selected node: slides in on the right like the research lab's selected upgrade
    const panel = scope:Computed(function(use, scope: typeof(scope))
        const nodeId = use(selectedNode)
        const shownTree = use(geometry).Tree
        if not nodeId or not shownTree.Nodes[nodeId] then
            return nil
        end
        const info = ModeInfo(shownTree)
        const intro = scope:Intro(12)
        return scope:BlackBlock({
            Size = UDim2.fromOffset(0, 0),
            AutomaticSize = Enum.AutomaticSize.XY,
            Position = scope:Computed(function(use)
                const right = use(insetRight).Offset
                return UDim2.new(1, -right + 48 * (1 - use(intro)), 0.5, -(FOOTER_HEIGHT - HEADER_HEIGHT) / 2)
            end),
            AnchorPoint = Vector2.new(1, 0.5),
            Padding = UDim.new(0, 12),
            ZIndex = 60,

            Content = {
                scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 12),
                    PaddingRight = UDim.new(0, 12),
                    PaddingTop = UDim.new(0, 12),
                    PaddingBottom = UDim.new(0, 12)
                },
                Details = scope:NodeDetails({
                    Tree = shownTree,
                    TreeState = treeState,
                    NodeId = nodeId,
                    ModeName = info.Name,
                    Gradient = info.Gradient,
                    OnPurchase = function(purchased: string)
                        props.OnPurchase(shownTree.Id, purchased)
                    end,
                    OnToggleNode = function(toggled: string, disabled: boolean)
                        props.OnSetNodeDisabled(shownTree.Id, toggled, disabled)
                    end
                })
            }
        })
    end)

    -- Mode rail: each tree's emblem, linked like nodes, hanging from the header's helm.
    -- The link line grows down alongside the tree's intro, at an even pace so the last
    -- emblems don't trail behind, and each emblem pops in as it's reached
    const railRows: { [string]: any } = {}
    const railCount = #trees
    const rowHeight = RAIL_HEX.Y
    const railHeight = railCount * rowHeight + (railCount - 1) * RAIL_ROW_GAP
    const linkTop = RAIL_TOP_GAP + 40
    const linkLength = railHeight - rowHeight / 2 + linkTop
    const linkIntro = scope:TweenIntro(TweenInfo.new(RAIL_INTRO_TIME, Enum.EasingStyle.Linear), INTRO_DELAY)
    for index, railTree in trees do
        const info = ModeInfo(railTree)
        const isSelected = scope:Computed(function(use)
            return use(selectedTree) == railTree.Id
        end)
        const railState = scope:Computed(function(use)
            return use(props.TreeStates)[railTree.Id]
        end)
        const affordable = scope:Computed(function(use)
            return TreeLayout.canAffordAny(railTree, use(railState))
        end)
        const isOff = scope:Computed(function(use)
            return use(railState).Disabled
        end)
        const row = scope:Value(nil :: GuiButton?)
        const rowStates = scope:ButtonStates(row)
        const art = scope:Value(nil :: ImageLabel?)
        const burstParent = scope:Value(nil :: Frame?)
        -- Same shine and burst the Tower of God mode buttons play when picked
        scope:Observer(isSelected):onChange(function()
            if not peek(isSelected) then
                return
            end
            scope:ShineSwipe({
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Image = SHINE_IMAGE,
                ScaleType = Enum.ScaleType.Fit,
                Gradient = info.Gradient,
                Lifetime = 1,
                Rotation = 45,
                Parent = peek(art)
            })
            scope:DirectionalBurst({
                Size = UDim2.fromScale(1.4, 1),
                Gradient = info.Gradient,
                Count = 6,
                Lifetime = 1.5,
                Direction = Vector2.xAxis,
                Parent = peek(burstParent)
            })
        end)
        const rowY = (index - 1) * (rowHeight + RAIL_ROW_GAP)
        const reachedAt = (rowY + rowHeight / 2 + linkTop) / linkLength - 0.03
        const reached = scope:Value(false)
        scope:Observer(linkIntro):onBind(function()
            if not peek(reached) and peek(linkIntro) >= reachedAt then
                reached:set(true)
            end
        end)
        const rowIntro = scope:Spring(
            scope:Computed(function(use)
                return if use(reached) then 1 else 0
            end),
            22,
            0.55
        )
        const shown = scope:Computed(function(use)
            return math.clamp(use(rowIntro), 0, 1)
        end)
        railRows[railTree.Id] = row:set(scope:ButtonBase({
            Size = UDim2.new(1, 0, 0, rowHeight),
            Position = UDim2.fromOffset(0, rowY),
            DisableScaling = true,
            ZIndex = 2,

            [OnEvent("Activated")] = function()
                selectedTree:set(railTree.Id)
            end,

            [Children] = {
                Burst = burstParent:set(scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    ZIndex = 0
                }),
                -- Centred so the pop and hover scale it in place on the line
                Hex = scope:New "Frame" {
                    Size = UDim2.fromOffset(RAIL_HEX.X, RAIL_HEX.Y),
                    Position = UDim2.fromOffset(RAIL_HEX.X / 2, RAIL_HEX.Y / 2),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 1,

                    [Children] = {
                        scope:New "UIScale" {
                            Scale = scope:Computed(function(use)
                                return (1 + 0.08 * use(rowStates.Spring)) * math.max(use(rowIntro), 0)
                            end)
                        },
                        Glow = scope:SoftGlow({
                            Size = UDim2.fromScale(2.2, 2.2),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            ImageGradient = info.Gradient,
                            ImageTransparency = scope:Computed(function(use)
                                return if use(isSelected) then 0.55 else 1
                            end),
                            ZIndex = -3
                        }),
                        Selected = scope:Computed(function(use, scope: typeof(scope))
                            if not (use(isSelected) or use(rowStates.Hovering)) then
                                return nil
                            end
                            return scope:New "ImageLabel" {
                                Size = UDim2.new(1, 4, 1, 4),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = 1,
                                Image = HEX_SELECTED_IMAGE,
                                ZIndex = -1
                            }
                        end),
                        Art = art:set(scope:New "ImageLabel" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 1,
                            Image = HEX_IMAGE,
                            ScaleType = Enum.ScaleType.Fit,

                            [Children] = scope:New "UIGradient" {
                                Color = scope:Computed(function(use)
                                    return if use(isSelected) then info.Gradient else dimGradient(info.Gradient)
                                end),
                                Rotation = 45
                            }
                        }),
                        Notification = scope:Computed(function(use, scope: typeof(scope))
                            if not use(affordable) then
                                return nil
                            end
                            return scope:NotificationIcon({
                                Size = UDim2.fromOffset(26, 26),
                                IconPosition = Vector2.new(0.82, 0.12),
                                ZIndex = 30
                            })
                        end),
                        Icon = scope:Icon_26px({
                            Size = UDim2.fromOffset(38, 38),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Icon = info.Icon,
                            ImageTransparency = scope:Computed(function(use)
                                return if use(isOff) then 0.5 elseif use(isSelected) then 0 else 0.35
                            end),
                            ZIndex = 10
                        }),
                        Off = scope:Computed(function(use, scope: typeof(scope))
                            if not use(isOff) then
                                return nil
                            end
                            return scope:Icon_26px({
                                Size = UDim2.fromOffset(22, 22),
                                Position = UDim2.new(0.5, 0, 1, -4),
                                AnchorPoint = Vector2.new(0.5, 1),
                                Icon = Images.Icons_26px.Blocked,
                                ImageGradient = Colors.Gradients.Red,
                                ZIndex = 20
                            })
                        end)
                    }
                },
                -- Names fade out from behind their emblem
                Labels = scope:Block({
                    Size = UDim2.new(1, -(RAIL_HEX.X + 14), 1, 0),
                    Position = scope:Computed(function(use)
                        return UDim2.fromOffset(RAIL_HEX.X + 14 - 10 * (1 - use(shown)), 0)
                    end),
                    AutomaticSize = Enum.AutomaticSize.None,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 0),

                    [Children] = {
                        scope:StyledTextLabel({
                            Size = UDim2.new(1, 0, 0, 28),
                            AutomaticSize = Enum.AutomaticSize.None,
                            Text = info.Name,
                            TextSize = 28,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextGradient = scope:Computed(function(use)
                                return if use(isSelected) then info.Gradient else Colors.Gradients.Grey
                            end),
                            GradientRotation = 90,
                            TextTransparency = scope:Computed(function(use)
                                return 1 - use(shown)
                            end),
                            StrokeTransparency = scope:Computed(function(use)
                                return 1 - use(shown)
                            end),
                            LayoutOrder = 1
                        }),
                        scope:StyledTextLabel({
                            Size = UDim2.new(1, 0, 0, 22),
                            AutomaticSize = Enum.AutomaticSize.None,
                            Text = scope:Computed(function(use)
                                return `{use(railState).Exp} XP`
                            end),
                            TextSize = 22,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextTransparency = scope:Computed(function(use)
                                return 1 - (if use(isSelected) then 1 else 0.6) * use(shown)
                            end),
                            StrokeTransparency = scope:Computed(function(use)
                                return 1 - use(shown)
                            end),
                            FontFace = XP_FONT,
                            LayoutOrder = 2
                        })
                    }
                })
            }
        }))
    end

    return {
        Tree = scope:New "Frame" {
            Name = "SkillTree",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            ZIndex = -50,

            [OnEvent("InputBegan")] = onDragBegan,
            [OnEvent("TouchPinch")] = onPinch,
            [OnEvent("InputChanged")] = function(input: InputObject)
                if input.UserInputType == Enum.UserInputType.MouseWheel then
                    setZoom(peek(zoom) + input.Position.Z * 0.1)
                end
            end,

            [Children] = {
                Canvas = canvas,
                Dim = scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Colors.Black,
                    BackgroundTransparency = scope:Computed(function(use)
                        return if use(treeOff) then 0.4 else 1
                    end),
                    ZIndex = 40
                }
            }
        },
        -- A soft shade from the left edge so the rail reads over the tree, without a
        -- panel
        Shade = scope:New "Frame" {
            Name = "RailShade",
            Size = UDim2.new(0, RAIL_WHEEL_X + RAIL_WIDTH + 200, 1, 0),
            BackgroundColor3 = Colors.Black,
            BackgroundTransparency = 0.1,
            BorderSizePixel = 0,
            ZIndex = -45,

            [Children] = scope:New "UIGradient" {
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0),
                    NumberSequenceKeypoint.new(0.6, 0.08),
                    NumberSequenceKeypoint.new(1, 1)
                })
            }
        },
        Fade = scope:New "Frame" {
            Name = "TreeFade",
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Colors.Black,
            BackgroundTransparency = 0.2,
            ZIndex = -40,

            [Children] = scope:New "UIGradient" {
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0.35),
                    NumberSequenceKeypoint.new(0.18, 1),
                    NumberSequenceKeypoint.new(1, 1)
                }),
                Rotation = 90
            }
        },
        Rail = scope:New "Frame" {
            Name = "TreeRail",
            Size = UDim2.fromOffset(RAIL_WIDTH, railHeight),
            Position = scope:Computed(function(use)
                return UDim2.fromOffset(
                    use(insetLeft).Offset + RAIL_WHEEL_X - RAIL_HEX.X / 2,
                    use(area).Low.Y + RAIL_TOP_GAP
                )
            end),
            BackgroundTransparency = 1,
            ZIndex = 20,

            [Children] = {
                Link = scope:New "Frame" {
                    Size = scope:Computed(function(use)
                        return UDim2.fromOffset(6, linkLength * use(linkIntro))
                    end),
                    Position = UDim2.fromOffset(RAIL_HEX.X / 2, -linkTop),
                    AnchorPoint = Vector2.new(0.5, 0),
                    BackgroundColor3 = Color3.fromRGB(40, 40, 40),
                    BorderSizePixel = 0,
                    ZIndex = 1
                },
                Rows = railRows
            }
        },
        Panel = panel
    }
end
