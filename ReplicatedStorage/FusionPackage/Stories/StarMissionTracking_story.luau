local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    QuestDisplay = require(Package.Components.HUD.PinnedObjectives.Quest)
}

return function(target, parentScope: Fusion.Scope?)
    local scope = if parentScope
        then innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)

    -- All fixtures are owned by this story; shared dependencies are never replaced.
    local width = scope:Value(400)
    local completed = scope:Value(false)
    local stats = scope:Value({ TotalYenSpent = 42000, TotalUpgrades = 12, TotalDebuffs = 20 })
    local playerState = scope:Computed(function(use)
        return { StarMissionStats = use(stats) }
    end)
    local gameState = {
        Parameters = {
            Gamemode = "Story",
            MapName = "Preview",
            ActName = "Act 1",
            Difficulty = "Hard"
        }
    }
    local fixtures = {
        {
            Description = "Win with spending less than 50k Yen",
            Stat = "TotalYenSpent",
            Check = "AtMost",
            Goal = 50000
        },
        {
            Description = "Win without upgrading units more than 15 times",
            Stat = "TotalUpgrades",
            Check = "AtMost",
            Goal = 15
        },
        {
            Description = "Debuff at least 50 enemies",
            Stat = "TotalDebuffs",
            Check = "AtLeast",
            Goal = 50
        }
    }

    -- Functions
    local function increment(stat: string, amount: number)
        local nextStats = table.clone(peek(stats))
        nextStats[stat] += amount
        stats:set(nextStats)
    end
    local function reset()
        completed:set(false)
        stats:set({ TotalYenSpent = 42000, TotalUpgrades = 12, TotalDebuffs = 20 })
    end
    local controls = {
        {
            Name = "Spend",
            Text = "Spend ¥10,000",
            Action = function()
                increment("TotalYenSpent", 10000)
            end
        },
        {
            Name = "Upgrade",
            Text = "Upgrade",
            Action = function()
                increment("TotalUpgrades", 1)
            end
        },
        {
            Name = "Debuff",
            Text = "Apply 10 Debuffs",
            Action = function()
                increment("TotalDebuffs", 10)
            end
        },
        {
            Name = "Complete",
            Text = "Complete",
            Action = function()
                completed:set(true)
            end
        },
        {
            Name = "Width",
            Text = "Toggle 320 / 400",
            Action = function()
                width:set(if peek(width) == 400 then 320 else 400)
            end
        },
        { Name = "Reset", Text = "Reset", Action = reset }
    }

    scope:Block({
        Name = "StarMissionStory",
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 16),
        Parent = target,

        [Children] = {
            scope:Block({
                Name = "PinnedObjectivesPreview",
                Size = scope:Computed(function(use)
                    return UDim2.fromOffset(use(width), 0)
                end),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 8),

                [Children] = {
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = "Pinned Objectives",
                        TextSize = 18,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                    }),
                    scope:ForPairs(fixtures, function(use, scope: typeof(scope), index, fixture)
                        local questStates = {
                            Category = "Star",
                            CategoryStates = { DisplayName = "Star" },
                            DisplayName = `Mission {index}`,
                            HideFromMenu = true,
                            PinDisabled = true,
                            Completed = completed,
                            Gradient = Colors.Gradients.Yellow,
                            Objectives = {
                                Progress = {
                                    Type = "FinishMap",
                                    Description = fixture.Description,
                                    Goal = 1,
                                    Conditions = {
                                        {
                                            ValueName = fixture.Stat,
                                            CheckType = fixture.Check,
                                            Value = fixture.Goal
                                        }
                                    }
                                }
                            },
                            ObjectiveProgress = scope:Computed(function(use)
                                return { Progress = if use(completed) then 1 else 0 }
                            end)
                        }

                        return index,
                            scope:QuestDisplay({
                                QuestStates = questStates,
                                GameState = gameState,
                                GamePlayerState = playerState,
                                LayoutOrder = index
                            })
                    end)
                }
            }),
            scope:Block({
                Name = "Controls",
                Size = UDim2.fromOffset(600, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Wraps = true,
                Padding = UDim.new(0, 8),
                LayoutOrder = 10,

                [Children] = scope:ForPairs(controls, function(use, scope: typeof(scope), index, control)
                    return index,
                        scope:PrimaryButton({
                            Name = control.Name,
                            Size = UDim2.fromOffset(184, 34),
                            Text = control.Text,
                            TextSize = 16,
                            Gradient = Colors.Gradients.Gray,
                            LayoutOrder = index,

                            [OnEvent("Activated")] = control.Action
                        })
                end)
            })
        }
    })

    return function()
        scope:doCleanup()
    end
end
