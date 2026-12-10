local Package = script:FindFirstAncestor("FusionPackage")

local Background = require(Package.Components.Menu.EventView.Backgrounds.CthulhuEvent)
local Block = require(Package.Components.Base.Block)
local Fusion = require("@packages/Fusion")
local Gradient = require(Package.Colors.Gradients.Cthulhu)
local Info = require(game.ReplicatedStorage.Shared.Information.Events.CthulhuEvent)
local PrimaryButton = require(Package.Components.Base.PrimaryButton)
local Resolve = require(Package.Components.Menu.EventView.Layouts.CthulhuEvent.Resolve)
local State = require(Package.State)
local ViewportGui = require(Package.Components.Base.ViewportGui)

local Children, OnEvent = Fusion.Children, Fusion.OnEvent

return function(target, parentScope)
    local scope = if parentScope then Fusion.innerScope(parentScope, Fusion, State) else Fusion.scoped(Fusion, State)

    -- Fixture States
    local mode, weaknessIndex = "Open", 1
    local weaknesses = {
        "Unknown",
        "Summons",
        "Burn",
        "Bleed",
        "Crit",
        "FollowUp",
        "Physical",
        "Magical",
        "Invalid"
    }
    local sceneScope, navigation, data
    local controls
    local event = {
        EventId = "CthulhuEvent",
        Gradient = Gradient,
        ActiveGradient = Gradient,
        IsActive = true
    }

    -- Layout
    local root = Block(scope, {
        Name = "CthulhuStory",
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        Padding = UDim.new(0, 8),
        Parent = target,

        [Children] = scope:New "UIPadding" {
            PaddingTop = UDim.new(0, 4),
            PaddingBottom = UDim.new(0, 4),
            PaddingLeft = UDim.new(0, 4),
            PaddingRight = UDim.new(0, 4)
        }
    })
    local toolbar = Block(scope, {
        Name = "FixtureToolbar",
        Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        FillDirection = Enum.FillDirection.Horizontal,
        Padding = UDim.new(0, 4),
        Wraps = true,
        LayoutOrder = 0,
        Parent = root
    })
    local canvas = scope:New "Frame" {
        Name = "SceneCanvas",
        Size = UDim2.fromScale(1, 0),
        BackgroundTransparency = 1,
        LayoutOrder = 10,
        Parent = root,

        [Children] = scope:New "UIFlexItem" {
            FlexMode = Enum.UIFlexMode.Fill
        }
    }
    local status = scope:New "TextLabel" {
        Name = "FixtureStatus",
        Text = "Isolated fixture • no game actions",
        TextSize = 14,
        Size = UDim2.new(1, 0, 0, 22),
        BackgroundColor3 = Color3.fromRGB(5, 20, 20),
        TextColor3 = Color3.new(1, 1, 1),
        LayoutOrder = 20,
        Parent = root
    }

    -- Scene Callbacks
    local function onReady(sceneNavigation)
        navigation = sceneNavigation
    end

    local function onAction(action)
        status.Text = "Fixture request: " .. action
        root:SetAttribute("LastAction", action)
    end

    -- Functions
    local function update()
        local input = {
            Info = Info,
            Now = if mode == "Closed" then 4500 else 3601,
            IsActive = true,
            WindowOpen = if mode == "Open" then true else nil,
            Weakness = if weaknessIndex == 1 then nil else weaknesses[weaknessIndex],
            InEncounter = weaknessIndex > 1
        }

        if mode == "Unknown" then
            input.Info = {}
        end

        data:set(Resolve(input))
        root:SetAttribute("Mode", mode)
        root:SetAttribute("Weakness", weaknesses[weaknessIndex])
    end

    local function close()
        if sceneScope then
            sceneScope:doCleanup()
            sceneScope = nil
        end

        navigation = nil
        root:SetAttribute("Closed", true)
    end

    local function mount()
        close()
        sceneScope = Fusion.innerScope(scope, Fusion, State)

        -- A fresh preview copy avoids Studio's old require cache without changing
        -- production data.
        local layout = Package.Components.Menu.EventView.Layouts.CthulhuEvent:Clone()
        layout.Name = "CthulhuStoryLayout"
        layout.Parent = Package.Components.Menu.EventView.Layouts
        table.insert(sceneScope, layout)

        data = sceneScope:Value({})
        update()

        ViewportGui(sceneScope, {
            Distance = 20,
            Transparency = 0,
            LightInfluence = 0,
            ZOffset = -10,

            [Children] = Background(sceneScope, { EventStates = event })
        })

        local view = require(layout)(sceneScope, {
            EventStates = event,
            Data = data,
            Preview = true,
            EffectiveScale = 1,

            OnReady = onReady,
            OnAction = onAction
        })

        view.Parent = canvas
        root:SetAttribute("Closed", false)
    end

    local function setMode(nextMode)
        mode = nextMode

        if sceneScope then
            update()
        else
            mount()
        end
    end

    -- Control Callbacks
    local function onOpen()
        setMode("Open")
    end

    local function onClosed()
        setMode("Closed")
    end

    local function onUnknown()
        setMode("Unknown")
    end

    local function onWeakness()
        weaknessIndex = weaknessIndex % #weaknesses + 1

        if sceneScope then
            update()
        end
    end

    local function onControl(action)
        for _, item in controls do
            if item[1] == action then
                item[2]()

                return true
            end
        end

        if navigation then
            if action == "Enter" then
                navigation.Enter()
            else
                navigation.Navigate(action)
            end
        end

        return true
    end

    -- Controls
    controls = {
        { "Open", onOpen },
        { "Closed", onClosed },
        { "Unknown", onUnknown },
        { "Weakness", onWeakness },
        { "Reopen", mount },
        { "Close", close }
    }

    for index, item in controls do
        local button = PrimaryButton(scope, {
            Size = UDim2.fromOffset(112, 44),
            Text = item[1],
            TextSize = 18,
            Gradient = Gradient,
            LayoutOrder = index,

            [OnEvent("Activated")] = item[2]
        })
        button.Parent = toolbar
    end

    -- Tests and story controls use the same callbacks; no network actions are fired.
    local driver = scope:New "BindableFunction" {
        Name = "FixtureControl",
        Parent = root
    }
    driver.OnInvoke = onControl

    mount()

    return function()
        close()
        scope:doCleanup()
    end
end
