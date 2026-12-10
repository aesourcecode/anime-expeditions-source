local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local Appearance = require(Package.Components.Menu.AvatarEditor.Appearance)
local AssetLoader = require(ReplicatedStorage.Shared.AssetLoader)
local CharacterMirror = require(ReplicatedStorage.Shared.CharacterMirror)
local Colors = require(Package.Colors)
local EmoteRuntime = require(ReplicatedStorage.Shared.EmoteRuntime)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local stepEditModeAnimations = require(Package.Utils.EditModeAnimations)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

local Components = {
    Character = require(Package.Components.Menu.PartyView.Character),
    CharacterBillboard = require(Package.Components.Menu.PartyView.CharacterBillboard),
    ScreenGui = require(Package.Components.Base.ScreenGui),
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

-- UI Labs expects mounting to return cleanup without yielding.
local characterTemplate = Package.Components.Menu.PartyView.Character.Model
local cosmeticModel = Package.Dependencies.Mock.MockUnits.Sabo.Model
local emoteAssets = {
    GriddyEmote = AssetLoader:GetAsset("GriddyEmote", nil, "Emote"),
    SIXSEVENEmote = AssetLoader:GetAsset("SIXSEVENEmote", nil, "Emote")
}

return function(target, parentScope)
    local scope = if parentScope
        then Fusion.innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)
    local cosmeticsEnabled = scope:Value(true)
    local occupied = scope:Value(true)
    local selectedEmote = scope:Value("GriddyEmote")
    local respawn = scope:Value(0)
    local camera = workspace.CurrentCamera
    local originalCFrame, originalType = camera.CFrame, camera.CameraType
    camera.CameraType = Enum.CameraType.Scriptable
    camera.CFrame = Package.Components.Menu.PartyView.CameraCFrame.Value
    table.insert(scope, function()
        camera.CFrame = originalCFrame
        camera.CameraType = originalType
    end)

    -- Isolated actors; this story never replaces player or party replica data.
    local actors = scope:Computed(function(use, scope: typeof(scope))
        use(respawn)
        local players = {}
        for index = 1, 2 do
            local character = characterTemplate:Clone()
            character.Name = "PartyPresenceFixture"
            character:PivotTo(CFrame.new(index * 12, 500, 0))
            character.Parent = workspace
            table.insert(scope, character)
            stepEditModeAnimations(scope, character)
            local changed = scope:New "BindableEvent" {}
            players[index] = {
                Name = "PartyMember" .. index,
                DisplayName = "Party Member " .. index,
                UserId = -100 - index,
                Character = character,
                Destroying = changed.Event,
                GetPropertyChangedSignal = function()
                    return changed.Event
                end
            }
            if cosmeticModel then
                Appearance.AttachCosmetic(character, cosmeticModel, "Model", false)
                character.PreviewCosmeticModel.Name = "COSMETIC_MODEL"
            end
        end
        return players
    end)

    local performances = scope:Computed(function(use, scope: typeof(scope))
        local emoteName = use(selectedEmote)
        local assets = emoteAssets[emoteName]
        local definition = assets and EmoteRuntime.GetDefinition(emoteName, assets)
        if not definition then
            return
        end
        for _, player in use(actors) do
            local gui = scope:ScreenGui({ Name = "PartyPresenceSourceEmote" })
            table.insert(scope, CharacterMirror.TrackGui(player.Character, gui))
            local context = EmoteRuntime.Play(definition, {
                Character = player.Character,
                Assets = assets,
                Preview = true,
                IsLocal = true,
                GuiRoot = gui,
                RegisterAnimationModel = function(model)
                    stepEditModeAnimations(scope, model)
                end
            })
            table.insert(scope, function()
                context:Destroy()
            end)
        end
    end)
    scope:Observer(performances):onChange(function() end)

    scope:ScreenGui({
        Name = "PartyPresenceStory",
        DisplayOrder = 9,

        [Children] = scope:ForPairs({ true, true, true, true }, function(use, scope: typeof(scope), index)
            local player = scope:Computed(function(use)
                return if use(occupied) then use(actors)[index] else nil
            end)
            local model = scope:Character({
                Index = index,
                Player = player,
                Highlighted = true,
                CosmeticsEnabled = cosmeticsEnabled
            })
            scope:Observer(model):onBind(function()
                local sceneModel = peek(model)
                if sceneModel then
                    sceneModel.Name = "PartyPresenceScene"
                end
            end)
            return index,
                scope:CharacterBillboard({
                    Model = model,
                    Player = player,
                    Leader = false,
                    OverheadData = {
                        Level = 42 + index,
                        VIP = index == 1,
                        TitleData = { Asset = "TournamentConquerorTitle" }
                    },
                    OnInvite = function() end,
                    OnKick = function() end
                })
        end)
    })

    scope:Block({
        Parent = target,
        Position = UDim2.fromScale(1, 1),
        AnchorPoint = Vector2.one,
        Padding = UDim.new(0, 8),

        [Children] = {
            scope:StyledTextLabel({
                Text = "Party Presence Preview",
                TextSize = 32,
                LayoutOrder = -1
            }),
            scope:PrimaryButton({
                Size = UDim2.fromOffset(260, 48),
                Text = "Toggle Cosmetics",
                TextSize = 24,
                Gradient = Colors.Gradients.Green,

                [OnEvent("Activated")] = function()
                    cosmeticsEnabled:set(not peek(cosmeticsEnabled))
                end
            }),
            scope:PrimaryButton({
                Size = UDim2.fromOffset(260, 48),
                Text = "Change Emote",
                TextSize = 24,
                Gradient = Colors.Gradients.Purple,

                [OnEvent("Activated")] = function()
                    selectedEmote:set(if peek(selectedEmote) == "GriddyEmote" then "SIXSEVENEmote" else "GriddyEmote")
                end
            }),
            scope:PrimaryButton({
                Size = UDim2.fromOffset(260, 48),
                Text = "Toggle Members",
                TextSize = 24,
                Gradient = Colors.Gradients.Grey,

                [OnEvent("Activated")] = function()
                    occupied:set(not peek(occupied))
                end
            }),
            scope:PrimaryButton({
                Size = UDim2.fromOffset(260, 48),
                Text = "Respawn Members",
                TextSize = 24,
                Gradient = Colors.Gradients.Red,

                [OnEvent("Activated")] = function()
                    respawn:set(peek(respawn) + 1)
                end
            })
        }
    })

    return function()
        scope:doCleanup()
    end
end
