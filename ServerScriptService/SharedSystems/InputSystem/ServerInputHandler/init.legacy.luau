local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

-- Ensure this is replicated immediately
local PlayContext = script.PlayContext
PlayContext.Parent = script.Parent.Client

local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local function getDefaultKeyCode(inputName: string, preferredInput: Enum.PreferredInput): Enum.KeyCode
    local bindingName = Information.Keybinds.PreferredInputMapping[preferredInput]
    local inputAction = PlayContext:FindFirstChild(inputName) :: InputAction?
    local inputBinding = inputAction and inputAction:FindFirstChild(bindingName) :: InputBinding?
    return inputBinding and inputBinding.KeyCode
end

local function setKeybindValue(
    player: Player,
    inputName: string,
    preferredInput: Enum.PreferredInput,
    keyCode: Enum.KeyCode
)
    local playerClass = PlayerClasses[player]
    local currentName = playerClass:Get({ "Keybinds", inputName })
    local currentKeyCode = currentName and Enum.KeyCode:FromName(currentName)
    local defaultKeyCode = getDefaultKeyCode(inputName, preferredInput)
    local bindingName = Information.Keybinds.PreferredInputMapping[preferredInput]

    if currentKeyCode == nil then
        currentKeyCode = defaultKeyCode
    end

    if keyCode == defaultKeyCode then
        playerClass:ReconcileSet({ "Keybinds", bindingName, inputName }, nil)
    elseif keyCode ~= currentKeyCode then
        playerClass:ReconcileSet({ "Keybinds", bindingName, inputName }, keyCode and keyCode.Name or nil)
    end
end

Nodes.CLIENT_CHANGE_KEYBIND:HandleRequest(function(
    player: Player,
    inputName: unknown,
    preferredInput: unknown,
    keyCode: unknown
)
    assert(typeof(inputName) == "string", `{player.Name} sent an invalid inputName {inputName}`)
    assert(typeof(preferredInput) == "EnumItem", `{player.Name} sent an invalid preferredInput {preferredInput}`)
    assert(
        preferredInput.EnumType == Enum.PreferredInput,
        `{player.Name} sent an invalid preferredInput {preferredInput}`
    )
    assert(
        keyCode == nil or (typeof(keyCode) == "EnumItem" and keyCode.EnumType == Enum.KeyCode),
        `{player.Name} sent an invalid keyCode {keyCode}`
    )

    local inputAction = PlayContext:FindFirstChild(inputName)
    assert(inputAction, `{player.Name} sent an invalid inputName {inputName}`)
    assert(
        inputAction:HasTag("ChangeAllowed"),
        `{player.Name} tried changing an input they're not allowed to {inputAction}`
    )

    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false
    end

    if keyCode == Enum.KeyCode.Unknown then
        if not inputAction:HasTag("ClearAllowed") then
            return false
        end
    else
        local isKeyCodeAllowed = Information.Settings.Verification.Keybind(keyCode)
        if not isKeyCodeAllowed then
            playerClass:SendWarning(`You aren't allowed to use this input!`)
            return false
        end
    end

    setKeybindValue(player, inputName, preferredInput :: Enum.PreferredInput, keyCode :: Enum.KeyCode)
    return true
end)

Nodes.CLIENT_RESET_KEYBINDS:Connect(function(player: Player)
    local playerClass = PlayerClasses[player]
    playerClass:Set({ "Keybinds" }, {})
end)
