local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Colors = require(FusionPackage.Colors)
local Fusion = require("@packages/Fusion")
local Information = require(ReplicatedStorage.Shared.Information)
local Shared = require(FusionPackage.Shared)
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    EventView = require(FusionPackage.Components.Menu.EventView),
    SingleEventMenu = require(FusionPackage.Components.Menu.EventView.SingleMenu),
    YieldScreenTransition = require(FusionPackage.Components.HUD.ScreenTransition.Yield)
}

local scope = scoped(Fusion, State, Components)
local isViewEnabled, isMenuEnabled = scope:Value(false), scope:Value(false)
-- Each menu keeps its own parameters: opening one closes the other, and that cleanup must
-- not clear the new menu's event
local viewParameters, menuParameters = scope:Value({}), scope:Value({})

local function screenTransition(enabled: boolean)
    scope:YieldScreenTransition({
        Gradient = Colors.Gradients.Events
    })
end
Nodes.REGISTER_MENU:InvokeSelf("Events", isViewEnabled, screenTransition)
Nodes.REGISTER_MENU:InvokeSelf("EventMenu", isMenuEnabled, screenTransition)

local function viewEvents(eventId: string?, page: string?)
    if peek(Shared.IsInGame) and not peek(Shared.IsInParty) then
        return
    end

    viewParameters:set({ Event = eventId, Page = page })
    Nodes.TOGGLE_MENU:FireSelf("Events", true)
end

local function viewSingleEvent(eventId: string?)
    if peek(Shared.IsInGame) and not peek(Shared.IsInParty) then
        return
    end

    menuParameters:set({ Event = eventId })
    Nodes.TOGGLE_MENU:FireSelf("EventMenu", true)
end

local function viewEvent(eventId: string?)
    if peek(Shared.IsInGame) and not peek(Shared.IsInParty) then
        return
    end

    local eventInfo = Information.Events[eventId]
    if eventInfo then
        eventInfo:ViewEvent()
    end
end

local function viewEventGamemode(eventId: string?)
    if peek(Shared.IsInGame) and not peek(Shared.IsInParty) then
        return
    end

    viewParameters:set({
        Event = eventId,
        OnInitialize = Actions.PromptEventStages
    })
    Nodes.TOGGLE_MENU:FireSelf("Events", true)
end

scope:ScreenGui({
    Name = "Events",
    ClipToDeviceSafeArea = false,
    ScreenInsets = Enum.ScreenInsets.None,
    DisplayOrder = 10,

    [Children] = {
        EventView = scope:Computed(function(use, scope: typeof(scope))
            if use(isViewEnabled) then
                table.insert(scope, function()
                    viewParameters:set({})
                end)
                return scope:EventView({
                    Event = scope:KeyOf(viewParameters, "Event"),
                    Page = scope:KeyOf(viewParameters, "Page"),
                    OnInitialize = scope:KeyOf(viewParameters, "OnInitialize")
                })
            end
        end),
        EventMenu = scope:Computed(function(use, scope: typeof(scope))
            if use(isMenuEnabled) then
                table.insert(scope, function()
                    menuParameters:set({})
                end)
                return scope:SingleEventMenu({
                    EventId = scope:KeyOf(menuParameters, "Event"),

                    OnClose = function()
                        Nodes.TOGGLE_MENU:FireSelf("EventMenu", false)
                    end
                })
            end
        end)
    }
})

-- If game started, close menu
scope:Observer(Shared.IsInParty):onChange(function()
    if peek(Shared.IsInGame) and not peek(Shared.IsInParty) then
        Nodes.TOGGLE_MENU:FireSelf("Events", false)
        Nodes.TOGGLE_MENU:FireSelf("EventMenu", false)
    end
end)

Nodes.CLIENT_VIEW_EVENT:Connect(viewEvent)
Nodes.CLIENT_VIEW_EVENTS:Connect(viewEvents)
Nodes.CLIENT_VIEW_SINGLE_EVENT:Connect(viewSingleEvent)

scope:BindAction("ViewEvent", viewEvent)
scope:BindAction("ViewEvents", viewEvents)
scope:BindAction("ViewSingleEvent", viewSingleEvent)
scope:BindAction("ViewEventGamemode", viewEventGamemode)
