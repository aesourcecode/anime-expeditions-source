local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ScreenFooter = require(Package.Components.Base.ScreenFooter),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    EventPage = require(Package.Components.Menu.EventView.EventPage),
    EventButton = require(Package.Components.Menu.EventView.EventButton),

    EventProcessor = require(Package.Components.Processors.Event),
    QuestCategoryProcessor = require(Package.Components.Processors.QuestCategory)
}

type Properties = Block.Properties & {
    EventId: Fusion.UsedAs<string>?,
    OnClose: () -> ()
}
local DefaultProperties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local eventStates = scope:EventProcessor(props)
    local isClaimAllAllowed = scope:KeyOf(eventStates.Info, "ClaimAllAllowed")
    local categoryStates = scope:QuestCategoryProcessor({
        Category = props.EventId
    })

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:StyledBlock(Utils.merge(props, {
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,

                Content = {
                    scope:EventPage(props),

                    scope:ScreenFooter({
                        Actions = {
                            Back = {
                                Text = "Back",
                                Gradient = Colors.Gradients.Grey,
                                ContentType = "LeftContent",

                                [OnEvent("Activated")] = props.OnClose
                            },

                            ClaimAll = {
                                Text = "Claim All",
                                Gradient = Colors.Gradients.Green,
                                ContentType = "RightContent",

                                Visible = isClaimAllAllowed,

                                [OnEvent("Activated")] = function()
                                    local eventId = peek(props.EventId)
                                    Actions.ClaimQuestCategory(eventId)
                                end
                            }
                        },
                        LayoutOrder = 100
                    })
                },
                Styling = {
                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = scope:Intro(8),
                        ZIndex = 100
                    }
                },
                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:DeviceScale()
                    },
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                }
            }))
        }
    }))
end
