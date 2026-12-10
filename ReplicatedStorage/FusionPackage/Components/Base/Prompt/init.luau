local CoreGui = game:GetService("CoreGui")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    LockCamera = require(Package.Components.Camera.LockCamera)
}

export type Properties = {
    StackOrder: number?,
    ZIndexBehavior: Fusion.UsedAs<Enum.ZIndexBehavior>?,
    NextStackOrder: boolean?,
    UniqueID: string?,

    Constructor: (scope: Fusion.Scope) -> GuiObject,
    BackgroundColor3: Fusion.UsedAs<Color3>?,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    SinkInput: boolean?,
    ClearOnInput: boolean?,
    HideUI: boolean?,
    WhitelistUI: { string }?,
    LockCamera: boolean?,
    OnClose: (() -> ())?,
    [any]: any
}

local stackStates = {}
local guiContainer = if RunService:IsRunning() then Players.LocalPlayer:WaitForChild("PlayerGui") else CoreGui

local function getHighestStackOrder(): number
    local highest = 0

    for stackOrder in stackStates do
        highest = math.max(highest, stackOrder)
    end
    return highest
end

local function getStackState(stackOrder: number?)
    local stackOrder = stackOrder or 1

    if not stackStates[stackOrder] then
        local scope = Fusion:scoped(State, Components)
        local promptStack = {}
        stackStates[stackOrder] = scope:Value(promptStack)

        local currentPromptData = scope:KeyOf(stackStates[stackOrder], 1)
        local currentProps = scope:KeyOf(currentPromptData, "Properties")
        local shouldHideUI = scope:KeyOf(currentProps, "HideUI")
        local whitelistedUI = scope:KeyOf(currentProps, "WhitelistUI")
        local isCameraLocked = scope:KeyOf(currentProps, "LockCamera")
        local isAlwaysEnabled = scope:KeyOf(currentProps, "AlwaysEnabled")
        local screenInsets = scope:KeyOf(currentProps, "ScreenInsets")
        local zIndexBehavior = scope:KeyOf(currentProps, "ZIndexBehavior")

        local shouldSinkInput = scope:Computed(function(use, scope: typeof(scope))
            local currentProps = use(currentProps)
            return type(currentProps) == "table" and use(currentProps.SinkInput) ~= false
        end)

        local backgroundTransparency = scope:Spring(
            scope:Computed(function(use, scope: typeof(scope))
                local currentProps = use(currentProps)
                if type(currentProps) == "table" then
                    return use(currentProps.BackgroundTransparency) or 0.5
                end
                return 1
            end),
            20
        )
        backgroundTransparency:setPosition(1)

        local screenGui = scope:New "ScreenGui" {
            Name = "Prompt",
            -- Preserve Fusion's sibling layering for nested styling and content.
            ZIndexBehavior = scope:Fallback(zIndexBehavior, Enum.ZIndexBehavior.Sibling),
            IgnoreGuiInset = true,
            ScreenInsets = scope:Fallback(screenInsets, Enum.ScreenInsets.None),
            DisplayOrder = 5000 + stackOrder,
            Parent = guiContainer,

            [Children] = {
                scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = backgroundTransparency,
                    BackgroundColor3 = Colors.Black,

                    [Children] = {
                        Input = scope:New "Folder" {
                            [Children] = scope:New "TextButton" {
                                Size = UDim2.fromScale(1, 1),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = 1,
                                Active = shouldSinkInput,
                                Interactable = shouldSinkInput,
                                Selectable = false,
                                ZIndex = -10,

                                [OnEvent("Activated")] = function()
                                    local currentProps = peek(currentProps)
                                    if type(currentProps) == "table" and peek(currentProps.ClearOnInput) then
                                        Actions["DestroyPrompt" .. stackOrder](peek(currentPromptData))
                                    end
                                end
                            }
                        },
                        Content = scope:Computed(function(use, scope: typeof(scope))
                            local props: Properties = use(currentProps)
                            if type(props) == "table" then
                                return props.Constructor(scope)
                            end
                        end),
                        LockCamera = scope:Computed(function(use, scope: typeof(scope))
                            if use(isCameraLocked) then
                                scope:LockCamera()
                            end
                        end)
                    }
                }
            }
        }

        scope:Observer(isAlwaysEnabled):onBind(function()
            local isAlwaysEnabled = peek(isAlwaysEnabled)
            if isAlwaysEnabled then
                screenGui:AddTag("AlwaysEnabled")
            else
                screenGui:RemoveTag("AlwaysEnabled")
            end
        end)

        -- signal
        local promptSignal = scope:GetSignal("PromptCreated")
        promptSignal:Fire()

        -- UI Hiding
        local hiddenScreenGuis = {}

        local function hideUI()
            local shouldHideUI = peek(shouldHideUI)

            if shouldHideUI then
                local whitelistedUI = peek(whitelistedUI) or {}

                for screenGui in hiddenScreenGuis do
                    if table.find(whitelistedUI, screenGui.Name) then
                        screenGui.Enabled = true
                    end
                end
                for _, child in guiContainer:GetChildren() do
                    if not child:IsA("ScreenGui") then
                        continue
                    end
                    if child == screenGui then
                        continue
                    end
                    if not child.Enabled then
                        continue
                    end
                    if child:HasTag("AlwaysEnabled") then
                        continue
                    end
                    if table.find(whitelistedUI, child.Name) then
                        continue
                    end

                    child.Enabled = false
                    hiddenScreenGuis[child] = true
                end
            else
                for screenGui in hiddenScreenGuis do
                    screenGui.Enabled = true
                end
                table.clear(hiddenScreenGuis)
            end
        end

        table.insert(scope, scope:Observer(shouldHideUI):onBind(hideUI))
        table.insert(scope, scope:Observer(whitelistedUI):onChange(hideUI))
        -- A cutscene ending re-enables everything it hid, including menus this prompt
        -- should keep hidden.
        table.insert(
            scope,
            Nodes.SHOW_GUI:Connect(function()
                task.defer(hideUI)
            end)
        )

        table.insert(scope, function()
            for screenGui in hiddenScreenGuis do
                screenGui.Enabled = true
            end
            table.clear(hiddenScreenGuis)
        end)

        Actions["DestroyPrompt" .. stackOrder] = function(promptData: any)
            local stackIndex = table.find(promptStack, promptData)
            if stackIndex then
                table.remove(promptStack, stackIndex)
                stackStates[stackOrder]:set(promptStack)

                if promptData.Scope then
                    promptData.Scope:doCleanup()
                end

                if scope and #promptStack == 0 then
                    local destroyDelay = if peek(backgroundTransparency) == 1 then 0 else 0.25

                    stackStates[stackOrder] = nil
                    Actions["DestroyPrompt" .. stackOrder] = nil
                    Actions["DestroyPromptByUniqueID" .. stackOrder] = nil

                    task.delay(destroyDelay, function()
                        scope:doCleanup()
                    end)
                end
            end
        end
        Actions["DestroyPromptByUniqueID" .. stackOrder] = function(uniqueId: string)
            for _, promptData in promptStack do
                local promptProps = promptData.Properties

                if promptProps.UniqueID == uniqueId then
                    Actions["DestroyPrompt" .. stackOrder](promptData)
                end
            end
        end
    end
    return stackStates[stackOrder]
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    -- Add new prompt to stack
    local stackOrder = props.StackOrder or 1
    if props.NextStackOrder then
        stackOrder = getHighestStackOrder() + 1
    end

    local stackState = getStackState(stackOrder)
    local promptStack = peek(stackState)

    if props.UniqueID then
        for stackOrder, stack in stackStates do
            local stack = peek(stack)
            for _, promptData in stack do
                local promptProps = promptData.Properties

                if promptProps.UniqueID == props.UniqueID then
                    Actions["DestroyPromptByUniqueID" .. stackOrder](promptProps.UniqueID)
                end
            end
        end

        stackState = getStackState(stackOrder)
        promptStack = peek(stackState)
    end

    local promptData = {
        Properties = table.freeze(props),
        Scope = scope
    }
    table.insert(promptStack, promptData)
    stackState:set(promptStack)

    local function cleanup()
        Actions["DestroyPrompt" .. stackOrder](promptData)
    end
    table.insert(scope, cleanup)

    table.insert(scope, function()
        promptData.Scope = nil
    end)

    if props.OnClose then
        table.insert(scope, props.OnClose)
    end

    return scope
end
