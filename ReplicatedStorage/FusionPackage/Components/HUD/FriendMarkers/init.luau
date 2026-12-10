local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Projection = require(script.Projection)
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Marker = require(script.Marker)
}

export type Target = {
    UserId: number,
    DisplayName: Fusion.UsedAs<string>,
    IsFriend: Fusion.UsedAs<boolean>,
    Player: Player?,
    WorldPosition: Fusion.UsedAs<Vector3?>?
}

export type Properties = {
    Targets: Fusion.UsedAs<{ [any]: Target }>,
    Enabled: Fusion.UsedAs<boolean>?,
    Parent: Instance?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local markers = {}
    local renderStepName = `FriendMarkers/{HttpService:GenerateGUID(false)}`
    local deviceScale = scope:DeviceScale()
    local markerScale = scope:Computed(function(use)
        return math.clamp(use(deviceScale), 0.75, 1.25)
    end)

    -- Layout
    local container = scope:New "Frame" {
        Name = "FriendMarkers",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Active = false,
        Parent = props.Parent,

        [Children] = scope:ForPairs(props.Targets, function(use, scope: typeof(scope), key, target: Target)
            return key,
                scope:Computed(function(use, scope: typeof(scope))
                    if not use(target.IsFriend) then
                        return nil
                    end

                    local marker, pointer = scope:Marker({
                        UserId = target.UserId,
                        DisplayName = target.DisplayName,
                        Scale = markerScale
                    })
                    local record = {
                        Target = target,
                        Gui = marker,
                        Pointer = pointer
                    }
                    markers[key] = record

                    table.insert(scope, function()
                        if markers[key] == record then
                            markers[key] = nil
                        end
                    end)
                    return marker
                end)
        end)
    }

    -- Functions
    local function getWorldPosition(target: Target): Vector3?
        if target.Player then
            local character = target.Player.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")

            if
                not root
                or not root:IsA("BasePart")
                or not root:IsDescendantOf(workspace)
                or character:HasTag("ModelHidden")
                or (humanoid and humanoid.Health <= 0)
            then
                return nil
            end
            return root.Position
        end
        return peek(target.WorldPosition)
    end

    local function updateMarkers()
        local camera = workspace.CurrentCamera
        local enabled = peek(props.Enabled) ~= false and camera ~= nil and not GuiService.MenuIsOpen
        local screenGui = container:FindFirstAncestorWhichIsA("ScreenGui")
        enabled = enabled and (screenGui == nil or screenGui.Enabled)

        if not enabled or container.AbsoluteSize.X <= 0 or container.AbsoluteSize.Y <= 0 then
            for _, record in markers do
                record.Gui.Visible = false
            end
            return
        end

        if not next(markers) then
            return
        end

        -- AbsolutePosition uses Core UI coordinates; camera projection uses the full
        -- viewport.
        local viewportOrigin = GuiService:GetInsetArea(Enum.ScreenInsets.None).Min
        local containerOrigin = container.AbsolutePosition - viewportOrigin
        local scale = peek(markerScale)
        local inset = Vector2.one * (34 * scale + 8)
        local bounds = Rect.new(containerOrigin + inset, containerOrigin + container.AbsoluteSize - inset)
        local placements = {}

        if container.AbsoluteSize.X <= inset.X * 2 or container.AbsoluteSize.Y <= inset.Y * 2 then
            for _, record in markers do
                record.Gui.Visible = false
            end
            return
        end

        for key, record in markers do
            local worldPosition = getWorldPosition(record.Target)
            local placement = if worldPosition
                then Projection.Project(
                    camera.CFrame:PointToObjectSpace(worldPosition),
                    camera.ViewportSize,
                    camera.FieldOfView,
                    bounds
                )
                else nil

            record.Gui.Visible = placement ~= nil
            if placement then
                placement.Key = key
                placement.Record = record
                table.insert(placements, placement)
            end
        end

        Projection.Spread(placements, bounds, 52 * scale)
        for _, placement in placements do
            local position = placement.Position - containerOrigin
            local record = placement.Record
            -- Scale coordinates keep positions correct inside a scaled UI Labs canvas,
            -- too.
            record.Gui.Position =
                UDim2.fromScale(position.X / container.AbsoluteSize.X, position.Y / container.AbsoluteSize.Y)
            record.Pointer.Rotation = math.deg(math.atan2(placement.Direction.Y, placement.Direction.X))
        end
    end

    RunService:BindToRenderStep(renderStepName, Enum.RenderPriority.Camera.Value + 1, updateMarkers)
    table.insert(scope, function()
        RunService:UnbindFromRenderStep(renderStepName)
    end)

    return container
end
