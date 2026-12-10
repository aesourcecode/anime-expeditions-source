local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Information = require(ReplicatedStorage.Shared.Information)
local Areas = require(ReplicatedStorage.Shared.Information.Areas)
local TutorialSteps = require(ReplicatedStorage.Shared.Information.TutorialSteps)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

type AreaInfo = Areas.AreaInfo

local function teleportPlayer(player: Player, name: string, info: AreaInfo)
    local playerClass = PlayerClasses[player]
    if playerClass:IsInGame() or playerClass:IsInAFKChamber() then
        return
    end

    if not playerClass:Debounce("PLAYER_TELEPORT", 1) then
        playerClass:SendWarning("Please wait before doing that again!")
        return
    end

    local requiredLevel = info.RequiredLevel
    if requiredLevel then
        local playerLevel = playerClass:GetPlayerLevel() or 0
        if playerLevel < requiredLevel then
            playerClass:SendWarning(`You must be level {requiredLevel}+ to access this!`)
            return
        end
    end

    local tutorialStep = TutorialSteps.AreaSteps[name]
    local tutorial = playerClass:Get({ "Tutorial" })
    if tutorialStep and tutorial and not Information:IsTutorialStepUnlocked(tutorial, tutorialStep) then
        playerClass:SendWarning("Finish your tutorial quests to unlock this area!")
        return
    end

    -- Temp
    if info.TrustedOnly and not Information:IsTrusted(player) then
        return
    end
    if info.RequiredRole and not Information:HasMinimumGroupRole(player, info.RequiredRole) then
        return
    end

    if not info.CFrame then
        warn(`Teleport {name} missing teleport part!`)
        return
    end

    local tutorialPages = Information.Tutorials[`Teleport_{name}`]
    if tutorialPages then
        Nodes.TRY_PROMPT_TUTORIAL:FireSelf(player, tutorialPages)
    end

    playerClass:TeleportCFrame(
        info.CFrame,
        TableUtils.Merge(info, {
            CloseAllMenus = true
        })
    )
end

Nodes.TELEPORT_TO_AREA:Connect(function(player: Player, areaName: string)
    local areaInfo = Information.Areas.List[areaName]
    if not areaInfo then
        return
    end

    teleportPlayer(player, areaName, areaInfo)
end)

Nodes.TELEPORT_TO_NPC:Connect(function(player: Player, npcId: string)
    local npc = Nodes.GET_NPC_FROM_ID:InvokeSelf(npcId)
    assert(npc, `Player {player.Name} tried to teleport to an unknown npc {npcId}`)
    assert(npc:IsTeleportAllowed(player), `Player {player.Name} tried to teleport to an unavailable npc {npcId}`)

    teleportPlayer(player, npcId, npc:GetTeleportParameters())
end)
