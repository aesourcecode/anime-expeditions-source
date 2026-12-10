local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    Prompt = require(Package.Components.Base.Prompt),
    Sizeless = require(Package.Components.Base.Sizeless),
    EventCalendar = require(Package.Components.Menu.EventCalendar)
}

type Properties = {
    Size: Fusion.UsedAs<UDim2>?,
    AutomaticSize: Fusion.UsedAs<Enum.AutomaticSize>?,
    Padding: Fusion.UsedAs<UDim>?,
    Title: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>,
    CornerRadius: Fusion.UsedAs<UDim>?,
    HeaderIcon: Fusion.UsedAs<string>?,
    HeaderHeight: Fusion.UsedAs<number>?,
    HeaderChildren: Fusion.Child?,

    OnClose: (() -> nil)?,
    HideUI: boolean?,
    SinkInput: boolean?,
    WhitelistUI: { string }?,
    HideCloseButton: boolean?,
    StackOrder: number?,
    DirectChildren: Fusion.Child?,
    ContentConstructor: ((scope: Fusion.Scope) -> Fusion.Child)?,

    [any]: any
}

return function(parentScope: Fusion.Scope, props: Properties)
    local promptScope = innerScope(parentScope, Fusion, State, Components)

    promptScope:Prompt({
        BackgroundTransparency = props.BackgroundTransparency,
        StackOrder = props.StackOrder,
        HideUI = props.HideUI,
        SinkInput = props.SinkInput,
        WhitelistUI = props.WhitelistUI,
        UniqueID = props.UniqueID,
        ScreenInsets = Enum.ScreenInsets.None,

        Constructor = function(scope: Fusion.Scope)
            local scope = scope:innerScope(Fusion, State, Components)

            return scope:EventCalendar({
                OnClose = function()
                    if props.OnClose then
                        props.OnClose()
                    end
                    promptScope:doCleanup()
                end
            })
        end
    })

    promptScope:BindAction("CloseEventCalendar", function()
        promptScope:doCleanup()
    end)

    return promptScope
end
