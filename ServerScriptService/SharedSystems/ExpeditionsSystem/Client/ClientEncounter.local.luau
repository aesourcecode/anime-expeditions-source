local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

local DeadEffect = Nodes.GET_ENEMY_EFFECT:InvokeSelf("DeadEffect")

Nodes.ENCOUNTER_DICE_ROLL:Connect(
    function(roll: number, dc: number, faces: number, bonus: number?) -- number rolled, difficulty class, number of dice faces (im using 20 but just in case)
        Nodes.PROMPT_DICE_ROLL:InvokeSelf(roll, dc, function()
            -- Animation finished
            Nodes.ENCOUNTER_DICE_ROLL_FINISHED:FireSelf()
        end, bonus)
    end
)

Nodes.ENCOUNTER_PLAY_NPC_DEATH_ANIMATION:Connect(function(displayName: string)
    local npcModel

    for _, model in workspace.NPCS:GetChildren() do
        if model:GetAttribute("ObjectText") == displayName then
            npcModel = model
            break
        end
    end

    if not npcModel then
        return
    end

    DeadEffect(npcModel, {
        Data = {
            Finished = false
        }
    })
end)
