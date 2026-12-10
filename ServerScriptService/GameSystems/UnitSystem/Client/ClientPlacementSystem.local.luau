local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local SharedStates = require(FusionPackage.Shared)
local State = require(FusionPackage.State)
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    Placement = require(FusionPackage.Components.Game.Placement),
    UnitProcessor = require(FusionPackage.Components.Processors.Asset.Unit),
    UnitStatsProcessor = require(FusionPackage.Components.Processors.Asset.UnitStats)
}

local scope = scoped(Fusion, State, Components)
local placementScope: typeof(scope)

-- States
local isUnitSelected = scope:IsEqual(SharedStates.PlacingUnitStates.Type, "Unit")

-- Functions
local function placeUnit(slotIndex: number, targetCFrame: CFrame)
    local replica = Nodes.GET_GAME_PLAYER_REPLICA:InvokeSelf()
    if replica then
        replica:FireServer("PlaceGameUnit", slotIndex, targetCFrame)
    end
end

local function placePhantom(slotIndex: number, targetCFrame: CFrame)
    local replica = Nodes.GET_GAME_PLAYER_REPLICA:InvokeSelf()
    if replica then
        replica:FireServer("PlaceGamePhantom", slotIndex, targetCFrame)
    end
end

local function endPlacement()
    SharedStates.SelectedHotbarIndex:set(nil)
end

local function startPlacement()
    placementScope = scoped(Fusion, State, Components)
    placementScope:Placement({
        UnitStates = SharedStates.PlacingUnitStates,
        OnPlace = function(cframe: CFrame, isQuickPlacing: boolean)
            local hotbarIndex = peek(SharedStates.SelectedHotbarIndex)

            if not isQuickPlacing then
                endPlacement()
            end
            placeUnit(hotbarIndex, cframe)
        end,
        OnPlacePhantom = function(cframe: CFrame, isQuickPlacing: boolean)
            local hotbarIndex = peek(SharedStates.SelectedHotbarIndex)

            if not isQuickPlacing then
                endPlacement()
            end
            placePhantom(hotbarIndex, cframe)
        end,
        OnCancel = endPlacement
    })
end

-- Start or cleanup placement
scope:Observer(isUnitSelected):onChange(function()
    local isUnitSelected = peek(isUnitSelected)

    if placementScope then
        placementScope:doCleanup()
        placementScope = nil
    end
    if isUnitSelected then
        startPlacement()
    end
end)

-- End placement when leaving game
scope:Observer(SharedStates.IsInGame):onChange(function()
    if not peek(SharedStates.IsInGame) then
        endPlacement()
    end
end)

-- End placement when any menu is opened
scope:Observer(SharedStates.ActiveMenu):onChange(function()
    if peek(SharedStates.ActiveMenu) then
        endPlacement()
    end
end)

-- When expedition camera changes, end placement (mobile placement locks camera)
Nodes.EXPEDITION_CAMERA_ENABLED:GetSignal():Connect(endPlacement)

-- Cutscenes (e.g. an obtainment mid-match) and unit spectating hide the GUI; the
-- placement preview goes too
Nodes.HIDE_GUI:Connect(function()
    endPlacement()
end)

scope:BindInputEnded("CancelUnitPlacement", endPlacement)

Nodes.SELECT_HOTBAR_SLOT:Connect(function(index: number?)
    if peek(SharedStates.SelectedHotbarIndex) == index then
        endPlacement()
    else
        SharedStates.SelectedHotbarIndex:set(index)
    end
end)
