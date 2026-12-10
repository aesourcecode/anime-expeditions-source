--[[

AppCore

Owns Particle Studio's widget-free editor bookkeeping. Protected commands report failures
through the app's status, revisions mark the session dirty, property and layer commands
route through the app's own methods, and model changes adopt restored documents.

--]]

const Dependencies = require("./Dependencies")
const Model = require("./PresetModel")
const Project = require("./ProjectConfigs")
const PropertyClipboard = require("./PropertyClipboard")

type ValueScope = typeof(Dependencies.Fusion.scoped({ Value = Dependencies.Fusion.Value }))

export type LayerCommandApp<Self, Storage, Renderer> = {
    read CancelLayerRename: (() -> ())?,
    read Model: Model.Class,
    read Preview: Renderer & {
        read Apply: (Renderer, Model.Project, boolean) -> (),
        read UpdateGuides: () -> ()
    },
    read PropertyCommand: (Self, string) -> boolean,
    SoloId: string?,
    read StartLayerRename: ((Self) -> ())?,
    read Status: (Self, string, boolean?) -> (),
    read Store: Storage & {
        read CopyLayers: (Storage, { Model.Layer }) -> (),
        read ReadLayerClipboard: (Storage) -> unknown
    },
    read Touch: (Self) -> (),
    read Try: (Self, () -> ()) -> boolean
}

export type PropertyCommandApp<Self, Storage, Entry> = {
    read DropdownScope: unknown,
    read GetSelectedProperties: (Self) -> { string },
    read Hub: { read Drag: unknown },
    read ModalScope: unknown,
    read Model: Model.Class,
    read Status: (Self, string, boolean?) -> (),
    read Store: Storage & {
        read CopyProperties: (Storage, { [string]: unknown }, { string }) -> (),
        read ReadPropertyClipboard: (Storage) -> { read Properties: { Entry } }
    },
    read Try: (Self, () -> ()) -> boolean
}

export type RevisionApp<Self> = {
    read Alive: boolean,
    read MarkSessionDirty: (Self) -> (),
    read Revision: any
}

const AppCore = {}

-- Derives the editor's scope from its owner with no extra constructors, and allocates the
-- revision counter there, so both are cleaned up with the editor.
function AppCore.deriveScope<T>(outerScope: T & ValueScope)
    assert(type(outerScope) == "table")

    const scope: T & ValueScope = Dependencies.Fusion.innerScope(outerScope)
    return scope, scope:Value(0)
end

function AppCore.try(app: any, callback: () -> ()): boolean
    assert(type(app) == "table")
    assert(type(callback) == "function")

    if not app.Alive then
        return false
    end
    const ok, err = pcall(callback)
    if not ok then
        app:Status(tostring(err), true)
    end
    return ok
end

function AppCore.markSessionDirty(app: any)
    assert(type(app) == "table")

    if app.SessionLoading or not app.Alive then
        return
    end
    app.SessionDirty = true
end

function AppCore.touch<Self>(app: Self & RevisionApp<Self>)
    assert(type(app) == "table")

    if app.Alive then
        app.Revision:set(Dependencies.Fusion.peek(app.Revision) + 1)
        app:MarkSessionDirty()
    end
end

function AppCore.propertyCommand<Self, Storage, Entry>(app: Self & PropertyCommandApp<Self, Storage, Entry>, command: string): boolean
    assert(type(app) == "table")
    assert(type(command) == "string")

    return app:Try(function()
        assert(
            not app.ModalScope and not app.DropdownScope and not app.Hub.Drag,
            "Finish the current property edit first"
        )
        if command == "CopyProperties" then
            const paths = app:GetSelectedProperties()
            assert(app.Model.SelectedId, "Select a layer to copy properties")
            for _, path in paths do
                assert(
                    not app.Model:IsMixed(path),
                    "Select one layer, or only properties with matching values, to copy them"
                )
            end
            app.Store:CopyProperties(app.Model.Config, paths)
            app:Status(
                "Copied "
                    .. #paths
                    .. (if #paths == 1 then " property" else " properties")
                    .. ". Select a layer or open another project, then Paste Properties."
            )
        elseif command == "PasteProperties" then
            assert(not app.Model:IsLocked(), "Unlock this layer to paste properties")
            const data = app.Store:ReadPropertyClipboard()
            app.Model:Transform(function(config)
                return PropertyClipboard.Merge(config, data)
            end, nil, "Paste properties")
            const selected = app.Model:Selected()
            app:Status("Applied " .. #data.Properties .. (if #data.Properties == 1
                then " copied property"
                else " copied properties") .. " to " .. (if app.Model:SelectionCount() > 1
                then app.Model:SelectionCount() .. " layers"
                else if selected then selected.Name or "Particles" else "Particles"))
        else
            error("Unknown property command")
        end
    end)
