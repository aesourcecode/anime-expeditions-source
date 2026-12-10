local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    TopBar = require(Package.Components.HUD.TopBar),
    TopButton = require(Package.Components.HUD.TopBar.Button),
    TopBarDropdownButton = require(Package.Components.HUD.TopBar.DropdownButton),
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
            })
        }
    }
    scope:TooltipController({})

    Actions.AddTopBarButton(
        "Left",
        scope:TopBarDropdownButton({
            Icon = "three-bars-horizontal",
            Filled = true,
            Actions = { "ToggleSettings", "a", "b", "c", "d", "e", "f" },
            LayoutOrder = -10,

            OnActionActivated = function() end
        })
    )
    Actions.AddTopBarButton(
        "Left",
        scope:TopButton({
            Icon = "megaphone",
            Text = "UPD 0",

            [OnEvent("Activated")] = function() end
        })
    )

    return function()
        scope:doCleanup()
    end
end
