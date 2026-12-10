local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UILabs = require(Package.Stories["ui-labs"])
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    Slot = require(Package.Components.Base.Slot),
    Spotlight = require(script.Parent.Spotlight),
    Prompt = require(script.Parent.Prompt),
    Pointer = require(script.Parent.Pointer),
    QuitTutorial = require(script.Parent.QuitTutorial)
}

type Step = { Slot: number, Title: string, Text: string, Continue: boolean? }
type StoryProps = {
    controls: {
        ConfirmSkip: Fusion.StateObject<boolean>,
        Side: Fusion.StateObject<"Top" | "Bottom" | "Left" | "Right">,
        Step: Fusion.StateObject<number>
    },
    target: Instance
}

const HOTBAR = { "Luffy", "Ichiraku" }
const SLOT_COUNT = 6
const STEPS: { Step } = {
    { Slot = 1, Title = "Select Your Unit", Text = "Click your unit to select it." },
    {
        Slot = 2,
        Title = "Farm Units",
        Text = "Farm units earn extra yen every wave. More yen means faster upgrades!",
        Continue = true
    }
}

return {
    fusion = Fusion,
    controls = {
        Step = UILabs.Slider(1, 1, #STEPS, 1),
        Side = UILabs.Choose({ "Top", "Bottom", "Left", "Right" }, 1),
        ConfirmSkip = false
    },
    story = function(props: StoryProps)
        local scope = scoped(Fusion, State, Components)
        local stepIndex = scope:Value(peek(props.controls.Step))
        local confirmOpen = scope:Value(peek(props.controls.ConfirmSkip))
        table.insert(
            scope,
            scope:Observer(props.controls.Step):onChange(function()
                stepIndex:set(peek(props.controls.Step))
            end)
        )
        table.insert(
            scope,
            scope:Observer(props.controls.ConfirmSkip):onChange(function()
                confirmOpen:set(peek(props.controls.ConfirmSkip))
            end)
        )

        local slots = {}
        for index = 1, SLOT_COUNT do
            slots[index] = scope:Value(nil :: GuiObject?)
        end
        local step = scope:Computed(function(use)
            return STEPS[use(stepIndex)] or STEPS[1]
        end)
        local target = scope:Computed(function(use)
            return use(slots[use(step).Slot])
        end)

        local function advance()
            stepIndex:set(math.min(peek(stepIndex) + 1, #STEPS))
        end

        local hotbarSlots = {}
        for index = 1, SLOT_COUNT do
            local asset = HOTBAR[index]
            hotbarSlots[index] = slots[index]:set(scope:Slot({
                Size = UDim2.fromOffset(96, 96),
                AssetType = "Unit",
                Asset = asset,
                Data = if asset then { Asset = asset, Level = 1 } else nil,
                LayoutOrder = index,

                [OnEvent("Activated")] = function()
                    local current = peek(step)
                    if current.Slot == index and not current.Continue then
                        advance()
                    end
                end
            }))
        end

        scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Parent = props.target,

            [Children] = {
                Hotbar = scope:Block({
                    AutomaticSize = Enum.AutomaticSize.XY,
                    Position = UDim2.new(0.5, 0, 1, -24),
                    AnchorPoint = Vector2.new(0.5, 1),
                    FillDirection = Enum.FillDirection.Horizontal,
                    Padding = UDim.new(0, 10),
                    ZIndex = 1,

                    [Children] = {
                        scope:New "UIScale" {
                            Scale = scope:DeviceScale()
                        },
                        hotbarSlots
                    }
                }),
                Spotlight = scope:Spotlight({
                    Target = target,
                    ZIndex = 10
                }),
                Prompt = scope:Prompt({
                    Target = target,
                    Title = scope:Computed(function(use)
                        return use(step).Title
                    end),
                    Text = scope:Computed(function(use)
                        return use(step).Text
                    end),
                    Side = props.controls.Side,
                    ContinueText = scope:Computed(function(use)
                        return if use(step).Continue then "Continue" else nil
                    end),
                    OnContinue = advance,
                    Step = stepIndex,
                    StepCount = #STEPS,
                    ZIndex = 20
                }),
                Quit = scope:QuitTutorial({
                    ConfirmOpen = confirmOpen,
                    OnConfirm = function()
                        print("[Tutorial.story] Skip confirmed: would fire Nodes.QUIT_TUTORIAL")
                    end,
                    ZIndex = 30
                })
            }
        }
        scope:Pointer({
            Target = target
        })

        return function()
            scope:doCleanup()
        end
    end
}
