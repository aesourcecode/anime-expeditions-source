local Package = script:FindFirstAncestor("FusionPackage")
local Controller = require(Package.Components.Menu.EventView.Layouts.KaijuEvent.Controller)
local Event = require(Package.Components.Processors.Event)
local EventView = require(Package.Components.Menu.EventView)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UILabs = require("./ui-labs")
local Choices = { "Overview", "Shop", "Missions", "Capsules", "Duo Evolution", "Stage & Rift" }
local Pages = {
    Overview = "Home",
    Shop = "Exchange",
    Missions = "Exchange",
    Capsules = "Capsules",
    ["Duo Evolution"] = "Evolution",
    ["Stage & Rift"] = "Gamemode"
}
return {
    fusion = Fusion,
    controls = { Page = UILabs.Choose(Choices, 1) },
    story = function(props)
        local scope = Fusion.scoped(Fusion, State)
        local event = Event(scope, { EventId = "KaijuEvent" })
        local data = Controller(scope, event)
        local selected = scope:Value("Home")
        local function selectPage()
            local choice = Fusion.peek(props.controls.Page)
            if choice == "Shop" or choice == "Missions" then
                data.ExchangeSection:set(choice)
            end
            selected:set(Pages[choice] or "Home")
        end
        selectPage()
        scope:Observer(props.controls.Page):onChange(selectPage)
        scope:New "Frame" {
            Name = "KaijuEventDesignReview",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,

            Parent = props.target,
            [Fusion.Children] = EventView(scope, {
                Event = "KaijuEvent",
                SelectedPage = selected,
                Data = data
            })
        }
        return function()
            scope:doCleanup()
        end
    end
}
