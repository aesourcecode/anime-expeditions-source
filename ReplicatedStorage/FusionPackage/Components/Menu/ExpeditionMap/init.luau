-- Expedition map (DEV-165): the host picks one connected stage per column to build their
-- route, then the stages are played in order. Reads PlayerData.ExpeditionRun and the
-- rules in Information.Expeditions.Runs. The Skill Trees tab spends each mode's
-- expedition XP from PlayerData.SkillTreeData.
local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions) :: ActionsApi
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
const OptionalChildren = require("@self/OptionalChildren")
const SkillTreeInfo = require("@game/ReplicatedStorage/Shared/Information/SkillTrees")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local Out = Fusion.Out
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    ButtonBase = require(Package.Components.Base.Button),
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    ScreenFooter = require(Package.Components.Base.ScreenFooter),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    PrimaryButton = require("@game/ReplicatedStorage/FusionPackage/Components/Base/PrimaryButton"),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    MapIsland = require(Package.Components.Decals.MapIsland),
    SoftGlow = require(Package.Components.Decals.SoftGlow),
    Noise = require(Package.Components.Patterns.Noise),
    ScreenRays = require(Package.Components.Decals.ScreenRays),
    DirectionalSpecks = require("@game/ReplicatedStorage/FusionPackage/Components/Effects/DirectionalSpecks"),
    SkillTrees = require("@self/SkillTrees"),
    NodeMapBackground = require(Package.Components.Gamemodes.Expedition.NodeMapMenu.NodeMapBackground),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    MapProcessor = require(Package.Components.Processors.Map)
}

type RunNode = {
    Node: string,
    X: number,
    Y: number,
    Targets: { { X: number, Y: number } },
    Stage: { [string]: any }
}
type RunMap = { Rows: { { RunNode } } }
type Run = {
    Map: RunMap,
    Status: string,
    Path: { number }?,
    Stage: number?
}
type Path = { number }
type StageInfo = {
    Name: string?,
    Icon: string?,
    Gradient: ColorSequence?
}
type RunsApi = {
    GetStageInfo: (RunsApi, node: string) -> StageInfo?,
    IsSelectable: (RunsApi, RunMap?, path: Path, row: number, index: number) -> boolean
}
type ActionsApi = {
    ExpeditionRun_Abandon: () -> (),
    ExpeditionRun_ConfirmPath: (path: Path) -> (),
    ExpeditionRun_Create: () -> (),
    ExpeditionRun_OpenPortal: () -> (),
    SkillTree_PurchaseNode: (treeId: string, nodeId: string) -> (),
    SkillTree_SetNodeDisabled: (treeId: string, nodeId: string, disabled: boolean) -> (),
    SkillTree_SetTreeDisabled: (treeId: string, disabled: boolean) -> ()
}
type Page = "Route" | "Skill Trees"
export type Properties = {
    Run: Fusion.UsedAs<Run?>?,
    SkillTreeData: Fusion.UsedAs<{ [string]: SkillTreeInfo.SavedTree }?>?,
    Page: Page?,
    SkillTree: string?,
    SkillTreeNode: string?,
    Animated: boolean?,
    OnClose: (() -> ())?,
    OnConfirm: ((path: { number }) -> ())?,
    OnOpenPortal: (() -> ())?,
    OnAbandon: (() -> ())?,
    OnPurchaseNode: ((treeId: string, nodeId: string) -> ())?,
    OnSetNodeDisabled: ((treeId: string, nodeId: string, disabled: boolean) -> ())?,
    OnSetTreeDisabled: ((treeId: string, disabled: boolean) -> ())?,
    [any]: any
}

local Parameters = {
    CanvasSize = Vector2.new(1520, 680),
    NodeCenterY = 344,
    NodeSpacing = 160,
    NodeSize = Vector2.new(220, 176),
    IslandSize = 128,
    MapPaddingTop = 24,
    SlotSize = 64,
    LinkSize = Vector2.new(22, 4),
    ActionSize = UDim2.fromOffset(320, 64),
    TabSize = UDim2.fromOffset(220, 56),
    HeaderTitleWidth = 400,
    Card = {
        Height = 36,
        IconSize = 22,
        ValueTextSize = 24,
        WordTextSize = 20,
        Gap = 6,
        PaddingX = 10,
        CornerRadius = UDim.new(0, 8)
    }
}

local Runs = Dependencies.Information.Expeditions.Runs :: RunsApi

