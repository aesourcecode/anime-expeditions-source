local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    Billboards = require(Package.Components.Base.Billboards),
    OverheadGui = require(Package.Components.HUD.PlayerOverhead.OverheadGui)
}

type Properties = {
    Leader: Fusion.UsedAs<boolean>?,
    Player: Fusion.UsedAs<Player>?,
    Model: Fusion.UsedAs<Model>,
    OverheadData: Fusion.UsedAs<{}>?,

    OnInvite: () -> (),
    OnKick: () -> (),

    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local billboards = scope:Billboards()
    local rootPart = scope:ChildOf(props.Model, "Torso")
    local isMatchmaking = scope:KeyOf(Dependencies.SessionData, "Matchmaking")

    local hasPlayer = scope:IsValid(props.Player, "Instance")
    local isLocalPlayer = scope:Computed(function(use, scope: typeof(scope))
        local player = use(props.Player)
        return player == Players.LocalPlayer
    end)

    local gui = scope:Block({
        AnchorPoint = Vector2.new(0.5, 0.5),

        [Children] = {
            scope:New "UIScale" {
                Scale = scope:DeviceScale()
            },

            Empty = scope:Computed(function(use, scope: typeof(scope))
                if use(props.Leader) and not use(hasPlayer) and not use(isMatchmaking) then
                    return {
                        Invite = scope:PrimaryButton({
                            Size = UDim2.fromOffset(56, 56),
                            Gradient = Colors.Gradients.Green,
                            Icon = Images.Icons_26px.Add,

                            [Keys.Tooltip] = "Invite Player",
                            [OnEvent("Activated")] = props.OnInvite
                        })
                    }
                end
            end),

            PlayerMember = scope:Computed(function(use, scope: typeof(scope))
                if not use(isLocalPlayer) then
                    return {}
                end
            end),

            LeaderActions = scope:Computed(function(use, scope: typeof(scope))
                if use(props.Leader) and use(hasPlayer) and not use(isLocalPlayer) then
                    return {
                        Remove = scope:PrimaryButton({
                            Size = UDim2.fromOffset(56, 56),
                            Gradient = Colors.Gradients.Red,
                            Icon = Images.Icons_26px.Close,

                            [Keys.Tooltip] = "Remove Player",
                            [OnEvent("Activated")] = props.OnKick
                        })
                    }
                end
            end)
        }
    })

    billboards[rootPart] = {
        Gui = gui,
        Visible = scope:Value(true),
        MaxVisibleDistance = math.huge,
        MaxDetailedDistance = math.huge,
        DisableScaling = true
    }

    -- Reuse the live overhead presentation against the scene character's head.
    local overhead = scope:Computed(function(use, scope: typeof(scope))
        local player = use(props.Player)
        if not player then
            return
        end

        local head = scope:ChildOf(props.Model, "Head")
        local isVisible = scope:Value(false)
        local isDetailed = scope:Value(true)
        local uiScale = scope:New "UIScale" {}
        local overheadGui = scope:OverheadGui({
            AnchorPoint = Vector2.new(0.5, 1),
            Player = player,
            Username = scope:PropertyOf(player, "Name"),
            DisplayName = scope:Fallback(
                scope:AttributeOf(player, "MorphDisplayName"),
                scope:PropertyOf(player, "DisplayName")
            ),
            OverheadData = props.OverheadData or scope:KeyOf(Dependencies.PlayerOverheadData, player),
            Detailed = isDetailed,
            UIScale = uiScale
        })

        billboards[head] = {
            Gui = overheadGui,
            UIScale = uiScale,
            Visible = isVisible,
            Detailed = isDetailed,
            Offset = Vector3.new(0, 1.3, 0),
            MaxVisibleDistance = math.huge,
            MaxDetailedDistance = math.huge
        }
        table.insert(scope, function()
            billboards[head] = nil
        end)
        return overheadGui
    end)

    return { gui, overhead }
end
