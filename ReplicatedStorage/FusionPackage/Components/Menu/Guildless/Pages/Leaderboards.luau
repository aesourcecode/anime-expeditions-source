local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    GuildProcessor = require(Package.Components.Processors.Guild),
    Leaderboards = require(Package.Components.Menu.Guild.Pages.Leaderboards)
}

type Properties = {
    Gradient: Fusion.UsedAs<ColorSequence>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local selectedPage = scope:GetState("Guildless_SelectedPage")
    local guildStates = scope:GuildProcessor({
        GuildData = {
            ColorPalette = {
                Primary = scope:Output(Colors.White.ToHex, scope:KeyOf(props.Gradient, "Keypoints", 1, "Value"))
            }
        }
    })

    return scope:Block({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        LayoutOrder = 10,

        [Children] = {
            scope:New "UIPadding" {
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            },
            scope:Leaderboards(Utils.merge(props, {
                Size = UDim2.fromScale(1, 1),
                GuildStates = guildStates,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            })),
            Footer = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 8),
                LayoutOrder = 40,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    Send = scope:PrimaryButton({
                        Size = UDim2.fromOffset(240, 56),
                        Text = "Back",
                        TextSize = 22,
                        Color = Colors.Gray,

                        [OnEvent("Activated")] = function()
                            selectedPage:set("Home")
                        end
                    })
                }
            })
        }
    })
end
