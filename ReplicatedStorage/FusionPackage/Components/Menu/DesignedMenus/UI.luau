local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Theme = require(script.Parent.Theme)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

-- Native collections measure their window in screen pixels. Account for the whole
-- ancestor scale (including UI Labs zoom), not only the menu's UIScale.
local function scaledCollection(constructor, scope, props)
    local scale = scope:Value(peek(props.UIScale) or peek(scope:DeviceScale()))
    local nativeProps = table.clone(props)
    nativeProps.UIScale = scale
    nativeProps.ScrollBarThickness = scope:Computed(function(use)
        return (use(props.ScrollBarThickness) or 6) * use(scale)
    end)
    local collection = constructor(scope, nativeProps)
    if props.Name then
        collection.Name = props.Name
    end
    local function updateScale()
        local size = collection.Size
        if size.X.Scale == 0 and size.X.Offset > 0 and collection.AbsoluteSize.X > 0 then
            scale:set(collection.AbsoluteSize.X / size.X.Offset)
        end
    end
    table.insert(scope, collection:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale))
    updateScale()
    return collection
end

local Components = {
    Menu = require(Package.Components.Base.Menu),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Button = require(Package.Components.Base.Button),
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    QuestButton = require(Package.Components.Menu.Quests.QuestButton),
    Slot = require(Package.Components.Base.Slot),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    AssetGrid = function(scope, props)
        return scaledCollection(require(Package.Components.Base.AssetGrid), scope, props)
    end,
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    ViewportGui = require(Package.Components.Base.ViewportGui),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    TextBox = require(Package.Components.Base.TextBox),
    VirtualScroller = function(scope, props)
        return scaledCollection(require(Package.Components.Base.VirtualScroller), scope, props)
    end,
    ScrollingFrame = function(scope, props)
        return scaledCollection(require(Package.Components.Base.ScrollingFrame), scope, props)
    end,
    RequirementScroller = function(scope, props)
        return scaledCollection(require(Package.Components.Base.VirtualScroller.Requirements), scope, props)
    end,
    EventButton = require(Package.Components.Menu.EventView.EventButton),
    HeadlinerUnitButton = require(Package.Components.Menu.EventView.Layouts.HeadlinerHunt.UnitButton),
    HeadlinerBackground = require(Package.Components.Menu.EventView.Backgrounds.HeadlinerHunt),
    ScopeDecal = require(Package.Components.Decals.ScopeDecal),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    DarkGraySurface = require(Package.Components.Base.StyledBlock.Themed.DarkGray),
    PreviewWindow = require(Package.Components.Base.AssetPreview.PreviewWindow),
    WheelDesign = require(Package.Components.Decals.WheelDesign),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Slider = require(Package.Components.Base.Slider),
    Checkered = require(Package.Components.Patterns.Checkered),
    Stroke = require(Package.Components.Base.Stroke)
}
local UI = { Theme = Theme, Images = Images, Components = Components }

function UI.Scope(scope, _props)
    return Fusion.innerScope(scope, Fusion, State, Components)
end

function UI.Info(asset)
    return Dependencies.Information:GetAsset(asset) or {}
end

function UI.Name(asset)
    return UI.Info(asset).DisplayName or asset or "Unknown"
end

function UI.Gradient(asset)
    return Theme.Gradients[UI.Info(asset).Rarity] or Theme.Gradients.Grey
end

function UI.Emit(props, action, payload)
    if props.OnAction and not peek(props.Busy) then
        props.OnAction(action, payload or {})
    end
end

function UI.Frame(scope, name, x, y, w, h, children, extra)
    local props = {
        Name = name,
        Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, h),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,

        [Children] = children
    }
    for key, value in extra or {} do
        props[key] = value
    end

    return scope:New "Frame"(props)
end

function UI.Text(scope, text, x, y, w, h, role, options)
    local options = options or {}
    local style = Theme.Type[role or "Label"]
    local label = scope:StyledTextLabel({
        Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, h),
        AutomaticSize = options.AutomaticSize,
        LayoutOrder = options.LayoutOrder,
        Text = text,
        TextSize = options.TextSize or style[1],
        TextScaled = false,
        FontFace = options.FontFace or Font.fromName(style[2], style[3] or Enum.FontWeight.Regular),
        TextColor3 = options.Color or Theme.Text,
        TextGradient = options.Gradient,
        StrokeThickness = options.Stroke or 2,
        TextXAlignment = options.Align or Enum.TextXAlignment.Left,
        TextYAlignment = options.Vertical or Enum.TextYAlignment.Center,
        TextWrapped = options.Wrap or false,
        TextTruncate = if options.Wrap then Enum.TextTruncate.None else Enum.TextTruncate.AtEnd,
        RichText = false,
        ZIndex = options.ZIndex or 5
    })
    label.Name = options.Name or "Label"
    return label