local function getNodeCenter(row: number, index: number, rowCount: number, stageCount: number): Vector2
    local x = (row - 1) / math.max(rowCount - 1, 1) * Parameters.CanvasSize.X
    local y = Parameters.NodeCenterY + (index - (stageCount + 1) / 2) * Parameters.NodeSpacing
    return Vector2.new(x, y)
end

local function darken(gradient: ColorSequence, alpha: number): ColorSequence
    local keypoints = {}
    for _, keypoint in gradient.Keypoints do
        table.insert(keypoints, ColorSequenceKeypoint.new(keypoint.Time, keypoint.Value:Lerp(Color3.new(), alpha)))
    end
    return ColorSequence.new(keypoints)
end

const function shade(color: Color3, amount: number): Color3
    return color:Lerp(Color3.new(), amount)
end

local function getStageInfo(node: RunNode): { Name: string, Icon: string, Gradient: ColorSequence }
    local info = Runs:GetStageInfo(node.Node) or {}
    return {
        Name = info.Name or node.Node,
        Icon = info.Icon or "",
        Gradient = info.Gradient or Colors.Gradients.Grey
    }
end

-- Portal stages have no map; they show the portal item's art and name
local function getPortalAsset(node: RunNode): { [string]: any }?
    local portalAsset = node.Stage and node.Stage.PortalAsset
    return portalAsset and Dependencies.Information:GetAsset(portalAsset)
end

