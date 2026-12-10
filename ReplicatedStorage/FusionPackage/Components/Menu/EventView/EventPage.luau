local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope
local camera = workspace.CurrentCamera

local EventProcessor = require(Package.Components.Processors.Event)
local StageEntryPrompt = require(Package.Components.Prompts.StageEntryPrompt)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ViewportGui = require(Package.Components.Base.ViewportGui),
    LockCamera = require(Package.Components.Camera.LockCamera),
    EventProcessor = require(Package.Components.Processors.Event),
    EventQuestsPrompt = require(Package.Components.Menu.EventView.EventQuestsPrompt),
    StageEntryPrompt = require(Package.Components.Prompts.StageEntryPrompt),
    EventCalendarPrompt = require(Package.Components.Menu.EventCalendar.Prompt)
}
local EventBackgrounds = Package.Components.Menu.EventView.Backgrounds
local EventLayouts = Package.Components.Menu.EventView.Layouts
local EventContent = Package.Components.Menu.EventView.Content

type Properties = EventProcessor.Properties & {
    EventStates: EventProcessor.State?,
    Parent: Fusion.Child?
}
local DefaultProperties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local eventStates: EventProcessor.State = props.EventStates or scope:EventProcessor(props)

    -- Music
    Actions.SetMusic("Music", "EventsMusic")
    scope:PlaySound("OpenEvents", nil, true)
    table.insert(scope, Actions.ResetMusic)

    -- Lighting: events can set Lighting = "<preset>" in their info, otherwise EventMenu
    -- is used
    local lightingPreset, popLighting
    local function updateLighting()
        local eventInfo = peek(eventStates.Info) or {}
        local preset = eventInfo.Lighting or "EventMenu"
        if preset == lightingPreset then
            return
        end

        local previousPop = popLighting
        lightingPreset = preset
        popLighting = Actions.FireNode("PUSH_LIGHTING_OVERRIDE", "InvokeSelf", preset)
            or Actions.FireNode("PUSH_LIGHTING_OVERRIDE", "InvokeSelf", "Default")
        if previousPop then
            previousPop()
        end
    end
    updateLighting()
    scope:Observer(eventStates.Info):onChange(updateLighting)
    table.insert(scope, function()
        if popLighting then
            popLighting()
        end
    end)

    -- Background Image
    scope:ViewportGui({
        Transparency = 0,
        LightInfluence = 0,
        Distance = 20,
        ZOffset = -10,
        -- Off-screen render margin; the visible background stays viewport-sized.
        RenderPadding = scope:Computed(function(use)
            local background = use(eventStates.Background)
            if background == "KaijuEvent" or background == "HalloweenEvent" then
                -- The rotated trail images extend far beyond their CanvasGroup clips.
                -- Keep their full scroll cycle inside the SurfaceGui render bounds.
                return UDim2.fromScale(6, 6)
            end
            return UDim2.new()
        end),
        -- Kaiju's and Halloween's scrolling particles need CanvasGroup compositing. Other
        -- backgrounds retain their existing global render order.
        ZIndexBehavior = scope:Computed(function(use)
            local background = use(eventStates.Background)
            return if background == "KaijuEvent" or background == "HalloweenEvent"
                then Enum.ZIndexBehavior.Sibling
                else Enum.ZIndexBehavior.Global
        end),

        [Children] = scope:Computed(function(use, scope: typeof(scope))
            local backgroundName = use(eventStates.Background) or "Default"
            local moduleScript = EventBackgrounds:FindFirstChild(backgroundName)
                or EventBackgrounds:FindFirstChild("Default")
            local success, result = pcall(require, moduleScript)

            if success then
                local constructor = result

                return constructor(
                    scope,
                    Utils.merge(props, {
                        EventStates = eventStates
                    })
                )
            else
                warn(`Unable to load Event Background {backgroundName}!`)
                warn(result)
            end
        end)
    })

    -- Disable movement
    table.insert(scope, Actions.ToggleControls(false))

    scope:LockCamera(camera.CFrame.Position + Vector3.new(0, 500, 0))

    -- Close open shop if selected event changed
    scope:Observer(eventStates.EventId):onChange(Actions.CloseShop)

    -- Actions
    scope:BindAction("PromptEventShop", function()
        local shopKey = peek(eventStates.ShopKey) -- temp addition to fix what i needed, feel free to remove with better fix
        if shopKey == "RiftShop" then
            Actions.ViewShop({
                DataKey = "RiftShop",
                Gradient = eventStates.ActiveGradient,
                UniqueID = "EventMenuPrompt"
            })
            return
        end

        Actions.ViewShop({
            DataKey = "EventShop",
            ShopKey = eventStates.ShopKey,
            Gradient = eventStates.ActiveGradient,
            UniqueID = "EventMenuPrompt"
        })
    end)
    scope:BindAction("PromptEventQuests", function(categories: Fusion.UsedAs<{ string }>?)
        local categories = categories or eventStates.QuestCategories
        scope:EventQuestsPrompt({
            Categories = categories,
            Gradient = eventStates.Gradient
        })
    end)
    scope:BindAction("PromptEventStages", function(props: StageEntryPrompt.Properties?)
        local props: StageEntryPrompt.Properties = props or {}
        local eventInfo = peek(eventStates.Info) or {}

        if eventInfo.SkipEntryPrompt then
            Actions.CancelMatchmaking()
            Actions.PartySetQueueData(peek(eventStates.QueueData))
            Actions.ToggleMenu("Play")
        else
            scope:StageEntryPrompt(Utils.merge({
                Title = eventStates.DisplayName,
                QueueData = eventStates.QueueData,
                Gradient = eventStates.Gradient,
                UniqueID = "EventMenuPrompt",

                OnSelect = function(queueData: Types.QueueData)
                    Actions.CancelMatchmaking()
                    Actions.PartySetQueueData(queueData)
                    Actions.ToggleMenu("Play")
                end,
                OnMatchmake = function(queueData: Types.QueueData)
                    Actions.StartMatchmaking(queueData)
                end
            }, props))
        end
    end)

    return scope:Computed(function(use, scope: typeof(scope))
        local layoutName = use(eventStates.Layout) or "Default"
        local moduleScript = EventLayouts:FindFirstChild(layoutName) or EventLayouts:FindFirstChild("Default")
        local success, result = pcall(require, moduleScript)

        if success then
            local constructor = result

            return constructor(
                scope,
                Utils.merge(props, {
                    EventStates = eventStates,
                    Content = scope:Computed(function(use, scope: typeof(scope))
                        local contentName = use(eventStates.Content) or "Default"
                        local moduleScript = EventContent:FindFirstChild(contentName)
                            or EventContent:FindFirstChild("Default")
                        local success, result = pcall(require, moduleScript)

                        if success then
                            local constructor = result
                            return constructor(
                                scope,
                                Utils.merge(props, {
                                    EventStates = eventStates
                                })
                            )
                        else
                            warn(`Unable to load Event Content {contentName}!`)
                            warn(result)
                        end
                    end)
                })
            )
        else
            warn(`Unable to load Event Layout {layoutName}!`)
            warn(result)
        end
    end)
end
