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
    Spotlight = require(script.Parent.Parent.Tutorial.Spotlight),
    TutorialCard = require(script.Parent.TutorialCard),
    SkipTutorial = require(script.Parent.SkipTutorial),
    MatchInstruction = require(script.Parent.MatchInstruction),
    TargetHighlight = require(script.Parent.TargetHighlight)
}

type Step = { Slot: number, Title: string, Text: string, Continue: boolean? }
type StoryProps = {
    controls: {
        ConfirmSkip: Fusion.StateObject<boolean>,
        Scene: Fusion.StateObject<string>,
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
const SCENES = { "Lobby", "MatchPlace", "MatchUpgrade" }

return {
    fusion = Fusion,
    controls = {
        Scene = UILabs.Choose(SCENES, 1),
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
                Scene = scope:Computed(function(use, scope: typeof(scope)): Fusion.Child
                    local scene = use(props.controls.Scene)
                    if scene == "Lobby" then
                        return {
                            Spotlight = scope:Spotlight({
                                Target = target,
                                ZIndex = 10
                            }),
                            Highlight = scope:TargetHighlight({
                                Target = target,
                                ZIndex = 15
                            }),
                            Prompt = scope:TutorialCard({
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
                            })
                        }
                    end
                    local isUpgrade = scene == "MatchUpgrade"
                    return scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        ZIndex = 20,

                        [Children] = scope:MatchInstruction({
                            Title = if isUpgrade then "Upgrade Your Unit" else "Select a Unit",
                            Context = if isUpgrade
                                then "Upgrade 1 of 2 · Yen is provided if you need it."
                                else "Let's place your first unit.",
                            Text = if isUpgrade
                                then "Select the highlighted Upgrade button."
                                else "Select the highlighted unit in your hotbar.",
                            Phases = if isUpgrade
                                then { "Select Unit", "Upgrade" }
                                else { "Select Unit", "Place Unit" },
                            ActivePhase = if isUpgrade then 2 else 1,
                            Footer = "The battle resumes when this lesson is complete.",
                            Position = UDim2.new(0.5, 0, 0.14, 0),
                            AnchorPoint = Vector2.new(0.5, 0)
                        })
                    }
                end),
                Quit = scope:SkipTutorial({
                    ConfirmOpen = confirmOpen,
                    OnConfirm = function()
                        print("[TutorialStyle.story] Skip confirmed: would fire Nodes.QUIT_TUTORIAL")
                    end,
                    ZIndex = 30
                })
            }
        }

        return function()
            scope:doCleanup()
        end
    end
}
