local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Dependencies = require(ReplicatedStorage.FusionPackage.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(ReplicatedStorage.FusionPackage.Shared)
local deriveScope = Fusion.deriveScope
local peek = Fusion.peek

local equippedMusic = Shared.Scope:KeyOf(Dependencies.PlayerData, "Settings", "LobbyMusic")
local hasMusicEquipped = Shared.Scope:IsFilled(equippedMusic)
local jukeboxScopes = {}

const TAG = "LobbyJukebox"
const ACTIVE_TAGS = {
    Crystal = {
        RotatePart = {
            FloatHeight = 0.3,
            FloatSpeed = 3.5,
            RotationSpeed = 20
        }
    },
    Disc = {
        RotatePart = {
            RotationSpeed = -20
        }
    }
}

local function toggleJukebox(jukebox: Model, isEnabled: boolean)
    if isEnabled then
        for childName, childTags in ACTIVE_TAGS do
            local toTag = jukebox:WaitForChild(childName)

            for tag, attributes in childTags do
                for attributeName, attributeValue in attributes do
                    toTag:SetAttribute(attributeName, attributeValue)
                end
                toTag:AddTag(tag)
            end
        end
    else
        for childName, childTags in ACTIVE_TAGS do
            local toTag = jukebox:FindFirstChild(childName)
            if not toTag then
                continue
            end

            for tag, attributes in childTags do
                toTag:RemoveTag(tag)
                for attributeName, attributeValue in attributes do
                    toTag:SetAttribute(attributeName, nil)
                end
            end
        end
    end
end

local function setupJukebox(jukebox: Model)
    local scope: typeof(Shared.Scope) = deriveScope(Shared.Scope)
    jukeboxScopes[jukebox] = scope

    local base = jukebox:WaitForChild("Base")
    local surfaceAppearance: SurfaceAppearance = base:WaitForChild("SurfaceAppearance")
    local tween: Tween = TweenService:Create(
        surfaceAppearance,
        TweenInfo.new(1, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, true),
        { EmissiveStrength = 10 }
    )
    table.insert(scope, tween)

    scope:Observer(hasMusicEquipped):onBind(function()
        local hasMusicEquipped = peek(hasMusicEquipped)
        toggleJukebox(jukebox, hasMusicEquipped)
        surfaceAppearance.EmissiveStrength = 1

        if hasMusicEquipped then
            tween:Play()
        else
            tween:Cancel()
        end
    end)
end

local function cleanupJukebox(jukebox: Model)
    if jukeboxScopes[jukebox] then
        jukeboxScopes[jukebox]:doCleanup()
        jukeboxScopes[jukebox] = nil
    end
end

for _, tagged in CollectionService:GetTagged(TAG) do
    setupJukebox(tagged)
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(setupJukebox)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(cleanupJukebox)
