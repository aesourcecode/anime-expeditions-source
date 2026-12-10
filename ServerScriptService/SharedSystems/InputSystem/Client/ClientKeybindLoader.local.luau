local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local playerReplica: ReplicaClient.Replica = Nodes.GET_PLAYER_REPLICA:InvokeSelf()
local playContext = script.Parent:WaitForChild("PlayContext")
local initialValues = {}

-- Returns default keybind from server defaults
local function getDefaultBinding(inputName: string, bindingName: string)
    local bindings = initialValues[inputName] or {}
    return bindings[bindingName]
end

-- Returns an input's current bound key code, based on the user's current PreferredInput
local function getCurrentKeyCode(inputName: string): Enum.KeyCode?
    local preferredInput = UserInputService.PreferredInput
    local bindingName = Information.Keybinds.PreferredInputMapping[preferredInput]

    local inputAction = playContext:FindFirstChild(inputName)
    local inputBinding = inputAction and inputAction:FindFirstChild(bindingName)
    return inputBinding and inputBinding.KeyCode
end

local function setupContext(inputContext: InputContext)
    -- Save server defaults
    local function processChild(child: Instance)
        if not child:IsA("InputAction") then
            return
        end

        local inputName = child.Name
        initialValues[inputName] = {}

        for _, inputBinding in child:GetChildren() do
            initialValues[inputName][inputBinding.Name] = inputBinding.KeyCode
        end
    end
    local function cleanupChild(child: Instance)
        local inputName = child.Name
    end

    for _, child in inputContext:GetChildren() do
        processChild(child)
    end
    inputContext.ChildAdded:Connect(processChild)

    -- Load saved keybinds
    local function updateInputBinding(inputName: string, bindingName: string, keyCodeName: string?)
        local inputAction = inputContext:FindFirstChild(inputName)
        local inputBinding: InputBinding? = inputAction and inputAction:FindFirstChild(bindingName)

        if not inputBinding then
            inputBinding = Instance.new("InputBinding")
            inputBinding.Name = bindingName
            inputBinding.Parent = inputAction
        end

        local keyCode = keyCodeName and Enum.KeyCode:FromName(keyCodeName) or getDefaultBinding(inputName, bindingName)

        if not keyCode then
            return
        end

        inputBinding.KeyCode = keyCode
        Nodes.KEYBIND_CHANGED:FireSelf(inputName, keyCode)
    end

    for bindingName, bindings in playerReplica.Data.Keybinds do
        for inputName, keyCodeName in bindings do
            updateInputBinding(inputName, bindingName, keyCodeName)
        end
    end

    -- Update input binding on keybind changed
    playerReplica:OnChange(function(_, path: { string }, keyCodeName: string?)
        if path[1] ~= "Keybinds" then
            return
        end
        local bindingName = path[2]
        local inputName = path[3]

        if bindingName and inputName then
            updateInputBinding(inputName, bindingName, keyCodeName)
        elseif not bindingName and not inputName then
            for inputName, bindings in initialValues do
                for bindingName, keyCode in bindings do
                    updateInputBinding(inputName, bindingName, keyCode.Name)
                end
            end
        end
    end)
end
setupContext(playContext)

Nodes.GET_INPUT_KEYCODE:Connect(getCurrentKeyCode)
