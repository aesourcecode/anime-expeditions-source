local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    StageInfo = require(Package.Components.Gamemodes.Expedition.StageInfo)
}

local function createAnvils()
    local anvils = Dependencies.Information.Expeditions.StatAnvils
    return {
        anvils:CreateData("Damage", 7, nil, "Epic"),
        anvils:CreateData("SPA", 5, nil, "Legendary"),
        anvils:CreateData("Damage", 12, nil, "Mythic"),
        anvils:CreateData("CritDamage", 20, nil, nil, true)
    }
end

return function(target, parentScope: Fusion.Scope?)
    local scope = if parentScope
        then innerScope(parentScope, Fusion, State, Components)
        else scoped(Fusion, State, Components)

    -- Fixture States
    local anvils = scope:Value(createAnvils())
    local upgrades = scope:Value({
        Economy1 = {},
        FollowUp3 = { Stack = 1 }
    })
    local gradient = Colors.Gradients.BrightYellow

    -- Functions
    local function clearAnvils()
        anvils:set({})
    end

    local function addAnvil()
        local cards = table.clone(peek(anvils))
        table.insert(cards, Dependencies.Information.Expeditions.StatAnvils:CreateData("Range", 8))
        anvils:set(cards)
    end

    local function resetAnvils()
        anvils:set(createAnvils())
    end

    local function showAllStats()
        local cards = createAnvils()
        local statNames = {}
        for stat in Dependencies.Information.Expeditions.StatAnvils.Stats do
            table.insert(statNames, stat)
        end
        table.sort(statNames)
        for _, stat in statNames do
            table.insert(cards, Dependencies.Information.Expeditions.StatAnvils:CreateData(stat, 7.5))
        end
        anvils:set(cards)
    end

    -- Preview
    scope:Block({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 20),
        Parent = target,

        [Children] = {
            scope:New "UIScale" {
                Scale = scope:DeviceScale()
            },
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = "Stage Info · Stat Anvils",
                TextSize = 30,
                TextGradient = gradient
            }),
            scope:BlackBlock({
                Size = UDim2.fromOffset(616, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                LayoutOrder = 10,

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 16),
                        PaddingBottom = UDim.new(0, 16),
                        PaddingLeft = UDim.new(0, 16),
                        PaddingRight = UDim.new(0, 16)
                    },
                    scope:StageInfo({
                        MapStates = { GamemodeGradient = gradient },
                        Gradient = gradient,
                        UpgradeCards = upgrades,
                        StatAnvilCards = anvils,
                        SetBonuses = {}
                    })
                }
            }),
            scope:Block({
                AutomaticSize = Enum.AutomaticSize.XY,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 12),
                LayoutOrder = 20,

                [Children] = {
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(140, 48),
                        Text = "Empty",
                        TextSize = 20,
                        Gradient = Colors.Gradients.Grey,

                        [OnEvent("Activated")] = clearAnvils
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(140, 48),
                        Text = "Add Anvil",
                        TextSize = 20,
                        Gradient = Colors.Gradients.Green,
                        LayoutOrder = 10,

                        [OnEvent("Activated")] = addAnvil
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(140, 48),
                        Text = "All Stats",
                        TextSize = 20,
                        Gradient = Colors.Gradients.Grey,
                        LayoutOrder = 15,

                        [OnEvent("Activated")] = showAllStats
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(140, 48),
                        Text = "Reset",
                        TextSize = 20,
                        Gradient = Colors.Gradients.Grey,
                        LayoutOrder = 20,

                        [OnEvent("Activated")] = resetAnvils
                    })
                }
            }),
            scope:StyledTextLabel({
                Size = UDim2.fromOffset(616, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = "Preview data only. Repeated Damage anvils total +19%. All Stats also checks the totals window scrolling.",
                TextSize = 18,
                TextWrapped = true,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                LayoutOrder = 30
            })
        }
    })

    return function()
        scope:doCleanup()
    end
end
