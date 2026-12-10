local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Shared = require(Package.Shared)
local State = require(Package.State)
local TableUtils = require(game:GetService("ReplicatedStorage").Shared.Utils.Table)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    Menu = require(Package.Components.Base.Menu),
    Stroke = require(Package.Components.Base.Stroke),
    VirtualGrid = require(Package.Components.Base.VirtualGrid),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Checkered = require(Package.Components.Patterns.Checkered),
    Ring = require(Package.Components.Effects.Flipbook.Ring),
    Sparkle = require(Package.Components.Effects.Flipbook.Sparkle),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    MapProcessor = require(Package.Components.Processors.Map),
    GroupRank = require(Package.Components.Processors.GroupRank),
    SettingProcessor = require(Package.Components.Processors.Setting),
    InputBindingProcessor = require(Package.Components.Processors.InputBinding),

    TextInputPrompt = require(Package.Components.Prompts.Text),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    DropdownActionsPrompt = require(Package.Components.Prompts.DropdownWindow.Actions),
    DarkIconButton = require(Package.Components.Base.Button.DarkIcon),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),

    SettingLabel = require(script.Setting),
    KeybindLabel = require(script.Keybind)
}

type Properties = {
    Layout: Fusion.UsedAs<{
        [number]: {
            Category: string,
            Settings: {
                [number]: {
                    Setting: string,
                    DisplayName: string?,
                    Description: string?
                }
            }
        }
    }>,
    DefaultValues: Fusion.UsedAs<{
        [string]: any
    }>,
    Category: Fusion.UsedAs<string>?,
    Visible: Fusion.UsedAs<boolean>?,

    [any]: any
}
local Parameters = {
    Gradient = Colors.Gradients.BrightBlue
}
local MAX_SETTINGS_PRESETS = 5
local CategoryIcons = {
    All = Images.Icons_26px.Settings,
    Presets = Images.Icons_26px.Star,
    Gameplay = Images.Icons_26px.Evolve,
    Enemies = Images.Icons_26px.Skull,
    Units = Images.Icons_26px.Target,
    Graphics = Images.Icons_26px.Eye,
    Miscellaneous = Images.Icons_26px.More,
    Audio = Images.Icons_26px.Filter,
    Keybinds = Images.Icons_26px.Settings,
    Testing = Images.Icons_26px.Search
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local intro = scope:Intro(12, nil, nil, props.Visible)
    local searchText = scope:Value("")
    local selectedCategory = scope:Value(peek(props.Category) or "All")
    local localRank = scope:GroupRank(Players.LocalPlayer, Dependencies.Information.GroupId)
    local equippedSettingPreset = scope:TKeyOf(Dependencies.PlayerData, { "EquippedSettingPreset" })

    -- Jump to a requested category while the menu stays mounted
    if typeof(props.Category) == "table" then
        scope:Observer(props.Category):onChange(function()
            local category = peek(props.Category)
            if category then
                selectedCategory:set(category)
            end
        end)
    end
    -- The menu is built once and toggled via Visible; reset to a fresh state on each open
    -- so it behaves like a newly opened menu
    if props.Visible ~= nil then
        scope:Observer(props.Visible):onChange(function()
            if peek(props.Visible) then
                selectedCategory:set(peek(props.Category) or "All")
                searchText:set("")
            end
        end)
    end

    local categoryArray = scope:Computed(function(use, scope: typeof(scope))
        local categories = use(props.Layout) or {}
        local output = { "All" }

        for categoryIndex, categoryInfo in categories do
            if categoryInfo.RequiredRole then
                local roleRank = Dependencies.Information.RoleRanks[categoryInfo.RequiredRole] or 255
                if (use(localRank) or 0) < roleRank then
                    continue
                end
            end
            -- Keep original indices: category contents use index - 1.
            output[categoryIndex + 1] = categoryInfo.Category
        end
        return output
    end)

    local settingInfo = Dependencies.Information.Settings.Info
    local filteredLayout = scope:Computed(function(use, scope: typeof(scope))
        local categories = use(props.Layout) or {}
        local selectedCategory = use(selectedCategory)
        local searchText = use(searchText) or ""
        local lowerText = string.lower(searchText)
        local output = {}

        for categoryIndex, categoryInfo in categories do
            output[categoryIndex] = table.clone(categoryInfo)
            output[categoryIndex].Settings = {}
            output[categoryIndex].Keybinds = {}

            if categoryInfo.RequiredRole then
                local roleRank = Dependencies.Information.RoleRanks[categoryInfo.RequiredRole] or 255
                local localRank = use(localRank) or 0
                if localRank < roleRank then
                    continue
                end
            end

            for settingIndex, settingName in categoryInfo.Settings or {} do
                local info = settingInfo[settingName] or {}
                local displayName = string.lower(info.DisplayName or "")
                local description = string.lower(info.Description or "")
                if not string.find(displayName, lowerText) and not string.find(description, lowerText) then
                    continue
                end

                if info.RequiredRole then
                    local roleRank = Dependencies.Information.RoleRanks[info.RequiredRole] or 255
                    local localRank = use(localRank) or 0
                    if localRank < roleRank then
                        continue
                    end
                end
                table.insert(output[categoryIndex].Settings, settingName)
            end
            for _, inputName in categoryInfo.Keybinds or {} do
                local displayName = string.lower(Constants.KeybindDisplayNames[inputName] or inputName)
                if not string.find(displayName, lowerText) then
                    continue
                end

                table.insert(output[categoryIndex].Keybinds, inputName)
            end
        end
        return output
    end)

    -- Preset names participate in the same search as settings and keybinds.
    local presetSearch = scope:Computed(function(use)
        local lowerText = string.lower(use(searchText) or "")
        local matchesCategory = string.find("presets", lowerText, 1, true) ~= nil
        local presets = {}
        for index, preset in use(Shared.SettingsPresets) or {} do
            local name = string.lower(preset.Name or `Preset {index}`)
            if matchesCategory or string.find(name, lowerText, 1, true) then
                presets[index] = preset
            end
        end
        return { Presets = presets, Visible = matchesCategory or next(presets) ~= nil }
    end)
    local filteredPresets = scope:KeyOf(presetSearch, "Presets")

    -- Functions
    local function createPreset(index: number, name: string)
        scope:TextInputPrompt({
            Title = "New Settings Preset",
            Text = "What would you like to name this preset?",
            PlaceholderText = "Preset Name",
            AcceptText = "Create Preset",
            OnAccept = function(text: string)
                Actions.SettingsPreset_Save(text)
            end,
            OnCancel = function() end
        })
    end
    local function managePreset(index: number, name: string)
        scope:DropdownActionsPrompt({
            Actions = {
                {
                    Text = "Rename",
                    Gradient = Colors.Gradients.Grey,
                    Icon = Images.Icons_26px.Edit,
                    OnActivated = function()
                        scope:TextInputPrompt({
                            Title = "Rename Preset",
                            Text = "What would you like to rename this preset to?",
                            SubText = `(Current Name: {name})`,
                            AcceptText = "Rename",
                            OnAccept = function(text: string)
                                Actions.SettingsPreset_Rename(index, text)
                            end,
                            OnCancel = function() end
                        })
                    end
                },
                {
                    Text = "Delete",
                    Gradient = Colors.Gradients.Grey,
                    Icon = Images.Icons_26px.Trash,
                    OnActivated = function()
                        scope:ConfirmationPrompt({
                            Title = "Delete Confirmation",
                            Text = "Are you sure you would like to delete this preset?",
                            DeclineText = "Delete",
                            OnDecline = function()
                                Actions.SettingsPreset_Delete(index)
                            end,
                            OnCancel = function() end
                        })
                    end
                }
            }
        })
    end

    return scope:Menu({
        Size = UDim2.fromOffset(1280, 720),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Visible = props.Visible,
        Title = "Settings",
        Gradient = Parameters.Gradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        OnClose = function()
            Actions.ToggleMenu("Settings")
        end,

        HeaderChildren = {
            scope:Block({
                Size = UDim2.fromScale(1, 1),
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),

                [Children] = {
                    scope:TextBox({
                        Text = searchText,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }
                    })
                }
            })
        },

        [Children] = {
            scope:New "UIListLayout" {
                FillDirection = Enum.FillDirection.Horizontal,
                SortOrder = Enum.SortOrder.LayoutOrder
            },

            Left = scope:RoundFrame({
                Size = UDim2.fromScale(0.2, 1),
                CornerRadius = Constants.CornerRadius.Menu,
                CornerPosition = Vector2.new(0, 1),

                DirectChildren = {
                    Content = scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 16),

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingTop = scope:Lerp(UDim.new(0, 48), UDim.new(0, 12), intro),
                                PaddingBottom = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 16),
                                PaddingRight = UDim.new(0, 16)
                            },
                            scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:ForPairs(
                                        categoryArray,
                                        function(use, scope: typeof(scope), index: number, category: string)
                                            local isSelected = scope:Computed(function(use, scope: typeof(scope))
                                                return use(selectedCategory) == category
                                            end)

                                            return index,
                                                scope:PrimaryButton({
                                                    Size = UDim2.new(1, 0, 0, 48),
                                                    Text = category,
                                                    TextSize = 22,
                                                    Icon = scope:Switch(category)(CategoryIcons),
                                                    Gradient = scope:Switch(isSelected)({
                                                        [true] = Parameters.Gradient,
                                                        [false] = Colors.Gradients.DarkGrey
                                                    }),
                                                    TextTransparency = scope:Switch(isSelected)({
                                                        [true] = 0,
                                                        [false] = 0.25
                                                    }),
                                                    TextXAlignment = Enum.TextXAlignment.Left,
                                                    Selected = isSelected,
                                                    LayoutOrder = index,

                                                    [OnEvent("Activated")] = function()
                                                        selectedCategory:set(category)
                                                    end
                                                })
                                        end
                                    )
                                }
                            })
                        }
                    }),

                    Styling = scope:RoundFrame({
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 0,
                        BackgroundColor3 = Colors.DarkerGray,
                        CornerRadius = Constants.CornerRadius.Menu,
                        CornerPosition = Vector2.new(0, 1),
                        ZIndex = -10,

                        [Children] = {
                            scope:Checkered({
                                Size = UDim2.fromScale(1, 1),
                                ImageColor3 = Colors.Black,

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Transparency = NumberSequence.new({
                                            NumberSequenceKeypoint.new(0, 0),
                                            NumberSequenceKeypoint.new(0.5, 1),
                                            NumberSequenceKeypoint.new(1, 0)
                                        }),
                                        Rotation = 90
                                    },
                                    scope:New "UICorner" {
                                        CornerRadius = Constants.CornerRadius.Menu
                                    }
                                }
                            })
                        }
                    })
                }
            }),
            Right = scope:New "Frame" {
                Size = UDim2.fromScale(0, 1),
                BackgroundTransparency = 1,
                LayoutOrder = 20,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "ScrollingFrame" {
                        Size = UDim2.new(1, -8, 1, 0),
                        CanvasSize = UDim2.new(1, -8, 0, 0),
                        AutomaticCanvasSize = Enum.AutomaticSize.Y,
                        ScrollingDirection = Enum.ScrollingDirection.Y,
                        BackgroundTransparency = 1,
                        ScrollBarThickness = 8,
                        ScrollBarImageColor3 = Parameters.Gradient.Keypoints[2].Value,

                        [Children] = {
                            Content = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = scope:Lerp(UDim.new(0, 48), UDim.new(0, 16), intro),

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingTop = scope:Lerp(UDim.new(0, 64), UDim.new(0, 16), intro),
                                        PaddingBottom = UDim.new(0, 128),
                                        PaddingRight = UDim.new(0, 8)
                                    },
                                    Categories = scope:ForPairs(categoryArray, function(
                                        use,
                                        scope: typeof(scope),
                                        index: number,
                                        category: string
                                    )
                                        if category == "All" then
                                            return index
                                        end

                                        local isVisible = scope:Computed(function(use, scope: typeof(scope))
                                            local selectedCategory = use(selectedCategory)
                                            return category == "All"
                                                or (selectedCategory == "All" or selectedCategory == category)
                                        end)

                                        return index,
                                            {
                                                Default = scope:Computed(function(use, scope: typeof(scope))
                                                    if not use(isVisible) or category == "Presets" then
                                                        return
                                                    end

                                                    local categoryInfo = scope:KeyOf(filteredLayout, index - 1)
                                                    local categorySettings = scope:KeyOf(categoryInfo, "Settings")
                                                    local _categoryInputType = scope:KeyOf(categoryInfo, "InputType")
                                                    local categoryKeybinds = scope:KeyOf(categoryInfo, "Keybinds")

                                                    local hasSettings = scope:Computed(function(
                                                        use,
                                                        scope: typeof(scope)
                                                    )
                                                        local categorySettings = use(categorySettings) or {}
                                                        return next(categorySettings) ~= nil
                                                    end)
                                                    local hasKeybinds = scope:Computed(function(
                                                        use,
                                                        scope: typeof(scope)
                                                    )
                                                        local categoryKeybinds = use(categoryKeybinds) or {}
                                                        return next(categoryKeybinds) ~= nil
                                                    end)
                                                    local hasLabels = scope:Or(hasSettings, hasKeybinds)

                                                    return scope:Computed(function(use, scope: typeof(scope))
                                                        if not use(hasLabels) then
                                                            return
                                                        end

                                                        local settingIndexes = scope:StableKeys(categorySettings)
                                                        local keybindIndexes = scope:StableKeys(categoryKeybinds)

                                                        return {
                                                            scope:FlowLabel({
                                                                Text = category,
                                                                TextGradient = Parameters.Gradient,
                                                                Icon = scope:Switch(category)(CategoryIcons),
                                                                LayoutOrder = index * 100,

                                                                [Children] = {
                                                                    scope:New "UIPadding" {
                                                                        PaddingLeft = UDim.new(0, 24)
                                                                    }
                                                                }
                                                            }),
                                                            Labels = scope:Block({
                                                                Size = UDim2.fromScale(1, 0),
                                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                                Padding = UDim.new(0, 8),
                                                                LayoutOrder = index * 100 + 10,

                                                                [Children] = {
                                                                    scope:New "UIPadding" {
                                                                        PaddingLeft = UDim.new(0, 24),
                                                                        PaddingRight = UDim.new(0, 24)
                                                                        -- PaddingBottom =
                                                                        -- UDim.new(0, 8),
                                                                    },
                                                                    Settings = scope:Computed(function(
                                                                        use,
                                                                        scope: typeof(scope)
                                                                    )
                                                                        if use(hasSettings) then
                                                                            return scope:Block({
                                                                                Size = UDim2.fromScale(1, 0),
                                                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                                                FillDirection = Enum.FillDirection.Horizontal,
                                                                                Padding = UDim.new(0, 4),
                                                                                Wraps = true,

                                                                                [Children] = scope:ForPairs(
                                                                                    settingIndexes,
                                                                                    function(
                                                                                        use,
                                                                                        scope: typeof(scope),
                                                                                        index: number
                                                                                    )
                                                                                        local setting = scope:KeyOf(
                                                                                            categorySettings,
                                                                                            index
                                                                                        )
                                                                                        local settingStates =
                                                                                            scope:SettingProcessor(
                                                                                                setting
                                                                                            )

                                                                                        local isGameRequired =
                                                                                            scope:KeyOf(
                                                                                                settingStates.Info,
                                                                                                "GameRequired"
                                                                                            )
                                                                                        local isActiveGameRequired =
                                                                                            scope:KeyOf(
                                                                                                settingStates.Info,
                                                                                                "ActiveGameRequired"
                                                                                            )
                                                                                        local isVisible = scope:Computed(
                                                                                            function(
                                                                                                use,
                                                                                                scope: typeof(scope)
                                                                                            )
                                                                                                if
                                                                                                    use(isGameRequired)
                                                                                                then
                                                                                                    return use(
                                                                                                        Shared.IsInGame
                                                                                                    )
                                                                                                end
                                                                                                if
                                                                                                    use(
                                                                                                        isActiveGameRequired
                                                                                                    )
                                                                                                then
                                                                                                    return use(
                                                                                                        Shared.IsInGame
                                                                                                    ) and use(
                                                                                                        Shared.IsGameActive
                                                                                                    )
                                                                                                end
                                                                                                return true
                                                                                            end
                                                                                        )

                                                                                        return index,
                                                                                            scope:Computed(function(
                                                                                                use,
                                                                                                scope: typeof(scope)
                                                                                            )
                                                                                                if use(isVisible) then
                                                                                                    return scope:SettingLabel({
                                                                                                        Size = UDim2.new(
                                                                                                            0.5,
                                                                                                            -2,
                                                                                                            0,
                                                                                                            80
                                                                                                        ),
                                                                                                        SettingStates = settingStates,
                                                                                                        Gradient = scope:Fallback(
                                                                                                            scope:KeyOf(
                                                                                                                settingInfo,
                                                                                                                "Gradient"
                                                                                                            ),
                                                                                                            Parameters.Gradient
                                                                                                        ),
                                                                                                        LayoutOrder = index,

                                                                                                        OnChange = function(
                                                                                                            value: any
                                                                                                        )
                                                                                                            if
                                                                                                                value
                                                                                                                ~= peek(
                                                                                                                    settingStates.Value
                                                                                                                )
                                                                                                            then
                                                                                                                return Actions.ChangeSetting(
                                                                                                                    peek(
                                                                                                                        setting
                                                                                                                    ),
                                                                                                                    value
                                                                                                                )
                                                                                                            end
                                                                                                        end,
                                                                                                        OnPreview = function(
                                                                                                            value: any
                                                                                                        )
                                                                                                            return Actions.PreviewSetting(
                                                                                                                peek(
                                                                                                                    setting
                                                                                                                ),
                                                                                                                value
                                                                                                            )
                                                                                                        end
                                                                                                    })
                                                                                                end
                                                                                            end)
                                                                                    end
                                                                                )
                                                                            })
                                                                        end
                                                                    end),
                                                                    Keybinds = scope:Computed(function(
                                                                        use,
                                                                        scope: typeof(scope)
                                                                    )
                                                                        if use(hasKeybinds) then
                                                                            return scope:Block({
                                                                                Size = UDim2.fromScale(1, 0),
                                                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                                                FillDirection = Enum.FillDirection.Horizontal,
                                                                                Padding = UDim.new(0, 4),
                                                                                Wraps = true,
                                                                                LayoutOrder = 10,

                                                                                [Children] = scope:ForPairs(
                                                                                    keybindIndexes,
                                                                                    function(
                                                                                        use,
                                                                                        scope: typeof(scope),
                                                                                        index: number
                                                                                    )
                                                                                        local inputName = scope:KeyOf(
                                                                                            categoryKeybinds,
                                                                                            index
                                                                                        )
                                                                                        local inputStates =
                                                                                            scope:InputBindingProcessor(
                                                                                                inputName
                                                                                            )

                                                                                        return index,
                                                                                            scope:KeybindLabel({
                                                                                                Size = UDim2.new(
                                                                                                    0.5,
                                                                                                    -2,
                                                                                                    0,
                                                                                                    64
                                                                                                ),
                                                                                                InputStates = inputStates,
                                                                                                Gradient = Parameters.Gradient,
                                                                                                LayoutOrder = 100
                                                                                                    + index,

                                                                                                OnChange = function(
                                                                                                    value: any
                                                                                                )
                                                                                                    if
                                                                                                        value
                                                                                                        ~= peek(
                                                                                                            inputStates.KeyCode
                                                                                                        )
                                                                                                    then
                                                                                                        return Actions.ChangeKeybind(
                                                                                                            peek(
                                                                                                                inputName
                                                                                                            ),
                                                                                                            peek(
                                                                                                                inputStates.PreferredInput
                                                                                                            ),
                                                                                                            value
                                                                                                        )
                                                                                                    end
                                                                                                end
                                                                                            })
                                                                                    end
                                                                                )
                                                                            })
                                                                        end
                                                                    end)
                                                                }
                                                            })
                                                        }
                                                    end)
                                                end),
                                                Presets = scope:Computed(function(use, scope: typeof(scope))
                                                    if
                                                        not use(isVisible)
                                                        or category ~= "Presets"
                                                        or not use(presetSearch).Visible
                                                    then
                                                        return
                                                    end

                                                    local presetCount = scope:Length(Shared.SettingsPresets)
                                                    return {
                                                        scope:FlowLabel({
                                                            Text = category,
                                                            TextGradient = Parameters.Gradient,
                                                            Icon = scope:Switch(category)(CategoryIcons),
                                                            LayoutOrder = index * 100,

                                                            [Children] = {
                                                                scope:New "UIPadding" {
                                                                    PaddingLeft = UDim.new(0, 24)
                                                                }
                                                            }
                                                        }),
                                                        Labels = scope:Block({
                                                            Size = UDim2.fromScale(1, 0),
                                                            AutomaticSize = Enum.AutomaticSize.Y,
                                                            Padding = UDim.new(0, 8),
                                                            LayoutOrder = index * 100 + 10,

                                                            [Children] = {
                                                                scope:New "UIPadding" {
                                                                    PaddingLeft = UDim.new(0, 24),
                                                                    PaddingRight = UDim.new(0, 24)
                                                                },
                                                                scope:ThemedBlock({
                                                                    Size = UDim2.fromScale(1, 0),
                                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                                    FillDirection = Enum.FillDirection.Horizontal,
                                                                    Padding = UDim.new(0, 12),
                                                                    Wraps = true,
                                                                    Theme = "Color",
                                                                    BackgroundColor3 = Colors.DarkerGray,

                                                                    Content = {
                                                                        scope:New "UIPadding" {
                                                                            PaddingTop = UDim.new(0, 12),
                                                                            PaddingBottom = UDim.new(0, 12),
                                                                            PaddingLeft = UDim.new(0, 12),
                                                                            PaddingRight = UDim.new(0, 12)
                                                                        },
                                                                        scope:ForPairs(
                                                                            scope:StableKeys(filteredPresets),
                                                                            function(
                                                                                use,
                                                                                scope: typeof(scope),
                                                                                index: number
                                                                            )
                                                                                local name = scope:TKeyOf(
                                                                                    Shared.SettingsPresets,
                                                                                    { index, "Name" },
                                                                                    `Preset {index}`
                                                                                )
                                                                                local presetValues = scope:TKeyOf(
                                                                                    Shared.SettingsPresets,
                                                                                    { index, "Values" },
                                                                                    {}
                                                                                )
                                                                                local presetKeybinds = scope:TKeyOf(
                                                                                    Shared.SettingsPresets,
                                                                                    { index, "Keybinds" },
                                                                                    {}
                                                                                )

                                                                                local liveSettings = scope:KeyOf(
                                                                                    Dependencies.PlayerData,
                                                                                    "Settings"
                                                                                )
                                                                                local liveKeybinds = scope:KeyOf(
                                                                                    Dependencies.PlayerData,
                                                                                    "Keybinds"
                                                                                )

                                                                                -- local
                                                                                -- isSelected =
                                                                                -- scope:Computed(function(use,
                                                                                -- scope:
                                                                                -- typeof(scope))
                                                                                -- local
                                                                                -- equippedSettingPreset =
                                                                                -- use(equippedSettingPreset)
                                                                                -- if
                                                                                -- equippedSettingPreset
                                                                                -- ~=
                                                                                -- index
                                                                                -- then
                                                                                -- return
                                                                                -- false
                                                                                -- end

                                                                                --  local
                                                                                --  presetValues =
                                                                                --  use(presetValues)
                                                                                --  local
                                                                                --  liveSettings =
                                                                                --  use(liveSettings)
                                                                                --  or {}
                                                                                --  for
                                                                                --  setting,
                                                                                --  defaultValue
                                                                                --  in
                                                                                --  Dependencies.Information.Settings.Default
                                                                                --  do
                                                                                --  local
                                                                                --  presetValue =
                                                                                --  if
                                                                                --  presetValues[setting]
                                                                                --  ~= nil
                                                                                --  then
                                                                                --  presetValues[setting]
                                                                                --  else
                                                                                --  defaultValue
                                                                                --  local
                                                                                --  liveValue =
                                                                                --  if
                                                                                --  liveSettings[setting]
                                                                                --  ~= nil
                                                                                --  then
                                                                                --  liveSettings[setting]
                                                                                --  else
                                                                                --  defaultValue
                                                                                --  if not
                                                                                --  TableUtils.DeepCompare(presetValue,
                                                                                --  liveValue)
                                                                                --  then
                                                                                --  return
                                                                                --  false
                                                                                --  end
                                                                                --  end
                                                                                --  return
                                                                                --  true
                                                                                --  end)

                                                                                local isSelected = scope:Computed(
                                                                                    function(use, scope: typeof(scope))
                                                                                        local equippedSettingPreset =
                                                                                            use(equippedSettingPreset)
                                                                                        if
                                                                                            equippedSettingPreset
                                                                                            ~= index
                                                                                        then
                                                                                            return false
                                                                                        end

                                                                                        local presetValues =
                                                                                            use(presetValues)
                                                                                        local liveSettings = use(
                                                                                            liveSettings
                                                                                        ) or {}
                                                                                        for setting, defaultValue in
                                                                                            Dependencies.Information.Settings.Default
                                                                                        do
                                                                                            local presetValue = if presetValues[setting]
                                                                                                    ~= nil
                                                                                                then presetValues[setting]
                                                                                                else defaultValue
                                                                                            local liveValue = if liveSettings[setting]
                                                                                                    ~= nil
                                                                                                then liveSettings[setting]
                                                                                                else defaultValue
                                                                                            if
                                                                                                not TableUtils.DeepCompare(
                                                                                                    presetValue,
                                                                                                    liveValue
                                                                                                )
                                                                                            then
                                                                                                return false
                                                                                            end
                                                                                        end

                                                                                        local presetKeybinds =
                                                                                            use(presetKeybinds)
                                                                                        local liveKeybinds = use(
                                                                                            liveKeybinds
                                                                                        ) or {}
                                                                                        if
                                                                                            not TableUtils.DeepCompare(
                                                                                                presetKeybinds,
                                                                                                liveKeybinds
                                                                                            )
                                                                                        then
                                                                                            return false
                                                                                        end

                                                                                        return true
                                                                                    end
                                                                                )

                                                                                return index,
                                                                                    scope:PrimaryButton({
                                                                                        Size = UDim2.new(
                                                                                            1 / 3,
                                                                                            -12 * (3 - 1) / 3 - 1,
                                                                                            0,
                                                                                            56
                                                                                        ),
                                                                                        Text = name,
                                                                                        Outlined = isSelected,
                                                                                        Gradient = scope:Switch(
                                                                                            isSelected
                                                                                        )({
                                                                                            Default = Colors.Gradients.Grey,
                                                                                            [true] = Colors.Gradients.Green
                                                                                        }),
                                                                                        LayoutOrder = index,

                                                                                        [OnEvent("Activated")] = function()
                                                                                            Actions.SettingsPreset_Load(
                                                                                                index
                                                                                            )
                                                                                        end,

                                                                                        Content = {
                                                                                            scope:DarkIconButton({
                                                                                                Icon = Images.Icons_26px.More,
                                                                                                LayoutOrder = 100,

                                                                                                [OnEvent("Activated")] = function()
                                                                                                    managePreset(
                                                                                                        index,
                                                                                                        peek(name)
                                                                                                    )
                                                                                                end
                                                                                            })
                                                                                        }
                                                                                    })
                                                                            end
                                                                        ),
                                                                        Create = scope:Computed(function(
                                                                            use,
                                                                            scope: typeof(scope)
                                                                        )
                                                                            if
                                                                                use(presetCount) >= MAX_SETTINGS_PRESETS
                                                                            then
                                                                                return
                                                                            end

                                                                            return scope:PrimaryButton({
                                                                                Size = UDim2.new(
                                                                                    1 / 3,
                                                                                    -12 * (3 - 1) / 3 - 1,
                                                                                    0,
                                                                                    56
                                                                                ),
                                                                                Text = "New Preset",
                                                                                TextSize = 22,
                                                                                Icon = Images.Icons_26px.Add,
                                                                                Gradient = Colors.Gradients.Grey,
                                                                                LayoutOrder = 1000,

                                                                                [OnEvent("Activated")] = createPreset
                                                                            })
                                                                        end)
                                                                    }
                                                                })
                                                            }
                                                        })
                                                    }
                                                end)
                                            }
                                    end)
                                }
                            })
                        }
                    }
                }
            },
            Divider = scope:New "Frame" {
                Size = UDim2.new(0, 3, 1, 0),
                BackgroundTransparency = 0.5,
                BackgroundColor3 = Colors.Black,
                LayoutOrder = 10,
                ZIndex = -10
            }
        }
    })
end
