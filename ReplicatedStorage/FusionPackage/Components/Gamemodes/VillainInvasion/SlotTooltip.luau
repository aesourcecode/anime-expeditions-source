local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local BaseTooltip = require(Package.Components.Tooltips.Base)
local VillainEnemyProcessor = require(Package.Components.Gamemodes.VillainInvasion.EnemyProcessor)
local Components = {
    BaseTooltip = require(Package.Components.Tooltips.Base),
    ModelPreview = require(Package.Components.Tooltips.Styling.ModelPreview),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    EnemyModifier = require(Package.Components.Icons.EnemyModifier),
    MinorStatLabel = require(Package.Components.Menu.UnitInventory.MinorStatLabel),
    EnemyProcessor = require(Package.Components.Processors.Asset.Enemy),
    KeywordProcessor = require(Package.Components.Processors.Keyword)
}

type Properties = BaseTooltip.Properties & {
    EnemyStates: VillainEnemyProcessor.State
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local enemyStates: VillainEnemyProcessor.State = props.EnemyStates

    local hasModifiers = scope:IsFilled(enemyStates.Modifiers)
    local description = scope:Switch(enemyStates.Variant)({
        Normal = "A regular enemy with base stats.",
        Splitter = "On death, split into smaller enemies with less health.",
        Sprinter = "Moves significantly faster but has reduced health.",
        Shielder = "Protected by a shield that absorbs damage.",
        Burrowing = "Every 8 seconds, burrows underground for 2 seconds, becoming untargetable.",
        Zombie = "Upon death turn into a zombified enemy.",
        Explosive = "Upon death stun nearby units within 10 range.",
        Summoner = "Periodically summons groups of enemies at its location.",
        Regen = "Regenerates 1% maximum health per second.",
        Veil = "",
        Elite = "A tougher enemy with enhanced stats.",
        Boss = "A powerful enemy with greatly increased health."
    })

    return scope:BaseTooltip(Utils.merge(props, {
        Title = enemyStates.DisplayName,
        Subtitle = scope:Output(string.format, "%s Enemy", enemyStates.Variant),
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = enemyStates.Gradient
        }),
        Description = description,
        Gradient = enemyStates.Gradient,

        Content = {
            props.Content,

            Stats = scope:BlackBlock({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 4),
                LayoutOrder = 10,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 8),
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8)
                    },
                    scope:ForPairs(
                        { "Health", "Shield", "Speed" },
                        function(use, scope: typeof(scope), index: number, stat: string)
                            return index,
                                scope:MinorStatLabel({
                                    Stat = stat,
                                    Icon = scope:Switch(stat)({
                                        Health = Images.StatIcons.Damage,
                                        Shield = Images.StatIcons.CritDamage,
                                        Speed = Images.StatIcons.SPA
                                    }),
                                    Value = scope:Computed(function(use, scope: typeof(scope))
                                        local value = use(enemyStates[stat]) or 0
                                        local sign = if value >= 0 then "+" else ""
                                        return `{sign}{value}%`
                                    end),
                                    LayoutOrder = index
                                })
                        end
                    )
                }
            }),
            Modifiers = scope:Computed(function(use, scope: typeof(scope))
                if use(hasModifiers) then
                    return scope:BlackBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                        Padding = UDim.new(0, 4),
                        LayoutOrder = 20,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 8),
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8)
                            },
                            scope:ForPairs(
                                scope:StableKeys(enemyStates.Modifiers),
                                function(use, scope: typeof(scope), index: number)
                                    local modifier = scope:KeyOf(enemyStates.Modifiers, index)

                                    return index,
                                        scope:EnemyModifier({
                                            Size = UDim2.fromOffset(36, 36),
                                            Modifier = modifier,
                                            LayoutOrder = index
                                        })
                                end
                            )
                        }
                    })
                end
            end)
        }
    }))
end
