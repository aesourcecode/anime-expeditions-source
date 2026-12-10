local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    StyledFrame = require(Package.Components.Menu.Guild.Frame),
    PageButton = require(Package.Components.Menu.Guildless.Pages.Home.PageButton),
    GuildCreationPrompt = require(Package.Components.Menu.Guildless.Pages.Home.GuildCreationPrompt)
}

type Properties = Block.Properties & {
    Gradient: Fusion.UsedAs<ColorSequence>,
    [any]: any
}
local DefaultProperties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    Padding = UDim.new(0, 12),
    LayoutOrder = 10
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local selectedPage = scope:GetState("Guildless_SelectedPage")

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = props.Gradient

    -- Functions
    local function promptGuildCreation()
        scope:GuildCreationPrompt({
            OnConfirm = function(name: string, motto: string, image: string, color: Color3, isColored: boolean)
                Actions.CreateGuild(name, motto, image, color, isColored)
            end
        })
    end

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            },
            Header = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,

                [Children] = {
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = "Join a guild to team up with your friends and earn exclusive guild rewards!",
                        TextSize = 22,
                        TextTransparency = 0.5,
                        TextWrapped = true,
                        TextXAlignment = Enum.TextXAlignment.Center,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                    })
                }
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                Padding = UDim.new(0, 12),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:ForPairs(
                        { "Create", "Join", "Leaderboards" },
                        function(use, scope: typeof(scope), index: number, page: string)
                            return index,
                                scope:PageButton({
                                    Page = page,

                                    [OnEvent("Activated")] = function()
                                        if page == "Create" then
                                            promptGuildCreation()
                                        else
                                            selectedPage:set(page)
                                        end
                                    end
                                })
                        end
                    )
                }
            })
        }
    }))
end
