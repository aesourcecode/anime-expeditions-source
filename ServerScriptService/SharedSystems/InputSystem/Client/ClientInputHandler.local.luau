local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dependencies = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Dependencies"))
local Fusion = require("@packages/Fusion")
local FusionActions = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Actions"))
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local peek = Fusion.peek

local playContext = script.Parent:WaitForChild("PlayContext")
local disabledInputs = {}
local whitelistedInputs = {}

Nodes.BIND_INPUT:Connect(function(inputName: string, callback: (isPressed: boolean) -> nil)
    local inputAction: InputAction = playContext:WaitForChild(inputName)
    local bindMaid = Maid.new()

    bindMaid:GiveTask(inputAction.Pressed:Connect(function(...)
        if disabledInputs[inputName] then
            return
        end
        callback(true, ...)
    end))
    bindMaid:GiveTask(inputAction.Released:Connect(function(...)
        if disabledInputs[inputName] then
            return
        end
        callback(false, ...)
    end))

    return function()
        bindMaid:Destroy()
    end
end)

Nodes.BIND_INPUT_BEGAN:Connect(function(inputName: string, callback: () -> nil)
    local inputAction: InputAction = playContext:WaitForChild(inputName)
    local connection = inputAction.Pressed:Connect(function(...)
        if disabledInputs[inputName] then
            return
        end
        callback(...)
    end)

    return function()
        connection:Disconnect()
    end
end)

Nodes.BIND_INPUT_ENDED:Connect(function(inputName: string, callback: () -> nil)
    local inputAction: InputAction = playContext:WaitForChild(inputName)
    local connection = inputAction.Released:Connect(function(...)
        if disabledInputs[inputName] then
            return
        end
        callback(...)
    end)

    return function()
        connection:Disconnect()
    end
end)

Nodes.GET_INPUT_STATE:Connect(function(inputName: string): any
    local inputAction: InputAction = playContext:WaitForChild(inputName)
    return inputAction:GetState()
end)

Nodes.GET_INPUT_ACTION:Connect(function(inputName: string): InputAction
    local inputAction: InputAction = playContext:WaitForChild(inputName)
    return inputAction
end)

Nodes.BIND_INPUT_UI_BUTTON:Connect(function(inputName: string, guiButton: GuiButton)
    local inputAction: InputAction = playContext:WaitForChild(inputName)
    local touchBinding: InputBinding = inputAction:FindFirstChild("TouchBinding")
    if not touchBinding then
        warn(`Input {inputName} has no defined TouchBinding!`)
        return
    end

    touchBinding.UIButton = guiButton

    return function()
        if touchBinding.UIButton == guiButton then
            touchBinding.UIButton = nil
        end
    end
end)

Nodes.TOGGLE_INPUT_BINDINGS:Connect(function(enabled: boolean, toToggle: { string })
    if not toToggle then
        toToggle = {}
        for _, child in playContext:GetChildren() do
            table.insert(toToggle :: any, child.Name)
        end
    end
    for _, inputName in toToggle do
        if enabled then
            disabledInputs[inputName] = nil
        else
            disabledInputs[inputName] = true
        end
    end
end)

Nodes.IS_INPUT_ENABLED:Connect(function(inputName: string)
    return disabledInputs[inputName] ~= true
end)

Nodes.WHITELIST_INPUT_BINDINGS:Connect(function(toWhitelist: { string })
    local isActive = true
    for _, inputName in toWhitelist do
        local stack = whitelistedInputs[inputName] or 0
        whitelistedInputs[inputName] = stack + 1
    end

    return function()
        if isActive then
            isActive = false

            for _, inputName in toWhitelist do
                local stack = whitelistedInputs[inputName] or 0
                if stack > 1 then
                    whitelistedInputs[inputName] = stack - 1
                else
                    whitelistedInputs[inputName] = nil
                end
            end
        end
    end
end)

-- // Binds all child InputBindings into Fusion
local function setupContext(inputContext: InputContext)
    local contextMaid = Maid.new()
    local inputActions = peek(Dependencies.InputActions)

    local function processChild(child: Instance)
        if not child:IsA("InputAction") then
            return
        end

        local inputName = child.Name
        inputActions[inputName] = {
            InputAction = child
        }
        contextMaid[child] = Nodes.BIND_INPUT:InvokeSelf(inputName, function(isPressed: boolean)
            FusionActions.HandleInput(inputName, isPressed)
        end)

        local function processBinding(inputBinding: Instance)
            inputActions[inputName][inputBinding.Name] = inputBinding
            Dependencies.InputActions:set(inputActions)
        end

        for _, inputBinding in child:GetChildren() do
            processBinding(inputBinding)
        end

        contextMaid:GiveTask(child.ChildAdded:Connect(processBinding))
        Dependencies.InputActions:set(inputActions)
    end
    local function cleanupChild(child: Instance)
        local inputName = child.Name
        inputActions[inputName] = nil
        contextMaid[child] = nil
        Dependencies.InputActions:set(inputActions)
    end

    for _, child in inputContext:GetChildren() do
        processChild(child)
    end
    contextMaid:GiveTask(inputContext.ChildAdded:Connect(processChild))
    contextMaid:GiveTask(inputContext.ChildRemoved:Connect(cleanupChild))

    return contextMaid
end
setupContext(playContext)
