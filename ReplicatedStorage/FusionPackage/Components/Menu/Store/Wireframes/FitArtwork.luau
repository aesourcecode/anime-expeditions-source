local Package = script:FindFirstAncestor("FusionPackage")

local ArtworkFraming = require(script.Parent.ArtworkFraming)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

export type Properties = {
    Asset: Fusion.UsedAs<string?>,
    Featured: boolean?,
    IntroSpring: Fusion.UsedAs<number>?,
    ViewportOffset: Fusion.UsedAs<CFrame>?,
    Framing: ArtworkFraming.Options?
}

-- The native renderer still owns model loading, animation, lighting and cleanup. Capture
-- before animation starts; never fit the moving pose on a timer or frame.
return function(scope: Fusion.Scope, props: Properties)
    local snapshots = setmetatable({}, { __mode = "k" })

    local function capture(model)
        local asset = peek(props.Asset)
        local info = asset and Dependencies.Information:GetAsset(asset) or {}
        return ArtworkFraming.Capture(model, info.Type, info.SubType, props.Framing, peek(props.ViewportOffset))
    end

    return {
        OnModelCreated = function(_, model)
            snapshots[model] = capture(model)
        end,
        OnContentConstructed = function(contentScope, content)
            local scope = innerScope(contentScope, Fusion, State)
            scope:Hydrate(content) { Size = UDim2.fromScale(1, 1) }
            local viewport = content:FindFirstChildWhichIsA("ViewportFrame", true)
            local world = viewport and viewport:FindFirstChildOfClass("WorldModel")
            local authoredCamera = viewport and viewport.CurrentCamera
            if not world or not authoredCamera then
                return
            end

            -- Follow only model identity, layout and the native entrance rotation.
            local framing = scope:Value()
            local size = scope:PropertyOf(viewport, "AbsoluteSize")
            local authoredFrame = scope:PropertyOf(authoredCamera, "CFrame")
            local fieldOfView = scope:PropertyOf(authoredCamera, "FieldOfView")
            local function updateModel()
                local model = world:FindFirstChildOfClass("Model")
                if model and not snapshots[model] then
                    snapshots[model] = capture(model)
                end
                framing:set(model and snapshots[model])
            end
            table.insert(scope, world.ChildAdded:Connect(updateModel))
            table.insert(scope, world.ChildRemoved:Connect(updateModel))
            updateModel()

            local camera = scope:New "Camera" {
                Name = "ArtworkCamera",
                FieldOfView = fieldOfView,
                CFrame = scope:Computed(function(use)
                    local original = use(authoredFrame)
                    return ArtworkFraming.Camera(
                        use(framing),
                        original,
                        use(fieldOfView),
                        use(size),
                        props.Featured,
                        use(props.IntroSpring)
                    )
                end)
            }
            scope:Hydrate(viewport) { CurrentCamera = camera }
        end
    }
end