end

function AppCore.layerCommand<Self, Storage, Renderer>(app: Self & LayerCommandApp<Self, Storage, Renderer>, command: string): boolean
    assert(type(app) == "table")
    assert(type(command) == "string")

    if command == "CopyProperties" or command == "PasteProperties" then
        return app:PropertyCommand(command)
    end
    return app:Try(function()
        if command == "CopyLayer" then
            assert(app.Model.SelectedId, "Select layers to copy")
            app.Store:CopyLayers(app.Model:SelectedLayers())
            app:Status("Copied " .. app.Model:SelectionCount() .. " layer(s). Paste Layers works across projects.")
        elseif command == "PasteLayer" then
            app.Model:Add(app.Store:ReadLayerClipboard(), nil, "Paste layer")
            app:Status("Pasted layer with a new ID")
        elseif command == "DuplicateLayer" then
            app.Model:Duplicate()
        elseif command == "DeleteLayer" then
            app.Model:Remove()
        elseif command == "RenameLayer" then
            assert(app.Model.SelectedId, "Select layers to rename")
            if app.StartLayerRename then
                app:StartLayerRename()
            end
        elseif command == "ToggleEnabled" then
            app.Model:ToggleEnabled()
        elseif command == "ToggleSolo" then
            const id = assert(app.Model.SelectedId, "Select a layer to solo")
            app.SoloId = if app.SoloId == id then nil else id
            app.Preview:Apply(app.Model.Project, false)
            app:Touch()
        elseif command == "ToggleLock" then
            if app.CancelLayerRename then
                app.CancelLayerRename()
            end
            assert(app.Model.SelectedId, "Select layers to lock")
            local locked = true
            for id in app.Model.SelectedIds do
                if not app.Model.Locks[id] then
                    locked = false
                end
            end
            for id in app.Model.SelectedIds do
                app.Model.Locks[id] = not locked
            end
            app.Preview.UpdateGuides()
            app:Touch()
        elseif command == "MoveForward" then
            app.Model:Move(1)
        elseif command == "MoveBackward" then
            app.Model:Move(-1)
        else
            error("Unknown layer command")
        end
    end)
end

-- Applies a model change to the app. A restored document brings back its own project
-- link, saved baseline and name, and clears document-scoped solo and lock state.
function AppCore.applyModelChange(app: any, config: any, reason: string?)
    assert(type(app) == "table")

    if not app.Alive then
        return
    end
    if app.Model then
        app.Name = app.Model.Name
        if app.DocumentId ~= app.Model.DocumentId then
            app.DocumentId = app.Model.DocumentId
            app.DraftId += 1
            app.SoloId = nil
            app.Model.Locks = {}
            const context = if type(app.Model.Context) == "table" then app.Model.Context else {}
            const ok, link = pcall(Project.Restore, context.ProjectLink)
            app.ConfigLink = if ok then link else nil
            app.SavedSource = context.SavedSource
            app.SavedName = context.SavedName or app.Name
            if not ok then
                app:Status(
                    "Restored draft. Its linked file is unavailable; Save as a new project or reopen the file.",
                    true
                )
            end
        end
    end
    if (reason == "selection" or reason == "load") and app.CloseDropdown then
        app:CloseDropdown()
        if app.ModalField then
            app:CloseModal()
        end
    end
    if app.Preview and reason ~= "history" and reason ~= "name" then
        if reason == "selection" then
            app.Preview:Select()
        else
            local soloFound = false
            for _, layer in config.Layers do
                if layer.Id == app.SoloId then
                    soloFound = true
                end
            end
            if not soloFound then
                app.SoloId = nil
            end
            app.Preview:SyncProjectSettings(config)
            if reason == "preview" then
                app.Preview:UpdateMetadata(config)
            else
                app.Preview:Apply(config, reason == "load")
            end
        end
    end
    app:Touch()
end

return AppCore
