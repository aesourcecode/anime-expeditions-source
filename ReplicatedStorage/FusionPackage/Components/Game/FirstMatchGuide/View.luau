local RunService = game:GetService("RunService")
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    Frame = require(Package.Components.Base.Frame),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Background = require(Package.Components.Prompts.Styling.Background),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    DarkTag = require(Package.Components.Labels.DarkTag),
    Stroke = require(Package.Components.Base.Stroke)
}

export type Guide = {
    Action: string,
    Reason: string?,
    SlotIndex: number?,
    UpgradeStep: number?,
    UpgradeCount: number?
}

export type Properties = {
    Guide: Guide,
    Stage: Fusion.UsedAs<string>,
    Target: Fusion.UsedAs<GuiObject?>,
    Scale: Fusion.UsedAs<number>?
}

local WIDTH = 560
local BODY_FONT = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
local META_FONT = Font.fromName("Montserrat", Enum.FontWeight.Bold)

-- Lessons on a placed unit: select it, then the highlighted button in its unit view.
local UNIT_LESSONS = {
    Upgrade = {
        Title = "Upgrade Your Unit",
        Label = "Upgrade",
        Select = "Select the highlighted unit on the field to view its upgrades.",
        Point = "Select the highlighted Upgrade button."
    },
    Passives = {
        Title = "Check Passives",
        Label = "Passives",
        Context = "Every unit has its own special powers.",
        Select = "Select the highlighted unit on the field to see its powers.",
        Point = "Select the highlighted Passives button."
    },
    Targeting = {
        Title = "Change Targeting",
        Label = "Targeting",
        Context = "Choose which enemy your unit attacks first.",
        Select = "Select the highlighted unit on the field to see its targeting.",
        Point = "Select the highlighted Targeting button and pick a target."
    },
    AutoUpgrade = {
        Title = "Turn On Auto Upgrade",
        Label = "Auto Upgrade",
        Context = "Let your unit upgrade itself.",
        Select = "Select the highlighted unit on the field to see its upgrades.",
        Point = "Select the highlighted Auto Upgrade button."
    }
}

-- Screen bounds must be converted into the preview/host's local units. Only the card is
-- device-scaled; the spotlight continues to follow the live HUD.
local function ancestorScale(object: Instance): number
    local scale = 1
    local current = object.Parent
    while current do
        if current:IsA("GuiObject") then
            local uiScale = current:FindFirstChildOfClass("UIScale")
            if uiScale then
                scale *= uiScale.Scale
            end
        end
        current = current.Parent
    end
    return math.max(scale, 0.001)
end

