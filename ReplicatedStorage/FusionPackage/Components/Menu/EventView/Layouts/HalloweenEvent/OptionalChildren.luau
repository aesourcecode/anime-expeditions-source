--[[

OptionalChildren

Builds the Halloween event layout's optional child callbacks, for both the layout's footer
and its Home page. Each callback returns nil while its child is hidden and constructs the
child from the computed scope it is given, so Fusion cleans the child up when it hides
again. Pages are chosen by name, so this module is never selected as a page.

--]]

const Package = script:FindFirstAncestor("FusionPackage")

const Actions = require(Package.Actions)
const Colors = require(Package.Colors)
const Fusion = require("@packages/Fusion")
const Utils = require(Package.Utils)
const Children = Fusion.Children
const OnEvent = Fusion.OnEvent

type Callback<T> = (use: Fusion.Use, scope: any) -> T?

export type HomeStates = {
    HasBattlepass: Fusion.UsedAs<boolean>,
    HasBattlepassNotification: Fusion.UsedAs<boolean>,
    Intro: Fusion.UsedAs<number>
}

const OptionalChildren = {}

-- The Home page describes the event when it has descriptions.
function OptionalChildren.description(eventStates: any): Callback<Instance>
    assert(type(eventStates) == "table")

    return function(use, scope)
        if use(eventStates.HasDescriptions) then
            return scope:StyledEventDescription({
                EventStates = eventStates,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                LayoutOrder = 30
            })
        end
        return nil
    end
end

-- The Home page's action row, with a Battlepass button while the event has one.
function OptionalChildren.homeFooter(eventStates: any, states: HomeStates): Callback<Instance>
    assert(type(eventStates) == "table")
    assert(type(states) == "table")

    return function(use, scope)
        if use(eventStates.HasFooter) then
            return scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                LayoutOrder = 100,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingBottom = scope:Lerp(UDim.new(0, 64), UDim.new(), states.Intro)
                    },
                    scope:EventActions({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        EventStates = Utils.merge(eventStates, {
                            HasQuests = scope:IsFilled(eventStates.QuestCategories)
                        }),
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        HorizontalFlex = Enum.UIFlexAlignment.Fill,
                        ButtonSize = UDim2.fromOffset(0, 64),
                        ButtonProps = {
                            Stages = {
                                Text = "Event Gamemode",
                                Size = UDim2.fromOffset(40, 72),
                                Gradient = eventStates.Gradient,
                                Disabled = false,
                                LayoutOrder = 50,

                                [OnEvent("Activated")] = function()
                                    Actions.PromptEventStages()
                                end
                            },
                            Quests = {
                                Text = "Quests",
                                Gradient = Colors.Gradients.Grey,
                                LayoutOrder = 40
                            },
                            Shop = {
                                Text = "Shop",
                                Gradient = Colors.Gradients.Grey,
                                LayoutOrder = 60
                            }
                        },

                        Content = scope:Computed(function(use, scope: any)
                            if use(states.HasBattlepass) then
                                return scope:PrimaryButton({
                                    Size = UDim2.fromOffset(0, 64),
                                    Text = "Battlepass",
                                    TextSize = 24,
                                    Gradient = Colors.Gradients.Grey,
                                    LayoutOrder = 30,

                                    [OnEvent("Activated")] = function()
                                        Actions.SelectPage("Battlepass")
                                    end,

                                    [Children] = {
                                        Claimable = scope:Computed(function(use, scope: any)
                                            if use(states.HasBattlepassNotification) then
                                                return scope:NotificationIcon({})
                                            end
                                        end)
                                    }
                                })
                            end
                        end)
                    })
                }
            })
        end
        return nil
    end
end

-- Pages other than Home get a footer with a Back button and the page's own footer
-- content.
function OptionalChildren.layoutFooter(isFooterHidden: Fusion.UsedAs<boolean>, pageContent: unknown): Callback<Instance>
    return function(use, scope)
        if not use(isFooterHidden) then
            return scope:StyledBlock({
                Size = UDim2.new(1, 0, 0, 104),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                LayoutOrder = 100,

                Content = {
                    scope:KeyOf(pageContent, "FooterContent"),

                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 16),
                        PaddingBottom = UDim.new(0, 16),
                        PaddingLeft = UDim.new(0, 16),
                        PaddingRight = UDim.new(0, 16)
                    },
                    scope:New "Folder" {
                        [Children] = {
                            scope:PrimaryButton({
                                Size = UDim2.fromOffset(280, 64),
                                Position = UDim2.fromScale(0, 0.5),
                                AnchorPoint = Vector2.new(0, 0.5),
                                Text = "Back",
                                TextSize = 24,
                                Gradient = Colors.Gradients.Grey,

                                [OnEvent("Activated")] = function()
                                    Actions.SelectPage("Home")
                                end
                            })
                        }
                    }
                },
                Styling = {
                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 0.5,
                        BackgroundColor3 = Colors.Black
                    }
                }
            })
        end
        return nil
    end
end

return OptionalChildren
