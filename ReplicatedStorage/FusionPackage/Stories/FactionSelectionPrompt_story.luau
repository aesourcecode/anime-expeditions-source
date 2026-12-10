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
    FactionSelectionPrompt = require(Package.Components.Gamemodes.VillainInvasion.FactionSelectionPrompt)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local factions = scope:Value({})
    Dependencies.GameState = {
        Parameters = {
            Factions = factions
        }
    }

    local function createPrompt()
        scope:FactionSelectionPrompt({})
    end

    scope:TooltipController({})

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
                Text = "Test",

                [OnEvent("Activated")] = function()
                    task.spawn(createPrompt)
                end
            })
        }
    }

    scope:BindAction("VillainInvasion_SelectFaction", function(faction: string)
        local rawFactions = peek(factions)
        local index = table.find(rawFactions, faction)

        if index then
            table.remove(rawFactions, index)
        else
            table.insert(rawFactions, faction)
        end
        factions:set(rawFactions)
    end)

    task.spawn(createPrompt)

    return function()
        scope:doCleanup()
    end
end
