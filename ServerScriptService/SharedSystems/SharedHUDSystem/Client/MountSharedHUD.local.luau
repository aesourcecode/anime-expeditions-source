local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local TableUtils = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utils"):WaitForChild("Table"))

-- Ensure Watermarks are loaded first
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    StyledTextLabel = require(FusionPackage.Components.Base.StyledTextLabel),
    Watermarks = require(FusionPackage.Components.HUD.Watermarks),
    BottomHUD = require(FusionPackage.Components.HUD.BottomHUD),
    LeftHUD = require(FusionPackage.Components.HUD.LeftHUD),
    TooltipController = require(FusionPackage.Components.Tooltips.TooltipController)
}
local scope = scoped(Fusion, State, Components)
local _watermarkBlacklist = TableUtils.Extend(Information.TrustedPlayers, Information.WatermarkBlacklist)

local watermark = scope:ScreenGui({
    Name = "SharedHUD",
    ClipToDeviceSafeArea = false,
    IgnoreGuiInset = true,
    SafeAreaCompatibility = Enum.SafeAreaCompatibility.FullscreenExtension,
    ScreenInsets = Enum.ScreenInsets.None,
    DisplayOrder = 10000000,

    [Children] = {
        scope:Computed(function(use, scope: typeof(scope))
            if Information:HasWatermarks(Players.LocalPlayer) then
                return scope:Watermarks({})
            end
        end)
    }
})
watermark:AddTag("FreecamWhitelist")
watermark:AddTag("AlwaysEnabled")

-- Rest of Shared HUD
local Dependencies = require(FusionPackage.Dependencies)
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Shared = require(FusionPackage.Shared)

local isBottomEnabled = scope:Value(true)
local isLeftEnabled = scope:Value(true)

local isPlacementAllowed = scope:KeyOf(Dependencies.HotbarState, "PlacementAllowed")
local isUnitManagementAllowed = scope:KeyOf(Dependencies.HotbarState, "UnitManagement")
local placedUnitData = scope:KeyOf(Dependencies.GameUnits, Dependencies.SelectedInstance)
local selectedUnitData = scope:KeyOf(placedUnitData, "UnitData")
local isUnitSelected = scope:IsValid(selectedUnitData, "table")

scope:ScreenGui({
    Name = "BottomHUD",

    [Children] = {
        Regular = scope:Computed(function(use, scope: typeof(scope))
            if not use(isBottomEnabled) or use(Shared.IsInAFKChamber) then
                return
            end

            return scope:BottomHUD({
                OnSlotActivated = function(slotIndex: number, unitData: {}?, unitId: string?)
                    if peek(isPlacementAllowed) and unitData then
                        local assetName = unitData.Asset
                        if assetName and Information:GetAssetType(assetName) == "Item" then
                            local hotbarReplica = Nodes.GET_HOTBAR_REPLICA:InvokeSelf()
                            if hotbarReplica then
                                print("fire select slot replica")
                                hotbarReplica:FireServer("SelectSlot", slotIndex)
                            end
                        else
                            Nodes.SELECT_HOTBAR_SLOT:FireSelf(slotIndex)
                        end

                        -- Nodes.SELECT_HOTBAR_SLOT:FireSelf(slotIndex)
                    elseif peek(isUnitManagementAllowed) then
                        Nodes.SELECT_SLOT_FROM_UNIT_ID:FireSelf(unitId)
                    end
                end,
                OnSlotSwapped = function(from: number, to: number)
                    Nodes.HOTBAR_SLOT_SWAP:FireServer(from, to)
                end
            })
        end)
    }
})
scope:ScreenGui({
    Name = "LeftHUD",

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isLeftEnabled) and not use(Shared.IsInAFKChamber) then
            return scope:LeftHUD({
                Visible = scope:Not(isUnitSelected)
            })
        end
    end)
})

scope:TooltipController({})

Nodes.TOGGLE_BOTTOM_HUD:Connect(function(enabled: boolean?)
    if enabled ~= nil then
        isBottomEnabled:set(enabled)
    else
        isBottomEnabled:set(not peek(isBottomEnabled))
    end
end)
Nodes.TOGGLE_LEFT_HUD:Connect(function(enabled: boolean?)
    if enabled ~= nil then
        isLeftEnabled:set(enabled)
    else
        isLeftEnabled:set(not peek(isLeftEnabled))
    end
end)
