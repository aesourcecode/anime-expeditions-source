local Root = script.Parent.Parent
local Dependencies = require(Root.Editor.Dependencies)
local Fusion = Dependencies.Fusion
local UILabs = Dependencies.GetUILabs()
local ParticleStudio = require(Root.ParticleStudio)

return {
    fusion = Fusion,
    controls = {},
    summary = "Create, edit, preview, save and export UI particle presets.",
    story = function(props)
        local environment = UILabs.Environment
        local listener = environment.InputListener
        local widget = environment.PluginWidget
        ParticleStudio(props.scope, {
            Parent = props.target,
            Input = environment.UserInput,
            MouseMoved = if listener then listener.MouseMoved else nil,
            FocusLost = if widget then widget.WindowFocusReleased else nil,
            FocusGained = if widget then widget.WindowFocused else nil,
            Plugin = environment.Plugin,
            StoreKey = "UIParticleStudioPresets_v1"
        })
        -- UI Labs cleans props.scope, including the inner editor scope, on unmount.
    end
}
