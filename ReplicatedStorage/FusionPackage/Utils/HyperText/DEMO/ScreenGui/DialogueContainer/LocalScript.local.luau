--!strict

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local HyperText = require("../../..")

local dialogueContainer = script.Parent
local dialogue = dialogueContainer:WaitForChild("Dialogue")
local bottom = dialogue:WaitForChild("Bottom")
local continueImage = bottom:WaitForChild("Continue")
local container = dialogue:WaitForChild("Container")

local KRAWL_MARKUP = "<weight=ExtraBold><color=red><shake=true>Krawl</weight></color></shake>"
local DIALOGUES = {
    "Click here for a short dialogue example.",
    "The " .. KRAWL_MARKUP .. " struck at night when I was already asleep.",
    "But a big commotion woke me up.<wait=.7> When I peeked out the window,<wait=.7> the village square was already teaming with "
        .. KRAWL_MARKUP
        .. ".",
    "Then I heard chief Radese shouting for us to flee to the <color=darkorange>Sanctum Ruins</color>.<wait=.7> It's all a blur after that.",
    "I've never been so <italic=true>frightened</italic> in my entire life."
}
local DIALOGUE_TEXT_SIZE = 25
local DIALOGUE_RESIZE_DUR = 0.5
local DIALOGUE_TWEEN_ALPHA_EXPONENT = 4

local TYPEWRITER_SOUND_ID = 82721741115142
local CONTINUE_SOUND_ID = 92647604633081

local CONTINUE_IMAGE_TWEEN_DUR = 0.5
local CONTINUE_IMAGE_TWEEN_OFFSET = 0.25

local markup = HyperText.newMarkup()
markup.anim = "wiggle"
markup.soundid = TYPEWRITER_SOUND_ID
markup.font = "rbxasset://fonts/families/JosefinSans.json"
markup.weight = Enum.FontWeight.SemiBold
markup.size = DIALOGUE_TEXT_SIZE
markup.color = Color3.fromRGB(50, 50, 50)

local attrs = HyperText.newAttributes()
attrs.soundid.volume = 2
attrs.anim.dur = 0.1
attrs.shake.loop = true

local hyperTextObj = HyperText.new(container, markup, attrs)

local defaultContinueImagePos = continueImage.Position
local lastHeight = container.AbsoluteSize.Y

local dialogueIndex = 1
local dialogueOffset = dialogue.AbsoluteSize.Y - container.AbsoluteSize.Y
local dialogueTweenCon: RBXScriptConnection?
local dialogueTweenConTargetSize: UDim2?
local renderThread: thread?

local continueSound = Instance.new("Sound", script)
continueSound.SoundId = "rbxassetid://" .. CONTINUE_SOUND_ID

local function resizeDialogueUi(height: number)
    local newDialogueHeight = height + dialogueOffset

    container.Size = UDim2.fromScale(container.Size.X.Scale, height / newDialogueHeight)

    if lastHeight ~= height then
        lastHeight = height

        local startTime = os.clock()
        local startSize = dialogue.Size
        local tagetSize = UDim2.fromScale(dialogue.Size.X.Scale, newDialogueHeight / dialogueContainer.AbsoluteSize.Y)
        dialogueTweenConTargetSize = tagetSize

        local con: RBXScriptConnection
        con = RunService.RenderStepped:Connect(function(dt)
            local t = math.clamp((os.clock() - startTime) / DIALOGUE_RESIZE_DUR, 0, 1)

            local alpha = TweenService:GetValue(t, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
            dialogue.Size = startSize:Lerp(tagetSize, alpha ^ DIALOGUE_TWEEN_ALPHA_EXPONENT)

            if t == 1 and con.Connected then
                con:Disconnect()
            end
        end)
        dialogueTweenCon = con

        task.wait(DIALOGUE_RESIZE_DUR)
    end
end

local function toggleContinueVisibility(visible: boolean)
    if visible then
        continueImage.Position = defaultContinueImagePos

        TweenService:Create(
            continueImage,
            TweenInfo.new(CONTINUE_IMAGE_TWEEN_DUR, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, true),
            {
                Position = UDim2.fromScale(
                    continueImage.Position.X.Scale,
                    defaultContinueImagePos.Y.Scale + CONTINUE_IMAGE_TWEEN_OFFSET
                )
            }
        ):Play()

        continueImage.Visible = true
    else
        continueImage.Visible = false
    end
end

local function onClick()
    -- if not rendering or not pre-rendering
    if not hyperTextObj.rendering or not hyperTextObj.empty then
        if renderThread then
            task.cancel(renderThread)
        end

        if dialogueTweenCon and dialogueTweenCon.Connected and dialogueTweenConTargetSize then
            dialogueTweenCon:Disconnect()

            dialogue.Size = dialogueTweenConTargetSize
        end

        -- complete render if still rendering
        if hyperTextObj.rendering then
            hyperTextObj:CompleteRender()

            return
        end

        renderThread = task.spawn(function()
            toggleContinueVisibility(false)

            if continueSound.IsPlaying then
                continueSound:Stop()
            end

            continueSound:Play()

            local index = dialogueIndex

            -- pre-rendering to view the textbounds of the dialogue before the visual
            -- render
            hyperTextObj:Render(DIALOGUES[index], true, true, true)

            local height = hyperTextObj:GetRenderedTextBounds().Y
            resizeDialogueUi(height)

            -- the visual render
            hyperTextObj:Render(DIALOGUES[index]);

            -- toggling the continue image when completed
            (hyperTextObj.onRenderEnded :: BindableEvent).Event:Once(function()
                toggleContinueVisibility(true)
            end)
        end)

        dialogueIndex = dialogueIndex % #DIALOGUES + 1
    end
end

task.wait(3)

onClick()

dialogue.MouseButton1Up:Connect(onClick)
