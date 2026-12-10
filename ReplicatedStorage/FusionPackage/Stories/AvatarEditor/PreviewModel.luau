local Players = game:GetService("Players")
local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)

local Components = {
    AssetModel = require(Package.Components.Processors.Asset.AssetModel)
}

local Appearance = require(Package.Components.Menu.AvatarEditor.Appearance)

local PreviewModel = {}
local function getCharacterSource(): Model?
    local savedAvatar = script.Parent:FindFirstChild("PreviewAvatar")
    if savedAvatar and savedAvatar:IsA("Model") then
        return savedAvatar
    end

    local localPlayer = Players.LocalPlayer
    if localPlayer and localPlayer.Character then
        return localPlayer.Character
    end

    local fallback = Package.Components.Menu.PartyView.Character:FindFirstChild("Model")
    return if fallback and fallback:IsA("Model") then fallback else nil
end

function PreviewModel.Build(scope: Fusion.Scope)
    local scope = Fusion.innerScope(scope, Fusion, State, Components)
    local source = getCharacterSource()
    local character = source and Appearance.CloneCharacter(source)
    if character then
        character.Name = "AvatarEditorPreviewCharacter"
        Appearance.ClearEquipped(character)
        table.insert(scope, character)
    end
    return {
        Model = character,
        Animation = Appearance.GetDefaultAnimation()
    }
end

return PreviewModel
