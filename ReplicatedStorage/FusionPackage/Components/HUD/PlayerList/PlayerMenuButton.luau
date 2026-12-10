local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local BuilderIcon = require(Package.Components.Icons.BuilderIcon)
local ButtonBase = require(Package.Components.Base.Button)
local RoundFrame = require(Package.Components.Base.RoundFrame)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    ButtonBase = require(Package.Components.Base.Button),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    PlayerIcon = require(Package.Components.Icons.Player),
    BuilderIcon = require(Package.Components.Icons.BuilderIcon),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    IsFriend = require(Package.Components.Processors.IsFriend),
    GroupRole = require(Package.Components.Processors.GroupRole)
}

type Properties = StyledBlock.Properties & ButtonBase.Properties & RoundFrame.Properties & {
    Action: Fusion.UsedAs<string>
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 56),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    CornerRadius = UDim.new(),
    DisableScaling = true
}
local ActionIcons: { [string]: BuilderIcon.Icon } = {
    -- Player Menu
    AddFriend = "person-plus",
    RemoveFriend = "person-trash-can",
    ViewAvatar = "magnifying-glass-plus",
    ViewProfile = "circle-person",
    InviteParty = "circle-plus",
    KickParty = "circle-x",
    Block = "circle-slash",
    Unblock = "circle-check",
    -- Report = "speech-bubble-exclamation",
    Default = "arrow-wide-short-right",

    -- More Menu
    ToggleAllShops = "building-store",
    ToggleSettings = "gear",
    ToggleCodes = "gift-box",
    JoinFriend = "person-play",
    ToggleUpdateLog = "megaphone",
    TogglePlayerList = "trophy",
    ToggleUnitPerformance = "chart-four-vertical-bars",
    ToggleLobbyMusic = "music-note",
    ToggleWikiTools = "book-open",
    ToggleMountWheel = "parrot",
    ToggleEmoteWheel = "person-climbing",
    TogglePinnedObjectives = "bookmark",
    ToggleCmdr = "code"
}
local ActionText = {
    -- Player Menu
    AddFriend = "Friend Request",
    RemoveFriend = "Remove Friend",
    ViewAvatar = "Examine Avatar",
    ViewProfile = "View Game Profile",
    InviteParty = "Invite to Party",
    KickParty = "Kick from Party",
    Block = "Block",
    Unblock = "Unblock",
    -- Report = "Report Abuse",

    -- More Menu
    ToggleAllShops = "All Shops",
    ToggleSettings = "Game Settings",
    ToggleCodes = "Redeem Codes",
    JoinFriend = "Join Friend",
    ToggleUpdateLog = "Update Log",
    TogglePlayerList = "Leaderboard",
    ToggleUnitPerformance = "Unit Stats",
    ToggleLobbyMusic = "Lobby Music",
    ToggleWikiTools = "Wiki Tools",
    ToggleMountWheel = "Mount Wheel",
    ToggleEmoteWheel = "Emote Wheel",
    TogglePinnedObjectives = "Pinned Objectives",
    ToggleCmdr = "Command Console",
    GameReturnLobby = "door-open-arrow-to-bottom-right"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local icon = scope:Switch(props.Action)(ActionIcons)
    local text = scope:Switch(props.Action)(ActionText, props.Action)

    -- Styling
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,

                [Children] = {
                    scope:New "UIAspectRatioConstraint" {},
                    scope:BuilderIcon({
                        Size = UDim2.fromOffset(24, 24),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Icon = icon
                    })
                }
            },
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = text,
                TextSize = 20,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextWrapped = true,
                StrokeThickness = 0,
                FontFace = Font.fromName("BuilderSans", Enum.FontWeight.Bold),

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            })
        },
        Styling = {
            button:set(scope:ButtonBase(Utils.merge(props, {
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                ZIndex = -10,
                [Children] = {}
            }))),
            Highlight = scope:Computed(function(use, scope: typeof(scope))
                if use(buttonStates.Hovering) and not use(buttonStates.Pressing) then
                    return scope:RoundFrame({
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.RobloxHighlight,
                        BackgroundTransparency = 0.92,
                        CornerRadius = props.CornerRadius,
                        CornerPosition = props.CornerPosition
                    })
                end
            end)
        }
    }))
end
