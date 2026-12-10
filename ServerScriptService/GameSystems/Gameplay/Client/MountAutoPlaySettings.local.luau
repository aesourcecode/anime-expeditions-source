local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Fusion = require("@packages/Fusion")
local Shared = require(FusionPackage.Shared)
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local AutoPlayPresetCodec = require(ReplicatedStorage.Shared.Information.AutoPlayPresetCodec)
local AutoPlayShareCode = require(ReplicatedStorage.Shared.Information.AutoPlayShareCode)
local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    AutoPlaySettings = require(FusionPackage.Components.Menu.AutoPlaySettings)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("AutoPlaySettings", isEnabled)

scope:ScreenGui({
    Name = "AutoPlaySettings",
    ClipToDeviceSafeArea = false,
    ScreenInsets = Enum.ScreenInsets.None,
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) and use(Shared.IsInGame) then
            return scope:AutoPlaySettings({})
        end
    end)
})
scope:Observer(Shared.IsInGame):onChange(function()
    if not peek(Shared.IsInGame) then
        isEnabled:set(false)
    end
end)

scope:BindAction("SetAutoPlayEnabled", function(isEnabled: boolean)
    local replica = Nodes.GET_GAME_PLAYER_REPLICA:InvokeSelf()
    if replica then
        replica:FireServer("SetAutoPlayEnabled", isEnabled)
    end
end)
scope:BindAction("AutoPlay_SetRanges", function(normalRange: number, farmRange: number)
    local requestSignal =
        Nodes.AUTO_PLAY_SET_RANGES:Request(peek(Shared.SelectedAutoPlayPreset), normalRange, farmRange)
    requestSignal:Timeout(5)
    return requestSignal:Wait()
end)
scope:BindAction("AutoPlay_SetYenReserve", function(newValue: number)
    local requestSignal = Nodes.AUTO_PLAY_SET_YEN_RESERVE:Request(peek(Shared.SelectedAutoPlayPreset), newValue)
    requestSignal:Timeout(5)
    return requestSignal:Wait()
end)
scope:BindAction("AutoPlay_SetUpgradeMode", function(newMode: string)
    local requestSignal = Nodes.AUTO_PLAY_SET_UPGRADE_MODE:Request(peek(Shared.SelectedAutoPlayPreset), newMode)
    requestSignal:Timeout(5)
    return requestSignal:Wait()
end)
scope:BindAction("AutoPlay_SetSlot", function(slotIndex: number, slotData: {})
    local requestSignal = Nodes.AUTO_PLAY_SET_SLOT:Request(peek(Shared.SelectedAutoPlayPreset), slotIndex, slotData)
    requestSignal:Timeout(5)
    return requestSignal:Wait()
end)

scope:BindAction("AutoPlay_CreatePreset", function()
    local requestSignal = Nodes.AUTO_PLAY_CREATE_PRESET:Request()
    requestSignal:Timeout(5)
    return requestSignal:Wait()
end)
scope:BindAction("AutoPlay_SelectPreset", function(presetIndex: number)
    local requestSignal = Nodes.AUTO_PLAY_SELECT_PRESET:Request(presetIndex)
    requestSignal:Timeout(5)
    return requestSignal:Wait()
end)
scope:BindAction("AutoPlay_DuplicatePreset", function(presetIndex: number)
    local requestSignal = Nodes.AUTO_PLAY_DUPLICATE_PRESET:Request(presetIndex)
    requestSignal:Timeout(5)
    return requestSignal:Wait()
end)
scope:BindAction("AutoPlay_RenamePreset", function(presetIndex: number, newName: string)
    local requestSignal = Nodes.AUTO_PLAY_RENAME_PRESET:Request(presetIndex, newName)
    requestSignal:Timeout(5)
    return requestSignal:Wait()
end)
scope:BindAction("AutoPlay_DeletePreset", function(presetIndex: number)
    local requestSignal = Nodes.AUTO_PLAY_DELETE_PRESET:Request(presetIndex)
    requestSignal:Timeout(5)
    return requestSignal:Wait()
end)

scope:BindAction("AutoPlay_SelectPosition", function()
    Actions.StartAutoPlayPositionSelection()
end)
scope:BindAction("AutoPlay_SelectSlotZone", function(slotIndex: number, zoneIndex: number, radius: number)
    Actions.StartAutoPlayPositionSelection(slotIndex, zoneIndex, radius)
end)
scope:BindAction("AutoPlay_SetSlotZones", function(slotIndex: number, mapKey: string, zones: {})
    local requestSignal =
        Nodes.AUTO_PLAY_SET_SLOT_ZONES:Request(peek(Shared.SelectedAutoPlayPreset), mapKey, slotIndex, zones)
    requestSignal:Timeout(5)
    return requestSignal:Wait()
end)
scope:BindAction("AutoPlay_SharePreset", function(presetIndex: number)
    local requestSignal = Nodes.AUTO_PLAY_SHARE_PRESET:Request(presetIndex)
    requestSignal:Timeout(20)
    return requestSignal:Wait()
end)
scope:BindAction("AutoPlay_ImportPreset", function(code: string)
    local payload, message = AutoPlayShareCode:Normalize(code)
    if not payload then
        local preset, decodeMessage = AutoPlayPresetCodec:Decode(code)
        if not preset then
            return false,
                if typeof(code) == "string" and string.find(code, "AEAP", 1, true) then decodeMessage else message
        end
        payload = AutoPlayPresetCodec:ToPayload(preset)
    end

    local requestSignal = Nodes.AUTO_PLAY_IMPORT_PRESET:Request(payload)
    requestSignal:Timeout(if typeof(payload) == "string" then 20 else 5)
    return requestSignal:Wait()
end)
