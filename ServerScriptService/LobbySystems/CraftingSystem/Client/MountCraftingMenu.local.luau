local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    Crafting = require(FusionPackage.Components.Menu.Crafting),
    EquipmentTransferSelection = require(FusionPackage.Components.Prompts.EquipmentTransferSelection)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("Crafting", isEnabled)

local screenGui = scope:ScreenGui({
    Name = "Crafting",
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            return scope:Crafting({})
        end
    end)
})

local activeSelection = nil
scope:BindAction(
    "CraftRecipe",
    function(resultItem: string, recipeIndex: number, amount: number, sourceEquipmentId: string?)
        if activeSelection then
            return
        end
        local recipe = Dependencies.Information.Crafting:GetRecipe(resultItem, recipeIndex, "Crafting")
        if not recipe then
            return
        end
        local transfer = recipe.EquipmentTransfer
        if transfer and not sourceEquipmentId then
            local selection = {}
            activeSelection = selection
            scope:EquipmentTransferSelection({
                SourceAsset = transfer.SourceAsset,
                ResultAsset = resultItem,
                OnSelect = function(sourceEquipmentId: string)
                    if activeSelection ~= selection then
                        return
                    end
                    activeSelection = nil
                    Nodes.REQUEST_CRAFT_CRAFTING_RECIPE:FireServer(resultItem, recipeIndex, 1, sourceEquipmentId)
                end,
                OnClose = function()
                    if activeSelection == selection then
                        activeSelection = nil
                    end
                end
            })
            return
        end
        Nodes.REQUEST_CRAFT_CRAFTING_RECIPE:FireServer(
            resultItem,
            recipeIndex,
            if transfer then 1 else amount,
            sourceEquipmentId
        )
    end
)
