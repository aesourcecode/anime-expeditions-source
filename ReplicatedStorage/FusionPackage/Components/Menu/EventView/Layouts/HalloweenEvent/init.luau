local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
const OptionalChildren = require("@self/OptionalChildren")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock)
}

type Properties = {
    Page: Fusion.UsedAs<string>?,
    EventStates: EventProcessor.State,
    [any]: any
}

-- Villain Invasion's paged layout. The particle Background (Backgrounds.HalloweenEvent)
-- shows through, as in KaijuEvent, so there is no layout background of its own.
return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local selectedPage = scope:GetState("HalloweenEvent_SelectedPage", peek(props.Page) or "Home")
    local targetPage = scope:Value(peek(selectedPage))
    local isFooterHidden = scope:IsEqual(selectedPage, "Home")

    -- Styling
    local isTransition = scope:Value(false)
    local intro = scope:Intro(6)
    local outro = scope:Intro(25, nil, nil, isTransition)
    local alpha = scope:Lerp(intro, 0, outro)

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
            Footer = scope:Computed(OptionalChildren.layoutFooter(isFooterHidden, pageContent))
        },
        Styling = {
            scope:KeyOf(pageContent, "Styling")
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
