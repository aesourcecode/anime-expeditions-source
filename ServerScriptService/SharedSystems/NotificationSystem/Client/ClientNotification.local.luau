local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Shared = require(FusionPackage:WaitForChild("Shared"))
local State = require(FusionPackage:WaitForChild("State"))
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    Message = require(FusionPackage.Components.HUD.Message),
    UnitDialogue = require(FusionPackage.Components.HUD.UnitDialogue)
}

local scope = scoped(Fusion, State, Components)
local _isEnabled = scope:GetState("SummonMenuEnabled")
local sendSignal = scope:GetSignal("SendMessage")

type Properties = {
    Type: "Default" | "Cash",
    Lifetime: number,
    Icon: string?
}

local screenGui = scope:ScreenGui({
    Name = "Message",
    DisplayOrder = 6000,

    [Children] = scope:New "Frame" {
        Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = UDim2.new(0.5, 0, 0, 0),
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundTransparency = 1,

        [Children] = {
            scope:New "UIScale" {
                Scale = scope:DeviceScale()
            },
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 80)
            },
            scope:New "UIListLayout" {
                FillDirection = Enum.FillDirection.Vertical,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 16)
            },
            Message = scope:Message({
                Blacklist = { "Yen" },
                VerticalAlignment = Enum.VerticalAlignment.Top,
                LayoutOrder = 0
            })
        }
    }
})
screenGui:AddTag("AlwaysEnabled")

Nodes.CLIENT_NOTIFICATION:Connect(function(message: string, properties: Properties?)
    sendSignal:Fire(message, properties)
end)
Nodes.CLIENT_MESSAGE:Connect(function(message: string, lifetime: number?)
    sendSignal:Fire(message, {
        Type = "Default",
        Lifetime = lifetime
    })
end)
Nodes.CLIENT_SUCCESS:Connect(function(message: string, lifetime: number?)
    sendSignal:Fire(message, {
        Type = "Success",
        Lifetime = lifetime
    })
end)
Nodes.CLIENT_WARN:Connect(function(message: string, lifetime: number?)
    sendSignal:Fire(message, {
        Type = "Warning",
        Lifetime = lifetime
    })
end)

-- Unit dialogue: one line at a time. Timed lines close on their own, Action lines stay
-- until replaced or cleared, and Continue lines close on Got it! (sending their Ack to
-- the tutorial when they have one).
local dialogueVisible = scope:Value(false)
local dialogueUnit = scope:Value(nil)
local dialogueText = scope:Value("")
local dialogueMode = scope:Value("Timed")
local dialogueProgress = scope:Value(1)
local dialoguePlacement = scope:Value(nil)
local dialogueAck = nil
local dialogueThread = nil

-- Lobby menus and the summon results keep their main buttons on the right, so the unit
-- steps aside under them.
local isScreenDimDisabled = scope:GetState("ScreenDimDisabled", false)
local dialogueAvoidsMenu = scope:Computed(function(use)
    return not use(Shared.IsInGame) and (use(Shared.ActiveMenu) ~= nil or use(isScreenDimDisabled) == true)
end)
-- Stacked lines put the card above the unit in the right corner, clear of the whole menu.
local isDialogueStacked = scope:Computed(function(use)
    return use(dialogueAvoidsMenu) and use(dialoguePlacement) == "Stacked"
end)

local function showDialogue(line)
    if dialogueThread then
        task.cancel(dialogueThread)
        dialogueThread = nil
    end
    if typeof(line) ~= "table" then
        dialogueVisible:set(false)
        return
    end

    local mode = line.Mode or "Timed"
    dialogueAck = line.Ack
    dialogueUnit:set(line.Unit)
    dialogueText:set(line.Text)
    dialogueMode:set(mode)
    dialoguePlacement:set(line.Placement)
    dialogueProgress:set(1)
    dialogueVisible:set(true)

    if mode == "Timed" then
        local lifetime = line.Lifetime or 6
        dialogueThread = task.spawn(function()
            local started = os.clock()
            while os.clock() - started < lifetime do
                dialogueProgress:set(1 - (os.clock() - started) / lifetime)
                RunService.Heartbeat:Wait()
            end
            dialogueThread = nil
            dialogueVisible:set(false)
        end)
    end
end
Nodes.UNIT_DIALOGUE:Connect(showDialogue)

local dialogueGui = scope:ScreenGui({
    Name = "UnitDialogue",
    DisplayOrder = 5900,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if not use(dialogueVisible) or use(Shared.IsCutsceneActive) then
            return nil
        end
        return scope:UnitDialogue({
            Unit = dialogueUnit,
            Text = dialogueText,
            Mode = dialogueMode,
            Progress = dialogueProgress,
            Side = scope:Computed(function(use)
                return if use(dialogueAvoidsMenu) and not use(isDialogueStacked) then "Left" else "Right"
            end),
            Lowered = scope:Computed(function(use)
                return use(dialogueAvoidsMenu) and not use(isDialogueStacked)
            end),
            Stacked = isDialogueStacked,
            OnContinue = function()
                if dialogueAck then
                    Nodes.TUTORIAL_ACKNOWLEDGE:FireServer(dialogueAck)
                end
                showDialogue(nil)
            end
        })
    end)
})
dialogueGui:AddTag("AlwaysEnabled")

scope:BindAction("SendNotification", function(message: string, messageType: string, lifetime: number)
    sendSignal:Fire(message, {
        Type = messageType,
        Lifetime = lifetime
    })
end)
scope:BindAction("SendDefault", function(...)
    Nodes.CLIENT_MESSAGE:FireSelf(...)
end)
scope:BindAction("SendSuccess", function(...)
    Nodes.CLIENT_SUCCESS:FireSelf(...)
end)
scope:BindAction("SendWarning", function(...)
    Nodes.CLIENT_WARN:FireSelf(...)
end)

local canShowGlobalChatMsg = true
Nodes.BIND_SETTING:InvokeSelf("GlobalMessagesEnabled", function(doShow: boolean)
    canShowGlobalChatMsg = doShow
end)

Nodes.SYSTEM_NOTIFICATION:Connect(function(message: string, isGlobalChatMessage: boolean?)
    if not canShowGlobalChatMsg then
        return
    end
    TextChatService.TextChannels.RBXGeneral:DisplaySystemMessage(message)
end)
