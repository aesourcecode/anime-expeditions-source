-- Corner badge for the Winter blizzard's Warning phase, beside the GameWarning banner the
-- server sends: the seconds until the sweep, and a pointer toward the side of the screen
-- the storm comes from.
local RunService = game:GetService("RunService")

local Colors = require("@game/ReplicatedStorage/FusionPackage/Colors")
local Dependencies = require("@game/ReplicatedStorage/FusionPackage/Dependencies")
local Fusion = require("@packages/Fusion")
local Images = require("@game/ReplicatedStorage/FusionPackage/Images")
local State = require("@game/ReplicatedStorage/FusionPackage/State")
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    ThemedBlock = require("@game/ReplicatedStorage/FusionPackage/Components/Base/StyledBlock/Themed"),
    Stroke = require("@game/ReplicatedStorage/FusionPackage/Components/Base/Stroke"),
    StyledTextLabel = require("@game/ReplicatedStorage/FusionPackage/Components/Base/StyledTextLabel"),
    Icon_26px = require("@game/ReplicatedStorage/FusionPackage/Components/Icons/Icon_26px")
}

export type Properties = {
    [any]: any
}

const ICE = Color3.fromRGB(90, 170, 255)
const ICE_GRADIENT = Colors.Gradients.TrainingGrounds
const BADGE_SIZE = 80
const MARKER_SIZE = 120
-- Badge centre, from the top-right corner at DeviceScale 1
const OFFSET = Vector2.new(100, 160)

-- Screen angle, clockwise from up, of a flat world direction as seen by the camera
local function getScreenAngle(camera: Camera, direction: Vector3): number?
    local cframe = camera.CFrame
    local forward = Vector3.new(cframe.LookVector.X, 0, cframe.LookVector.Z)
    if forward.Magnitude < 1e-3 then
        forward = Vector3.new(cframe.UpVector.X, 0, cframe.UpVector.Z)
    end
    local right = Vector3.new(cframe.RightVector.X, 0, cframe.RightVector.Z)
    if forward.Magnitude < 1e-3 or right.Magnitude < 1e-3 then
        return nil
    end
    local x = direction:Dot(right.Unit)
    local y = direction:Dot(forward.Unit)
    return math.deg(math.atan2(x, y))
end

local function badge(scope: any, blizzard: any)
    local deviceScale = scope:DeviceScale()
    local phaseEndsAt = scope:KeyOf(blizzard, "PhaseEndsAt")
    local heading = scope:KeyOf(blizzard, "Heading")
    local secondsLeft = scope:Value(0)
    local pointerRotation = scope:Value(0)

    local function update()
        local endsAt = peek(phaseEndsAt)
        if type(endsAt) == "number" then
            local seconds = math.max(math.ceil(endsAt - workspace:GetServerTimeNow()), 0)
            if seconds ~= peek(secondsLeft) then
                secondsLeft:set(seconds)
            end
        end

        -- Heading is the storm's direction of travel, so it comes in from the opposite
        -- side
        local direction = peek(heading)
        local camera = workspace.CurrentCamera
        if typeof(direction) == "Vector3" and camera then
            local angle = getScreenAngle(camera, -Vector3.new(direction.X, 0, direction.Z))
            if angle and math.abs(angle - peek(pointerRotation)) > 0.5 then
                pointerRotation:set(angle)
            end
        end
    end
    update()
    table.insert(scope, RunService.RenderStepped:Connect(update))

    return scope:New "Frame" {
        Name = "BlizzardBadge",
        Size = UDim2.fromOffset(MARKER_SIZE, MARKER_SIZE),
        Position = scope:Computed(function(use)
            local scale = use(deviceScale) or 1
            return UDim2.new(1, -OFFSET.X * scale, 0, OFFSET.Y * scale)
        end),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,

        [Children] = {
            scope:New "UIScale" {
                Scale = deviceScale
            },
            Pointer = scope:New "Frame" {
                Name = "Pointer",
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Rotation = pointerRotation,

                [Children] = scope:Icon_26px({
                    Size = UDim2.fromOffset(26, 26),
                    Position = UDim2.new(0.5, 0, 0, -2),
                    AnchorPoint = Vector2.new(0.5, 0),
                    Icon = Images.Icons_26px.ThickPointer,
                    ImageGradient = ICE_GRADIENT,
                    Rotation = 180
                })
            },
            -- Game.AttackWarning's card: black at 0.18 with an ice-tinted inset stroke
            Badge = scope:ThemedBlock({
                Name = "Badge",
                Size = UDim2.fromOffset(BADGE_SIZE, BADGE_SIZE),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, -2),
                Theme = "Black",
                CornerRadius = UDim.new(1, 0),
                BackgroundTransparency = 0.18,
                StrokeTransparency = 0.3,
                Interactable = false,

                Styling = scope:Stroke({
                    Thickness = 2,
                    Inset = 1,
                    CornerRadius = UDim.new(1, 0),
                    Color = ICE,
                    Transparency = 0.45,
                    ZIndex = -90
                }),
                Content = {
                    scope:Icon_26px({
                        Size = UDim2.fromOffset(32, 32),
                        Icon = Images.Icons_26px.Storm,
                        ImageGradient = ICE_GRADIENT,
                        LayoutOrder = 1
                    }),
                    scope:StyledTextLabel({
                        Size = UDim2.fromOffset(0, 24),
                        AutomaticSize = Enum.AutomaticSize.X,
                        Text = scope:Output(function(seconds: number)
                            return `{seconds}s`
                        end, secondsLeft),
                        TextSize = 24,
                        LayoutOrder = 2
                    })
                }
            })
        }
    }
end

return function(scope: Fusion.Scope, props: Properties)
    local scope: any = innerScope(scope, Fusion, State, Components)

    local blizzard = props.Blizzard or scope:KeyOf(Dependencies.GameState, "Blizzard")
    local isWarning = scope:Computed(function(use)
        local data = use(blizzard)
        return type(data) == "table" and data.Phase == "Warning"
    end)

    return scope:Computed(function(use, scope: any)
        if use(isWarning) then
            return badge(scope, blizzard)
        end
        return nil
    end)
end
