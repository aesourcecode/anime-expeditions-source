local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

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
    HomePage = require(Package.Components.Menu.Guildless.Pages.Home),
    JoinPage = require(Package.Components.Menu.Guildless.Pages.Join),
    LeaderboardsPage = require(Package.Components.Menu.Guildless.Pages.Leaderboards)
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local selectedPage = scope:GetState("Guildless_SelectedPage", "Home")

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = Colors.Gradients.Guild

    local pageConstructor = scope:Switch(selectedPage)({
        Home = Components.HomePage,
        Join = Components.JoinPage,
        Leaderboards = Components.LeaderboardsPage,
        Default = Components.HomePage
    }) :: Fusion.Computed<typeof(Components.HomePage)>

    return scope:Menu({
        Size = UDim2.fromOffset(1080, 640),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = "Guild",
        Gradient = gradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        OnClose = function()
            Actions.ToggleMenu("Guild")
        end,

        HeaderChildren = {},

        [Children] = {
            scope:New "UIListLayout" {
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 12)
            },
            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 12),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:Computed(function(use, scope: typeof(scope))
                        local pageConstructor = use(pageConstructor)

                        return pageConstructor(scope, {
                            Gradient = gradient
                        })
                    end)
                }
            })
        }
    })
end
