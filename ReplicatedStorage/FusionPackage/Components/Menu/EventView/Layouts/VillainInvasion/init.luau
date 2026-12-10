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

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    Chain = require(Package.Components.Effects.ScrollingBase.Chain),
    BattlepassProcessor = require(Package.Components.Processors.Battlepass),
    EventBackground = require(Package.Components.Menu.EventView.Layouts.VillainInvasion.Background)
}

type Properties = {
    Page: Fusion.UsedAs<string>?,
    EventStates: EventProcessor.State,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local eventStates = props.EventStates

    -- States
    local selectedPage = scope:GetState("VillainInvasion_SelectedPage", peek(props.Page) or "Home")
    local targetPage = scope:Value(peek(selectedPage))
    local isFooterHidden = scope:IsEqual(selectedPage, "Home")

    -- Styling
    local isTransition = scope:Value(false)
    local intro = scope:Intro(6)
    local outro = scope:Intro(25, nil, nil, isTransition)
    local alpha = scope:Lerp(intro, 0, outro)

    local battlepassStates = scope:BattlepassProcessor({
        DataKey = eventStates.EventId
    })
    local gradient = scope:Switch(selectedPage)({
        Default = eventStates.Gradient,
        Battlepass = battlepassStates.Gradient
    })

    scope:Observer(targetPage):onChange(function()
        isTransition:set(true)
    end)
    scope:Observer(outro):onChange(function()
        if peek(isTransition) then
            if peek(outro) >= 0.975 then
                selectedPage:set(peek(targetPage))
                isTransition:set(false)
            end
        end
    end)

    -- Page Content
    local pageConstructor = scope:ChildOf(script, selectedPage)
    local pageContent = scope:Computed(function(use, scope: typeof(scope))
        local pageConstructor = use(pageConstructor)
        if not pageConstructor then
            return
        end

        local success, result = pcall(require, pageConstructor)
        if not success then
            warn(result)
            return
        end

        local constructor = result
        local success, result = pcall(
            constructor,
            scope,
            Utils.merge(props, {
                Intro = alpha
            })
        )
        if success then
            return result
        else
            warn(result)
        end
    end)

    -- Functions
    scope:BindAction("SelectPage", function(newPage: string)
        targetPage:set(newPage)
    end)

    return scope:StyledBlock({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        LayoutOrder = 10,

        Content = {
            scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 24),

                [Children] = {
                    scope:KeyOf(pageContent, "Content"),

                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                }
            }),
            Footer = scope:Computed(function(use, scope: typeof(scope))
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
            end)
        },
        Styling = {
            scope:KeyOf(pageContent, "Styling"),

            scope:EventBackground({
                EventStates = eventStates,
                Gradient = gradient,
                Intro = intro
            })
        },
        Overlay = scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Colors.Black,
            BackgroundTransparency = alpha
        },
        [Children] = {
            scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill,
                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
            }
        }
    })
end
