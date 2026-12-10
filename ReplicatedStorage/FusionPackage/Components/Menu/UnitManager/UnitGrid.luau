local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local Out = Fusion.Out
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Slot = require(Package.Components.Base.Slot),
    UpgradeBar = require(Package.Components.Game.UpgradeBar),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    VirtualGrid = require(Package.Components.Base.VirtualGrid),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GameUnitProcessor = require(Package.Components.Processors.GameUnit),
    GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats),
    ThrottledCount = require(Package.Components.Processors.ThrottledCount),
    UpgradeBarTooltip = require(Package.Components.Game.UpgradeBar.Tooltip),
    UnitButton = require(Package.Components.Menu.UnitManager.UnitButton)
}

type Properties = {
    Placement: Fusion.UsedAs<"Left" | "Right">,
    [any]: any
}
local Parameters = {
    CornerRadius = UDim.new(0, 8)
}

local lastCanvasPosition = Vector2.zero

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local canvasPosition = scope:Value(lastCanvasPosition)
    local _yen = scope:KeyOf(Dependencies.GamePlayerState, "Yen")

    local unitMemberships = scope:ForPairs(
        Dependencies.GameUnits,
        function(use, scope: typeof(scope), unitModel, gameUnitData)
            return unitModel,
                table.freeze({
                    Present = scope:Computed(function(use)
                        return not not use(gameUnitData)
                    end),
                    Owner = scope:KeyOf(gameUnitData, "Owner"),
                    HiddenUnitManager = scope:KeyOf(gameUnitData, "HiddenUnitManager"),
                    ID = scope:KeyOf(gameUnitData, "ID")
                })
        end
    )
    local sortedPlayerUnitModels = scope:Computed(function(use, scope: typeof(scope))
        local unitMemberships = use(unitMemberships)
        local output = {}

        for unitModel, membership in unitMemberships do
            if not use(membership.Present) then
                continue
            end
            if use(membership.Owner) ~= Players.LocalPlayer then
                continue
            end
            if use(membership.HiddenUnitManager) then
                continue
            end
            table.insert(output, unitModel)
        end
        table.sort(output, function(a, b)
            local idA = tonumber(use(unitMemberships[a].ID)) or 0
            local idB = tonumber(use(unitMemberships[b].ID)) or 0
            return idA < idB
        end)
        return output
    end)
    -- Keep membership invalidation separate from the mounted card graphs. Only publish a
    -- new array when its models or their order actually change.
    local playerUnitModels = scope:Value(table.freeze(table.clone(peek(sortedPlayerUnitModels))))
    local membershipActive = true
    local function publishMembership()
        if not membershipActive then
            return
        end

        local nextModels = peek(sortedPlayerUnitModels)
        local previousModels = peek(playerUnitModels)
        if #nextModels == #previousModels then
            local unchanged = true
            for index, unitModel in nextModels do
                if previousModels[index] ~= unitModel then
                    unchanged = false
                    break
                end
            end
            if unchanged then
                return
            end
        end

        playerUnitModels:set(table.freeze(table.clone(nextModels)))
    end
    local disconnectMembership = scope:Observer(sortedPlayerUnitModels):onBind(publishMembership)
    table.insert(scope, function()
        membershipActive = false
        disconnectMembership()
    end)
    local unitCount = scope:ThrottledCount(scope:Length(playerUnitModels))

    table.insert(scope, function()
        lastCanvasPosition = peek(canvasPosition)
    end)

    return scope:Block({
        Size = props.Size or UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.None,
        LayoutOrder = 20,

        [Children] = {
            scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill
            },
            scope:New "UIPadding" {
                PaddingRight = UDim.new(0, 4)
            },
            scope:VirtualGrid({
                Size = UDim2.fromScale(1, 1),
                ScrollBarThickness = 8,
                ScrollBarImageColor3 = Colors.White,
                CanvasPosition = canvasPosition,

                ItemWidth = 192,
                ItemHeight = 360,
                ItemCount = unitCount,
                ItemPadding = 18,
                -- Unit cards are expensive to construct; keep scrolled-out cards in the
                -- recycle cache so scrolling reuses them instead of destroying and
                -- rebuilding their scopes.
                RecycleCacheCount = 12,

                [Out("CanvasPosition")] = canvasPosition,

                RenderItem = function(scope: typeof(scope), index: number)
                    local unitModel = scope:KeyOf(playerUnitModels, index)
                    local gameUnitData = scope:KeyOf(Dependencies.GameUnits, unitModel)

                    local unitStates = scope:GameUnitProcessor({ Data = gameUnitData })
                    local unitStatsStates =
                        scope:GameUnitStatsProcessor({ Data = gameUnitData, UnitData = unitStates.UnitData })

                    return scope:UnitButton({
                        UnitStates = Utils.merge(unitStates, unitStatsStates),
                        UnitModel = unitModel,
                        LayoutOrder = index
                    })
                end,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 24),
                        PaddingBottom = UDim.new(0, 12),
                        PaddingLeft = UDim.new(0, 16)
                    }
                }
            })
        }
    })
end
