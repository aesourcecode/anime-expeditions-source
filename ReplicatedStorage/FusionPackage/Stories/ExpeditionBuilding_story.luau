local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    ExpeditionBuilding = require(Package.Components.Expeditions.ExpeditionBuilding),
    DropdownActionsPrompt = require(Package.Components.Prompts.DropdownWindow.Actions)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local building = scope:Value("TrainingGrounds")
    local playerData = peek(Dependencies.PlayerData)

    playerData.ExpeditionData = {
        Projects = {
            Project1 = {
                Active = true
            }
        },
        Buildings = {
            -- GoldMine = { Upgrade = 1, }, ResearchLab = { Upgrade = 2, },
            ResourceDrill = {
                Upgrade = 2
            },
            TrainingGrounds = {
                Upgrade = 1,

                Units = {
                    ["1"] = os.time() - (60 * 1.5 * 60)
                }
            }
            -- Armory = { Upgrade = 3, },
        },
        Upgrades = {
            IncreasedRewards1 = true,
            IncreasedRewards2 = true,
            IncreasedRewards3 = true,
            IncreasedRewards4 = true,
            IncreasedRewards5 = true,
            IncreasedRewards6 = true,
            IncreasedRewards7 = true,
            IncreasedRewards8 = true,
            IncreasedRewards9 = true
        }
    }

    scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Parent = target,

        [Children] = {
            scope:ExpeditionBuilding({
                Building = building
            })
        }
    }
    scope:New "Frame" {
        Size = UDim2.fromScale(0, 1),
        AutomaticSize = Enum.AutomaticSize.X,
        Position = UDim2.new(0, 16, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundTransparency = 1,
        Parent = target,

        [Children] = {
            scope:New "UIScale" {
                Scale = scope:DeviceScale()
            },
            scope:New "UIListLayout" {
                Padding = UDim.new(0, 4),
                VerticalAlignment = Enum.VerticalAlignment.Center,
                SortOrder = Enum.SortOrder.LayoutOrder
            },
            scope:PrimaryButton({
                Size = UDim2.fromOffset(160, 48),
                Text = "Select Building",

                [OnEvent("Activated")] = function()
                    local actions = {}

                    for buildingName, buildingInfo in Dependencies.Information.Expeditions.Buildings do
                        table.insert(actions, {
                            Text = buildingInfo.Name,
                            OnActivated = function()
                                building:set(buildingName)
                            end
                        })
                    end

                    scope:DropdownActionsPrompt({
                        Actions = actions
                    })
                end
            })
        }
    }

    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
