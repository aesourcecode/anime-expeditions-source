local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local ProfileProcessor = require(Package.Components.Processors.Profile)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    Frame = require(Package.Components.Base.Frame),
    TextBox = require(Package.Components.Base.TextBox),
    Container = require(Package.Components.Base.Container),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    AssetIconButton = require(Package.Components.Base.Button.AssetIcon),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    TitleLabel = require(Package.Components.Labels.Title),
    Shine = require(Package.Components.Effects.Shine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    CanScroll = require(Package.Components.Processors.CanScroll),
    EmoteProcessor = require(Package.Components.Processors.Asset.Emote),
    ProfileUnitProcessor = require(Package.Components.Processors.Profile.ProfileUnit),
    MinorStatLabel = require(Package.Components.Menu.UnitInventory.MinorStatLabel),
    GuildIcon = require(Package.Components.Menu.Guild.GuildIcon),
    UnitSelectionPrompt = require(Package.Components.Prompts.UnitSelection),
    AssetSelectionPrompt = require(Package.Components.Prompts.AssetSelection),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation)
}
type Properties = {
    ProfileStates: ProfileProcessor.State,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8),
    Gradient = Colors.Gradients.BrightBlue
}

local localPlayer = Players.LocalPlayer

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local selectedPage = scope:GetState("ProfilePage", "Profile")
    local profileStates: ProfileProcessor.State = props.ProfileStates
    local guildStates = profileStates.GuildStates

    local searchText = scope:GetState("ProfileSearch", "")
    local username = scope:GetState("ProfileUsername", localPlayer.Name)
    local fetchedData = scope:GetState("ProfileFetchedData")
    local isFetching = scope:Value(false)
    local fetchThread

    local isViewing = scope:Switch(username)({
        [localPlayer.Name] = false,
        Default = true
    })

    table.insert(scope, function()
        if fetchThread then
            task.cancel(fetchThread)
            fetchThread = nil
        end
    end)

    -- Title Badges
    local titleBadges = scope:KeyOf(profileStates.PlayerData, "ProfileData", "TitleBadges")
    local hasTitleBadges = scope:IsFilled(titleBadges)
    local canEquipTitleBadges =
        scope:IsLessThan(scope:Length(titleBadges), Dependencies.Information.MaxProfileTitleBadges)

    -- Profile Emote
    local profileEmote = scope:TKeyOf(profileStates.ProfileData, { "EquippedEmote" })
    local emoteStates = scope:EmoteProcessor({ Asset = profileEmote })

    -- Styling
    local _intro = scope:Intro(12)
    local component = scope:GetState("ProfileComponent")
    local inputPosition = scope:Spring(scope:InputPosition(component), 60)
    local gradient = profileStates.Gradient

    -- Functions
    local function clearFetchedProfile()
        username:set(localPlayer.Name)
        fetchedData:set(nil)
    end
    local function promptAvatarEditor()
        Actions.OpenAvatarEditor()
    end
    local function fetchProfileData()
        if fetchThread then
            return
        end

        local searchText = peek(searchText) or ""
        if searchText == "" or searchText == peek(username) then
            return
        end

        if searchText == localPlayer.Name then
            clearFetchedProfile()
            return
        end

        isFetching:set(true)
        username:set(searchText)
        fetchedData:set(nil)
        fetchThread = task.spawn(function()
            local success, result = pcall(Actions.FetchProfileData, searchText)
            if success and result then
                fetchedData:set(result)
            end

            isFetching:set(false)
            fetchThread = nil
        end)
    end
    fetchProfileData()

    local function selectUnit(slotIndex: number)
        local currentUnits = peek(profileStates.UnitShowcase) or {}
        local currentUnitId = currentUnits[tostring(slotIndex)]
        local blacklist = { ID = {} }

        for _, unitId in currentUnits do
            blacklist.ID[unitId] = true
        end

        scope:UnitSelectionPrompt({
            Title = "Profile Unit",
            Gradient = props.Gradient,
            Filters = {
                Blacklist = blacklist
            },
            OnSelect = function(unitId: string)
                Actions.ProfileAddUnitShowcase(slotIndex, unitId)
            end,
            OnRemove = if not currentUnitId
                then nil
                else function()
                    if peek(username) ~= localPlayer.Name then
                        return
                    end
                    Actions.ProfileRemoveUnitShowcase(slotIndex)
                end
        })
    end
    local function equipTitleBadge(slotIndex: number)
        local titleBadges = peek(titleBadges) or {}
        local blacklist = { ID = {} }

        for _, titleId in titleBadges do
            blacklist.ID[titleId] = true
        end

        scope:AssetSelectionPrompt({
            Title = "Profile Title Badge",
            AssetType = "Title",
            Gradient = props.Gradient,
            Filters = {
                Blacklist = blacklist
            },
            OnSelect = function(titleId: string)
                Actions.ProfileAddTitleBadge(titleId)
            end
        })
    end
    local function unequipTitleBadge(titleId: string)
        if peek(isViewing) then
            return
        end
        scope:ConfirmationPrompt({
            Title = "Unequip Confirmation",
            Text = `Are you sure you would like to unequip this title from your Profile Badges?`,
            DeclineText = "Unequip",
            Icon = Images.Icons_26px.Change,
            StackOrder = 2,

            OnDecline = function()
                Actions.ProfileRemoveTitleBadge(titleId)
            end,
            OnCancel = function() end
        })
    end
    local function equipProfileEmote()
        local profileEmote = peek(profileEmote)

        scope:AssetSelectionPrompt({
            Title = "Profile Emote",
            AssetType = "Emote",
            Gradient = props.Gradient,
            OnSelect = function(emoteName: string)
                Actions.ProfileEquipEmote(emoteName)
            end,
            OnRemove = if not profileEmote
                then nil
                else function()
                    Actions.ProfileEquipEmote(nil)
                end
        })
    end

    scope:BindAction("ViewProfile", function(newUsername: string)
        searchText:set(newUsername)
        fetchProfileData()
    end)

    return {
        HeaderChildren = {
            scope:TextBox({
                Size = UDim2.fromScale(0, 1),
                Text = searchText,
                PlaceholderText = "Search Player...",
                TextSize = 20,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                }
            }),
            scope:PrimaryButton({
                Size = UDim2.new(0, 200, 1, 0),
                Text = scope:Computed(function(use, scope: typeof(scope))
                    if use(isFetching) then
                        return "Loading..."
                    end
                    if use(username) == use(searchText) then
                        return "Viewing Profile"
                    end
                    return "Search"
                end),
                TextSize = 22,
                Color = Colors.Gray,
                Disabled = scope:Or(isFetching, scope:IsEqual(username, searchText)),
                ZIndex = 10,

                [OnEvent("Activated")] = fetchProfileData
            })
        },
        Content = {
            scope:New "UIListLayout" {
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 12)
            },
            Header = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 16),

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 16),
                        PaddingLeft = UDim.new(0, 32),
                        PaddingRight = UDim.new(0, 32)
                    },
                    PlayerInfo = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 24),

                        [Children] = {
                            Content = scope:Block({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, -2),
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    Title = scope:Computed(function(use, scope: typeof(scope))
                                        if use(profileStates.IsTitleEquipped) then
                                            return {
                                                scope:TitleLabel({
                                                    TitleStates = profileStates.TitleStates,
                                                    LayoutOrder = -10
                                                }),
                                                Padding = scope:New "Frame" {
                                                    Size = UDim2.fromOffset(0, 8),
                                                    LayoutOrder = -5
                                                }
                                            }
                                        end
                                    end),
                                    DisplayName = scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = profileStates.DisplayName,
                                        TextSize = 44
                                    }),
                                    SubText = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        Padding = UDim.new(0, 8),
                                        LayoutOrder = 10,

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingBottom = UDim.new(0, 12)
                                            },
                                            Username = scope:Computed(function(use, scope: typeof(scope))
                                                if use(profileStates.HasDisplayName) then
                                                    return scope:StyledTextLabel({
                                                        Size = UDim2.fromOffset(0, 24),
                                                        AutomaticSize = Enum.AutomaticSize.X,
                                                        Text = scope:Output(
                                                            string.format,
                                                            "@%s",
                                                            profileStates.Username
                                                        ),
                                                        TextSize = 24,
                                                        TextTransparency = 0.25,
                                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                                    })
                                                end
                                            end)
                                        }
                                    })
                                }
                            })
                        }
                    })
                }
            }),
            TitleBadges = scope:Container({
                Constructor = function(scope: typeof(scope), content: Fusion.Child)
                    return scope:BlackBlock({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        TransparencyGradient = NumberSequence.new(0, 1),
                        FillDirection = Enum.FillDirection.Horizontal,
                        CornerRadius = scope:Switch(hasTitleBadges)({
                            [false] = Constants.CornerRadius.Block,
                            [true] = UDim.new(1, 0)
                        }),
                        LayoutOrder = 10,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = scope:Switch(hasTitleBadges)({
                                    [false] = UDim.new(0, 4),
                                    [true] = UDim.new(0, 16)
                                }),
                                PaddingRight = scope:Switch(hasTitleBadges)({
                                    [false] = UDim.new(0, 4),
                                    [true] = UDim.new(0, 16)
                                }),
                                PaddingTop = UDim.new(0, 4),
                                PaddingBottom = UDim.new(0, 4)
                            },
                            content
                        },
                        [Children] = scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 24),
                            PaddingRight = UDim.new(0, 24)
                        }
                    })
                end,
                Content = {
                    Icons = scope:ForPairs(
                        scope:StableKeys(titleBadges),
                        function(use, scope: typeof(scope), index: number)
                            local titleId = scope:KeyOf(titleBadges, index)

                            return index,
                                scope:AssetIconButton({
                                    Size = UDim2.fromOffset(64, 64),
                                    Data = scope:KeyOf(profileStates.Titles, titleId),
                                    HasTooltip = true,
                                    LayoutOrder = index,

                                    [OnEvent("Activated")] = function()
                                        unequipTitleBadge(peek(titleId))
                                    end
                                })
                        end
                    ),
                    Add = scope:Computed(function(use, scope: typeof(scope))
                        if use(isViewing) or not use(canEquipTitleBadges) then
                            return
                        end

                        return scope:Frame({
                            Size = UDim2.fromOffset(64, 64),
                            LayoutOrder = 10000,

                            [Children] = scope:PrimaryButton({
                                Size = UDim2.fromOffset(48, 48),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Icon = Images.Icons_26px.Add,
                                Gradient = Colors.Gradients.Grey,

                                [Keys.Tooltip] = "Select Title...",
                                [Keys.TooltipPosition] = Vector2.new(1, 0.5),

                                [OnEvent("Activated")] = equipTitleBadge
                            })
                        })
                    end)
                }
            }),
            Body = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                Padding = UDim.new(0, 12),
                LayoutOrder = 20,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 24)
                    },
                    Units = scope:BlackBlock({
                        Padding = UDim.new(0, 8),

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12)
                            },
                            Slots = scope:ForPairs(
                                table.create(6 / 3, true),
                                function(use, scope: typeof(scope), rowIndex: number)
                                    return rowIndex,
                                        scope:Block({
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            Padding = UDim.new(0, 8),
                                            LayoutOrder = rowIndex,

                                            [Children] = {
                                                scope:ForPairs(
                                                    table.create(6 / 2, true),
                                                    function(use, scope: typeof(scope), columnIndex: number)
                                                        local index = columnIndex + (rowIndex - 1) * 3
                                                        local unitStates = scope:ProfileUnitProcessor({
                                                            ProfileStates = profileStates,
                                                            Index = index
                                                        })

                                                        return columnIndex,
                                                            scope:Slot({
                                                                Size = UDim2.fromOffset(128, 128),
                                                                AssetStates = unitStates,
                                                                UnitStates = unitStates,
                                                                HideIcons = true,
                                                                LayoutOrder = index,

                                                                [Keys.TooltipPosition] = Vector2.new(1, 0.5),
                                                                [Keys.Tooltip] = scope:Switch(isViewing)({
                                                                    [false] = scope:Switch(unitStates.HasUnit)({
                                                                        [false] = "Select Unit...",
                                                                        [true] = "Edit Unit..."
                                                                    })
                                                                }),

                                                                [OnEvent("Activated")] = function()
                                                                    if peek(isViewing) then
                                                                        return
                                                                    end

                                                                    selectUnit(index)
                                                                end
                                                            })
                                                    end
                                                )
                                            }
                                        })
                                end
                            )
                        },
                        [Children] = scope:New "UIFlexItem" {
                            ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                        }
                    }),
                    Stats = scope:DarkGrayScrollingFrame({
                        Size = UDim2.fromOffset(480, 0),
                        CornerRadius = Constants.CornerRadius.Block,
                        StyledBlockConstructor = Components.BlackBlock,
                        Padding = UDim.new(0, 4),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12),
                        LayoutOrder = 10,

                        Content = {
                            Level = scope:Block({
                                AutomaticSize = Enum.AutomaticSize.Y,
                                LayoutOrder = -90,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                    },
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 4),
                                        PaddingBottom = UDim.new(0, 8)
                                    },
                                    scope:MultiLabeledBar({
                                        Size = UDim2.new(1, 0, 0, 12),
                                        Progress = scope:Computed(function(use, scope: typeof(scope))
                                            local level = use(profileStates.Level) or 0
                                            local exp = use(profileStates.Exp) or 0

                                            local currentLevelExp = Actions.GetTotalLevelEXP(level) or 0
                                            local nextLevelExp = Actions.GetTotalLevelEXP(level + 1) or 0

                                            local currentExp = exp - currentLevelExp
                                            local nextExp = nextLevelExp - currentLevelExp
                                            return currentExp / math.max(nextExp, 1)
                                        end),
                                        Gradient = props.Gradient,
                                        Labels = {
                                            [1] = {
                                                Text = scope:Computed(function(use, scope: typeof(scope))
                                                    local level = use(profileStates.Level)
                                                    if level then
                                                        return `Lvl {level}`
                                                    end
                                                end),
                                                TextSize = 20,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                            },
                                            [2] = {
                                                Text = scope:Computed(function(use, scope: typeof(scope))
                                                    local level = use(profileStates.Level)
                                                    local exp = use(profileStates.Exp)

                                                    if level and exp then
                                                        local currentLevelExp = Actions.GetTotalLevelEXP(level) or 0
                                                        local nextLevelExp = Actions.GetTotalLevelEXP(level + 1) or 0

                                                        local currentExp = exp - currentLevelExp
                                                        local nextExp = nextLevelExp - currentLevelExp
                                                        return `{Utils.formatNumber(currentExp)} / {Utils.formatNumber(
                                                            nextExp
                                                        )} EXP`
                                                    end
                                                end),

                                                TextSize = 20,
                                                TextTransparency = 0.25,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                            }
                                        }
                                    })
                                }
                            }),
                            Guild = scope:Computed(function(use, scope: typeof(scope))
                                if use(guildStates.HasGuild) then
                                    return {
                                        scope:ThemedBlock({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            Padding = UDim.new(0, 12),
                                            Theme = "FutureGray",
                                            LayoutOrder = -100,

                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingLeft = UDim.new(0, 12),
                                                    PaddingRight = UDim.new(0, 12),
                                                    PaddingTop = UDim.new(0, 12),
                                                    PaddingBottom = UDim.new(0, 12)
                                                },
                                                scope:GuildIcon({
                                                    Size = UDim2.fromOffset(64, 64),
                                                    GuildStates = guildStates,
                                                    BackgroundTransparency = 0.25,
                                                    StrokeTransparency = 0.5,
                                                    StrokeThickness = 3,
                                                    StrokeColor3 = Colors.Black,

                                                    [Children] = scope:New "UIFlexItem" {
                                                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                                    }
                                                }),
                                                scope:Block({
                                                    Padding = UDim.new(0, 2),
                                                    LayoutOrder = 10,

                                                    [Children] = {
                                                        Name = scope:StyledTextLabel({
                                                            Size = UDim2.fromOffset(0, 28),
                                                            AutomaticSize = Enum.AutomaticSize.X,
                                                            Text = scope:Output(
                                                                string.format,
                                                                "[%s]",
                                                                guildStates.Name
                                                            ),
                                                            TextSize = 28,
                                                            TextGradient = guildStates.Gradient,
                                                            StrokeColor = guildStates.StrokeColor,
                                                            GlowGradient = guildStates.GlowGradient,
                                                            LayoutOrder = 10
                                                        }),
                                                        Motto = scope:StyledTextLabel({
                                                            Size = UDim2.fromScale(1, 0),
                                                            AutomaticSize = Enum.AutomaticSize.Y,
                                                            Text = guildStates.Motto,
                                                            TextSize = 20,
                                                            TextTransparency = 0.25,
                                                            TextWrapped = true,
                                                            TextXAlignment = Enum.TextXAlignment.Left,
                                                            FontFace = Font.fromName(
                                                                "Montserrat",
                                                                Enum.FontWeight.Bold
                                                            ),
                                                            LayoutOrder = 10
                                                        })
                                                    }
                                                })
                                            }
                                        }),
                                        scope:Frame({
                                            Size = UDim2.fromOffset(0, 8),
                                            LayoutOrder = -95
                                        })
                                    }
                                end
                            end),
                            scope:ForPairs(
                                scope:OrderedKeys(Dependencies.Information.PublicPlayerStats),
                                function(use, scope: typeof(scope), index: number, stat: string)
                                    return index,
                                        scope:MinorStatLabel({
                                            Size = UDim2.new(1, 0, 0, 40),
                                            Stat = stat,
                                            Value = scope:KeyOf(profileStates.Stats, stat),
                                            TextSize = 20,
                                            LayoutOrder = index
                                        })
                                end
                            )
                        },
                        [Children] = scope:New "UIFlexItem" {
                            ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                        }
                    }),
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        LayoutOrder = 200,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            Emote = scope:BlackBlock({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                TransparencyGradient = NumberSequence.new(0, 1),
                                FillDirection = Enum.FillDirection.Horizontal,
                                LayoutOrder = 10,
                                Visible = scope:Not(isViewing),

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 16),
                                        PaddingRight = UDim.new(0, 16),
                                        PaddingTop = UDim.new(0, 16),
                                        PaddingBottom = UDim.new(0, 16)
                                    },
                                    scope:PrimaryButton({
                                        Size = UDim2.fromOffset(48, 48),
                                        Icon = Images.Icons_26px.Sparkles,
                                        Gradient = Colors.Gradients.Grey,

                                        [Keys.Tooltip] = "Select Emote...",
                                        [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                        [OnEvent("Activated")] = equipProfileEmote
                                    })
                                },
                                [Children] = scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, 24),
                                    PaddingRight = UDim.new(0, 24)
                                }
                            })
                        }
                    })
                }
            })
        },
        Footer = {
            Customization = scope:Computed(function(use, scope: typeof(scope))
                if not use(isViewing) then
                    return scope:ForPairs(
                        { "Titles", "Banners", "Avatar Editor" },
                        function(use, scope: typeof(scope), index: number, page: string)
                            return index,
                                scope:PrimaryButton({
                                    Size = UDim2.fromScale(0, 1),
                                    Text = page,
                                    Disabled = if page == "Avatar Editor" then Shared.IsInGame else false,
                                    TextSize = 24,
                                    Gradient = scope:Switch(page)({
                                        Default = Colors.Gradients.Grey,
                                        Titles = Colors.Gradients.Blue,
                                        Banners = Colors.Gradients.Purple,
                                        Leaderboards = Colors.Gradients.Yellow,
                                        Emotes = Colors.Gradients.Yellow,
                                        ["Avatar Editor"] = Colors.Gradients.Green
                                    }),
                                    LayoutOrder = index,

                                    [OnEvent("Activated")] = function()
                                        if page == "Avatar Editor" then
                                            promptAvatarEditor()
                                        else
                                            selectedPage:set(page)
                                        end
                                    end
                                })
                        end
                    )
                end
            end),
            Viewing = scope:Computed(function(use, scope: typeof(scope))
                if use(isViewing) then
                    return scope:PrimaryButton({
                        Size = UDim2.fromScale(0, 1),
                        Text = "Back",
                        TextSize = 24,
                        Gradient = Colors.Gradients.Grey,

                        [OnEvent("Activated")] = clearFetchedProfile
                    })
                end
            end)
        },
        Styling = {
            Character = scope:ModelDisplay({
                Size = UDim2.fromScale(0.5, 1),
                Position = UDim2.fromScale(1, 0),
                AnchorPoint = Vector2.new(0.7, 0.1),
                Model = profileStates.Model,
                Animation = emoteStates.Animation,
                CameraDistance = 12.5,
                CameraOffset = Vector3.new(0, 0.75, 0),
                CameraRotation = scope:Computed(function(use, scope: typeof(scope))
                    local inputPosition = use(inputPosition) or Vector2.zero
                    return 0.5 + inputPosition.X * -0.75
                end),
                IntroSpring = scope:Intro(12),
                ZIndex = 10000,

                OnModelCreated = profileStates.SetupModelAccessories
            })
        }
    }
end