local function visibleTarget(target: GuiObject?): boolean
    if not target or not target.Parent or target.AbsoluteSize.X <= 0 or target.AbsoluteSize.Y <= 0 then
        return false
    end
    local current: Instance? = target
    while current do
        if current:IsA("GuiObject") and not current.Visible then
            return false
        end
        if current:IsA("LayerCollector") and not current.Enabled then
            return false
        end
        current = current.Parent
    end
    return true
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local guide = props.Guide
    local isUpgrade = guide.Action == "Upgrade"
    local unitLesson = UNIT_LESSONS[guide.Action]
    local count = math.max(1, guide.UpgradeCount or 1)
    local completed = math.clamp((guide.UpgradeStep or 1) - 1, 0, count)
    local gradient = Colors.Gradients.Yellow
    local brightGradient = Utils.overlay(gradient, Colors.White, 0.5)
    local bounds = scope:Value({ X = 0, Y = 0, W = 0, H = 0, Valid = false })
    local viewport = scope:Value(Vector2.new(1920, 1009))
    local deviceScale = props.Scale or scope:DeviceScale()
    local intro = scope:Intro(16)
    local osClock = scope:OsClock(false)
    local overlay
    local stage = scope:Computed(function(use)
        local requested = use(props.Stage)
        -- A closing/hidden unit view must send the player back to the unit.
        return if requested == "Point" and not use(bounds).Valid then "SelectUnit" else requested
    end)

    local scale = scope:Computed(function(use)
        local size = use(viewport)
        -- Keep a short gameplay instruction readable on small landscape screens, while
        -- still respecting the game's scale and the available safe width.
        return math.max(0.1, math.min(math.max(0.7, use(deviceScale)), (size.X - 48) / WIDTH))
    end)
    local spotlight = scope:Computed(function(use)
        local stage = use(stage)
        return (stage == "Select" or stage == "Point") and use(bounds).Valid
    end)
    local title = scope:Computed(function(use)
        local stage = use(stage)
        if stage == "Select" then
            return "Select a Unit"
        end
        if stage == "Place" then
            return "Place Your Unit"
        end
        if stage == "SelectUnit" then
            return "Select Your Unit"
        end
        return if unitLesson then unitLesson.Title else "Upgrade Your Unit"
    end)
    local description = scope:Computed(function(use)
        local stage = use(stage)
        if stage == "Select" then
            if not use(bounds).Valid then
                return `Select slot {guide.SlotIndex or 1} in your hotbar. It will be highlighted when visible.`
            end
            return "Select the highlighted unit in your hotbar."
        end
        if stage == "Place" then
            return "Place your unit on any valid spot. The gold circle suggests a good starting position."
        end
        local lesson = unitLesson or UNIT_LESSONS.Upgrade
        return if stage == "SelectUnit" then lesson.Select else lesson.Point
    end)
    local context = if isUpgrade
        then (if count > 1 then `Upgrade {completed + 1} of {count} · ` else "") .. "Yen is provided if you need it."
        elseif unitLesson and unitLesson.Context then unitLesson.Context
        elseif guide.Reason == "ApproachingBase" then "An enemy is getting close to your base!"
        else "Let's place your first unit."

    table.insert(
        scope,
        RunService.RenderStepped:Connect(function()
            if not overlay then
                return
            end
            local inheritedScale = ancestorScale(overlay)
            local size = overlay.AbsoluteSize / inheritedScale
            if size ~= peek(viewport) then
                viewport:set(size)
            end
            local target = peek(props.Target)
            local current = peek(bounds)
            local valid = visibleTarget(target)
            local x, y, width, height = 0, 0, 0, 0
            if valid and target then
                local position = (target.AbsolutePosition - overlay.AbsolutePosition) / inheritedScale
                local targetSize = target.AbsoluteSize / inheritedScale
                local padding = 4
                x = math.clamp(position.X - padding, 0, size.X)
                y = math.clamp(position.Y - padding, 0, size.Y)
                width = math.max(0, math.min(size.X, position.X + targetSize.X + padding) - x)
                height = math.max(0, math.min(size.Y, position.Y + targetSize.Y + padding) - y)
                valid = width > padding * 2 and height > padding * 2
            end
            if
                current.X ~= x
                or current.Y ~= y
                or current.W ~= width
                or current.H ~= height
                or current.Valid ~= valid
            then
                bounds:set({ X = x, Y = y, W = width, H = height, Valid = valid })
            end
        end)
    )

    -- One frame on the cutout whose thick stroke covers the rest of the screen, so the
    -- dim has no adjoining panel edges to show seams at fractional positions.
    local dim = scope:New "Frame" {
        Name = "Dim",
        BackgroundTransparency = 1,
        Visible = spotlight,
        Interactable = false,
        Position = scope:Computed(function(use)
            local r = use(bounds)
            return UDim2.fromOffset(r.X, r.Y)
        end),
        Size = scope:Computed(function(use)
            local r = use(bounds)
            return UDim2.fromOffset(r.W, r.H)
        end),
        [Children] = {
            scope:New "UICorner" {
                CornerRadius = UDim.new(0, 10)
            },
            scope:New "UIStroke" {
                Color = Colors.Black,
                Thickness = 8000,
                Transparency = 0.48,
                LineJoinMode = Enum.LineJoinMode.Round
            }
        }
    }

    -- Each lesson is a short sequence (select then place, select unit then a button), not
    -- selectable tabs.
    local phases = {}
    local labels = if unitLesson then { "Select Unit", unitLesson.Label } else { "Select Unit", "Place Unit" }
    for index, label in labels do
        local active = scope:Computed(function(use)
            local first = if unitLesson then use(stage) == "SelectUnit" else use(stage) == "Select"
            return if first then index == 1 else index == 2
        end)
        local stepStatus = scope:Computed(function(use)
            if use(active) then
                return `Step {index} · Now`
            end
            return if index == 1 then "Step 1 · Done" else "Step 2"
        end)
        phases["Phase" .. index] = scope:StyledBlock({
            Name = "Phase" .. index,
            Size = UDim2.fromOffset(0, 72),
            AutomaticSize = Enum.AutomaticSize.None,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 2),
            LayoutOrder = index * 2,

            Content = {
                Status = scope:StyledTextLabel({
                    AutomaticSize = Enum.AutomaticSize.XY,
                    Text = stepStatus,
                    TextSize = 18,
                    FontFace = META_FONT,
                    TextGradient = scope:Switch(active)({
                        [true] = brightGradient,
                        [false] = Colors.Gradients.White
                    }),
                    TextTransparency = scope:Switch(active)({ [true] = 0, [false] = 0.25 }),
                    LayoutOrder = 1
                }),
                Action = scope:StyledTextLabel({
                    AutomaticSize = Enum.AutomaticSize.XY,
                    Text = label,
                    TextSize = 22,
                    TextTransparency = scope:Switch(active)({ [true] = 0, [false] = 0.25 }),
                    LayoutOrder = 2
                })
            },
            Styling = {
                scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Colors.DarkerGray,

                    [Children] = scope:New "UICorner" {
                        CornerRadius = UDim.new(0, 6)
                    }
                },
                scope:Stroke({
                    Thickness = scope:Switch(active)({ [true] = 3, [false] = 2 }),
                    Inset = 2,
                    Color = scope:Switch(active)({
                        [true] = Colors.White,
                        [false] = Colors.DarkGray
                    }),
                    CornerRadius = UDim.new(0, 6),

                    [Children] = scope:Computed(function(use, scope: typeof(scope))
                        if use(active) then
                            return scope:New "UIGradient" {
                                Color = gradient,
                                Rotation = 90
                            }
                        end
                        return nil
                    end)
                })
            },
            [Children] = scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill
            }
        })
    end
    phases.Arrow = scope:New "ImageLabel" {
        Size = UDim2.fromOffset(26, 26),
        BackgroundTransparency = 1,
        Image = Images.Icons_26px.RightArrow,
        LayoutOrder = 3,

        [Children] = scope:New "UIGradient" {
            Color = brightGradient,
            Rotation = 90
        }
    }

    local card = scope:StyledBlock({
        Name = "Instruction",
        Size = UDim2.fromOffset(WIDTH, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        AnchorPoint = Vector2.new(0.5, 0),
        Position = scope:Computed(function(use)
            return UDim2.new(0.5, 0, 0, math.max(58, use(viewport).Y * 0.14) + (1 - use(intro)) * 12)
        end),
        ZIndex = 3,
        Content = {
            Header = scope:PromptHeader({
                Text = title,
                Gradient = gradient
            }),
            Body = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 12),
                LayoutOrder = 20,
                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 16),
                        PaddingBottom = UDim.new(0, 16),
                        PaddingLeft = UDim.new(0, 20),
                        PaddingRight = UDim.new(0, 20)
                    },
                    Text = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 4),
                        LayoutOrder = 1,
                        [Children] = {
                            Context = scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = context,
                                TextSize = 20,
                                FontFace = META_FONT,
                                TextGradient = brightGradient,
                                TextWrapped = true,
                                LayoutOrder = 1
                            }),
                            Description = scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = description,
                                TextSize = 22,
                                FontFace = BODY_FONT,
                                TextWrapped = true,
                                LayoutOrder = 2
                            })
                        }
                    }),
                    Phases = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 10),
                        LayoutOrder = 2,
                        [Children] = phases
                    })
                }
            }),
            Footer = scope:PromptFooter({
                Content = scope:StyledTextLabel({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Text = "The battle resumes when this lesson is complete.",
                    TextSize = 20,
                    FontFace = BODY_FONT,
                    TextTransparency = 0.25,
                    TextWrapped = true
                })
            })
        },
        Overlay = {
            Paused = scope:DarkTag({
                Position = UDim2.new(1, -12, 0, 12),
                AnchorPoint = Vector2.new(1, 0),
                Text = "Paused",
                TextSize = 18,
                FontFace = META_FONT,
                Content = scope:New "ImageLabel" {
                    Size = UDim2.fromOffset(20, 20),
                    BackgroundTransparency = 1,
                    Image = Images.Icons_26px.Pause,
                    LayoutOrder = -1
                }
            })
        },
        Styling = {
            scope:Background({})
        },
        [Children] = scope:New "UIScale" { Scale = scale }
    })
    -- Allow camera input through the instruction card.
    card.InputSink = Enum.InputSink.None

    overlay = scope:New "Frame" {
        Name = "FirstMatchGuideOverlay",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        [Children] = {
            Dim = dim,
            -- Tutorial lessons explain themselves through the unit dialogue.
            Instruction = if guide.Reason == "Tutorial" then nil else card,
            Spotlight = scope:Frame({
                Visible = spotlight,
                Interactable = false,
                ZIndex = 2,
                Position = scope:Computed(function(use)
                    local r = use(bounds)
                    return UDim2.fromOffset(r.X, r.Y)
                end),
                Size = scope:Computed(function(use)
                    local r = use(bounds)
                    return UDim2.fromOffset(r.W, r.H)
                end),
                [Children] = {
                    -- Tutorial targets are shown by the dim cutout alone.
                    Outline = if guide.Reason == "Tutorial"
                        then nil
                        else scope:Stroke({
                            Color = Colors.White,
                            Thickness = 2,
                            Transparency = scope:Computed(function(use)
                                return math.lerp(0.6, 0, (math.sin(use(osClock) * 5) + 1) / 2)
                            end),
                            CornerRadius = UDim.new(0, 10)
                        })
                }
            })
        }
    }
    return overlay
end