end

-- Size related copy from its contents, then position the group as a whole. Perimeter
-- clearance belongs to the containing panel or scroller.
function UI.TextStack(scope, lines, x, y, w, options)
    local options = options or {}
    local children = {}
    for index, line in lines do
        local labelOptions = table.clone(line.Options or {})
        labelOptions.AutomaticSize = Enum.AutomaticSize.Y
        labelOptions.LayoutOrder = index
        labelOptions.Align = labelOptions.Align or options.Align
        labelOptions.Vertical = Enum.TextYAlignment.Top
        local label = UI.Text(scope, line.Text, 0, 0, w, 0, line.Role, labelOptions)
        if options.MeasureWrapped and labelOptions.Wrap then
            -- AutomaticSize can under-measure wrapped copy inside a scaled scroller. Keep
            -- the native label, but give it a content-measured minimum height.
            local alive, generation = true, 0
            local function measure()
                generation += 1
                local request = generation
                task.spawn(function()
                    local parameters = Instance.new("GetTextBoundsParams")
                    parameters.Text, parameters.Font = label.Text, label.FontFace
                    parameters.Size, parameters.Width = label.TextSize, w
                    local ok, bounds = pcall(
                        game:GetService("TextService").GetTextBoundsAsync,
                        game:GetService("TextService"),
                        parameters
                    )
                    parameters:Destroy()
                    if alive and request == generation and ok then
                        label.Size = UDim2.fromOffset(w, math.ceil(bounds.Y))
                    end
                end)
            end
            table.insert(scope, function()
                alive = false
            end)
            for _, property in { "Text", "TextSize", "FontFace" } do
                table.insert(scope, label:GetPropertyChangedSignal(property):Connect(measure))
            end
            measure()
        end
        table.insert(children, label)
    end

    return scope:Block({
        Name = options.Name or "TextStack",
        Position = UDim2.fromOffset(x, y),
        AnchorPoint = Vector2.new(0, if options.CenterY then 0.5 else 0),
        Size = UDim2.fromOffset(w, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Padding = UDim.new(0, options.Gap or 0),

        [Children] = children
    })
end

function UI.Padding(scope, left, top, right, bottom)
    return scope:New "UIPadding" {
        PaddingLeft = UDim.new(0, left),
        PaddingTop = UDim.new(0, top),
        PaddingRight = UDim.new(0, right),
        PaddingBottom = UDim.new(0, bottom)
    }
end

function UI.Passive(scope, title, description, x, y, w, h, deviceScale)
    return UI.Panel(scope, "Passive", x, y, w, h, {
        scope:ScrollingFrame({
            Name = "PassiveCopy",
            UIScale = deviceScale,
            Size = UDim2.fromOffset(w, h),
            CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ClipsDescendants = true,
            Padding = UDim.new(),
            ScrollBarThickness = 4,
            ScrollBarImageColor3 = Theme.Muted,

            [Children] = {
                UI.Padding(scope, 12, 6, 16, 6),
                UI.TextStack(scope, {
                    {
                        Text = title,
                        Role = "Meta",
                        Options = { Color = Theme.Gradients.BrightBlue.Keypoints[1].Value }
                    },
                    { Text = description, Role = "Description", Options = { Wrap = true } }
                }, 0, 0, w - 28, { Name = "PassiveText", Gap = 2, MeasureWrapped = true })
            }
        })
    }, { Black = true })
end

function UI.Panel(scope, name, x, y, w, h, children, options)
    local options = options or {}
    local gradient = options.Gradient
    local fill = options.Fill or (if options.Black then Theme.Black else Theme.Panel)
    local framed = not options.Black or options.BorderColor ~= nil
    local edge = options.BorderColor
        or (if gradient then gradient.Keypoints[#gradient.Keypoints].Value:Lerp(Color3.new(), 0.6) else Theme.Edge)
    local surface
    if framed and options.OuterStroke ~= false then
        -- Keep the native inset light edge / outer dark edge as one family.
        surface = scope:DarkGraySurface({
            BackgroundColor3 = fill,
            BackgroundTransparency = options.Transparency or 0,
            StrokeColor = edge,
            StrokeTransparency = 0.25,
            CornerRadius = UDim.new(0, 6)
        })[1]
    else
        surface = scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = fill,
            BackgroundTransparency = options.Transparency or 0,
            BorderSizePixel = 0,

            [Children] = {
                scope:New "UICorner" {
                    CornerRadius = UDim.new(0, 6)
                },
                if framed
                    then scope:Stroke({
                        Thickness = 2,
                        Color = edge,
                        CornerRadius = UDim.new(0, 6)
                    })
                    else nil
            }
        }
    end
    surface.Name = "Surface"
    surface.ZIndex = -20
    if gradient then
        -- A separate translucent fill preserves the source colors and the dark base.
        scope:New "Frame" {
            Name = "GradientFill",
            Parent = surface,
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Color3.new(1, 1, 1),
            BackgroundTransparency = options.Transparency or 0,
            BorderSizePixel = 0,
            ZIndex = -110,

            [Children] = {
                scope:New "UICorner" {
                    CornerRadius = UDim.new(0, 6)
                },
                scope:New "UIGradient" {
                    Color = gradient,
                    Transparency = NumberSequence.new(options.Fade or 1, options.FadeEnd or 0.7),
                    Rotation = options.Rotation or 0
                }
            }
        }
    end

    return UI.Frame(scope, name, x, y, w, h, { surface, children }, { ClipsDescendants = options.Clip or false })
end

function UI.SurfaceOptions(gradient, selected)
    return {
        Gradient = gradient,
        Fill = Color3.fromRGB(10, 10, 10),
        Fade = 1,
        FadeEnd = if selected then 0.35 else 0.86,
        Rotation = 0,
        BorderColor = gradient.Keypoints[#gradient.Keypoints].Value:Lerp(Color3.new(), if selected then 0.3 else 0.75)
    }
end

function UI.Line(scope, x, y, w, color)
    return UI.Frame(scope, "Divider", x, y, w, 2, nil, {
        BackgroundTransparency = 0,
        BackgroundColor3 = color or Theme.Edge
    })
end

function UI.Icon(scope, icon, x, y, size, gradient)
    return scope:Icon_26px({
        Size = UDim2.fromOffset(size, size),
        Position = UDim2.fromOffset(x, y),
        Icon = Images.Icons_26px[icon] or icon,
        ImageGradient = gradient
    })
end

function UI.Badge(scope, text, x, y, w, color, h, options)
    local options = options or {}
    local h = h or 26
    local inset = if options.Icon then 34 else 8

    return UI.Panel(scope, "Status", x, y, w, h, {
        if options.Icon
            then UI.Icon(
                scope,
                options.Icon,
                if text == "" then (w - 18) / 2 else 10,
                (h - 18) / 2,
                18,
                options.IconGradient
            )
            else nil,
        if text ~= ""
            then UI.Text(scope, text, inset, 0, w - inset - 8, h, options.Role or "Meta", {
                Align = Enum.TextXAlignment.Center,
                Color = color
            })
            else nil
    }, {
        Black = true,
        Fill = Color3.fromRGB(8, 8, 8),
        Gradient = options.Gradient,
        Fade = 0.55,
        BorderColor = options.BorderColor or Color3.new(),
        OuterStroke = false
    })
end

function UI.Marker(scope, text, x, y, size, gradient, icon)
    return UI.Frame(scope, "StageMarker", x, y, size, size, {
        scope:New "UICorner" {
            CornerRadius = UDim.new(1, 0)
        },
        scope:New "UIStroke" {
            Thickness = 2,
            Color = Color3.new()
        },
        scope:New "UIGradient" {
            Color = gradient,
            Rotation = 90
        },
        if icon
            then UI.Icon(scope, icon, size * 0.2, size * 0.2, size * 0.6)
            else UI.Text(scope, text, 0, 0, size, size, if size > 32 then "Section" else "Meta", {
                Align = Enum.TextXAlignment.Center
            })
    }, { BackgroundTransparency = 0, BackgroundColor3 = Color3.new(1, 1, 1) })
end

function UI.BriefingRow(scope, title, description, icon, gradient, x, y, w)
    return UI.Panel(scope, "BriefingRow", x, y, w, 64, {
        UI.Panel(scope, "IconBacking", 12, 12, 40, 40, { UI.Icon(scope, icon, 9, 9, 22, gradient) }, {
            Gradient = gradient,
            Fade = 0.7,
            FadeEnd = 0.9
        }),
        UI.TextStack(scope, {
            { Text = title, Role = "Label", Options = { Color = gradient.Keypoints[1].Value } },
            { Text = description, Role = "Description", Options = { Wrap = true } }
        }, 68, 32, w - 80, { Name = "BriefingCopy", CenterY = true, Gap = 2 })
    }, { Black = true })
end

function UI.Header(scope, title, subtitle, x, y, w, gradient, badge, badgeWidth, options)
    local options = options or {}
    local h = options.Height
        or (if subtitle then Theme.Header.Paired elseif badge then Theme.Header.Badged else Theme.Header.Single)
    local reserve = if badge then (badgeWidth or 130) + 20 else 0
    local inset = if options.Icon then 54 else 14
    local hue = gradient.Keypoints[#gradient.Keypoints].Value

    return UI.Panel(scope, "SectionHeader", x, y, w, h, {
        scope:Checkered({
            ImageColor3 = Color3.new(),
            ImageTransparency = 0.75,
            TileSize = UDim2.fromOffset(4, 4),

            [Children] = scope:New "UIGradient" {
                Transparency = NumberSequence.new(0, 1)
            }
        }),
        if options.Icon then UI.Icon(scope, options.Icon, 14, (h - 28) / 2, 28, options.IconGradient) else nil,
        UI.Text(
            scope,
            title,
            inset,
            if subtitle then 7 else 0,
            options.TitleWidth or w - inset - 14 - reserve,
            if subtitle then 25 else h,
            options.Role or "Card",
            { Color = options.Color }
        ),
        if subtitle
            then UI.Text(scope, subtitle, inset, 26, w - inset - 14 - reserve, 18, options.SubRole or "Meta", {
                Color = options.SubColor or gradient.Keypoints[1].Value
            })
            else nil,
        if badge
            then UI.Badge(
                scope,
                badge,
                w - (badgeWidth or 130) - 12,
                (h - 26) / 2,
                badgeWidth or 130,
                options.BadgeColor,
                26,
                { Icon = options.BadgeIcon }
            )
            else nil,
        options.Content
    }, {
        Gradient = gradient,
        Fade = 0.6,
        FadeEnd = 1,
        Rotation = 0,
        BorderColor = hue:Lerp(Color3.new(), 0.6)
    })
end

function UI.Subheader(scope, title, x, y, w, options)
    local options = options or {}
    local h = if options.Badge then Theme.Header.Badged else Theme.Header.Neutral
    local inset = if options.Icon then 38 else 12
    local reserve = if options.Badge then (options.BadgeWidth or 150) + 24 else 0

    return UI.Panel(scope, options.Name or "Subheader", x, y, w, h, {
        if options.Icon then UI.Icon(scope, options.Icon, 12, (h - 18) / 2, 18, options.IconGradient) else nil,
        UI.Text(scope, title, inset, 0, w - inset - 12 - reserve, h, "Label", { Color = options.Color or Theme.Muted }),
        if options.Badge
            then UI.Badge(
                scope,
                options.Badge,
                w - (options.BadgeWidth or 150) - 12,
                (h - 26) / 2,
                options.BadgeWidth or 150,
                options.BadgeColor
            )
            else nil
    }, {
        Gradient = options.Gradient,
        Fade = 0.85,
        FadeEnd = 0.94,
        Rotation = 0,
        Fill = Color3.fromRGB(26, 26, 26),
        BorderColor = if options.Gradient
            then options.Gradient.Keypoints[#options.Gradient.Keypoints].Value:Lerp(Color3.new(), 0.6)
            else Theme.Edge
    })
end

function UI.Pair(scope, title, subtitle, x, y, w, color)
    return UI.TextStack(scope, {
        { Text = title, Role = "Card", Options = { Color = color } },
        { Text = subtitle, Role = "Description", Options = { Color = Theme.Muted } }
    }, x, y, w, { Name = "TextPair" })
end

function UI.Button(scope, text, x, y, w, gradient, callback, options)
    local options = options or {}
    local textStyle = options.TextRole and Theme.Type[options.TextRole]

    return scope:PrimaryButton({
        Name = options.Name or (if type(text) == "string" then text else "Action"),
        Size = UDim2.fromOffset(w, options.Height or 56),
        Position = UDim2.fromOffset(x, y),
        AnchorPoint = Vector2.zero,
        Text = text,
        TextSize = if textStyle then textStyle[1] elseif (options.Height or 56) <= 44 then 18 else 20,
        FontFace = if textStyle then Font.fromName(textStyle[2], textStyle[3] or Enum.FontWeight.Regular) else nil,
        TextWrapped = false,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Gradient = gradient,
        Icon = options.Icon,
        IconSize = options.IconSize,
        TextXAlignment = options.Align,
        Outlined = options.Selected,
        Disabled = options.Disabled,
        InnerChildren = scope:Computed(function(use, scope)
            if not use(options.Attention) or use(options.Disabled) then
                return
            end

            return UI.ShineOutline(scope, use(gradient), 0.5)
        end),

        [OnEvent("Activated")] = function()
            if not peek(options.Disabled) and callback then
                callback()
            end
        end
    })
end

-- The native premium/claimable treatment: moving light within the existing edge. This is
-- opt-in, and never supplies the control's only visible border.
function UI.ShineOutline(scope, gradient, transparency)
    return scope:Stroke({
        Thickness = 2,
        Inset = 2,
        Color = Color3.new(1, 1, 1),
        Transparency = transparency or 0.75,
        CornerRadius = UDim.new(0, 6),
        ZIndex = 10,

        [Children] = scope:GradientShine({
            Color = gradient,
            Interval = 2,
            Speed = 0.5,
            Rotation = -90
        })
    })
end

function UI.ActionButton(scope, props, text, x, y, w, gradient, callback, options)
    local options = table.clone(options or {})
    local disabled = options.Disabled
    options.Disabled = scope:Computed(function(use)
        return use(disabled) or use(props.Busy) or props.OnAction == nil
    end)
    return UI.Button(scope, text, x, y, w, gradient, callback, options)
end

function UI.Track(scope, x, y, w, value, goal, gradient)
    local goal = math.max(goal or 0, 0)
    local ratio = if goal > 0 then math.clamp((value or 0) / goal, 0, 1) else 0

    return UI.Panel(scope, "Track", x, y, w, 12, {
        UI.Frame(scope, "Fill", 2, 2, math.max(0, (w - 4) * ratio), 8, {
            scope:New "UICorner" {
                CornerRadius = UDim.new(0, 3)
            },
            scope:New "UIGradient" {
                Color = gradient,
                Rotation = 90
            }
        }, { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0 })
    }, {
        Black = true,
        Fill = Color3.fromRGB(20, 20, 20),
        BorderColor = Color3.new(),
        OuterStroke = false
    })
end

function UI.Progress(scope, x, y, w, value, goal, gradient, caption, badgeWidth)
    local ratio = if (goal or 0) > 0 then math.clamp((value or 0) / goal, 0, 1) else 0
    local bw = badgeWidth or 144
    local track = w - bw - 16

    return UI.Frame(scope, "Progress", x, y, w, 32, {
        UI.Track(scope, 0, 10, track, value, goal, gradient),
        UI.Badge(
            scope,
            caption or `{value or 0} / {goal or 0} ({math.floor(ratio * 100)}%)`,
            track + 16,
            0,
            bw,
            if ratio >= 1 then Theme.Gradients.Green.Keypoints[1].Value else nil,
            32
        )
    })
end

function UI.Decal(scope, x, y, w, h, _gradient)
    -- Selected row decoration: a dark silhouette over the brighter end of its fill.
    return UI.Frame(scope, "Accent", x, y, w, h, {
        scope:WheelDesign({
            Size = UDim2.fromScale(1.1, 1.1),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            ImageColor3 = Color3.new(),
            ImageTransparency = 0.45,

            [Children] = scope:New "UIGradient" {
                Transparency = NumberSequence.new(1, 0)
            }
        })
    }, { ClipsDescendants = true })
end

function UI.AssetPreview(scope, name, x, y, w, h, gradient, children)
    return scope:PreviewWindow({
        Name = name,
        Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, h),
        AutomaticSize = Enum.AutomaticSize.None,
        Gradient = gradient,
        CornerRadius = UDim.new(0, 6),
        HidePreview = true,

        Content = UI.Frame(scope, "PreviewContent", 0, 0, w - 24, h - 24, {
            UI.Frame(scope, "Composition", -12, -12, w, h, children)
        })
    })
end

function UI.Slot(scope, reward, x, y, size, options)
    local options = options or {}

    return scope:Slot({
        Name = options.Name,
        Size = UDim2.fromOffset(size, size),
        Position = UDim2.fromOffset(x, y),
        Asset = reward.Asset,
        Data = reward.Data,
        Amount = reward.Amount,
        DisplayType = if options.Label == false then "Textless" else options.DisplayType,
        Header = options.Header or reward.Header,
        HeaderGradient = options.HeaderGradient,
        Selected = options.Selected,
        Outlined = options.Selected,
        Claimed = options.Claimed,
        Disabled = options.Disabled,
        HideIcons = if options.HideIcons == nil then true else options.HideIcons,
        ShowObtainments = false,

        [OnEvent("Activated")] = options.OnActivated
    })
end

function UI.Requirements(scope, requirements, amount, x, y, w, deviceScale)
    local owned, sufficient = {}, {}
    for index, requirement in requirements do
        owned[index] = requirement.Owned
        sufficient[index] = scope:Computed(function(use)
            return requirement.Owned >= requirement.Amount * use(amount)
        end)
    end

    return scope:RequirementScroller({
        UIScale = deviceScale,
        Size = UDim2.fromOffset(w, 124),
        Position = UDim2.fromOffset(x, y),
        Amount = amount,
        OnSlotActivated = function() end,
        RequirementStates = {
            Requirements = requirements,
            RequirementCount = #requirements,
            OwnedAmounts = owned,
            SufficientStatuses = sufficient
        },
        SlotSize = 110,
        ItemHeight = 96,
        ItemPadding = 24,

        [Children] = UI.Padding(scope, 12, 12, 12, 16),
        ScrollingDirection = Enum.ScrollingDirection.X,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Theme.Muted
    })
end

function UI.Rewards(scope, title, rewards, x, y, w, options)
    local options = options or {}
    local size = options.Size or Theme.RewardSlot
    local header = if options.Badge then 42 else 32
    local contentWidth = math.min(w - 16, #rewards * size + math.max(0, #rewards - 1) * 24 + 24)

    return UI.Panel(scope, "RewardGroup", x, y, w, header + size + 36, {
        UI.Text(scope, title, 12, 0, w - (if options.Badge then 180 else 24), header, "Label", { Color = Theme.Muted }),
        if options.Badge then UI.Badge(scope, options.Badge, w - 162, 8, 150) else nil,
        UI.Line(scope, 12, header, w - 24),
        scope:VirtualScroller({
            UIScale = options.DeviceScale,
            Name = "RewardScroller",
            Size = UDim2.fromOffset(contentWidth, size + 28),
            Position = UDim2.fromOffset((w - contentWidth) / 2, header + 4),
            ItemCount = #rewards,
            ItemHeight = size,
            ItemPadding = 24,

            [Children] = UI.Padding(scope, 12, 12, 12, 16),
            ScrollBarThickness = 4,
            ScrollBarImageColor3 = Theme.Muted,
            BackgroundTransparency = 1,
            ScrollingDirection = Enum.ScrollingDirection.X,
            RenderItem = function(rowScope, index)
                local reward = rewards[peek(index)]

                return UI.Frame(rowScope, "Reward", 0, 0, size, size, {
                    UI.Slot(rowScope, reward, 0, 0, size, { Claimed = options.Claimed })
                })
            end
        })
    }, { Black = true })
end

function UI.Stats(scope, rows, x, y, w, maximumHeight, deviceScale)
    if maximumHeight and #rows * 40 > maximumHeight then
        return UI.Panel(scope, "Stats", x, y, w, maximumHeight, {
            scope:VirtualScroller({
                UIScale = deviceScale,
                Size = UDim2.fromOffset(w, maximumHeight),
                ItemCount = #rows,
                ItemHeight = 40,
                ItemPadding = 0,
                BackgroundTransparency = 1,
                ScrollBarThickness = 4,
                ScrollBarImageColor3 = Theme.Muted,
                RenderItem = function(rowScope, index)
                    return UI.Stats(rowScope, { rows[index] }, 0, 0, w - 8)
                end
            })
        }, { Black = true })
    end
    local contents = {}
    for index, row in rows do
        local top = (index - 1) * 40
        table.insert(contents, UI.Text(scope, row[1], 12, top, w * 0.62 - 12, 40, "Meta", { Color = Theme.Muted }))
        table.insert(
            contents,
            UI.Text(scope, row[2], w * 0.62, top, w * 0.38 - 12, 40, "Meta", {
                Align = Enum.TextXAlignment.Right,
                Color = row[3]
            })
        )
        if index < #rows then
            table.insert(contents, UI.Line(scope, 12, top + 39, w - 24))
        end
    end

    return UI.Panel(scope, "Stats", x, y, w, #rows * 40, contents, { Black = true })
end

function UI.Empty(scope, text, x, y, w, h)
    return UI.Panel(scope, "EmptyState", x, y, w, h, {
        UI.Text(scope, text, 24, 16, w - 48, h - 32, "Body", {
            Wrap = true,
            Align = Enum.TextXAlignment.Center,
            Color = Theme.Muted
        })
    }, { Black = true })
end

function UI.MapImage(mapName, art)
    local info = Dependencies.Information.Maps.PreviewInfo[mapName] or {}

    return (if art then info.PreviewArt else info.PreviewImage) or ""
end

function UI.Map(scope, mapName, x, y, w, h, art, transparency)
    return scope:New "ImageLabel" {
        Name = "MapPreview",
        Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, h),
        BackgroundTransparency = 1,
        Image = UI.MapImage(mapName, art),
        ImageTransparency = transparency or 0,
        ScaleType = if art then Enum.ScaleType.Fit else Enum.ScaleType.Crop,

        [Children] = scope:New "UICorner" {
            CornerRadius = UDim.new(0, 6)
        }
    }
end

function UI.Unit(scope, asset, x, y, w, h, data, options)
    local options = options or {}
    local states = scope:UnitProcessor({
        Asset = asset,
        Data = data or { Asset = asset }
    })

    return scope:ModelDisplay({
        Name = "UnitPreview",
        Size = UDim2.fromOffset(w, h),
        Position = UDim2.fromOffset(x, y),
        AnchorPoint = Vector2.zero,
        Model = states.Model,
        ModelOffset = states.ViewportOffset,
        CameraDistance = options.CameraDistance or 12,
        CameraOffset = options.CameraOffset or Vector3.new(0, -0.4, 0),
        HasShadow = false,
        GradientTransparency = NumberSequence.new(0)
    })
end

-- Fullscreen focal models use the same camera-space renderer as EventView. ModelDisplay
-- remains appropriate for contained portraits and modal previews.
function UI.FeaturedUnit(scope, asset, x, y, w, h, props, options)
    local options = options or {}
    local absoluteSize = scope:Value(Vector2.zero)
    local viewportSize = scope:PropertyOf(workspace.CurrentCamera, "ViewportSize")

    return UI.Frame(scope, "FeaturedUnit", x, y, w, h, {
        scope:Computed(function(use, scope)
            if use(props.Visible) == false then
                return
            end
            local states = scope:UnitProcessor({
                Asset = asset,
                Data = { Asset = asset }
            })
            local intro = scope:Intro(8)
            local slowIntro = scope:Intro(6)

            return scope:ViewportModel({
                Size = UDim2.fromScale(1, 1),
                Model = states.Model,
                ViewportOffset = states.ViewportOffset,
                Distance = scope:Computed(function(use)
                    local scale = use(absoluteSize).Y / h
                    if scale <= 0 then
                        return options.Distance or 7.5
                    end
                    local sizeCorrection = use(viewportSize).Y / (1080 * scale)

                    return ((options.Distance or 7.5) + (1 - use(intro))) * sizeCorrection
                end),
                Offset = scope:Computed(function(use)
                    local alpha = 1 - use(intro)

                    return CFrame.new(0, -alpha, 0) * CFrame.fromOrientation(0, (options.Rotation or 0) + alpha, 0)
                end),
                OutlineColor = options.OutlineColor or Color3.new(),
                OutlineTransparency = options.OutlineTransparency or 0,
                FillColor = options.Color or Color3.new(),
                FillTransparency = slowIntro,
                LightColor = options.Color,
                LightBrightness = 0.25
            })
        end)
    }, { [Fusion.Out("AbsoluteSize")] = absoluteSize })
end

function UI.Search(scope, state, placeholder, x, y, w)
    return scope:TextBox({
        Size = UDim2.fromOffset(w, 44),
        Position = UDim2.fromOffset(x, y),
        Text = state,
        TextSize = 16,
        Icon = Images.Icons_26px.Search,
        PlaceholderText = placeholder
    })
end

function UI.QuantitySlider(scope, props)
    local scope = UI.Scope(scope)
    local sliderProps = table.clone(props)
    sliderProps.OnChange = nil
    sliderProps.OnDrag = nil
    sliderProps.PointerGradient = props.Gradient
    sliderProps.PointerContent = UI.Frame(scope, "Grip", 0, 0, 8, 16, {
        UI.Frame(scope, "Left", 1, 1, 2, 14, nil, {
            BackgroundTransparency = 0,
            BackgroundColor3 = Color3.fromRGB(60, 43, 5)
        }),
        UI.Frame(scope, "Right", 5, 1, 2, 14, nil, {
            BackgroundTransparency = 0,
            BackgroundColor3 = Color3.fromRGB(60, 43, 5)
        })
    }, { Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 11 })
    local slider = scope:Slider(sliderProps)
    local input = slider:FindFirstChildWhichIsA("TextButton")
    local inputService = game:GetService("UserInputService")
    local pointer

    local function commit(position)
        if peek(props.Disabled) or not props.OnChange then
            return
        end
        local minimum = peek(props.Min)
        local maximum = peek(props.Max)
        local step = peek(props.Step) or 1
        local alpha = math.clamp((position.X - input.AbsolutePosition.X) / math.max(input.AbsoluteSize.X, 1), 0, 1)
        local value = minimum + math.round(alpha * (maximum - minimum) / step) * step
        props.OnChange(math.clamp(value, minimum, maximum))
    end

    -- Preserve the native visual control while accepting short gestures between frames.
    table.insert(
        scope,
        input.InputBegan:Connect(function(event)
            if pointer or peek(props.Disabled) then
                return
            end
            if
                event.UserInputType ~= Enum.UserInputType.MouseButton1
                and event.UserInputType ~= Enum.UserInputType.Touch
            then
                return
            end
            pointer = event
            commit(event.Position)
        end)
    )
    table.insert(
        scope,
        inputService.InputChanged:Connect(function(event)
            if not pointer then
                return
            end
            if
                event == pointer
                or (
                    pointer.UserInputType == Enum.UserInputType.MouseButton1
                    and event.UserInputType == Enum.UserInputType.MouseMovement
                )
            then
                commit(event.Position)
            end
        end)
    )
    table.insert(
        scope,
        inputService.InputEnded:Connect(function(event)
            if not pointer then
                return
            end
            if
                event == pointer
                or (
                    pointer.UserInputType == Enum.UserInputType.MouseButton1
                    and event.UserInputType == Enum.UserInputType.MouseButton1
                )
            then
                commit(event.Position)
                pointer = nil
            end
        end)
    )
    table.insert(
        scope,
        inputService.WindowFocusReleased:Connect(function()
            pointer = nil
        end)
    )
    return slider
end

function UI.Tabs(scope, labels, selection, x, y, w, gradient, height)
    local height = height or 44
    local children = {}
    local width = (w - (#labels - 1) * 8) / math.max(#labels, 1)
    for index, label in labels do
        local selected = scope:Computed(function(use)
            return use(selection) == label
        end)
        table.insert(
            children,
            UI.Button(
                scope,
                label,
                (index - 1) * (width + 8),
                0,
                width,
                scope:Computed(function(use)
                    return if use(selected) then gradient else Theme.Gradients.Grey
                end),
                function()
                    selection:set(label)
                end,
                { Height = height }
            )
        )
    end

    return UI.Frame(scope, "Tabs", x, y, w, height, children)
end

function UI.Navigation(scope, labels, selection, x, y, w, h, gradient, deviceScale)
    local icons = {
        Items = "Backpack",
        Portals = "Compass",
        Equipment = "Shield",
        Skins = "Star",
        Accessories = "Crown",
        Mounts = "Friend",
        Skybound = "Compass",
        Tidekeeper = "Star",
        ["Ember King"] = "Fire",
        Wildwood = "Crown",
        Overview = "Compass",
        Contracts = "Quests",
        Members = "Friend",
        Vault = "Backpack",
        Settings = "Filter"
    }
    return UI.Panel(scope, "Navigation", x, y, w, h, {
        scope:VirtualScroller({
            UIScale = deviceScale,
            Name = "NavigationScroller",
            Size = UDim2.fromOffset(w - 8, h - 8),
            Position = UDim2.fromOffset(4, 4),

            [Children] = UI.Padding(scope, 10, 10, 14, 10),
            ItemCount = #labels,
            ItemHeight = 56,
            ItemPadding = 8,
            BackgroundTransparency = 1,
            ScrollBarThickness = 4,
            ScrollBarImageColor3 = Theme.Muted,
            RenderItem = function(rowScope, index)
                local label = labels[peek(index)]

                return UI.Button(
                    rowScope,
                    label,
                    0,
                    0,
                    w - 32,
                    rowScope:Computed(function(use)
                        return if use(selection) == label then gradient else Theme.Gradients.Grey
                    end),
                    function()
                        selection:set(label)
                    end,
                    {
                        Height = 56,
                        Align = Enum.TextXAlignment.Left,
                        Icon = Images.Icons_26px[icons[label]],
                        IconSize = UDim2.fromOffset(28, 28)
                    }
                )
            end
        })
    })
end

function UI.Shell(scope, props, title, gradient, w, h, children, header, icon)
    return scope:Menu({
        Name = title,
        Title = title,
        TitleTextSize = Theme.Type.Title[1],
        HeaderIcon = icon,
        Size = UDim2.fromOffset(w, h),
        DeviceScale = props.DeviceScale,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Gradient = gradient,
        Visible = props.Visible,
        OnClose = props.OnClose,
        Parent = props.Parent,

        HeaderChildren = header,

        [Children] = UI.Frame(scope, "Content", 16, 12, w - 32, h - 92, children)
    })
end

function UI.Screen(scope, props, title, gradient, children, background)
    local root = scope:Value()
    if background then
        local host = scope:AncestorOfClass(root, "ScreenGui")
        local enabled = scope:PropertyOf(host, "Enabled")
        scope:Observer(scope:Computed(function(use, scope)
            if not use(enabled) or use(props.Visible) == false then
                return
            end

            return scope:ViewportGui({
                Transparency = 0,
                LightInfluence = 0,
                Distance = 20,
                ZOffset = -10,

                [Children] = background(scope)
            })
        end))
    end

    return root:set(UI.Frame(scope, title, 0, 0, 1920, 1080, {
        scope:New "UIScale" {
            Scale = props.DeviceScale or scope:DeviceScale()
        },
        scope:MenuHeader({
            Text = title,
            TextSize = 30,
            Icon = Images.MenuIcons[title],
            Position = UDim2.fromOffset(72, 32),
            Gradient = gradient,
            ZIndex = 10
        }),
        scope:CloseButton({
            Position = UDim2.fromOffset(1870, 66),
            AnchorPoint = Vector2.new(0.5, 0.5),
            ZIndex = 10,

            [OnEvent("Activated")] = props.OnClose
        }),
        UI.Frame(scope, "Content", 48, 160, 1824, 872, children)
    }, {
        Position = props.Position or UDim2.fromScale(0.5, 0.5),
        AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5),
        Parent = props.Parent,
        Visible = props.Visible
    }))
end

return UI
