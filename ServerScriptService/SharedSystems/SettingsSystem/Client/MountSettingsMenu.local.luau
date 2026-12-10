local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage:WaitForChild("Actions"))
local Fusion = require("@packages/Fusion")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local Keys = require(FusionPackage:WaitForChild("Keys"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Shared = require(FusionPackage:WaitForChild("Shared"))
local State = require(FusionPackage:WaitForChild("State"))
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    Settings = require(FusionPackage.Components.Menu.Settings),
    SettingProcessor = require(FusionPackage.Components.Processors.Setting),
    TopButton = require(FusionPackage.Components.HUD.TopBar.Button),
    ConfirmationPrompt = require(FusionPackage.Components.Prompts.Confirmation)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
local viewParameters = {}
Nodes.REGISTER_MENU:InvokeSelf("Settings", isEnabled)

scope:ScreenGui({
    Name = "Settings",
    DisplayOrder = 10,

    [Children] = {
        Menu = scope:Computed(function(use, scope: typeof(scope))
            if use(isEnabled) then
                table.insert(scope, function()
                    table.clear(viewParameters)
                end)
                return scope:Settings({
                    Layout = Information.Settings.Layout,
                    DefaultValues = Information.Settings.Default,
                    Category = viewParameters.Category
                })
            end
        end),
        TopBarButton = scope:Computed(function(use, scope: typeof(scope))
            if not use(Shared.IsInAFKChamber) then
                Actions.AddTopBarButton(
                    "Left",
                    scope:TopButton({
                        Icon = "gear",
                        LayoutOrder = -10,
                        Selected = isEnabled,

                        [Keys.Tooltip] = "Settings",
                        [Keys.TooltipPosition] = Vector2.new(0.5, 1),
                        [OnEvent("Activated")] = function()
                            Actions.ToggleMenu("Settings")
                        end
                    })
                )
            end
        end)
    }
})

local uiScaleStates = scope:SettingProcessor("UIScale")
scope:Observer(uiScaleStates.Value):onBind(function()
    local uiScale = peek(uiScaleStates.Value) or 1
    workspace:SetAttribute("UIScale", uiScale)
end)

-- // Actions
scope:BindAction("ChangeSetting", function(setting: string, newValue: any)
    local verification = Information.Settings.Verification[setting]
    if not verification or verification(newValue) then
        Nodes.CLIENT_CHANGE_SETTING:FireServer(setting, newValue)
        return true
    end
    return false
end)

scope:BindAction("SettingsPreset_Save", function(presetName: string)
    local requestSignal = Nodes.SAVE_SETTINGS_PRESET:Request(presetName)
    requestSignal:Timeout(5)
    return requestSignal:Wait()
end)
scope:BindAction("SettingsPreset_Load", function(presetIndex: number)
    local requestSignal = Nodes.LOAD_SETTINGS_PRESET:Request(presetIndex)
    requestSignal:Timeout(5)
    return requestSignal:Wait()
end)
scope:BindAction("SettingsPreset_Rename", function(presetIndex: number, newName: string)
    local requestSignal = Nodes.RENAME_SETTINGS_PRESET:Request(presetIndex, newName)
    requestSignal:Timeout(5)
    return requestSignal:Wait()
end)
scope:BindAction("SettingsPreset_Delete", function(presetIndex: number)
    local requestSignal = Nodes.DELETE_SETTINGS_PRESET:Request(presetIndex)
    requestSignal:Timeout(5)
    return requestSignal:Wait()
end)
scope:BindAction("ChangeKeybind", function(inputName: string, inputType: Enum.PreferredInput, newValue: Enum.KeyCode)
    local verification = Information.Settings.Verification.Keybind
    if verification(newValue) then
        local signal = Nodes.CLIENT_CHANGE_KEYBIND:Request(inputName, inputType, newValue)
        signal:Timeout(1)
        return signal:Wait()
    end
    return false
end)
scope:BindAction("TeleportToSpawn", function()
    if peek(Shared.IsInGame) then
        Nodes.SEND_GAME_REQUEST:FireSelf(nil, "TeleportToSpawn")
    else
        Nodes.TELEPORT_TO_AREA:FireServer("Spawn")
    end
end)
scope:BindAction("ResetKeybinds", function()
    Nodes.CLIENT_RESET_KEYBINDS:FireServer()
end)

scope:BindAction("ViewSettingsCategory", function(category: string)
    viewParameters.Category = category
    Nodes.TOGGLE_MENU:FireSelf("Settings", true)
end)

-- // Testing
scope:BindAction("Testing_ResetSettings", function()
    scope:ConfirmationPrompt({
        Title = "Reset Settings",
        Text = "Are you sure you would like to reset your settings?",
        DeclineText = "Reset",
        OnDecline = function()
            Nodes.TESTING_RESET_SETTINGS:FireServer()
        end,
        OnCancel = function() end
    })
end)
scope:BindAction("Testing_ResetData", function()
    scope:ConfirmationPrompt({
        Title = "Reset ALL Data",
        Text = "Are you sure you would like to completely reset your player data?",
        SubText = "This action is irreversible!",
        DelayTime = 3,
        DeclineText = "Reset",
        OnDecline = function()
            Nodes.TESTING_RESET_DATA:FireServer()
        end,
        OnCancel = function() end
    })
end)
