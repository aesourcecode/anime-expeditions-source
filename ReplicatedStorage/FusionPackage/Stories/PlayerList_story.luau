local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    TopBar = require(Package.Components.HUD.TopBar),
    TopButton = require(Package.Components.HUD.TopBar.Button),
    PlayerList = require(Package.Components.HUD.PlayerList),
    ScreenGui = require(Package.Components.Base.ScreenGui),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)
local localPlayer = Players.LocalPlayer

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    scope:BindAction("AddTopBarButton", Actions._AddTopBarButton)

    -- scope:New "Folder" { Name = "leaderstats", Parent = localPlayer,

    --  [Children] = scope:New "IntValue" { Name = "Damage", Value = 10000, } }

    Dependencies.PlayerOverheadData = {
        [localPlayer] = {
            Level = 10,
            GuildName = "best guild ever",
            GuildColor = "000000",
            GuildImage = string.gsub(Images.MenuIcons.Guild, "rbxassetid://", ""),
            TitleData = {
                Asset = "ModeratorTitle"
            },
            ProfileData = {
                EquippedBanner = "DefaultBanner"
            }
        },
        [Players:FindFirstChild("SnejhokEP") or Players:FindFirstChild("ghouldiary") or localPlayer] = {
            Level = 10,
            GuildName = "best guild ever",
            GuildColor = "000000",
            GuildImage = string.gsub(Images.MenuIcons.Guild, "rbxassetid://", ""),
            TitleData = {
                Asset = "ContentCreatorTitle"
            },
            ProfileData = {
                EquippedBanner = "DefaultBanner"
            }
        }
    }

    scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Parent = target,

        [Children] = {
            scope:TopBar({
                Size = UDim2.new(1, 0, 0, 44)
            }),
            scope:PlayerList({})
        }
    }
    scope:TooltipController({})

    Actions.TogglePlayerList(true)

    Actions.AddTopBarButton(
        "Left",
        scope:TopButton({
            Icon = "gear",
            LayoutOrder = -10,

            [Keys.TooltipPosition] = Vector2.new(0.5, 1),
            [OnEvent("Activated")] = function() end
        })
    )
    Actions.AddTopBarButton(
        "Left",
        scope:TopButton({
            Icon = "megaphone",
            Text = "UPD 0",

            [Keys.TooltipPosition] = Vector2.new(0.5, 1),
            [OnEvent("Activated")] = function() end
        })
    )

    return function()
        scope:doCleanup()
    end
end
