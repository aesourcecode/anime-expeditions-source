--[[

LayerShortcuts

Shares one group of Studio plugin actions per plugin between every open Particle Studio
editor. Only the editor that last claimed focus receives the commands, an earlier owner's
release never steals that focus, and the actions are destroyed with the last editor.

--]]

const Dependencies = require("./Dependencies")

const Fusion = Dependencies.Fusion

type ShortcutOwner = {
    CanLayerShortcut: (ShortcutOwner) -> boolean,
    LayerCommand: (ShortcutOwner, string) -> boolean,
    ShortcutFocused: boolean?
}

type ShortcutGroup = {
    Count: number,
    Owner: ShortcutOwner?,
    Resources: typeof(Fusion.scoped())
}

const LayerShortcuts = {}

LayerShortcuts.Commands = {
    { "DuplicateLayer", "Duplicate Layer" },
    { "CopyLayer", "Copy Layer" },
    { "PasteLayer", "Paste Layer" },
    { "DeleteLayer", "Delete Layer" },
    { "RenameLayer", "Rename Layer" },
    { "ToggleEnabled", "Toggle Layer Enabled" },
    { "ToggleSolo", "Toggle Layer Solo" },
    { "ToggleLock", "Toggle Layer Lock" },
    { "MoveForward", "Move Layer Forward" },
    { "MoveBackward", "Move Layer Backward" },
    { "CopyProperties", "Copy Properties" },
    { "PasteProperties", "Paste Properties" }
}

const shortcutGroups: { [Plugin]: ShortcutGroup } = setmetatable({}, { __mode = "k" }) :: any

function LayerShortcuts.attach(scope: typeof(Fusion.scoped()), pluginObject: Plugin?, app)
    if not pluginObject then
        return
    end
    local group = shortcutGroups[pluginObject]
    if not group then
        const created: ShortcutGroup = { Resources = {}, Count = 0, Owner = nil }
        group = created
        const ok = pcall(function()
            for _, command in LayerShortcuts.Commands do
                const id = command[1]
                const action = pluginObject:CreatePluginAction(
                    "UIParticleStudio_" .. id,
                    "Particle Studio: " .. command[2],
                    "Layer or property selection in the focused Particle Studio editor",
                    "",
                    true
                )
                table.insert(created.Resources, action)
                table.insert(
                    created.Resources,
                    action.Triggered:Connect(function()
                        const owner = created.Owner
                        if owner and owner:CanLayerShortcut() then
                            owner:LayerCommand(id)
                        end
                    end)
                )
            end
        end)
        if not ok then
            Fusion.doCleanup(created.Resources)
            return
        end
        shortcutGroups[pluginObject] = created
    end
    const attached: ShortcutGroup = group
    attached.Count += 1
    app.LayerShortcutsAvailable = true
    function app:ClaimLayerShortcuts()
        self.ShortcutFocused = true
        attached.Owner = self
    end
    function app:ReleaseLayerShortcuts()
        self.ShortcutFocused = false
        if attached.Owner == self then
            attached.Owner = nil
        end
    end
    table.insert(scope, function()
        app:ReleaseLayerShortcuts()
        attached.Count -= 1
        if attached.Count == 0 then
            shortcutGroups[pluginObject] = nil
            Fusion.doCleanup(attached.Resources)
        end
    end)
end

return LayerShortcuts
