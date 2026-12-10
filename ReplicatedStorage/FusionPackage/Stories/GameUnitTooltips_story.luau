local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    GameUnitTooltip = require(Package.Components.Tooltips.GameUnit),
    GameUnitTooltips = require(Package.Components.Game.GameUnitTooltips),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    table.insert(
        scope,
        task.spawn(function()
            local unitId = 9
            local unitData = scope:KeyOf(Dependencies.UnitData, scope:ToString(unitId))
            local _upgrade = scope:Value(0)

            local character = Actions.GetAssetModel("Sabo"):Clone()
            character:PivotTo(
                CFrame.lookAt(
                    workspace.CurrentCamera.CFrame * CFrame.new(0, 0, -8).Position,
                    workspace.CurrentCamera.CFrame.Position
                )
            )
            character.Parent = workspace
            table.insert(scope, character)

            Dependencies.MeterData = {
                ["1"] = {
                    {
                        DisplayName = "Mana",
                        Value = 65,
                        MaxValue = 100,

                        FillGradient = "Cyan",
                        TooltipTitle = "Mana",
                        TooltipDescription = `At 100 Mana, Elf Mage will unleash Destructive Lightning: Judradjim.`
                    }
                }
            }
            Dependencies.GameUnits = {
                [character] = {
                    UnitData = { Asset = peek(unitData).Asset },
                    Upgrade = 0,
                    -- Owner = Players.ghouldiary,-- Players.LocalPlayer,
                    UnitID = "1",
                    ID = "1",

                    Abilities = { TestAbility = {}, TestAbility2 = {} }
                }
            }

            scope:GameUnitTooltip({
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Data = {
                    UnitData = { Asset = peek(unitData).Asset },
                    Upgrade = 0,
                    -- Owner = Players.ghouldiary,-- Players.LocalPlayer,
                    UnitID = "1",
                    ID = "1",

                    Abilities = { TestAbility = {}, TestAbility2 = {} }
                },
                Parent = target
            })
            scope:GameUnitTooltips({
                Parent = target
            })
            scope:TooltipController({})
        end)
    )

    return function()
        scope:doCleanup()
    end
end
