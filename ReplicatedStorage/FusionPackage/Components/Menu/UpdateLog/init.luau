local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnChange = Fusion.OnChange
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Menu = require(Package.Components.Base.Menu),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    VirtualMapScroller = require(Package.Components.Base.VirtualMapScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    Checkered = require(Package.Components.Patterns.Checkered),
    LogoVector = require(Package.Components.Decals.LogoVector),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    UpdateLogProcessor = require(Package.Components.Processors.UpdateLog),
    SettingProcessor = require(Package.Components.Processors.Setting),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    AssetSorter = require(Package.Components.Processors.Sorters.Assets),
    DropdownActionsPrompt = require(Package.Components.Prompts.DropdownWindow.Actions)
}
type Properties = {
    SelectedQuest: Fusion.UsedAs<string>?,
    SelectedCategory: Fusion.UsedAs<string>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local currentUpdate = Dependencies.Information.Update
    local selectedUpdate = scope:Value(currentUpdate)
    local logStates = scope:UpdateLogProcessor(selectedUpdate)
    local isDisplayedOnLogin = scope:SettingProcessor("DisplayUpdateLog")

    -- Styling
    local intro = scope:Intro(6)
    local component = scope:Value()
    local inputPosition = scope:Spring(scope:InputPosition(component), 60)
    local gradient = logStates.Gradient
    local paddingRight = scope:Value(UDim.new())

    -- Scroller
    local mainCanvasPosition = scope:Value(Vector2.zero)
    local sideCanvasPosition = scope:Value(Vector2.zero)
    local canvasPosition = scope:Value(Vector2.zero)

    scope:Observer(canvasPosition):onChange(function()
        local canvasPosition = peek(canvasPosition)
        mainCanvasPosition:set(canvasPosition)
        sideCanvasPosition:set(canvasPosition)
    end)

    local mainCanvasSize = scope:Value()
    local sideCanvasSize = scope:Value()
    local maxCanvasSize = scope:Computed(function(use, scope: typeof(scope))
        local mainCanvasSize = use(mainCanvasSize) or UDim2.new()
        local sideCanvasSize = use(sideCanvasSize) or UDim2.new()
        local x = math.max(mainCanvasSize.X.Offset, sideCanvasSize.X.Offset)
        local y = math.max(mainCanvasSize.Y.Offset, sideCanvasSize.Y.Offset)
        return UDim2.fromOffset(x, y)
    end)

    local mainLayout = scope:Computed(function(use, scope: typeof(scope))
        local output = { { Type = "Header" } }

        -- Features
        local features = use(logStates.Features)
        for _, featureInfo in features do
            local title, description = featureInfo.Title, featureInfo.Description
            local subtitle = featureInfo.Subtitle

            if subtitle then
                table.insert(output, { Type = "LargeLabels", Text = title, SubText = subtitle })
            else
                table.insert(output, { Type = "LargeLabel", Text = title })
            end

            if type(featureInfo.Description) == "table" then
                for _, text in description do
                    table.insert(output, { Type = "SubLabel", Text = `• {text}` })
                end
            else
                table.insert(output, { Type = "SubLabel", Text = `• {description}` })
            end
        end

        -- Gamemodes
        local gamemodes = use(logStates.Gamemodes)
        table.insert(output, {
            Type = "LargeLabels",
            Text = `Featured Gamemodes`,
            SubText = "Clear brand-new content and earn exclusive rewards!"
        })

        for index, gamemodeInfo in gamemodes do
            local queueData, reward = gamemodeInfo.QueueData, gamemodeInfo.Reward
            local alignment = if index % 2 == 1 then "Left" else "Right"
            table.insert(output, {
                Type = "FeaturedGamemode",
                QueueData = queueData,
                Reward = reward,
                Alignment = alignment
            })
        end

        -- Events
        local events = use(logStates.Events)
        table.insert(output, {
            Type = "LargeLabels",
            Text = `{#events} Update Events`,
            SubText = "Click on any event to learn more!"
        })

        for rowIndex = 1, math.ceil(#events / 2) do
            local rowEvents = {}
            table.insert(output, { Type = "EventRow", Events = rowEvents })

            for index = -1, 0 do
                local itemIndex = (rowIndex * 2) + index
                table.insert(rowEvents, events[itemIndex])
            end
        end
        return output
    end)
    local sideLayout = scope:Computed(function(use, scope: typeof(scope))
        local output = {}

        -- Assets
        local assetOrder = {
            { Type = "Unit%s", Assets = logStates.SortedUnits },
            { Type = "Equipment", Assets = logStates.SortedEquipment },
            { Type = "Skin%s", Assets = logStates.SortedSkins },
            { Type = "Mount%s", Assets = logStates.SortedMounts },
            { Type = "Emote%s", Assets = logStates.SortedEmotes },
            { Type = "Accessory", Assets = logStates.SortedAccessory }
        }
        for _, info in assetOrder do
            local assetType, sortedAssets = info.Type, use(info.Assets)
            if #sortedAssets == 0 then
                continue
            end

            local suffix = if #sortedAssets == 1 then "" else "s"
            local displayType = if assetType == "Accessory" and #sortedAssets ~= 1 then "Accessories" else assetType
            table.insert(output, { Type = "Label", Text = `{#sortedAssets} New {string.format(displayType, suffix)}` })

            for rowIndex = 1, math.ceil(#sortedAssets / 2) do
                local slots = {}
                table.insert(output, { Type = "SlotRow", Slots = slots })

                for index = -1, 0 do
                    local itemIndex = (rowIndex * 2) + index
                    local asset = sortedAssets[itemIndex]
                    if asset then
                        table.insert(slots, {
                            Asset = asset
                        })
                    end
                end
            end
        end
        return output
    end)
    local mainProperties = Utils.merge(props, {
        Layout = mainLayout,
        LogStates = logStates
    })
    local sideProperties = Utils.merge(props, {
        Layout = sideLayout,
        LogStates = logStates
    })

    -- Functions
    local function promptDisplaySetting()
        local options = { "Shown on login", "Hidden on login" }
        local actions = {}

        for index, option in options do
            table.insert(actions, {
                Text = option,
                Gradient = gradient,
                TextSize = 22,
                FontFace = Font.fromName("FredokaOne"),
                OnActivated = function()
                    Actions.ChangeSetting("DisplayUpdateLog", index == 1)
                end
            })
        end

        scope:DropdownActionsPrompt({
            AnchorPoint = Vector2.new(0.5, 0),
            Constructor = Components.DarkGrayButton,
            Actions = actions,
            StackOrder = 10
        })
    end
    local function promptUpdateDropdown()
        local options = {}
        local actions = {}

        for update in Dependencies.Information.UpdateLog do
            table.insert(options, tonumber(update))
        end
        -- The current update also has generated event/asset content before written notes
        -- exist.
        if not table.find(options, currentUpdate) then
            table.insert(options, currentUpdate)
        end
        table.sort(options)

        for index, option in options do
            table.insert(actions, {
                Text = `Update {option}`,
                Gradient = gradient,
                TextSize = 22,
                FontFace = Font.fromName("FredokaOne"),
                OnActivated = function()
                    selectedUpdate:set(option)
                end
            })
        end

        scope:DropdownActionsPrompt({
            AnchorPoint = Vector2.new(0.5, 0),
            Constructor = Components.DarkGrayButton,
            Actions = actions,
            StackOrder = 10
        })
    end

    return component:set(scope:Menu({
        Size = Constants.Size.Menu + UDim2.fromOffset(80, 40),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = "Update Log",
        Gradient = gradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        HeaderChildren = {
            scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                Padding = UDim.new(0, 8),

                [Children] = {
                    scope:DarkGrayButton({
                        Size = UDim2.fromOffset(240, 48),
                        Position = UDim2.fromScale(1, 0.5),
                        AnchorPoint = Vector2.new(1, 0.5),
                        Gradient = gradient,
                        Icon = Images.Icons_26px.DownArrow,
                        Text = scope:Switch(isDisplayedOnLogin.Value)({
                            Default = "Shown on login",
                            [false] = "Hidden on login"
                        }),
                        TextSize = 22,
                        FontFace = Font.fromName("FredokaOne"),

                        [OnEvent("Activated")] = promptDisplaySetting
                    }),
                    scope:DarkGrayButton({
                        Size = UDim2.fromOffset(240, 48),
                        Position = UDim2.fromScale(1, 0.5),
                        AnchorPoint = Vector2.new(1, 0.5),
                        Gradient = gradient,
                        Icon = Images.Icons_26px.DownArrow,
                        Text = scope:Output(string.format, "Update %g", selectedUpdate),
                        TextSize = 22,
                        FontFace = Font.fromName("FredokaOne"),

                        [OnEvent("Activated")] = promptUpdateDropdown
                    })
                }
            })
        },

        OnClose = function()
            if props.OnClose then
                props.OnClose()
            end
            Actions.ToggleMenu("UpdateLog", false)
        end,

        [Children] = scope:StyledBlock({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,

            Content = scope:StyledScrollingFrame({
                CanvasSize = maxCanvasSize,
                ZIndex = -10,

                [OnChange("CanvasPosition")] = function(...)
                    canvasPosition:set(...)
                end,

                Overlay = scope:Block({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,

                    [Children] = {
                        scope:StyledScrollingFrame({
                            Size = UDim2.fromScale(1, 1),
                            CanvasSize = mainCanvasSize,
                            CanvasPosition = mainCanvasPosition,
                            ScrollBarImageTransparency = 1,
                            ScrollBarThickness = 0,
                            ScrollBarInset = UDim.new(),
                            ScrollingEnabled = false,
                            Active = false,
                            ScrollingFrameConstructor = Components.VirtualMapScroller,
                            PaddingBottom = UDim.new(0, 32),
                            ZIndex = -10,

                            ItemPadding = 8,
                            ItemKeys = scope:Computed(function(use, scope: typeof(scope))
                                local mainLayout = use(mainLayout)
                                local output = {}

                                for index, info in mainLayout do
                                    output[index] = info.Type
                                end
                                return output
                            end),
                            ItemMap = scope:Computed(function(use, scope: typeof(scope))
                                local moduleScripts = script.ScrollerItems:GetChildren()
                                local output = {}

                                for _, moduleScript in moduleScripts do
                                    local success, result = pcall(require, moduleScript)
                                    if not success then
                                        warn(result)
                                        continue
                                    end

                                    local success, result = pcall(result, mainProperties)
                                    if not success then
                                        warn(result)
                                        continue
                                    end

                                    output[moduleScript.Name] = result
                                end
                                return output
                            end),

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }),
                        scope:StyledScrollingFrame({
                            Size = UDim2.new(0, 320, 1, 0),
                            CanvasSize = sideCanvasSize,
                            CanvasPosition = sideCanvasPosition,
                            ScrollBarImageTransparency = 1,
                            ScrollBarThickness = 0,
                            ScrollBarInset = UDim.new(),
                            ScrollingEnabled = false,
                            Active = false,
                            ScrollingFrameConstructor = Components.VirtualMapScroller,
                            PaddingLeft = UDim.new(0, 12),
                            PaddingRight = UDim.new(0, 12),
                            PaddingBottom = UDim.new(0, 12),
                            LayoutOrder = 10,
                            ZIndex = -10,

                            ItemPadding = 8,
                            ItemKeys = scope:Computed(function(use, scope: typeof(scope))
                                local sideLayout = use(sideLayout)
                                local output = {}

                                for index, info in sideLayout do
                                    output[index] = info.Type
                                end
                                return output
                            end),
                            ItemMap = scope:Computed(function(use, scope: typeof(scope))
                                local moduleScripts = script.ScrollerItems:GetChildren()
                                local output = {}

                                for _, moduleScript in moduleScripts do
                                    local success, result = pcall(require, moduleScript)
                                    if not success then
                                        warn(result)
                                        continue
                                    end

                                    local success, result = pcall(result, sideProperties)
                                    if not success then
                                        warn(result)
                                        continue
                                    end

                                    output[moduleScript.Name] = result
                                end
                                return output
                            end)
                        })
                    }
                })
            }),
            Styling = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,

                [Children] = {
                    scope:RoundFrame({
                        Size = UDim2.new(1, 0, 1, 0),
                        BackgroundTransparency = 1,
                        Image = logStates.BackgroundImage,
                        ImageTransparency = 0.9,
                        CornerRadius = Constants.CornerRadius.Menu,
                        CornerPosition = Vector2.yAxis,

                        DirectChildren = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:RoundFrame({
                                Size = UDim2.new(1, 0, 1, 0),
                                BackgroundTransparency = 0.5,
                                CornerRadius = Constants.CornerRadius.Menu,
                                CornerPosition = Vector2.yAxis,

                                [Children] = scope:New "UIGradient" {
                                    Color = gradient,
                                    Transparency = NumberSequence.new(1, 0),
                                    Rotation = 90
                                }
                            })
                        },
                        [Children] = {
                            scope:Shine({
                                Size = UDim2.fromScale(2.5, 2.5),
                                Position = scope:Lerp(
                                    UDim2.fromScale(0.5, 0),
                                    scope:Computed(function(use, scope: typeof(scope))
                                        local inputPosition = use(inputPosition) or Vector2.zero
                                        return UDim2.fromScale(0.5 + inputPosition.X * 0.1, 0 + inputPosition.Y * 0.1)
                                    end),
                                    intro
                                ),
                                AnchorPoint = Vector2.new(0.5, 0.7),
                                Transparency = 0.75,
                                Gradient = scope:Output(Utils.overlay, gradient),

                                [Children] = scope:New "UIAspectRatioConstraint" {}
                            }),
                            scope:DirectionalSpecks({
                                Gradient = gradient,
                                Direction = -Vector2.yAxis,
                                Count = 12,
                                ClipsDescendants = true,
                                ZIndex = 100
                            })
                        }
                    }),
                    scope:RoundFrame({
                        Size = scope:Computed(function(use, scope: typeof(scope))
                            local paddingRight = use(paddingRight) or UDim.new()
                            return UDim2.new(0, 320 + paddingRight.Offset, 1, 0)
                        end),
                        BackgroundColor3 = Colors.Black,
                        CornerRadius = Constants.CornerRadius.Menu,
                        CornerPosition = Vector2.one,
                        LayoutOrder = 10
                    })
                }
            })
        })
    }))
end
