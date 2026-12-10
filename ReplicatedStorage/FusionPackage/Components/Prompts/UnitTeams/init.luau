local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local PromptMenu = require(Package.Components.Base.Prompt.Menu)
local Components = {
    PromptMenu = PromptMenu,
    TeamsContent = require(script.Content)
}

export type Properties = PromptMenu.Properties & {
    OnUnitSelected: ((unitId: string) -> ())?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Production data and action state
    local teamData = scope:KeyOf(Dependencies.PlayerData, "TeamData")
    local hotbarData = scope:KeyOf(Dependencies.PlayerData, "HotbarData")
    local playerLevel = scope:KeyOf(Dependencies.PlayerData, "Level")
    local maximumSlots = scope:Computed(function(use)
        return Dependencies.Information.PlayerLevelInfo:GetMaxSlots(use(playerLevel) or 1)
    end)
    local trainingUnits =
        scope:KeyOf(Dependencies.PlayerData, "ExpeditionData", "Buildings", "TrainingGrounds", "Units")
    local busy = scope:Value(false)
    local gradient = props.Gradient or Colors.Gradients.BrightPurple
    local alive = true
    table.insert(scope, function()
        alive = false
    end)

    -- The menu passes the same equipment choice used by its preview.
    local function release()
        if alive then
            busy:set(false)
        end
    end
    local function requestTeamAction(index: number, saving: boolean, includeEquipment: boolean)
        if peek(busy) then
            return
        end
        busy:set(true)
        if saving then
            Actions.SaveUnitTeam(index, includeEquipment)
        else
            Actions.LoadUnitTeam(index, includeEquipment)
        end
        -- These existing actions are fire-and-forget; this only prevents double clicks.
        table.insert(scope, task.delay(0.75, release))
    end
    local function editSlot(index: number, edit: {})
        if peek(busy) then
            return false, "Please wait for the current change to finish."
        end
        busy:set(true)
        local success, accepted, reason = pcall(Actions.EditUnitTeamSlot, index, edit)
        release()
        return success and accepted == true,
            if success and type(reason) == "string" then reason else "Could not save this slot. Please try again."
    end
    local function renameTeam(index: number, name: string)
        if peek(busy) then
            return false
        end
        busy:set(true)
        local success, result = pcall(Actions.RenameUnitTeam, index, name)
        release()
        return success and result == true
    end

    return scope:PromptMenu({
        Size = UDim2.fromOffset(1240, 768),
        AutomaticSize = Enum.AutomaticSize.None,
        Title = "Unit Teams",
        Gradient = gradient,
        BackgroundTransparency = 0.75,
        HideUI = true,
        WhitelistUI = { "BottomHUD" },
        OnClose = props.OnClose,
        StackOrder = props.StackOrder,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,

        ContentConstructor = function(contentScope)
            return Components.TeamsContent(contentScope, {
                TeamData = teamData,
                UnitData = Dependencies.UnitData,
                EquipmentData = Dependencies.EquipmentData,
                HotbarData = hotbarData,
                MaxSlots = maximumSlots,
                TrainingUnits = trainingUnits,
                OnEdit = editSlot,
                Busy = busy,
                Gradient = gradient,
                PromptStackOrder = (props.StackOrder or 1) + 1,
                OnRename = renameTeam,
                OnUnitSelected = props.OnUnitSelected,

                OnSave = function(index, includeEquipment)
                    requestTeamAction(index, true, includeEquipment)
                end,
                OnLoad = function(index, includeEquipment)
                    requestTeamAction(index, false, includeEquipment)
                end
            })
        end
    })
end
