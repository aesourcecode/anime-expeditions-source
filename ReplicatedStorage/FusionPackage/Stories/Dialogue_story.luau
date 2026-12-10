local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UILabs = require("./ui-labs")
local peek = Fusion.peek
local scoped = Fusion.scoped

local Components = {
    Dialogue = require(Package.Components.Prompts.Dialogue),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local function getDialogueList()
    local modules = ReplicatedStorage.Dialogue:GetChildren()
    local output = {}

    for _, module in modules do
        table.insert(output, module.Name)
    end
    table.sort(output)
    return output
end
local function getDialogueFromName(dialogueName: string): {}?
    local module = ReplicatedStorage.Dialogue:FindFirstChild(dialogueName)
    local success, result = pcall(require, module)
    if not success then
        warn(result)
        return
    end
    return result
end
local function getDialogueIndexName(dialogueName: string): number?
    local dialogueList = getDialogueList()
    return table.find(dialogueList, dialogueName)
end

local story = {}
story.fusion = Fusion

story.controls = {
    ["Dialogue"] = UILabs.Choose(getDialogueList(), getDialogueIndexName("GriffithQuestlineNPC"))
}

story.story = function(props)
    local scope = scoped(Fusion, State, Components)

    table.insert(
        scope,
        task.spawn(function()
            local dialogueScope

            local gamePlayerState = peek(Dependencies.GamePlayerState) or {}
            gamePlayerState.Yen = 1000
            Dependencies.GamePlayerState:set(gamePlayerState)

            scope:Observer(story.controls.Dialogue):onBind(function()
                if dialogueScope then
                    dialogueScope:doCleanup()
                    dialogueScope = nil
                end

                local dialogueName = peek(props.controls.Dialogue)
                local dialogue = getDialogueFromName(dialogueName)
                if not dialogue then
                    return
                end

                dialogueScope = scope:Dialogue({
                    Dialogue = dialogue
                })
            end)

            scope:TooltipController({})
        end)
    )

    return function()
        scope:doCleanup()
    end
end

return story
