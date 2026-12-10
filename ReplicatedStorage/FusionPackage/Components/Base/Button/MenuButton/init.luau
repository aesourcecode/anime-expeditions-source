local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Button = require(Package.Components.Base.Button)
local Components = {
    NotificationIcon = require(Package.Components.Icons.Notification),
    HighlightInput = require(Package.Components.Effects.HighlightInput)
}
local ButtonConstructors = {
    Default = require(script.Default),
    Battlepass = require(script.Battlepass),
    HalloweenBattlepass = require(script.HalloweenBattlepass),
    Guild = require(script.Guild),
    Shop = require(script.Wide),
    Events = require(script.Wide)
}
local NotificationHandlers = script.Notifications

export type Properties = Button.Properties & {
    Menu: Fusion.UsedAs<string>,
    Label: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,

    ButtonConstructor: typeof(ButtonConstructors.Default)?,
    Icons: Fusion.UsedAs<{
        [number]: {
            Icon: Fusion.UsedAs<string>,
            Gradient: Fusion.UsedAs<ColorSequence>?,
            Tooltip: Fusion.UsedAs<string>?
        }
    }>?,

    StrokeThickness: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(90, 90),
    CornerRadius = UDim.new(0, 10),
    StrokeThickness = 4
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local buttonConstructor = props.ButtonConstructor or scope:Switch(props.Menu)(ButtonConstructors)
    local notificationHandler = scope:ChildOf(NotificationHandlers, props.Menu)

    return scope:Computed(function(use, scope: typeof(scope))
        local notificationHandler = use(notificationHandler)
        local menuName = use(props.Menu)

        local buttonConstructor = use(buttonConstructor)
        if not buttonConstructor then
            return
        end

        local button = scope:Value()
        local isNotificationVisible

        if notificationHandler then
            local success, result = pcall(require, notificationHandler)
            if success then
                local constructor = result
                local success, result = pcall(constructor, scope, button)
                if success then
                    isNotificationVisible = result
                else
                    warn(result)
                end
            else
                warn(result)
            end
        end

        local success, result = pcall(
            buttonConstructor,
            scope,
            Utils.merge(props, {
                [Children] = {
                    props[Children],

                    Notification = scope:Computed(function(use, scope: typeof(scope))
                        if use(isNotificationVisible) then
                            return scope:NotificationIcon({
                                ZIndex = 100000
                            })
                        end
                    end),
                    TutorialReopen = scope:Computed(function(use, scope: typeof(scope))
                        if use(Shared.TutorialReopenMenu) ~= menuName then
                            return
                        end

                        scope:HighlightInput({
                            GuiObjects = { button }
                        })
                    end)
                }
            })
        )
        if success then
            button:set(result)
            return result
        else
            warn(result)
        end
    end)
end
