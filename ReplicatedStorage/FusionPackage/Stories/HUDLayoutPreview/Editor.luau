local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local Package = script:FindFirstAncestor("FusionPackage")

local Catalog = require(script.Parent.Catalog)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local LayoutModel = require(script.Parent.LayoutModel)
local Overrides = require(script.Parent.Overrides)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    MenuButton = require(Package.Components.Base.Button.MenuButton),
    SmallMenuButton = require(Package.Components.Base.Button.MenuButton.Small),
    DarkIconButton = require(Package.Components.Base.Button.DarkIcon),
    KeyLabel = require(Package.Components.Labels.Key),
    Stroke = require(Package.Components.Base.Stroke)
}

export type Properties = {
    Parent: Instance?,
    InitialLayout: LayoutModel.Snapshot?,
    MatchImage: string?,
    AutoPlayBlacklist: { [string]: boolean }?,
    OnSave: ((LayoutModel.Snapshot) -> ())?,
    OnAction: ((string, string) -> ())?
}

local DESIGN_SIZE = Vector2.new(1600, 1024)
local DRAWER_Y = 824
local PAGE_SIZE = 6
local BODY_FONT = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
local CYAN = Color3.fromRGB(45, 236, 255)

local function equal(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then
        return a == b
    end
    for key, value in a do
        if not equal(value, b[key]) then
            return false
        end
    end
    for key in b do
        if a[key] == nil then
            return false
        end
    end
    return true
end

return function(parentScope: Fusion.Scope, props: Properties)
    local scope = Fusion.innerScope(parentScope, Fusion, State, Components)

    -- Independent mode/device drafts and undo history.
    local initial = props.InitialLayout
    if not initial or initial.Version ~= 3 then
        initial = LayoutModel.Create()
    end
    local draft = scope:Value(LayoutModel.Clone(initial))
    local saved = scope:Value(LayoutModel.Clone(initial))
    local context = scope:Value("Lobby")
    local scenarioIndex = scope:Value(1)
    local scenarios = {
        { Label = "Standard", Gamemode = "Story", UnitManagement = true },
        { Label = "In a party", Gamemode = "Story", UnitManagement = true, Party = true },
        { Label = "Fishing event", Gamemode = "Story", UnitManagement = true, Fishing = true },
        { Label = "Expedition", Gamemode = "Expedition", UnitManagement = false },
        { Label = "Sandbox", Gamemode = "Sandbox", UnitManagement = true },
        { Label = "Trial", Gamemode = "Trial", UnitManagement = true }
    }
    local scenario = scope:Computed(function(use)
        local value = table.clone(scenarios[use(scenarioIndex)])
        value.AutoPlayBlacklist = props.AutoPlayBlacklist or {}
        return value
    end)
    local device = scope:Value("Desktop")
    local editing = scope:Value(true)
    local autoPlayEnabled = scope:Value(false)
    local selected = scope:Value(nil)
    local historyCount = scope:Value(0)
    local history = {}
    local status = scope:Value("Drag between containers or reorder within a grid. Drop into Hidden Buttons to hide.")
    local hostSize = scope:Value(DESIGN_SIZE)
    local drawerOpen = scope:Value(false)
    local drawerPage = scope:Value(1)

    -- A transient insertion preview never mutates the saved draft mid-gesture.
    local transientLayout = scope:Value(nil)
    local dragId = scope:Value(nil)
    local dragPosition = scope:Value(Vector2.zero)
    local dropTarget = scope:Value(nil)
    local hoveredContainer = scope:Value(nil)
    local drawerHovered = scope:Value(false)
    local dropError = scope:Value(nil)
    local drag
    local suppressClickUntil = 0
    local designRoot

    local layout = scope:Computed(function(use)
        return use(draft).Profiles[use(device)][use(context)]
    end)
    local visualLayout = scope:Computed(function(use)
        return LayoutModel.Filter(use(transientLayout) or use(layout), use(context), use(scenario))
    end)
    local placements = scope:Computed(function(use)
        return LayoutModel.Placements(use(visualLayout), use(context), use(device))
    end)
    local dirty = scope:Computed(function(use)
        return not equal(use(draft), use(saved))
    end)
    local selectedEntry = scope:Computed(function(use)
        return LayoutModel.Entry(use(selected))
    end)
    local canHide = scope:Computed(function(use)
        local entry = use(selectedEntry)
        local location = entry and LayoutModel.Locate(use(layout), entry.Id)
        return location ~= nil and location.Container ~= "Hidden" and not entry.Required
    end)
    local pageCount = scope:Computed(function(use)
        return math.max(1, math.ceil(#use(visualLayout).Hidden / PAGE_SIZE))
    end)
    local currentPage = scope:Computed(function(use)
        return math.min(use(drawerPage), use(pageCount))
    end)
    local drawerVisible = scope:Computed(function(use)
        return use(editing) or use(drawerOpen)
    end)
    local drawerOffset = scope:Spring(
        scope:Computed(function(use)
            return if use(drawerVisible) then 0 else 240
        end),
        32,
        0.85
    )
    local intro = scope:Intro(24, 0.85)

    -- Draft commands.
    local function cancelDrag()
        drag = nil
        transientLayout:set(nil)
        dragId:set(nil)
        dropTarget:set(nil)
        hoveredContainer:set(nil)
        drawerHovered:set(false)
        dropError:set(nil)
    end
    local function commit(nextSnapshot, message)
        if not equal(nextSnapshot, peek(draft)) then
            table.insert(history, LayoutModel.Clone(peek(draft)))
            if #history > 40 then
                table.remove(history, 1)
            end
            historyCount:set(#history)
            draft:set(nextSnapshot)
        end
        status:set(message)
    end
    local function commitLayout(nextLayout, message)
        local nextSnapshot = LayoutModel.Clone(peek(draft))
        nextSnapshot.Profiles[peek(device)][peek(context)] = nextLayout
        commit(nextSnapshot, message)
    end
    local function hideEntry(entry)
        local nextLayout, reason = LayoutModel.Hide(peek(layout), entry.Id)
        if not nextLayout then
            status:set(reason)
            return
        end
        commitLayout(nextLayout, entry.Label .. " moved to Hidden Buttons. The grid closed the gap.")
        drawerPage:set(math.ceil(#nextLayout.Hidden / PAGE_SIZE))
    end
    local function restore(entry)
        local nextLayout, containerOrReason =
            LayoutModel.Restore(peek(layout), entry.Id, peek(context), peek(device), peek(scenario))
        if nextLayout then
            local spec = LayoutModel.Spec(peek(context), peek(device), containerOrReason)
            commitLayout(nextLayout, entry.Label .. " restored to " .. spec.Label .. ".")
        else
            status:set(containerOrReason)
        end
    end
    local function switchContext(nextContext)
        cancelDrag()
        context:set(nextContext)
        scenarioIndex:set(1)
        selected:set(nil)
        drawerPage:set(1)
        status:set(nextContext .. " containers selected. Your other layout is kept separately.")
    end
    local function switchDevice()
        cancelDrag()
        device:set(if peek(device) == "Desktop" then "Touch" else "Desktop")
        selected:set(nil)
        drawerPage:set(1)
        status:set(peek(device) .. " preset selected. Container anchors are fixed for this device.")
    end
    local function undo()
        cancelDrag()
        local previous = table.remove(history)
        if previous then
            draft:set(previous)
            historyCount:set(#history)
            status:set("Last layout change undone.")
        end
    end
    local function save()
        cancelDrag()
        saved:set(LayoutModel.Clone(peek(draft)))
        if props.OnSave then
            props.OnSave(LayoutModel.Clone(peek(saved)))
        end
        local overrides = Overrides.FromSnapshot(peek(saved))
        status:set(if overrides == nil
            then "Original HUD retained. No layout override was created."
            else "Custom layout saved in this trial only. Unedited profiles keep their original HUD.")
    end
    local function cancel()
        cancelDrag()
        draft:set(LayoutModel.Clone(peek(saved)))
        table.clear(history)
        historyCount:set(0)
        selected:set(nil)
        status:set("Unsaved changes discarded. The last preview save is restored.")
    end
    local function reset()
        cancelDrag()
        commitLayout(LayoutModel.Default(peek(context)), "This layout's containers were reset. Undo is available.")
        selected:set(nil)
        drawerPage:set(1)
    end
    local function copyShared()
        cancelDrag()
        local other = if peek(context) == "Lobby" then "Match" else "Lobby"
        local nextSnapshot = LayoutModel.Clone(peek(draft))
        local profiles = nextSnapshot.Profiles[peek(device)]
        local copied, count, reason =
            LayoutModel.CopyShared(profiles[peek(context)], profiles[other], other, peek(device))
        if not copied then
            status:set(reason)
            return
        end
        profiles[other] = copied
        commit(nextSnapshot, count .. " shared buttons copied to " .. other .. ". Mode-specific buttons are kept.")
    end
    local function onAction(entry)
        if not LayoutModel.Locate(peek(layout), entry.Id) then
            return
        end
        if peek(editing) then
            selected:set(entry.Id)
            return
        end
        if entry.Id == "AutoPlay" then
            autoPlayEnabled:set(not peek(autoPlayEnabled))
            status:set(
                "Preview: Auto Play "
                    .. (if peek(autoPlayEnabled) then "enabled" else "disabled")
                    .. ". No game action was sent."
            )
        elseif entry.Id == "Summon" then
            status:set("Preview: Summon teleport requested. No game action was sent.")
        elseif entry.Id == "FishingRod" then
            status:set("Preview: Fishing Rod toggled. No game action was sent.")
        else
            status:set("Preview: " .. entry.Label .. " opened. No game action was sent.")
        end
        if props.OnAction then
            props.OnAction(entry.Id, peek(context))
        end
    end

    -- One drag creates one undo entry. Invalid drops retain the previous container/order.
    local function beginDrag(entry, pointer, position, scale)
        if not peek(editing) then
            return
        end
        selected:set(entry.Id)
        local fullSize = Vector2.new(entry.Width, entry.Height)
        local startPosition = position + (fullSize * scale - fullSize) / 2
        drag = {
            Entry = entry,
            StartPointer = pointer,
            StartPosition = startPosition,
            Position = startPosition,
            Size = fullSize,
            Moved = false,
            TargetKey = nil
        }
        dragPosition:set(startPosition)
        dragId:set(entry.Id)
    end
    local function moveDrag(pointer)
        if not drag or not designRoot then
            return
        end
        local scale = math.max(0.01, designRoot.AbsoluteSize.X / DESIGN_SIZE.X)
        local delta = (pointer - drag.StartPointer) / scale
        drag.Moved = drag.Moved or delta.Magnitude > 5
        drag.Position = drag.StartPosition + delta
        dragPosition:set(drag.Position)
        if not drag.Moved then
            return
        end
        local point = drag.Position + drag.Size / 2
        local overDrawer = point.X >= 32 and point.X <= 1568 and point.Y >= DRAWER_Y and point.Y <= DRAWER_Y + 126
        drawerHovered:set(overDrawer)
        local spec = if overDrawer then nil else LayoutModel.HitContainer(point, peek(context), peek(device))
        hoveredContainer:set(spec and spec.Id)
        local target, reason
        if spec then
            target, reason =
                LayoutModel.Drop(peek(layout), drag.Entry.Id, spec, point, peek(context), peek(device), peek(scenario))
        end
        local key = if target then target.Container .. ":" .. target.Index else nil
        if key ~= drag.TargetKey then
            drag.TargetKey = key
            transientLayout:set(target and target.Layout)
            dropTarget:set(target)
        end
        dropError:set(reason)
    end
    local function endDrag(pointer)
        if not drag then
            return
        end
        moveDrag(pointer)
        local finished, target = drag, peek(dropTarget)
        local overDrawer, reason = peek(drawerHovered), peek(dropError)
        cancelDrag()
        suppressClickUntil = os.clock() + 0.25
        if not finished.Moved then
            local current = LayoutModel.Locate(peek(layout), finished.Entry.Id)
            if current and current.Container == "Hidden" then
                restore(finished.Entry)
            end
            return
        end
        if overDrawer then
            if LayoutModel.Locate(peek(layout), finished.Entry.Id).Container ~= "Hidden" then
                hideEntry(finished.Entry)
            end
        elseif target then
            local spec = LayoutModel.Spec(peek(context), peek(device), target.Container)
            commitLayout(
                target.Layout,
                finished.Entry.Label .. " placed in " .. spec.Label .. ", slot " .. target.Index .. "."
            )
        else
            status:set(reason or "Drop into a container or the drawer. The button returned to its previous slot.")
        end
    end

    -- Native control helpers.
    local function button(name, text, width, order, callback, gradient, extra)
        local properties = {
            Name = name,
            Text = text,
            TextSize = 22,
            Size = UDim2.fromOffset(width, 48),
            Position = UDim2.new(),
            AnchorPoint = Vector2.zero,
            LayoutOrder = order,
            Gradient = gradient or Colors.Gradients.DarkGrey,
            [OnEvent("Activated")] = callback
        }
        for key, value in extra or {} do
            properties[key] = value
        end
        return scope:PrimaryButton(properties)
    end
    local function label(text, size, extra)
        local properties = {
            Text = text,
            TextSize = size,
            FontFace = BODY_FONT,
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1
        }
        for key, value in extra or {} do
            properties[key] = value
        end
        return scope:StyledTextLabel(properties)
    end
    -- These two native StyledBlock consumers put their content at ZIndex 0. In the
    -- story's nested Sibling host that can put the icon behind its fill. Keep the actual
    -- component and lift only its local content frame.
    local function previewContentLayer(instance)
        for _, child in instance:GetDescendants() do
            if
                child:IsA("GuiObject")
                and child.ZIndex == 0
                and child.BackgroundTransparency == 1
                and child:FindFirstChildWhichIsA("UIListLayout")
            then
                child.ZIndex = 2
            end
        end
        return instance
    end
    local function nativeButton(itemScope, entry, compact)
        return itemScope:Computed(function(use, childScope)
            local isCompact = use(compact)
            local properties = {
                Name = entry.Id .. "Native",
                Menu = entry.Menu,
                Text = entry.Label,
                TextSize = 22,
                Size = UDim2.fromOffset(entry.Width, entry.Height),
                Position = UDim2.new(),
                AnchorPoint = Vector2.zero,
                Interactable = childScope:Not(editing)
            }
            if entry.Kind == "Menu" then
                properties.OnActivated = function()
                    onAction(entry)
                end
                if isCompact then
                    properties.Size = UDim2.fromOffset(64, 64)
                    return childScope:SmallMenuButton(properties)
                end
                return childScope:MenuButton(properties)
            end
            if entry.Id == "AutoPlay" then
                properties.Text = childScope:Computed(function(use)
                    return if use(autoPlayEnabled) then "Auto Playing" else "Auto Play"
                end)
                properties.Outlined = autoPlayEnabled
                properties.Gradient = Colors.Gradients.BrightGreen
                properties.PaddingLeft = UDim.new(0, 4)
                properties.PaddingRight = UDim.new(0, 4)
                properties.Content = previewContentLayer(childScope:DarkIconButton({
                    Icon = require(Package.Images).Icons_26px.Settings,
                    LayoutOrder = -10,

                    [OnEvent("Activated")] = function()
                        status:set("Preview: Auto Play Settings requested. No game action was sent.")
                    end
                }))
            else
                properties.Color = if entry.Id == "UnitManager"
                    then Colors.DeepBlue
                    elseif entry.Id == "StageInfo" then Colors.Yellow
                    else Colors.Green
            end
            if entry.Id == "UnitManager" or entry.Id == "StageInfo" then
                properties.Overlay = previewContentLayer(childScope:KeyLabel({
                    AnchorPoint = Vector2.new(0.2, 0.2),
                    Input = "Toggle" .. entry.Id,
                    ZIndex = 20
                }))
            end
            properties[OnEvent("Activated")] = function()
                onAction(entry)
            end
            return childScope:PrimaryButton(properties)
        end)
    end

    -- Stable native buttons; only their wrapper positions and scale animate.
    local itemViews = {}
    for _, entry in Catalog do
        local itemScope = Fusion.innerScope(scope, Fusion, State, Components)
        local location = itemScope:Computed(function(use)
            return LayoutModel.Locate(use(visualLayout), entry.Id)
        end)
        local placement = itemScope:Computed(function(use)
            return use(placements)[entry.Id]
        end)
        local compact = itemScope:Computed(function(use)
            local current = use(location)
            return current ~= nil and current.Container == "BottomLeft" and use(dragId) ~= entry.Id
        end)
        local positionGoal = itemScope:Computed(function(use)
            if use(dragId) == entry.Id then
                return use(dragPosition)
            end
            local current = use(location)
            if not current then
                return Vector2.new(-400, -400)
            end
            if current.Container == "Hidden" then
                local slot = (current.Index - 1) % PAGE_SIZE
                return Vector2.new(400 + slot * 184 + (164 - entry.Width * 0.78) / 2, DRAWER_Y + 30 + use(drawerOffset))
            end
            local target = use(placement)
            return if target then target.Position else Vector2.new(-400, -400)
        end)
        local animatedPosition = itemScope:Spring(positionGoal, 55, 0.85)
        local scaleGoal = itemScope:Computed(function(use)
            if use(dragId) == entry.Id then
                return 1
            end
            local current, target = use(location), use(placement)
            if current and current.Container == "Hidden" then
                return 0.78
            end
            return if target then target.Scale else 1
        end)
        local animatedScale = itemScope:Spring(scaleGoal, 40, 0.85)
        local item = itemScope:New "Frame" {
            Name = "HUD_" .. entry.Id,
            Size = itemScope:Computed(function(use)
                local target = use(placement)
                local size = if use(dragId) == entry.Id or not target
                    then Vector2.new(entry.Width, entry.Height)
                    else target.Size
                return UDim2.fromOffset(size.X, size.Y)
            end),
            Position = itemScope:Computed(function(use)
                local position = use(animatedPosition)
                return UDim2.fromOffset(position.X, position.Y)
            end),
            BackgroundTransparency = 1,
            ZIndex = itemScope:Computed(function(use)
                return if use(dragId) == entry.Id then 5000 else 50
            end),
            Visible = itemScope:Computed(function(use)
                local current = use(location)
                if not current then
                    return false
                end
                if use(dragId) == entry.Id or current.Container ~= "Hidden" then
                    return true
                end
                return use(drawerVisible) and math.ceil(current.Index / PAGE_SIZE) == use(currentPage)
            end),

            [Children] = {
                itemScope:New "UIScale" { Scale = animatedScale },
                nativeButton(itemScope, entry, compact),
                itemScope:New "Frame" {
                    Name = "SelectionOutline",
                    Size = UDim2.new(1, 12, 1, 12),
                    Position = UDim2.fromOffset(-6, -6),
                    BackgroundTransparency = 1,
                    ZIndex = 500,
                    Visible = itemScope:Computed(function(use)
                        return use(editing) and use(selected) == entry.Id
                    end),

                    [Children] = {
                        itemScope:New "UICorner" { CornerRadius = UDim.new(0, 12) },
                        itemScope:New "UIStroke" { Thickness = 2, Color = CYAN }
                    }
                },
                itemScope:New "TextButton" {
                    Name = "DragHandle",
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    Text = "",
                    AutoButtonColor = false,
                    Visible = editing,
                    ZIndex = 1000,

                    [OnEvent("Activated")] = function()
                        if os.clock() < suppressClickUntil then
                            return
                        end
                        selected:set(entry.Id)
                        local current = LayoutModel.Locate(peek(layout), entry.Id)
                        if current and current.Container == "Hidden" then
                            restore(entry)
                        end
                    end,

                    [Children] = itemScope:New "UIDragDetector" {
                        DragStyle = Enum.UIDragDetectorDragStyle.TranslatePlane,
                        ResponseStyle = Enum.UIDragDetectorResponseStyle.CustomOffset,
                        Enabled = editing,

                        [OnEvent("DragStart")] = function(pointer)
                            beginDrag(entry, pointer, peek(animatedPosition), peek(animatedScale))
                        end,
                        [OnEvent("DragContinue")] = moveDrag,
                        [OnEvent("DragEnd")] = endDrag
                    }
                }
            }
        }
        table.insert(itemViews, item)
    end

    -- Fixed container guides appear only while editing. The slots derive from each
    -- preset.
    local containerViews = scope:Computed(function(use, childScope)
        local views = {}
        for _, spec in LayoutModel.ContainerSpecs(use(context), use(device)) do
            local slots = {}
            table.insert(
                slots,
                childScope:StyledTextLabel({
                    Text = "Drop here",
                    TextSize = 20,
                    FontFace = BODY_FONT,
                    TextTransparency = 0.6,
                    Position = UDim2.fromOffset(20, 40),
                    Size = UDim2.new(1, -40, 1, -44),
                    Visible = childScope:Computed(function(use)
                        return #use(visualLayout).Containers[spec.Id] == 0
                    end)
                })
            )

            table.insert(
                views,
                childScope:ThemedBlock({
                    Name = "Container_" .. spec.Id,
                    Position = UDim2.fromOffset(spec.Position.X, spec.Position.Y),
                    Size = UDim2.fromOffset(spec.Size.X, spec.Size.Y),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Theme = "DarkGray",
                    BackgroundTransparency = 0.3,
                    Visible = editing,
                    ZIndex = 10,
                    Content = {},

                    Overlay = {
                        childScope:StyledTextLabel({
                            Text = childScope:Computed(function(use)
                                return spec.Label .. " · " .. #use(visualLayout).Containers[spec.Id]
                            end),
                            TextSize = 20,
                            FontFace = BODY_FONT,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            Position = UDim2.fromOffset(16, 8),
                            Size = UDim2.new(1, -32, 0, 26)
                        }),
                        childScope:Stroke({
                            Thickness = 3,
                            CornerRadius = UDim.new(0, 8),
                            Color = childScope:Computed(function(use)
                                return if use(dropError) then Color3.fromRGB(255, 106, 108) else CYAN
                            end),
                            Transparency = childScope:Computed(function(use)
                                return if use(hoveredContainer) == spec.Id then 0 else 1
                            end)
                        }),
                        slots
                    }
                })
            )
        end
        return views
    end)

    -- Editor chrome stays outside the HUD containers.
    designRoot = scope:New "Frame" {
        Name = "HUDLayoutCanvas",
        Size = UDim2.fromOffset(DESIGN_SIZE.X, DESIGN_SIZE.Y),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Colors.Black,
        BackgroundTransparency = 0.18,
        BorderSizePixel = 0,

        [Children] = {
            scope:New "UIScale" {
                Scale = scope:Computed(function(use)
                    local size = use(hostSize)
                    return math.max(0.1, math.min(size.X / DESIGN_SIZE.X, size.Y / DESIGN_SIZE.Y))
                end)
            },
            scope:MenuHeader({
                Text = "HUD Layout",
                Position = UDim2.fromOffset(74, 24),
                Gradient = Colors.Gradients.BrightBlue,
                ZIndex = 100
            }),
            scope:Block({
                Name = "Profiles",
                Position = UDim2.fromOffset(552, 28),
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 12),

                [Children] = {
                    button(
                        "LobbyProfile",
                        "Lobby",
                        132,
                        1,
                        function()
                            switchContext("Lobby")
                        end,
                        scope:Computed(function(use)
                            return if use(context) == "Lobby"
                                then Colors.Gradients.BrightBlue
                                else Colors.Gradients.DarkGrey
                        end)
                    ),
                    button(
                        "MatchProfile",
                        "Match",
                        132,
                        2,
                        function()
                            switchContext("Match")
                        end,
                        scope:Computed(function(use)
                            return if use(context) == "Match"
                                then Colors.Gradients.BrightBlue
                                else Colors.Gradients.DarkGrey
                        end)
                    ),
                    button("DeviceProfile", device, 160, 3, switchDevice),
                    button(
                        "TestHUD",
                        scope:Computed(function(use)
                            return if use(editing) then "Test HUD" else "Back to Edit"
                        end),
                        160,
                        4,
                        function()
                            cancelDrag()
                            editing:set(not peek(editing))
                            selected:set(nil)
                            drawerOpen:set(false)
                            status:set(
                                if peek(editing)
                                    then "Drag between containers or reorder within a grid."
                                    else "Try your HUD. More opens the hidden shortcuts; Back to Edit shows the containers."
                            )
                        end,
                        Colors.Gradients.Blue
                    ),
                    button("CancelChanges", "Cancel", 112, 5, cancel),
                    button("SavePreview", "Save Preview", 172, 6, save, Colors.Gradients.Green)
                }
            }),
            label(
                scope:Computed(function(use)
                    return use(context)
                        .. " / "
                        .. use(device)
                        .. "  ·  "
                        .. (if use(dirty) then "Unsaved changes" else "Preview Only")
                end),
                20,
                { Position = UDim2.fromOffset(554, 82), Size = UDim2.fromOffset(960, 28) }
            ),
            scope:Block({
                Name = "EditingTools",
                Position = UDim2.fromOffset(32, 122),
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 10),
                Visible = editing,

                [Children] = {
                    button("Undo", "Undo", 104, 1, undo, nil, {
                        Disabled = scope:Computed(function(use)
                            return use(historyCount) == 0
                        end)
                    }),
                    button("ResetLayout", "Use Original", 170, 2, reset),
                    button("CopyShared", "Copy Shared", 174, 3, copyShared),
                    label("Auto-aligning grid", 20, {
                        Size = UDim2.fromOffset(248, 48),
                        LayoutOrder = 4,
                        TextXAlignment = Enum.TextXAlignment.Center
                    }),
                    label(
                        scope:Computed(function(use)
                            local entry = use(selectedEntry)
                            if not entry then
                                return "Select or drag a button"
                            end
                            local location = LayoutModel.Locate(use(layout), entry.Id)
                            if not location then
                                return "Select or drag a button"
                            end
                            local spec = LayoutModel.Spec(use(context), use(device), location.Container)
                            return entry.Label
                                .. " · "
                                .. (if spec then spec.Label else "Hidden")
                                .. (if entry.Required then " · Always visible" else "")
                        end),
                        20,
                        { Size = UDim2.fromOffset(516, 48), LayoutOrder = 5 }
                    ),
                    button("HideSelected", "Hide Button", 166, 6, function()
                        local entry = peek(selectedEntry)
                        if entry then
                            hideEntry(entry)
                        end
                    end, Colors.Gradients.Red, { Disabled = scope:Not(canHide) })
                }
            }),
            scope:New "Frame" {
                Name = "PreviewField",
                Position = UDim2.fromOffset(32, 184),
                Size = UDim2.fromOffset(1536, 620),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0.42,
                BorderSizePixel = 0,
                ZIndex = 1,

                [Children] = {
                    scope:New "UICorner" { CornerRadius = UDim.new(0, 12) },
                    scope:New "UIStroke" {
                        Color = Color3.fromRGB(78, 93, 96),
                        Thickness = 2,
                        Transparency = 0.3
                    },
                    scope:New "ImageLabel" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        Image = props.MatchImage or "",
                        ImageTransparency = 0.7,
                        ScaleType = Enum.ScaleType.Crop,
                        Visible = scope:Computed(function(use)
                            return use(context) == "Match"
                        end),

                        [Children] = scope:New "UICorner" { CornerRadius = UDim.new(0, 12) }
                    }
                }
            },
            label(
                scope:Computed(function(use)
                    return if use(editing)
                        then "Drag into a container\nButtons align automatically"
                        else use(context) .. " Preview"
                end),
                24,
                {
                    Position = UDim2.fromOffset(500, 420),
                    Size = UDim2.fromOffset(600, 80),
                    TextXAlignment = Enum.TextXAlignment.Center,
                    TextTransparency = 0.48,
                    ZIndex = 2
                }
            ),
            containerViews,
            scope:New "Frame" {
                Name = "InsertionSlot",
                Position = scope:Computed(function(use)
                    local target = use(dropTarget)
                    local point = if target then target.Placement.SlotPosition else Vector2.zero
                    return UDim2.fromOffset(point.X - 4, point.Y - 4)
                end),
                Size = scope:Computed(function(use)
                    local target = use(dropTarget)
                    local size = if target then target.Placement.SlotSize else Vector2.zero
                    return UDim2.fromOffset(size.X + 8, size.Y + 8)
                end),
                BackgroundColor3 = CYAN,
                BackgroundTransparency = 0.84,
                BorderSizePixel = 0,
                Visible = scope:Computed(function(use)
                    return use(dropTarget) ~= nil
                end),
                ZIndex = 40,

                [Children] = {
                    scope:New "UICorner" { CornerRadius = UDim.new(0, 10) },
                    scope:New "UIStroke" { Color = CYAN, Thickness = 3 }
                }
            },
            label("Hotbar, currencies, objectives and top bar keep their current layout.", 20, {
                Name = "NativeHUDNote",
                Position = UDim2.fromOffset(404, 596),
                Size = UDim2.fromOffset(740, 64),
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Center,
                TextTransparency = 0.38,
                ZIndex = 8
            }),
            button(
                "Scenario",
                scope:Computed(function(use)
                    return "Preview: " .. use(scenario).Label
                end),
                332,
                0,
                function()
                    cancelDrag()
                    scenarioIndex:set(peek(scenarioIndex) % #scenarios + 1)
                    selected:set(nil)
                    status:set(
                        "Availability changed for this preview. Hidden or unavailable controls keep their saved preference."
                    )
                end,
                Colors.Gradients.DarkGrey,
                {
                    Position = UDim2.fromOffset(634, 518),
                    ZIndex = 12
                }
            ),

            scope:Computed(function(use, childScope)
                if use(device) ~= "Touch" then
                    return nil
                end
                local views = {}
                for index, text in { "Movement", "Jump / Touch" } do
                    table.insert(
                        views,
                        childScope:ThemedBlock({
                            Name = "TouchSafeArea" .. index,
                            Size = UDim2.fromOffset(124, 88),
                            Position = UDim2.fromOffset(if index == 1 then 52 else 1424, 704),
                            AutomaticSize = Enum.AutomaticSize.None,
                            Theme = "DarkGray",
                            ZIndex = 8,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,

                            Content = {
                                childScope:StyledTextLabel({
                                    Text = text .. "\nReserved",
                                    TextSize = 18,
                                    FontFace = BODY_FONT,
                                    Size = UDim2.fromOffset(116, 64),
                                    TextWrapped = true
                                })
                            }
                        })
                    )
                end
                return views
            end),
            scope:ThemedBlock({
                Name = "HiddenDrawer",
                Size = UDim2.fromOffset(1536, 126),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = scope:Computed(function(use)
                    return UDim2.fromOffset(32, DRAWER_Y + use(drawerOffset) + (1 - use(intro)) * 60)
                end),
                Theme = "DarkGray",
                ZIndex = 20,
                Content = {},

                Overlay = {
                    scope:Stroke({
                        Thickness = 3,
                        Color = CYAN,
                        CornerRadius = UDim.new(0, 8),
                        Transparency = scope:Computed(function(use)
                            return if use(drawerHovered) then 0 else 1
                        end)
                    }),
                    label(
                        scope:Computed(function(use)
                            return "Hidden Buttons · " .. #use(visualLayout).Hidden
                        end),
                        24,
                        { Position = UDim2.fromOffset(20, 12), Size = UDim2.fromOffset(332, 30) }
                    ),
                    label(
                        scope:Computed(function(use)
                            return if use(editing)
                                then "Drop here to hide.\nDrag back into a container."
                                else "Your hidden shortcuts"
                        end),
                        20,
                        {
                            Position = UDim2.fromOffset(20, 48),
                            Size = UDim2.fromOffset(328, 64),
                            TextWrapped = true
                        }
                    ),
                    label("All available buttons are on your HUD", 20, {
                        Position = UDim2.fromOffset(430, 44),
                        Size = UDim2.fromOffset(740, 38),
                        Visible = scope:Computed(function(use)
                            return #use(visualLayout).Hidden == 0
                        end)
                    })
                }
            }),
            scope:Block({
                Name = "DrawerPages",
                Position = UDim2.fromOffset(1238, 960),
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 8),
                ZIndex = 100,
                Visible = scope:Computed(function(use)
                    return use(drawerVisible) and use(pageCount) > 1
                end),

                [Children] = {
                    button("PreviousDrawer", "‹", 48, 1, function()
                        drawerPage:set(math.max(1, peek(currentPage) - 1))
                    end),
                    label(
                        scope:Computed(function(use)
                            return use(currentPage) .. " / " .. use(pageCount)
                        end),
                        20,
                        {
                            Size = UDim2.fromOffset(76, 48),
                            LayoutOrder = 2,
                            TextXAlignment = Enum.TextXAlignment.Center
                        }
                    ),
                    button("NextDrawer", "›", 48, 3, function()
                        drawerPage:set(math.min(peek(pageCount), peek(currentPage) + 1))
                    end)
                }
            }),
            button(
                "MoreButtons",
                scope:Computed(function(use)
                    return "More · " .. #use(visualLayout).Hidden
                end),
                174,
                1,
                function()
                    drawerOpen:set(not peek(drawerOpen))
                end,
                Colors.Gradients.Blue,
                { Position = UDim2.fromOffset(32, 122), Visible = scope:Not(editing), ZIndex = 100 }
            ),
            itemViews,
            label(
                scope:Computed(function(use)
                    if use(dragId) then
                        if use(drawerHovered) then
                            return "Release to hide this button."
                        end
                        local target = use(dropTarget)
                        if target then
                            local spec = LayoutModel.Spec(use(context), use(device), target.Container)
                            return "Release to insert in " .. spec.Label .. ". Other buttons make room automatically."
                        end
                        return use(dropError) or "Drop into a container. Dropping outside returns the button."
                    end
                    return use(status)
                end),
                20,
                {
                    Name = "Status",
                    Position = UDim2.fromOffset(34, 962),
                    Size = UDim2.fromOffset(1180, 46),
                    TextWrapped = true,
                    ZIndex = 100
                }
            )
        }
    }
    local root = scope:New "Frame" {
        Name = "HUDLayoutPreview",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        Parent = props.Parent,
        [Fusion.Out("AbsoluteSize")] = hostSize,
        [Children] = designRoot
    }

    -- Mount-local inspection and cleanup; no production player state is touched.
    scope:Observer(draft):onBind(function()
        root:SetAttribute("LayoutSnapshot", HttpService:JSONEncode(peek(draft)))
        root:SetAttribute("HasOverride", Overrides.FromSnapshot(peek(draft)) ~= nil)
    end)
    scope:Observer(context):onBind(function()
        root:SetAttribute("Context", peek(context))
    end)
    scope:Observer(device):onBind(function()
        root:SetAttribute("Device", peek(device))
    end)
    scope:Observer(editing):onBind(function()
        root:SetAttribute("Editing", peek(editing))
    end)
    scope:Observer(status):onBind(function()
        root:SetAttribute("Status", peek(status))
    end)
    scope:Observer(dragId):onBind(function()
        root:SetAttribute("Dragging", peek(dragId))
    end)
    scope:Observer(scenario):onBind(function()
        root:SetAttribute("Scenario", peek(scenario).Label)
    end)
    root:SetAttribute("LayoutMode", "NativeContainers")
    table.insert(scope, UserInputService.WindowFocusReleased:Connect(cancelDrag))
    table.insert(
        scope,
        UserInputService.InputBegan:Connect(function(input)
            if drag and input.KeyCode == Enum.KeyCode.Escape then
                cancelDrag()
                status:set("Move cancelled. The button returned to its previous slot.")
            end
        end)
    )
    table.insert(scope, function()
        drag = nil
    end)
    return root
end
