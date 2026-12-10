local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local ButtonBase = require(Package.Components.Base.Button)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Block = require(Package.Components.Base.Block),
    ButtonBase = require(Package.Components.Base.Button),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Container = require(Package.Components.Base.Container),
    DarkTag = require(Package.Components.Labels.DarkTag),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Shine = require(Package.Components.Effects.Shine),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SlotBackground = require(Package.Components.Base.Slot.Background),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    MergedRewards = require(Package.Components.Processors.MergedRewards)
}
local Constructors = {
    Content = {
        Default = require(Package.Components.Base.Slot.Default),
        Unit = require(Package.Components.Base.Slot.Unit),
        Skin = require(Package.Components.Base.Slot.Skin),
        Item = require(Package.Components.Base.Slot.Item),
        Emote = require(Package.Components.Base.Slot.Emote),
        Mount = require(Package.Components.Base.Slot.Mount),
        Title = require(Package.Components.Base.Slot.Title),
        Enemy = require(Package.Components.Base.Slot.Enemy),
        Portal = require(Package.Components.Base.Slot.Portal),
        Payload = require(Package.Components.Base.Slot.Payload),
        Equipment = require(Package.Components.Base.Slot.Equipment),
        Accessory = require(Package.Components.Base.Slot.Accessory),
        ProfileBanner = require(Package.Components.Base.Slot.ProfileBanner)
    },
    Empty = {
        Default = require(Package.Components.Base.Slot.Empty),
        Unit = require(Package.Components.Base.Slot.Unit.Empty),
        Skin = require(Package.Components.Base.Slot.Skin.Empty),
        Item = require(Package.Components.Base.Slot.Item.Empty),
        Equipment = require(Package.Components.Base.Slot.Equipment.Empty),
        Accessory = require(Package.Components.Base.Slot.Accessory.Empty)
    }
}

-- Content constructors use different animation channels. Unlisted constructors keep both
-- channels so new slot types preserve the existing default behavior.
local viewportAnimations = table.freeze({ ViewportScale = true })
local hoverAnimations = table.freeze({ HoverSpring = true })
local ContentAnimations = {
    [Constructors.Content.Default] = viewportAnimations,
    [Constructors.Content.Item] = viewportAnimations,
    [Constructors.Content.Equipment] = viewportAnimations,
    [Constructors.Content.Title] = viewportAnimations,
    [Constructors.Content.ProfileBanner] = viewportAnimations,
    [Constructors.Content.Portal] = viewportAnimations,
    [Constructors.Content.Unit] = hoverAnimations,
    [Constructors.Content.Skin] = hoverAnimations,
    [Constructors.Content.Emote] = hoverAnimations,
    [Constructors.Content.Mount] = hoverAnimations,
    [Constructors.Content.Enemy] = hoverAnimations,
    [Constructors.Content.Payload] = hoverAnimations,
    [Constructors.Content.Accessory] = hoverAnimations
}

export type Properties = ButtonBase.Properties & AssetDataProcessor.Properties & {
    AssetStates: AssetDataProcessor.State?,
    AssetType: Fusion.UsedAs<string>,
    DisplayType: Fusion.UsedAs<string>,
    SlotNumber: Fusion.UsedAs<number>?,

    ContentRotation: Fusion.UsedAs<number>?,
    ContentVisible: Fusion.UsedAs<boolean>?,
    Selected: Fusion.UsedAs<boolean>?,
    Outlined: Fusion.UsedAs<boolean>?,
    Disabled: Fusion.UsedAs<boolean>?,
    Claimed: Fusion.UsedAs<boolean>?,
    Selling: Fusion.UsedAs<boolean>?,
    Shining: Fusion.UsedAs<boolean>?,
    Hidden: Fusion.UsedAs<boolean>?,

    Header: Fusion.UsedAs<string>?,
    HeaderGradient: Fusion.UsedAs<ColorSequence>?,
    Label: Fusion.UsedAs<string>?,
    LabelGradient: Fusion.UsedAs<ColorSequence>?,

    SlotContent: Fusion.UsedAs<{ [any]: Fusion.Child }>?,
    TextContent: Fusion.UsedAs<{ [any]: Fusion.Child }>?,
    OuterContent: Fusion.UsedAs<{ [any]: Fusion.Child }>?,
    InnerContent: Fusion.UsedAs<{ [any]: Fusion.Child }>?,

    HideIcons: Fusion.UsedAs<boolean>?,
    Icons: Fusion.UsedAs<{
        [number]: {
            Icon: Fusion.UsedAs<string>,
            Gradient: Fusion.UsedAs<ColorSequence>?,
            Tooltip: Fusion.UsedAs<string>?
        }
    }>?,

    Rarity: Fusion.UsedAs<string>?,
    StrokeThickness: Fusion.UsedAs<number>?,
    StrokeGradient: Fusion.UsedAs<ColorSequence>?,
    StrokeZIndex: Fusion.UsedAs<number>?,
    TooltipAlignment: Fusion.UsedAs<Enum.HorizontalAlignment>?,
    ShowObtainments: Fusion.UsedAs<boolean>?,

    Scale: Fusion.UsedAs<number>?,
    DragOffset: Fusion.UsedAs<Vector2>?,
    InnerChildren: Fusion.Child
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(100, 100),
    Position = UDim2.new(),
    AnchorPoint = Vector2.zero,
    LabelGradient = Colors.Gradients.BrightYellow,
    DisableScaling = true
}