local function getPortalName(portalInfo: { [string]: any }): string
    local name = portalInfo.DisplayName or portalInfo.Asset or ""
    return (string.gsub(name, " Portal$", ""))
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local run = props.Run or scope:KeyOf(Dependencies.PlayerData, "ExpeditionRun")
    local map = scope:KeyOf(run, "Map")
    local rows = scope:Computed(function(use)
        local runMap = use(map)
        return runMap and runMap.Rows or {}
    end)
    local status = scope:KeyOf(run, "Status")
    local runPath = scope:KeyOf(run, "Path")
    local runStage = scope:KeyOf(run, "Stage")
    local isActive = scope:IsEqual(status, "Active")
    local selectedPath = scope:Value({})
    local path = scope:Computed(function(use)
        if use(isActive) then
            return use(runPath) or {}
        end
        return use(selectedPath)
    end)
    local rowCount = scope:Length(rows)
    local chosenCount = scope:Length(path)
    local isComplete = scope:Computed(function(use)
        local count = use(rowCount)
        return count > 0 and use(chosenCount) >= count
    end)
    local currentRow = scope:Computed(function(use)
        if use(isActive) then
            return use(runStage) or 1
        end
        return math.min(use(chosenCount) + 1, use(rowCount))
    end)

    -- A new map clears the old selection
    table.insert(
        scope,
        scope:Observer(map):onChange(function()
            selectedPath:set({})
        end)
    )

    -- Opening the map without a run starts one
    if not props.Run and not peek(run) then
        Actions.ExpeditionRun_Create()
    end

    -- Styling
    local gradient = Constants.GamemodeGradients.Expedition
    local deviceScale = scope:DeviceScale()
    local mapSize = scope:Value(Vector2.zero)
    local canvasScale = scope:Computed(function(use)
        local scale = use(deviceScale)
        local size = use(mapSize) / scale
        local height = size.Y - Parameters.MapPaddingTop
        if size.X <= 0 or height <= 0 then
            return 1
        end
        return math.min(1, size.X / Parameters.CanvasSize.X, height / Parameters.CanvasSize.Y)
    end)
    local osClock = scope:OsClock()
    local pulse = scope:Computed(function(use)
        return (math.sin(use(osClock) * 3) + 1) / 2
    end)
    local animated = props.Animated ~= false
    local intro = if animated then scope:Intro(8) else scope:Value(1)

    -- Skill Trees tab
    const page = scope:Value(props.Page or "Route")
    const onTrees = scope:IsEqual(page, "Skill Trees")
    const trees: { SkillTreeInfo.Tree } = {}
    for _, treeId in SkillTreeInfo.getTreeIds() do
        table.insert(trees, SkillTreeInfo.Trees[treeId])
    end
    const selectedTree = scope:Value(props.SkillTree or trees[1].Id)
    const skillTreeData = props.SkillTreeData or scope:KeyOf(Dependencies.PlayerData, "SkillTreeData")
    const treeStates = scope:Computed(function(use)
        const data = use(skillTreeData) or {}
        const states: { [string]: SkillTreeInfo.TreeState } = {}
        for _, tree in trees do
            states[tree.Id] = SkillTreeInfo.Rules.getTreeState(data[tree.Id])
        end
        return states
    end)
    const selectedTreeOff = scope:Computed(function(use)
        const state = use(treeStates)[use(selectedTree)]
        return state ~= nil and state.Disabled
    end)

    -- The header and background take the selected tree's colours, blending between modes
    const treeGradient = scope:Computed(function(use)
        const treeId = use(selectedTree)
        for _, tree in trees do
            if tree.Id == treeId then
                const info = Runs:GetStageInfo(tree.Gamemode)
                return info and info.Gradient or Colors.Gradients.Grey
            end
        end
        return Colors.Gradients.Grey
    end)
    const themeStart = scope:Spring(
        scope:Computed(function(use)
            return use(treeGradient).Keypoints[1].Value
        end),
        18,
        1
    )
    const themeEnd = scope:Spring(
        scope:Computed(function(use)
            const keypoints = use(treeGradient).Keypoints
            return keypoints[#keypoints].Value
        end),
        18,
        1
    )
    const themeGradient = scope:Computed(function(use)
        return ColorSequence.new(use(themeStart), use(themeEnd))
    end)
    const headerGradient = scope:Computed(function(use)
        return if use(onTrees) then use(themeGradient) else gradient
    end)
    const shellEnd = gradient.Keypoints[#gradient.Keypoints].Value
    const backgroundEnd = scope:Computed(function(use)
        return if use(onTrees) then use(themeEnd) else shellEnd
    end)
    const cloudGradient = scope:Computed(function(use)
        if not use(onTrees) then
            return darken(gradient, 0.72)
        end
        return ColorSequence.new(shade(use(themeStart), 0.72), shade(use(themeEnd), 0.72))
    end)

    const skillTrees = scope:Computed(function(use, scope: typeof(scope))
        if not use(onTrees) then
            return nil
        end
        return scope:SkillTrees({
            Trees = trees,
            SelectedTree = selectedTree,
            TreeStates = treeStates,
            SelectedNode = props.SkillTreeNode,
            OnPurchase = props.OnPurchaseNode or Actions.SkillTree_PurchaseNode,
            OnSetNodeDisabled = props.OnSetNodeDisabled or Actions.SkillTree_SetNodeDisabled
        })
    end)
    const function treeLayer(name: string)
        return scope:Computed(function(use)
            const layers = use(skillTrees)
            return layers and layers[name]
        end)
    end

    -- Functions
    local function onStageActivated(row: number, index: number)
        if peek(isActive) then
            return
        end

        local currentPath = table.clone(peek(selectedPath))
        if currentPath[row] == index then
            selectedPath:set(table.move(currentPath, 1, row - 1, 1, {}))
            return
        end
        if row ~= #currentPath + 1 or not Runs:IsSelectable(peek(map), currentPath, row, index) then
            return
        end

        table.insert(currentPath, index)
        selectedPath:set(currentPath)
    end

    local function onConfirm()
        if not peek(isComplete) then
            return
        end

        local chosenPath = table.clone(peek(selectedPath))
        if props.OnConfirm then
            props.OnConfirm(chosenPath)
        else
            Actions.ExpeditionRun_ConfirmPath(chosenPath)
        end
    end

    local function onOpenPortal()
        if props.OnOpenPortal then
            props.OnOpenPortal()
        else
            Actions.ExpeditionRun_OpenPortal()
        end
    end

    local function onAbandon()
        scope:ConfirmationPrompt({
            Title = "Abandon Expedition",
            Icon = Images.Icons_26px.Exit,
            Text = "Are you sure you want to abandon this expedition?",
            SubText = "Your route and stage progress will be lost.",

            DeclineText = "Abandon",
            OnDecline = function()
                if props.OnAbandon then
                    props.OnAbandon()
                else
                    Actions.ExpeditionRun_Abandon()
                end
            end,
            OnCancel = function() end
        })
    end

    local function renderConnection(
        scope: typeof(scope),
        origin: Vector2,
        target: Vector2,
        connectionState: Fusion.UsedAs<string>
    )
        local delta = target - origin

        return scope:New "Frame" {
            Size = scope:Switch(connectionState)({
                Default = UDim2.fromOffset(delta.Magnitude, 4),
                Path = UDim2.fromOffset(delta.Magnitude, 8)
            }),
            Position = UDim2.fromOffset((origin.X + target.X) / 2, (origin.Y + target.Y) / 2),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Rotation = math.deg(math.atan2(delta.Y, delta.X)),
            BackgroundColor3 = scope:Switch(connectionState)({
                Default = Colors.Black,
                Option = Colors.White,
                Path = Colors.White
            }),
            BackgroundTransparency = scope:Computed(function(use)
                local state = use(connectionState)
                if state == "Path" then
                    return 0
                elseif state == "Option" then
                    return 0.75 - use(pulse) * 0.3
                end
                return 0.5
            end),
            BorderSizePixel = 0,
            ZIndex = scope:Switch(connectionState)({
                Default = 1,
                Option = 2,
                Path = 3
            }),

            [Children] = scope:Computed(OptionalChildren.connectionDecorations(connectionState, gradient))
        }
    end

    -- Island art with a black outline, or the portal item's art for portal stages
    local function renderStageArt(
        scope: typeof(scope),
        node: RunNode,
        mapStates: any,
        size: UDim2,
        imageColor: Fusion.UsedAs<Color3>
    )
        local portalInfo = getPortalAsset(node)
        if portalInfo then
            return scope:Image({
                Size = size,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Image = portalInfo.Icon or "",
                ImageColor3 = imageColor,
                ScaleType = Enum.ScaleType.Fit
            })
        end

        return scope:MapIsland({
            Size = size,
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            MapStates = mapStates,
            ImageColor3 = Colors.Black,
            ScaleType = Enum.ScaleType.Fit,

            [Children] = scope:MapIsland({
                Size = UDim2.new(1, -6, 1, -6),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                MapStates = mapStates,
                ImageColor3 = imageColor,
                ScaleType = Enum.ScaleType.Fit
            })
        })
    end

    -- Same construction as the frozen unit card (Base.Bar.FrozenUnitBillboard /
    -- Game.AttackWarning)
    local function renderCard(
        scope: typeof(scope),
        toneColor: Fusion.UsedAs<Color3>,
        toneTransparency: Fusion.UsedAs<number>,
        content: { [any]: any }
    )
        local style = Parameters.Card

        return scope:ThemedBlock({
            Size = UDim2.fromOffset(0, style.Height),
            AutomaticSize = Enum.AutomaticSize.X,
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, style.Gap),
            Theme = "Black",
            CornerRadius = style.CornerRadius,
            BackgroundTransparency = 0.18,
            StrokeTransparency = 0.3,
            Interactable = false,

            Styling = scope:Stroke({
                Thickness = 2,
                Inset = 1,
                CornerRadius = style.CornerRadius,
                Color = toneColor,
                Transparency = toneTransparency,
                ZIndex = -90
            }),
            Content = {
                scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, style.PaddingX),
                    PaddingRight = UDim.new(0, style.PaddingX)
                },
                content
            }
        })
    end

    local function renderLabel(
        scope: typeof(scope),
        stageInfo: any,
        stageName: Fusion.UsedAs<string>,
        stageState: Fusion.UsedAs<string>
    )
        local isLocked = scope:IsEqual(stageState, "Locked")
        local stateGradient = scope:Computed(function(use)
            return if use(isLocked) then Colors.Gradients.Grey else stageInfo.Gradient
        end)
        local style = Parameters.Card

        return scope:Block({
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            LayoutOrder = 10,
            ZIndex = 5,

            [Children] = {
                scope:New "UIPadding" {
                    PaddingTop = UDim.new(0, 6)
                },
                Card = renderCard(
                    scope,
                    scope:Computed(function(use)
                        return if use(isLocked) then Colors.Gray else stageInfo.Gradient.Keypoints[1].Value
                    end),
                    scope:Computed(function(use)
                        local state = use(stageState)
                        if state == "Available" then
                            return 0.7 - use(pulse) * 0.15
                        elseif state == "Cleared" then
                            return 0.75
                        end
                        return if state == "Locked" then 0.85 else 0.55
                    end),
                    {
                        Icon = scope:Icon_26px({
                            Size = UDim2.fromOffset(style.IconSize, style.IconSize),
                            Icon = stageInfo.Icon,
                            ImageGradient = stateGradient,
                            ImageTransparency = scope:Computed(function(use)
                                return if use(isLocked) then 0.3 else 0
                            end)
                        }),
                        Mode = scope:StyledTextLabel({
                            Size = UDim2.fromOffset(0, style.ValueTextSize),
                            AutomaticSize = Enum.AutomaticSize.X,
                            Text = stageInfo.Name,
                            TextSize = style.ValueTextSize,
                            TextGradient = stateGradient,
                            GradientRotation = 90,
                            TextTransparency = scope:Computed(function(use)
                                return if use(isLocked) then 0.3 else 0
                            end),
                            LayoutOrder = 10
                        }),
                        MapName = scope:Computed(OptionalChildren.mapName(isLocked, stageName, style.WordTextSize))
                    }
                )
            }
        })
    end

    local function renderStage(scope: typeof(scope), row: number, index: number, node: RunNode, center: Vector2)
        local stageInfo = getStageInfo(node)
        local portalInfo = getPortalAsset(node)
        local mapStates = scope:MapProcessor({
            MapName = node.Stage.MapName,
            Gamemode = node.Stage.Gamemode
        })
        local stageName = if portalInfo then getPortalName(portalInfo) else mapStates.DisplayName

        local stageState = scope:Computed(function(use)
            local currentPath = use(path)
            local isPicked = currentPath[row] == index
            if use(isActive) then
                if not isPicked then
                    return "Locked"
                end
                local stage = use(runStage) or 1
                return if row < stage then "Cleared" elseif row == stage then "Current" else "Planned"
            end

            if isPicked then
                return "Chosen"
            end
            if row == #currentPath + 1 and Runs:IsSelectable(use(map), currentPath, row, index) then
                return "Available"
            end
            return "Locked"
        end)
        local isLocked = scope:IsEqual(stageState, "Locked")
        local isFocus = scope:Computed(function(use)
            local state = use(stageState)
            return state == "Current" or (state == "Chosen" and #use(path) == row)
        end)

        local button = scope:Value(nil :: TextButton?)
        local buttonStates = scope:ButtonStates(button)
        local bob = scope:Computed(function(use)
            local state = use(stageState)
            if not animated or (state ~= "Available" and state ~= "Current") then
                return 0
            end
            return math.sin(use(osClock) * 2.5 + index) * 4
        end)
        local stageIntro = if animated then scope:Intro(10) else scope:Value(1)

        return scope:StyledBlock({
            Size = UDim2.fromOffset(Parameters.NodeSize.X, Parameters.NodeSize.Y),
            Position = UDim2.fromOffset(center.X, center.Y - Parameters.IslandSize / 2),
            AnchorPoint = Vector2.new(0.5, 0),
            AutomaticSize = Enum.AutomaticSize.None,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Top,
            Padding = UDim.new(0, -14),
            ZIndex = 10,

            Styling = {
                Input = button:set(scope:ButtonBase({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    DisableScaling = true,
                    Interactable = scope:Computed(function(use)
                        return not use(isActive) and not use(isLocked)
                    end),
                    ZIndex = -10,

                    [OnEvent("Activated")] = function()
                        onStageActivated(row, index)
                    end
                }))
            },
            Content = {
                Island = scope:New "Frame" {
                    Size = UDim2.fromOffset(Parameters.IslandSize, Parameters.IslandSize),
                    BackgroundTransparency = 1,

                    [Children] = {
                        Glow = scope:Computed(OptionalChildren.stageGlow(stageState, isFocus, stageInfo.Gradient)),
                        Art = scope:New "Frame" {
                            Size = scope:Lerp(UDim2.new(), UDim2.fromScale(1, 1), stageIntro),
                            Position = scope:Computed(function(use)
                                return UDim2.new(0.5, 0, 0.5, use(bob) - use(buttonStates.Spring) * 4)
                            end),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundTransparency = 1,

                            [Children] = {
                                scope:New "UIScale" {
                                    Scale = scope:Lerp(1, 1.08, buttonStates.Spring)
                                },
                                renderStageArt(
                                    scope,
                                    node,
                                    mapStates,
                                    UDim2.fromScale(1, 1),
                                    scope:Computed(function(use)
                                        local state = use(stageState)
                                        if state == "Locked" then
                                            return Color3.fromRGB(85, 85, 85)
                                        end
                                        return if state == "Cleared"
                                            then Color3.fromRGB(170, 170, 170)
                                            else Colors.White
                                    end)
                                )
                            }
                        }
                    }
                },
                Label = renderLabel(scope, stageInfo, stageName, stageState)
            }
        })
    end

    local function renderRouteSlot(scope: typeof(scope), row: number)
        local node = scope:Computed(function(use)
            local index = use(path)[row]
            local rowNodes = use(rows)[row]
            return if index and rowNodes then rowNodes[index] else nil
        end)
        local isFocus = scope:Computed(function(use)
            return use(currentRow) == row and not (use(isComplete) and not use(isActive))
        end)
        local isCleared = scope:Computed(function(use)
            return use(isActive) and row < (use(runStage) or 1)
        end)
        local cornerRadius = UDim.new(0, 8)

        return scope:ThemedBlock({
            Size = UDim2.fromOffset(Parameters.SlotSize, Parameters.SlotSize),
            AutomaticSize = Enum.AutomaticSize.None,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Theme = "Black",
            CornerRadius = cornerRadius,
            BackgroundTransparency = 0.18,
            StrokeTransparency = 0.3,
            Interactable = false,
            LayoutOrder = row * 2,

            Styling = scope:Stroke({
                Thickness = 2,
                Inset = 1,
                CornerRadius = cornerRadius,
                Color = scope:Computed(function(use)
                    return if use(node) or use(isFocus) then gradient.Keypoints[1].Value else Colors.Gray
                end),
                Transparency = scope:Computed(function(use)
                    if use(isFocus) then
                        return 0.65 - use(pulse) * 0.35
                    end
                    return if use(node) then 0.45 else 0.8
                end),
                ZIndex = -90
            }),
            Content = scope:Computed(function(use, scope: typeof(scope))
                local node = use(node)
                if not node then
                    return scope:StyledTextLabel({
                        Size = UDim2.fromOffset(0, 24),
                        AutomaticSize = Enum.AutomaticSize.X,
                        Text = tostring(row),
                        TextSize = 24,
                        TextTransparency = if use(isFocus) then 0 else 0.55
                    })
                end

                local mapStates = scope:MapProcessor({
                    MapName = node.Stage.MapName,
                    Gamemode = node.Stage.Gamemode
                })

                return renderStageArt(
                    scope,
                    node,
                    mapStates,
                    UDim2.fromOffset(Parameters.SlotSize + 4, Parameters.SlotSize + 4),
                    scope:Computed(function(use)
                        return if use(isCleared) then Color3.fromRGB(150, 150, 150) else Colors.White
                    end)
                )
            end)
        })
    end

    local function renderRouteLink(scope: typeof(scope), row: number)
        local isWalked = scope:Computed(function(use)
            if use(isActive) then
                return row < (use(runStage) or 1)
            end
            return use(chosenCount) > row
        end)

        return scope:New "Frame" {
            Size = UDim2.fromOffset(Parameters.LinkSize.X, Parameters.LinkSize.Y),
            BackgroundColor3 = Colors.White,
            BackgroundTransparency = scope:Computed(function(use)
                return if use(isWalked) then 0 else 0.8
            end),
            LayoutOrder = row * 2 + 1,

            [Children] = {
                scope:New "UICorner" {
                    CornerRadius = UDim.new(1, 0)
                },
                scope:New "UIGradient" {
                    Color = scope:Computed(function(use)
                        return if use(isWalked) then gradient else Colors.Gradients.White
                    end),
                    Rotation = 90
                }
            }
        }
    end

    local function onToggleTree()
        const treeId = peek(selectedTree)
        const disabled = not peek(selectedTreeOff)
        if props.OnSetTreeDisabled then
            props.OnSetTreeDisabled(treeId, disabled)
        else
            Actions.SkillTree_SetTreeDisabled(treeId, disabled)
        end
    end

    local function renderTab(scope: typeof(scope), name: Page, icon: string, order: number)
        const selected = scope:IsEqual(page, name)

        return scope:PrimaryButton({
            Size = Parameters.TabSize,
            Position = UDim2.new(),
            AnchorPoint = Vector2.zero,
            Text = name,
            TextSize = 22,
            Icon = icon,
            Alignment = "Center",
            Gradient = scope:Computed(function(use)
                if not use(selected) then
                    return Colors.Gradients.DarkGrey
                end
                return if name == "Route" then gradient else use(themeGradient)
            end),
            Outlined = selected,
            LayoutOrder = order,

            [OnEvent("Activated")] = function()
                page:set(name)
            end
        })
    end

    local footerActions = scope:Computed(function(use)
        local actions = {
            Back = {
                Text = "Back",
                ContentType = "LeftContent",

                [OnEvent("Activated")] = function()
                    if props.OnClose then
                        props.OnClose()
                    end
                end
            }
        }

        if use(onTrees) then
            const off = use(selectedTreeOff)
            actions.Tree = {
                Size = Parameters.ActionSize,
                Text = if off then "Turn Tree On" else "Turn Tree Off",
                Icon = if off then Images.Icons_26px.Check else Images.Icons_26px.Blocked,
                Gradient = if off then Colors.Gradients.Green else Colors.Gradients.Red,
                ContentType = "RightContent",

                [OnEvent("Activated")] = onToggleTree
            }
        elseif use(isActive) then
            actions.Abandon = {
                Text = "Abandon",
                Gradient = Colors.Gradients.Red,
                ContentType = "LeftContent",
                LayoutOrder = 10,

                [OnEvent("Activated")] = onAbandon
            }
            actions.OpenPortal = {
                Size = Parameters.ActionSize,
                Text = "Open Portal",
                Gradient = gradient,
                ContentType = "RightContent",

                [OnEvent("Activated")] = onOpenPortal
            }
        elseif use(status) == "Selecting" then
            local remaining = use(rowCount) - use(chosenCount)
            local isReady = remaining <= 0

            actions.Begin = {
                Size = Parameters.ActionSize,
                Text = if isReady
                    then "Begin Expedition"
                    elseif remaining == 1 then "1 Stage Left"
                    else `{remaining} Stages Left`,
                Gradient = if isReady then gradient else Colors.Gradients.DarkGrey,
                TextTransparency = if isReady then 0 else 0.4,
                ContentType = "RightContent",

                [OnEvent("Activated")] = onConfirm
            }
        end
        return actions
    end)

    return scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,

        [Children] = scope:StyledBlock({
            Size = scope:Computed(function(use)
                local scale = use(deviceScale)
                return UDim2.fromScale(1 / scale, 1 / scale)
            end),
            AutomaticSize = Enum.AutomaticSize.None,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,

            Content = {
                Header = scope:ThemedBlock({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 12),
                    Theme = "Black",
                    BackgroundColor3 = scope:Computed(function(use)
                        return shade(use(backgroundEnd), 0.88)
                    end),
                    BackgroundTransparency = 0.35,
                    StrokeTransparency = 0.5,
                    LineJoinMode = Enum.LineJoinMode.Miter,
                    CornerRadius = UDim.new(),
                    ZIndex = 10,

                    Content = {
                        scope:New "UIPadding" {
                            PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 64), true),
                            PaddingRight = scope:InsetPadding("Right", UDim.new(0, 64), true),
                            PaddingTop = scope:InsetPadding("Top", UDim.new(0, 24), true),
                            PaddingBottom = UDim.new(0, 16)
                        },
                        Title = scope:Block({
                            Size = UDim2.fromOffset(Parameters.HeaderTitleWidth, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            LayoutOrder = 1,

                            [Children] = scope:MenuHeader({
                                Text = scope:Computed(function(use)
                                    return if use(onTrees) then "Skill Trees" else "Expedition Route"
                                end),
                                Gradient = headerGradient
                            })
                        }),
                        Tabs = scope:Block({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            FillDirection = Enum.FillDirection.Horizontal,
                            Padding = UDim.new(0, 12),
                            LayoutOrder = 2,

                            [Children] = {
                                Route = renderTab(scope, "Route", Images.Icons_26px.Compass, 1),
                                SkillTrees = renderTab(scope, "Skill Trees", Images.Icons_26px.Upgrade, 2)
                            }
                        })
                    }
                }),
                Map = scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.None,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    LayoutOrder = 10,

                    [Out("AbsoluteSize")] = mapSize,

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, Parameters.MapPaddingTop)
                        },
                        Canvas = scope:New "Frame" {
                            Size = UDim2.fromOffset(Parameters.CanvasSize.X, Parameters.CanvasSize.Y),
                            BackgroundTransparency = 1,
                            Visible = scope:Not(onTrees),

                            [Children] = {
                                scope:New "UIScale" {
                                    Scale = canvasScale
                                },
                                Focus = scope:SoftGlow({
                                    Size = UDim2.new(0, 340, 1, 160),
                                    Position = scope:Spring(
                                        scope:Computed(function(use)
                                            local x = getNodeCenter(use(currentRow), 1, use(rowCount), 1).X
                                            return UDim2.new(0, x, 0.5, 0)
                                        end),
                                        30,
                                        1
                                    ),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    ImageGradient = gradient,
                                    ImageTransparency = scope:Computed(function(use)
                                        local count = use(rowCount)
                                        local isDone = count == 0 or (use(isComplete) and not use(isActive))
                                        return if isDone then 1 else 0.72
                                    end),
                                    ZIndex = 0
                                }),
                                Links = scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundTransparency = 1,
                                    ZIndex = 1,

                                    [Children] = scope:ForPairs(rows, function(
                                        use,
                                        scope: typeof(scope),
                                        row: number,
                                        nodes: { RunNode }
                                    )
                                        local count = use(rowCount)
                                        local nextNodes = use(rows)[row + 1]
                                        local links = {}

                                        for index, node in nodes do
                                            local center = getNodeCenter(row, index, count, #nodes)

                                            for _, target in node.Targets or {} do
                                                local targetIndex = target.Y
                                                if not nextNodes or not nextNodes[targetIndex] then
                                                    continue
                                                end

                                                local targetCenter =
                                                    getNodeCenter(row + 1, targetIndex, count, #nextNodes)
                                                local connectionState = scope:Computed(function(use)
                                                    local currentPath = use(path)
                                                    if
                                                        currentPath[row] == index
                                                        and currentPath[row + 1] == targetIndex
                                                    then
                                                        return "Path"
                                                    end
                                                    if
                                                        not use(isActive)
                                                        and currentPath[row] == index
                                                        and #currentPath == row
                                                    then
                                                        return "Option"
                                                    end
                                                    return "Default"
                                                end)
                                                links[`{index}_{targetIndex}`] =
                                                    renderConnection(scope, center, targetCenter, connectionState)
                                            end
                                        end

                                        return row, links
                                    end)
                                },
                                Stages = scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundTransparency = 1,
                                    ZIndex = 2,

                                    [Children] = scope:ForPairs(rows, function(
                                        use,
                                        scope: typeof(scope),
                                        row: number,
                                        nodes: { RunNode }
                                    )
                                        local count = use(rowCount)
                                        local children = {}

                                        for index, node in nodes do
                                            local center = getNodeCenter(row, index, count, #nodes)
                                            children[`Stage{index}`] = renderStage(scope, row, index, node, center)
                                        end

                                        return row, children
                                    end)
                                }
                            }
                        }
                    }
                }),
                Footer = scope:ScreenFooter({
                    BackgroundTransparency = 0.15,
                    LayoutOrder = 20,
                    Actions = footerActions,

                    Content = {
                        Route = scope:Block({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Visible = scope:Not(onTrees),
                            FillDirection = Enum.FillDirection.Horizontal,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 8),

                            [Children] = scope:ForPairs(rows, function(use, scope: typeof(scope), row: number)
                                local count = use(rowCount)

                                return row,
                                    {
                                        Slot = renderRouteSlot(scope, row),
                                        Link = if row < count then renderRouteLink(scope, row) else nil
                                    }
                            end)
                        })
                    }
                })
            },
            Styling = {
                Base = scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = scope:Computed(function(use)
                        return if use(onTrees) then shade(use(themeEnd), 0.9) else Color3.fromRGB(6, 18, 20)
                    end),
                    ZIndex = -100
                },
                Clouds = scope:NodeMapBackground({
                    Gradient = cloudGradient,
                    ImageTransparency = 0.2,
                    ZIndex = -90
                }),
                Fade = scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Colors.Black,
                    BackgroundTransparency = 0.2,
                    Visible = scope:Not(onTrees),
                    ZIndex = -80,

                    [Children] = scope:New "UIGradient" {
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 0.6),
                            NumberSequenceKeypoint.new(0.5, 1),
                            NumberSequenceKeypoint.new(1, 0)
                        }),
                        Rotation = 90
                    }
                },
                Rays = scope:ScreenRays({
                    Size = UDim2.fromScale(1.05, 1.05),
                    Intro = intro,
                    BackgroundColor3 = Colors.Black,
                    BackgroundTransparency = 0.85,
                    ZIndex = -85
                }),
                Vignette = scope:Image({
                    Size = UDim2.fromScale(1, 1),
                    Image = Images.VignetteOverlay,
                    ImageColor3 = Colors.Black,
                    ScaleType = Enum.ScaleType.Stretch,
                    ZIndex = -70
                }),
                Noise = scope:Noise({
                    Size = UDim2.fromScale(1, 1),
                    ImageTransparency = 0.92,
                    ZIndex = -60
                }),
                Specks = scope:DirectionalSpecks({
                    Gradient = headerGradient,
                    Direction = -Vector2.yAxis,
                    Count = 20,
                    ClipsDescendants = true,
                    ZIndex = -55
                }),
                SkillTree = treeLayer("Tree"),
                RailShade = treeLayer("Shade"),
                TreeFade = treeLayer("Fade")
            },
            Overlay = {
                Panel = treeLayer("Panel"),
                Rail = treeLayer("Rail"),
                Transition = scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Colors.Black,
                    BackgroundTransparency = intro,
                    ZIndex = 100
                }
            },

            [Children] = scope:New "UIScale" {
                Scale = deviceScale
            }
        })
    }
end
