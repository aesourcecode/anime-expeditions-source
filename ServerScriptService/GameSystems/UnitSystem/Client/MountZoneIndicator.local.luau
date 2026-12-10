local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local UnitUtils = require(Shared:WaitForChild("UnitUtils"))
local Utils = require(Shared:WaitForChild("Utils"))
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ZoneIndicator = require(FusionPackage.Components.Game.ZoneIndicator)
}

local scope = scoped(Fusion, State, Components)
local selectedInstance = Dependencies.SelectedInstance
local selectedData = scope:KeyOf(Dependencies.GameUnits, selectedInstance)
local selectedId = scope:KeyOf(selectedData, "ID")
local zones = scope:KeyOf(Dependencies.Zones, selectedId)
local hasSelection = scope:IsValid(zones)

scope:Hydrate(workspace) {
    [Children] = {
        Selected = scope:Computed(function(use, scope: typeof(scope))
            if use(hasSelection) then
                local stableKeys = scope:StableKeys(zones)

                return scope:ForPairs(stableKeys, function(use, scope: typeof(scope), zoneId: string)
                    local zoneData = scope:KeyOf(zones, zoneId)
                    local isHidden = scope:KeyOf(zoneData, "Hidden")

                    return zoneId,
                        scope:Computed(function(use, scope: typeof(scope))
                            if not use(isHidden) then
                                local size = scope:KeyOf(zoneData, "Size")
                                local sizeMultiplier = scope:KeyOf(zoneData, "SizeMultiplier")
                                local cframe = scope:KeyOf(zoneData, "CFrame")
                                local offset = scope:KeyOf(zoneData, "CFrameOffset")

                                return scope:ZoneIndicator({
                                    Name = scope:KeyOf(zoneData, "Name"),
                                    CFrame = scope:Computed(function(use)
                                        local cframe = use(cframe) or CFrame.identity
                                        local offset = use(offset) or CFrame.identity

                                        local origin = cframe * offset
                                        local ignoreList = UnitUtils:GetRaycastIgnoreList()
                                        local groundPosition =
                                            Utils:GetPositionOnGround(origin.Position, nil, ignoreList)
                                        return CFrame.new(groundPosition)
                                    end),
                                    Size = scope:Computed(function(use)
                                        local size = use(size) or 1
                                        local sizeMultiplier = use(sizeMultiplier) or 1
                                        return size * sizeMultiplier
                                    end),
                                    CFrameOffset = offset,
                                    Color = scope:KeyOf(zoneData, "Color"),
                                    Parent = selectedInstance
                                })
                            end
                        end)
                end)
            end
        end)
    }
}
