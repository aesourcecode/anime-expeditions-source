local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Menu = require(Package.Components.Base.Menu),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GuildProcessor = require(Package.Components.Processors.Guild),
    MembersPage = require(Package.Components.Menu.Guild.Pages.Members),
    HomePage = require(Package.Components.Menu.Guild.Pages.Home),
    VaultPage = require(Package.Components.Menu.Guild.Pages.Vault),
    LeaderboardsPage = require(Package.Components.Menu.Guild.Pages.Leaderboards),
    LeaveConfirmationPrompt = require(Package.Components.Menu.Guild.LeaveConfirmationPrompt)
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local selectedPage = scope:Value("Home")
    local guildStates = scope:GuildProcessor({
        GuildData = Dependencies.GuildData
    })

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = guildStates.Gradient

    local pageConstructor = scope:Switch(selectedPage)({
        Home = Components.HomePage,
        Members = Components.MembersPage,
        Vault = Components.VaultPage,
        Leaderboards = Components.LeaderboardsPage,
        Default = Components.HomePage
    }) :: Fusion.Computed<typeof(Components.HomePage)>

    -- Actions.SetMusic("Music", "GuildMusic") table.insert(scope, Actions.ResetMusic)

    -- Functions
    local function promptLeaveConfirmation()
        scope:LeaveConfirmationPrompt({
            GuildStates = guildStates,
            OnConfirm = function()
                if peek(guildStates.LocalMemberStates.IsOwner) then
                    Actions.DisbandGuild()
                else
                    Actions.LeaveGuild()
                end
            end
        })
    end

    return scope:Menu({
        Size = Constants.Size.Menu,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = "Guild",
        Gradient = guildStates.BrightGradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        OnClose = function()
            Actions.ToggleMenu("Guild")
        end,

        HeaderChildren = {},

        [Children] = {
            scope:New "UIListLayout" {
                FillDirection = Enum.FillDirection.Horizontal,
                SortOrder = Enum.SortOrder.LayoutOrder,
                HorizontalFlex = Enum.UIFlexAlignment.Fill
            },
            Left = scope:StyledBlock({
                Size = UDim2.new(0, 240, 1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 8),

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    scope:ForPairs(
                        { "Home", "Members", "Vault", "Leaderboards" },
                        function(use, scope: typeof(scope), index: number, page: string)
                            local isSelected = scope:IsEqual(selectedPage, page)

                            return index,
                                scope:PrimaryButton({
                                    Size = UDim2.new(1, 0, 0, 56),
                                    Text = page,
                                    TextSize = 22,
                                    Gradient = scope:Switch(isSelected)({
                                        [true] = guildStates.BrightGradient,
                                        [false] = Colors.Gradients.Grey
                                    }),
                                    Outlined = isSelected,
                                    LayoutOrder = index,

                                    [OnEvent("Activated")] = function()
                                        selectedPage:set(page)
                                    end
                                })
                        end
                    ),
                    scope:Sizeless({
                        [Children] = {
                            scope:PrimaryButton({
                                Size = UDim2.new(1, 0, 0, 56),
                                Position = UDim2.fromScale(0, 1),
                                AnchorPoint = Vector2.yAxis,
                                Text = scope:Switch(guildStates.LocalMemberStates.IsOwner)({
                                    [false] = "Leave Guild",
                                    [true] = "Disband Guild"
                                }),
                                TextSize = 22,
                                Gradient = Colors.Gradients.Red,

                                [OnEvent("Activated")] = promptLeaveConfirmation
                            })
                        }
                    })
                },
                Styling = {
                    scope:RoundFrame({
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.DarkerGray,
                        BackgroundTransparency = 0.5,
                        CornerRadius = Constants.CornerRadius.Menu,
                        CornerPosition = Vector2.new(0, 1)
                    })
                },
                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.None
                }
            }),

            Right = scope:Computed(function(use, scope: typeof(scope))
                local pageConstructor = use(pageConstructor)

                return pageConstructor(scope, {
                    GuildStates = guildStates,
                    Gradient = gradient
                })
            end)
        }
    })
end
