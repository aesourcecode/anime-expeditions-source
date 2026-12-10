local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

local function wireChoices(choices: { any })
    for _, choice in choices do
        local requestNode = choice.RequestNode
        local awaitNode = choice.AwaitNode

        if requestNode then
            local requestArgs = choice.RequestArgs or {}
            local originalDialogue = choice.Dialogue

            local function performRequest()
                local diceRollStarted = false
                local diceRollFinished = false
                local waitingThread
                local finishConnection
                local rollConnection

                if awaitNode then
                    -- Listen before requesting so a fast animation cannot finish before
                    -- we wait.
                    finishConnection = Nodes[awaitNode]:Connect(function()
                        diceRollFinished = true
                        if waitingThread then
                            task.spawn(waitingThread)
                        end
                    end)
                    rollConnection = Nodes.ENCOUNTER_DICE_ROLL:Connect(function()
                        diceRollStarted = true
                    end)
                end

                local requestSignal = Nodes[requestNode]:Request(table.unpack(requestArgs))
                requestSignal:Timeout(5)

                local result = requestSignal:Wait()

                if rollConnection then
                    rollConnection:Disconnect()
                end

                if diceRollStarted and not diceRollFinished then
                    waitingThread = coroutine.running()
                    coroutine.yield()
                    waitingThread = nil
                end

                if finishConnection then
                    finishConnection:Disconnect()
                end

                return result
            end

            if originalDialogue then
                choice.Dialogue = function()
                    return { originalDialogue, performRequest }
                end
            else
                choice.Dialogue = performRequest
            end
        end

        if typeof(choice.Choices) == "table" then
            wireChoices(choice.Choices)
        end
    end
end

Nodes.NPC_MODEL_REPLICATED:Connect(function(npcModel: Model, replica)
    local dialogue = replica.Data.Dialogue
    if typeof(dialogue) == "Instance" and dialogue:IsA("ModuleScript") then
        dialogue = require(dialogue)
    end

    if typeof(dialogue) ~= "table" or not dialogue.Choices then
        return
    end
    wireChoices(dialogue.Choices)
end)

--[[
                choice.Dialogue = function()
                local requestSignal = Nodes[requestNode]:Request(table.unpack(requestArgs))
                requestSignal:Timeout(5)

                local result = requestSignal:Wait()

                if awaitNode then
                    waitForNode(awaitNode)
                end

                if originalDialogue then
                    return {originalDialogue, result}
                end

        return result
    end
]]

return {}
