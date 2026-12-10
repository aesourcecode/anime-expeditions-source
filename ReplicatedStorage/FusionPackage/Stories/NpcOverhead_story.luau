local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    NpcOverhead = require(Package.Components.HUD.NpcOverhead)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local character: Model = Actions.GetAssetModel("Sabo"):Clone()
    character:PivotTo(
        CFrame.lookAt(
            workspace.CurrentCamera.CFrame * CFrame.new(0, 0, -8).Position,
            workspace.CurrentCamera.CFrame.Position
        )
    )
    character:AddTag("NPCOverhead")
    character:SetAttribute("ObjectText", "Cadaful (Cool)")
    character:SetAttribute("Gradient", Colors.Gradients.BrightBlue)

    character:SetAttribute("SubText", "Evolution")
    character:SetAttribute("SubIcon", Images.Icons_26px.Sparkle)
    character:SetAttribute("SubText2", "Crafting")
    character:SetAttribute("SubIcon2", Images.Icons_26px.Anvil)
    character:SetAttribute("SubGradient2", Colors.Gradients.BrightYellow)
    character.Archivable = false
    character.Parent = workspace
    table.insert(scope, character)

    table.insert(
        scope,
        task.spawn(function()
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Parent = target,

                [Children] = {
                    scope:NpcOverhead({})
                }
            }
        end)
    )

    return function()
        scope:doCleanup()
    end
end
