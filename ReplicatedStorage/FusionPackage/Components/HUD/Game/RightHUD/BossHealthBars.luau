local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase)
local Components = {
    GameBosses = require(Package.Components.Processors.GameBosses),
    ReplicaEnemy = require(Package.Components.Processors.ReplicaEnemy),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    BossHealthBar = require(Package.Components.Base.Bar.BossHealth),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    Icon_26px = require(Package.Components.Icons.Icon_26px)
}
type Properties = StyledVirtualScroller.Properties
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(320, 240),
    ItemHeight = 42,
    ItemPadding = 8,
    FillFromEnd = true,
    PaddingLeft = UDim.new(0, 64),
    ScrollBarImageColor3 = Colors.Black
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local bossArray = scope:GameBosses({
        RequireGameID = true
    })

    return scope:StyledVirtualScroller(Utils.merge(props, {
        ItemCount = scope:Computed(function(use)
            local bossArray = use(bossArray) or {}
            return math.min(math.max(#bossArray - 1, 0), 6)
        end),

        RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
            local scope = innerScope(scope, Fusion, State, Components)
            local bossIndex = scope:Computed(function(use)
                local index = use(index) or 1
                return index + 1
            end)
            local bossModel = scope:KeyOf(bossArray, bossIndex)

            return scope:BossHealthBar({
                Size = UDim2.new(1, 0, 0, 42),
                AutomaticSize = Enum.AutomaticSize.None,
                EnemyStates = scope:ReplicaEnemy({ Enemy = bossModel }),
                TextSize = 18,
                BarHeight = 10,
                ShieldIconHeight = 48,
                HideIcons = true,

                [Keys.TooltipPosition] = Vector2.new(0, 0.5)
            })
        end
    }))
end