local EMPTY_ICON_KEYS = table.freeze({})

-- Keep entry scopes only for icons with content. A stable key set lets existing icons
-- update in place when another optional icon appears or disappears.
local function activeIconKeys(scope: Fusion.Scope, icons)
    local previousKeys = EMPTY_ICON_KEYS

    return scope:Computed(function(use)
        local entries = use(icons)
        local nextKeys = {}
        local changed = false

        if typeof(entries) == "table" then
            for key, parameters in entries do
                if use(parameters) ~= nil then
                    nextKeys[key] = true
                    if previousKeys[key] == nil then
                        changed = true
                    end
                end
            end
        end

        if not changed then
            for key in previousKeys do
                if nextKeys[key] == nil then
                    changed = true
                    break
                end
            end
        end

        if changed then
            previousKeys = table.freeze(nextKeys)
        end
        return previousKeys
    end)
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- debug.profilebegin("SlotBaseInit")

    -- States
    local assetStates: AssetDataProcessor.State = props.AssetStates or scope:AssetDataProcessor(props)
    local assetType = scope:Fallback(assetStates.Type, props.AssetType)
    local contentConstructor = scope:Switch(assetType)(Constructors.Content)
    local emptyConstructor = scope:Switch(assetType)(Constructors.Empty)
    local isVisible = scope:IsNotEqual(props.Visible, false)
    local _hasIcons = scope:IsFilled(props.Icons)
    local hasText = scope:IsNotEqual(props.DisplayType, "Textless")

    local hasObtainments = scope:IsNotEqual(assetStates.Type, "Enemy")
    local isObtainable = scope:Computed(function(use)
        local info = use(assetStates.Info) or {}
        return info.Unobtainable ~= true
    end)
    local showObtainments = scope:And(
        hasObtainments,
        isObtainable,
        scope:Fallback(props.ShowObtainments, scope:IsInvalid(props[OnEvent("Activated")]))
    )

    -- Button States
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button, nil, nil, nil, { UIScale = true })
    local uiScale = scope:Spring(
        scope:Computed(function(use, scope)
            local uiScale = use(buttonStates.UIScale)
            local _isSlotFilled = use(assetStates.HasAsset)
            local isClaimed = use(props.Claimed)
            local scale = use(props.Scale) or 1

            if isClaimed then
                scale *= 0.9
            end
            return uiScale * scale
        end),
        Constants.Spring.Speed,
        Constants.Spring.Damping
    )

    -- Styling
    local slotContent = scope:Computed(function(use, scope: typeof(scope))
        local constructor = use(contentConstructor)

        if use(isVisible) and use(assetStates.HasAsset) and constructor ~= nil then
            local animations = ContentAnimations[constructor]
            local contentProps = Utils.merge(props, {
                AssetStates = assetStates,
                UIScale = uiScale,
                ViewportScale = if animations == nil or animations.ViewportScale
                    then scope:Spring(
                        scope:Computed(function(use, scope: typeof(scope))
                            local isHovering = use(buttonStates.Hovering)
                            local isSelected = use(buttonStates.Selected)
                            return if isHovering then 1.2 elseif isSelected then 1.1 else 1
                        end),
                        Constants.Spring.Speed,
                        Constants.Spring.Damping
                    )
                    else nil,
                HoverSpring = if animations == nil or animations.HoverSpring
                    then scope:Spring(
                        scope:Computed(function(use, scope: typeof(scope))
                            return if use(buttonStates.Hovering) then 1 else 0
                        end),
                        Constants.Spring.Speed,
                        Constants.Spring.Damping
                    )
                    else nil,

                [Children] = {}
            })
            return constructor(scope, contentProps)
        end
    end)

    local rarityGradient = scope:TKeyOf(slotContent, { "Gradient" }, assetStates.Gradient)
    local name = scope:Fallback(props.Name, scope:TKeyOf(slotContent, { "Name" }, assetStates.Name, ""))
    local label = scope:Fallback(props.Label, scope:TKeyOf(slotContent, { "Label" }, ""))
    local header = scope:Fallback(props.Header, scope:TKeyOf(slotContent, { "Header" }, ""))
    local hasName = scope:IsNotEqual(name, "")
    local hasLabel = scope:IsNotEqual(label, "")
    local hasHeader = scope:IsNotEqual(header, "")
    local _hasLeftIcons = scope:IsNotEqual(props.DisplayType, "Hotbar")

    local component = button:set(scope:ButtonBase(Utils.merge(props, {
        [Keys.Tooltip] = scope:Fallback(
            scope:KeyOf(props.SlotContent, "Tooltip"),
            props[Keys.Tooltip],
            scope:KeyOf(slotContent, "Tooltip"),
            scope:Computed(function(use, scope: typeof(scope))
                if use(assetStates.HasAsset) and not use(props.Hidden) then
                    local AssetTooltip = require(Package.Components.Tooltips.AssetTooltip)
                    local tooltipProps = Utils.merge(props, props)
                    tooltipProps.Size = nil
                    tooltipProps.AutomaticSize = nil
                    tooltipProps.Position = nil
                    tooltipProps.Rotation = nil
                    tooltipProps.AnchorPoint = nil
                    tooltipProps.Content = nil
                    tooltipProps.Gradient = nil
                    tooltipProps.ShowObtainments = showObtainments
                    tooltipProps.AssetStates = assetStates
                    tooltipProps[Children] = nil
                    return AssetTooltip(scope, tooltipProps)
                end
            end)
        ),

        [OnEvent("Activated")] = function()
            local onActivated = peek(props[OnEvent("Activated")])
            if onActivated then
                onActivated()
            elseif peek(showObtainments) then
                local assetName = peek(assetStates.Asset)
                if assetName then
                    local assetData = peek(assetStates.Data)
                    Actions.PromptObtainments(assetName, assetData)
                end
            end
        end,

        Content = {
            scope:New "UIAspectRatioConstraint" {},

            Contents = scope:Computed(function(use, scope: typeof(scope))
                if use(isVisible) then
                    return scope:New "Frame" {
                        Size = scope:Lerp(UDim2.new(), UDim2.fromScale(1, 1), uiScale),
                        Position = scope:Computed(function(use, scope: typeof(scope))
                            local dragOffset = use(props.DragOffset) or Vector2.zero
                            return UDim2.new(0.5, dragOffset.X, 0.5, dragOffset.Y)
                        end),
                        Rotation = props.ContentRotation,
                        Visible = props.ContentVisible,
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 1,

                        [Children] = {
                            props.InnerChildren,

                            SlotBackground = scope:Computed(function(use, scope: typeof(scope))
                                if use(assetStates.HasAsset) then
                                    return scope:SlotBackground({
                                        Gradient = rarityGradient,
                                        ZIndex = -100
                                    })
                                end
                            end),

                            SlotContent = {
                                props.Content,
                                scope:KeyOf(slotContent, "Content"),
                                scope:KeyOf(props.SlotContent, "Content")
                            },

                            OuterContent = scope:New "Frame" {
                                Size = UDim2.fromScale(1.12, 1.08),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = 1,
                                ZIndex = 6,

                                [Children] = {
                                    props.OuterContent,
                                    scope:KeyOf(slotContent, "Outer"),
                                    scope:KeyOf(props.SlotContent, "Outer"),

                                    LeftIcons = scope:Block({
                                        Size = UDim2.fromScale(0.25, 0),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        Position = UDim2.new(0, 0, 0.5, 0),
                                        AnchorPoint = Vector2.new(0, 0.5),
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        ZIndex = 5,

                                        [Children] = {
                                            scope:KeyOf(slotContent, "LeftIcons"),
                                            scope:KeyOf(props.SlotContent, "LeftIcons"),

                                            Favorited = scope:Computed(function(use, scope: typeof(scope))
                                                if use(props.HideIcons) then
                                                    return
                                                end
                                                if not use(assetStates.Favorited) then
                                                    return
                                                end

                                                return scope:Icon_26px({
                                                    Icon = Images.Icons_26px.Star,
                                                    ImageGradient = Colors.Gradients.BrightYellow
                                                })
                                            end),
                                            Locked = scope:Computed(function(use, scope: typeof(scope))
                                                if use(props.HideIcons) then
                                                    return
                                                end
                                                if not use(assetStates.Locked) then
                                                    return
                                                end

                                                return scope:Icon_26px({
                                                    Icon = Images.Icons_26px.Locked,
                                                    ImageGradient = Colors.Gradients.White,
                                                    LayoutOrder = 10
                                                })
                                            end)
                                        }
                                    }),
                                    RightIcons = scope:Block({
                                        Size = UDim2.fromOffset(26, 26),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        Position = UDim2.fromScale(0.81, 0.055),
                                        AnchorPoint = Vector2.new(0.5, 0),
                                        ZIndex = 5,

                                        [Children] = {
                                            scope:KeyOf(slotContent, "RightIcons"),
                                            scope:KeyOf(props.SlotContent, "RightIcons"),

                                            scope:ForPairs(
                                                activeIconKeys(scope, props.Icons),
                                                function(use, scope: typeof(scope), index: number)
                                                    local parameters = scope:KeyOf(props.Icons, index)
                                                    local hasIcon = scope:IsValid(parameters)

                                                    return index,
                                                        scope:Computed(function(use, scope: typeof(scope))
                                                            if use(hasIcon) then
                                                                local icon = scope:KeyOf(parameters, "Icon")
                                                                local tooltip = scope:KeyOf(parameters, "Tooltip")
                                                                local gradient =
                                                                    scope:TKeyOf(
                                                                        parameters,
                                                                        { "Gradient" },
                                                                        Colors.Gradients.White
                                                                    )

                                                                return scope:Icon_26px({
                                                                    Icon = icon,
                                                                    ImageGradient = gradient,
                                                                    LayoutOrder = index,

                                                                    [Keys.Tooltip] = tooltip
                                                                })
                                                            end
                                                        end)
                                                end
                                            )
                                        }
                                    }),
                                    Header = scope:Computed(function(use, scope: typeof(scope))
                                        if not use(hasHeader) then
                                            return
                                        end

                                        return scope:DarkTag({
                                            Text = header,
                                            TextGradient = props.HeaderGradient,
                                            Gradient = scope:Fallback(props.HeaderGradient, rarityGradient),
                                            RichText = props.RichText,
                                            ZIndex = 5
                                        })
                                    end),
                                    Text = scope:Block({
                                        Size = UDim2.fromScale(1 / 1.12 - 0.10, 1),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        Position = UDim2.fromScale(0.86, 0.86),
                                        AnchorPoint = Vector2.one,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                        VerticalAlignment = Enum.VerticalAlignment.Bottom,
                                        ZIndex = 5,

                                        [Children] = {
                                            props.TextContent,
                                            scope:KeyOf(slotContent, "Text"),
                                            scope:KeyOf(props.SlotContent, "Text"),

                                            Label = scope:Computed(function(use, scope: typeof(scope))
                                                if use(hasText) and use(hasLabel) then
                                                    return scope:StyledTextLabel({
                                                        Size = UDim2.fromScale(1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        Text = label,
                                                        TextSize = 18,
                                                        TextWrapped = true,
                                                        TextXAlignment = Enum.TextXAlignment.Right,
                                                        TextYAlignment = Enum.TextYAlignment.Bottom,
                                                        TextGradient = props.LabelGradient,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        ),
                                                        RichText = false,
                                                        LayoutOrder = -100
                                                    })
                                                end
                                            end),
                                            Name = scope:Computed(function(use, scope: typeof(scope))
                                                if use(hasText) and use(hasName) then
                                                    return scope:StyledTextLabel({
                                                        Size = UDim2.new(1, 0, 0, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        Text = name,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        ),
                                                        TextSize = 14,
                                                        TextWrapped = true,
                                                        TextXAlignment = Enum.TextXAlignment.Right,
                                                        TextYAlignment = Enum.TextYAlignment.Bottom,
                                                        RichText = false,
                                                        LayoutOrder = 100
                                                    })
                                                end
                                            end)
                                        }
                                    })
                                }
                            },

                            InnerContent = scope:New "Frame" {
                                Size = UDim2.fromScale(0.88, 0.88),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = 1,
                                ZIndex = 5,

                                [Children] = {
                                    props.InnerContent,
                                    scope:KeyOf(slotContent, "Inner"),
                                    scope:KeyOf(props.SlotContent, "Inner")
                                }
                            },

                            Shine = scope:Computed(function(use, scope: typeof(scope))
                                if use(props.Shining) then
                                    return scope:New "Frame" {
                                        Size = UDim2.fromScale(1, 1),
                                        Position = UDim2.fromScale(1, 1),
                                        AnchorPoint = Vector2.one,
                                        BackgroundTransparency = 1,
                                        ZIndex = -1000,

                                        [Children] = scope:Shine({
                                            Size = scope:Lerp(
                                                UDim2.fromScale(2, 2),
                                                UDim2.fromScale(2.5, 2.5),
                                                uiScale
                                            ),
                                            Transparency = 0,
                                            Gradient = scope:ScrollingGradient({
                                                ColorSequence = rarityGradient
                                            }),
                                            Enabled = true
                                        })
                                    }
                                end
                            end),
                            Outlined = scope:Computed(function(use, scope: typeof(scope))
                                if use(props.Outlined) then
                                    return scope:Stroke({
                                        Thickness = 2,
                                        Color = Colors.White,
                                        Transparency = 0,
                                        CornerRadius = Constants.CornerRadius.Slot
                                    })
                                end
                            end),
                            scope:HoverStroke({
                                Thickness = 3,
                                Inset = 0,
                                Hovering = buttonStates.Hovering,
                                Gradient = rarityGradient,
                                CornerRadius = Constants.CornerRadius.Slot
                            }),

                            Disabled = scope:Computed(function(use, scope: typeof(scope))
                                if use(props.Disabled) then
                                    return scope:New "Frame" {
                                        Size = UDim2.fromScale(1, 1),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        BackgroundColor3 = Colors.Black,
                                        BackgroundTransparency = 0.5,

                                        [Children] = {
                                            scope:New "UICorner" {
                                                CornerRadius = Constants.CornerRadius.Slot
                                            }
                                        }
                                    }
                                end
                            end),
                            Claimed = scope:Computed(function(use, scope: typeof(scope))
                                if use(props.Claimed) then
                                    return scope:New "Frame" {
                                        Size = UDim2.fromScale(1, 1),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        BackgroundColor3 = Colors.Black,
                                        BackgroundTransparency = 0.5,
                                        ZIndex = 1000,

                                        [Children] = {
                                            scope:New "UICorner" {
                                                CornerRadius = Constants.CornerRadius.Slot
                                            },
                                            scope:New "ImageLabel" {
                                                Size = UDim2.fromScale(0.48, 0.48),
                                                Position = UDim2.fromScale(0.5, 0.5),
                                                AnchorPoint = Vector2.new(0.5, 0.5),
                                                BackgroundTransparency = 1,
                                                Image = Images.LargeCheck,
                                                ImageTransparency = 0.5
                                            }
                                        }
                                    }
                                end
                            end),
                            Selling = scope:Computed(function(use, scope: typeof(scope))
                                if use(props.Selling) then
                                    local mergedRewards = scope:MergedRewards(assetStates.SellRewards)

                                    return scope:New "Frame" {
                                        Size = UDim2.fromScale(1, 1),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        BackgroundColor3 = Colors.Black,
                                        BackgroundTransparency = 0.5,
                                        ZIndex = 1000,

                                        [Children] = {
                                            scope:New "UICorner" {
                                                CornerRadius = Constants.CornerRadius.Slot
                                            },
                                            scope:New "UIListLayout" {
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                SortOrder = Enum.SortOrder.LayoutOrder,
                                                Padding = UDim.new(-0.08, 0)
                                            },
                                            scope:ForPairs(
                                                scope:StableKeys(mergedRewards),
                                                function(use, scope: typeof(scope), index: number)
                                                    local rewardEntry = scope:KeyOf(mergedRewards, index)

                                                    return index,
                                                        scope:AssetIcon({
                                                            Size = UDim2.fromScale(0.56, 0.56),
                                                            Asset = scope:KeyOf(rewardEntry, "Asset"),
                                                            Amount = scope:KeyOf(rewardEntry, "Amount"),
                                                            LayoutOrder = index
                                                        })
                                                end
                                            )
                                        }
                                    }
                                end
                            end)
                        }
                    }
                end
            end),

            EmptySlot = scope:Computed(function(use, scope: typeof(scope))
                if use(isVisible) and not use(assetStates.HasAsset) then
                    return scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 0.2,
                        BackgroundColor3 = Colors.Black,
                        ZIndex = -1,

                        [Children] = {
                            scope:New "UIScale" {
                                Scale = uiScale
                            },
                            scope:New "UICorner" {
                                CornerRadius = Constants.CornerRadius.Slot
                            },
                            scope:Computed(function(use, scope: typeof(scope))
                                local constructor = use(emptyConstructor)
                                if constructor ~= nil then
                                    local contentProps = table.clone(props)
                                    contentProps[Children] = nil
                                    return constructor(scope, contentProps)
                                end
                            end)
                        }
                    }
                end
            end)
        }
    })))
    -- debug.profileend()
    return component
end
