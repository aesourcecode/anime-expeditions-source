--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ActionCatalog  -  ShortcutKey System

    Named actions. Toolbar buttons, panel buttons and shortcuts all call
    Actions.<actionId>.handler(ctx), so each action has one body.

    Each entry:
      actionId      -  PascalCase and stable; the storage key in plugin Settings.
      displayName   -  UI label.
      description   -  tooltip and the Customize Shortcuts text.
      category      -  group in the Shortcuts panel.
      handler       -  function(ctx).
      implemented   -  false hides it in the Shortcuts panel; it never binds or fires.
      direct        -  optional; fires on its key alone, never through the leader.
      default       -  optional combo a direct action starts on.
      workspaceKey  -  optional; the name Shortcuts/WorkspaceKeys knows the key by.

    Internal: not exposed to user Event ModuleScripts.
]]

local Log = require(script.Parent.Part.Log)
local Workspaces = require(script.Parent.Workspaces)
local WorkspaceKeys = require(script.Parent.Shortcuts.WorkspaceKeys)

local Actions = {}

-- UI

-- Hides all plugin UI at once without destroying panel state.
Actions.ToggleUI = {
    displayName = "Toggle UI",
    description = "Hide all plugin UI in one shot; press again to show. Doesn't destroy state.",
    category = "UI",
    implemented = true,
    handler = function(ctx)
        if not ctx or not ctx.UI or not ctx.UI.ScreenGui then
            return
        end
        ctx.UI.ScreenGui.Enabled = not ctx.UI.ScreenGui.Enabled
    end
}

Actions.ToggleInventory = {
    displayName = "Toggle Inventory",
    description = "Toggle Inventory panel",
    category = "UI",
    implemented = true,
    -- setInventoryVisible (InventoryWiring) is the toolbar's own path; it keeps the
    -- setting and panels in sync.
    handler = function(ctx)
        if not ctx or not ctx.setInventoryVisible then
            return
        end
        local panel = ctx.UI and ctx.UI.InventoryPanel
        ctx.setInventoryVisible(not (panel and panel.Visible))
    end
}

Actions.ToggleProperties = {
    displayName = "Toggle Properties",
    description = "Toggle Properties panel",
    category = "UI",
    implemented = true,
    -- togglePropsVisible (QOLWiring) is the toolbar's own path.
    handler = function(ctx)
        if not ctx or not ctx.togglePropsVisible then
            return
        end
        ctx.togglePropsVisible()
    end
}

Actions.ToggleThemer = {
    displayName = "Toggle Theme Editor",
    description = "Show/hide the Theme editor",
    category = "UI",
    implemented = true,
    -- toggleThemeEditor snapshots the theme before showing; a bare Visible flip would
    -- leave Cancel nothing to revert to.
    handler = function(ctx)
        if ctx and ctx.UI and ctx.UI.toggleThemeEditor then
            ctx.UI.toggleThemeEditor()
        end
    end
}

Actions.ToggleMotionPreview = {
    displayName = "Toggle Motion Preview",
    description = "Show/hide the Motion Preview tool",
    category = "UI",
    implemented = true,
    -- toggleMotionPreview (QOLWiring) is the toolbar's own path.
    handler = function(ctx)
        if not ctx or not ctx.toggleMotionPreview then
            return
        end
        ctx.toggleMotionPreview()
    end
}

-- Tools. Each handler calls the toolbar's ctx.UI.toggleX, so click and shortcut run one
-- body.

local function _runUI(ctx, fnName)
    local fn = ctx and ctx.UI and ctx.UI[fnName]
    if fn then
        fn()
    end
end

Actions.ToggleResize = {
    displayName = "Toggle Resize",
    description = "Show/hide the Resize tool panel",
    category = "Tools",
    implemented = true,
    handler = function(ctx)
        _runUI(ctx, "toggleResize")
    end
}
Actions.ToggleRetime = {
    displayName = "Toggle Retime",
    description = "Show/hide the Retime tool panel",
    category = "Tools",
    implemented = true,
    handler = function(ctx)
        _runUI(ctx, "toggleRetime")
    end
}
Actions.ToggleHue = {
    displayName = "Toggle Hue",
    description = "Show/hide the Hue tool panel",
    category = "Tools",
    implemented = true,
    handler = function(ctx)
        _runUI(ctx, "toggleHue")
    end
}
Actions.ToggleClipboard = {
    displayName = "Toggle Clipboard",
    description = "Show/hide the Clipboard tool panel",
    category = "Tools",
    implemented = true,
    handler = function(ctx)
        _runUI(ctx, "toggleClipboard")
    end
}
Actions.ToggleShifter = {
    displayName = "Toggle Shifter",
    description = "Show/hide the Shifter tool panel",
    category = "Tools",
    implemented = true,
    handler = function(ctx)
        _runUI(ctx, "toggleShifter")
    end
}
Actions.ToggleEmitCode = {
    displayName = "Toggle Emit Code",
    description = "Show/hide the Emit Code tool panel",
    category = "Tools",
    implemented = true,
    handler = function(ctx)
        _runUI(ctx, "toggleEmitCode")
    end
}
Actions.ToggleSettings = {
    displayName = "Toggle Settings",
    description = "Show/hide the Settings panel",
    category = "Tools",
    implemented = true,
    handler = function(ctx)
        _runUI(ctx, "toggleSettings")
    end
}
-- Through the wiring so snapshots and preview state stay consistent.
Actions.ToggleRandomize = {
    displayName = "Toggle Randomize",
    description = "Open/close the Randomize panel",
    category = "Tools",
    implemented = true,
    handler = function(ctx)
        local w = ctx and ctx.RandomizerWiring
        if not w then
            return
        end
        if w.isOpen() then
            w.cancel()
        else
            w.open()
        end
    end
}
Actions.ToggleShortcuts = {
    displayName = "Toggle Shortcuts",
    description = "Show/hide the Shortcuts panel",
    category = "Tools",
    implemented = true,
    handler = function(ctx)
        local w = ctx and ctx.ShortcutsWiring
        if not w then
            return
        end
        if w.isOpen() then
            w.close()
        else
            w.open()
        end
    end
}

-- Edit

Actions.TransformSelection = {
    displayName = "Transform Selection",
    description = "Transform selected items into custom particle emitters",
    category = "Edit",
    implemented = true,
    -- Each item is wired as Part.TransformCompleted fires (synchronously inside
    -- :Transform); the listener disconnects in a task.defer after the loop.
    handler = function(ctx)
        if not ctx or not ctx.Part or not ctx.ChangeHistoryService then
            return
        end
        if not ctx.currentParts or #ctx.currentParts == 0 then
            return
        end
        -- Same gate as the toolbar: the button hides on a mixed selection.
        if ctx.UI and ctx.UI.TransformButton and ctx.UI.TransformButton.Visible == false then
            return
        end
        -- Copied first: a SelectionChanged during a long Transform would change the table
        -- under ipairs.
        local localParts = table.create(#ctx.currentParts)
        for i, v in ipairs(ctx.currentParts) do
            localParts[i] = v
        end
        ctx.ChangeHistoryService:SetWaypoint("Part-Icles: Before Transform")
        local new = {}
        local completionConn
        if ctx.Part.TransformCompleted and ctx.connectPartEnabled and ctx.connectRenderTemplateSync then
            completionConn = ctx.Part.TransformCompleted.Event:Connect(function(transformedItem)
                ctx.connectPartEnabled(transformedItem)
                ctx.connectRenderTemplateSync(transformedItem)
            end)
        end
        for _, v in ipairs(localParts) do
            ctx.Part:Transform(v)
            table.insert(new, v)
        end
        if completionConn then
            task.defer(function()
                completionConn:Disconnect()
            end)
        end
        if #new > 0 and ctx.Selection then
            ctx.Selection:Set(new)
            -- Selection:Set with the same items may not fire SelectionChanged; refresh
            -- the panel by hand.
            if ctx.SelectionHandler then
                task.defer(function()
                    ctx.SelectionHandler(ctx.Selection:Get())
                end)
            end
        end
        ctx.ChangeHistoryService:SetWaypoint("Part-Icles: Transform")
    end
}

require(script.TransformAs)(Actions)

Actions.ResetSelection = {
    displayName = "Reset Selection",
    description = "Reset selected transformed items to their default property values (destructive  -  pending impl)",
    category = "Edit",
    implemented = false,
    -- Stub: RepairSelection covers the structural fix through Migrate.fix.
    handler = function(ctx)
        Log.warn(
            "[Part-Icles Actions] ResetSelection: not implemented yet  -  use RepairSelection for Migrate.fix structural repair"
        )
    end
}

Actions.RepairSelection = {
    displayName = "Repair Selection",
    description = "Run Migrate.fix on selected transformed items (fills missing config attrs + structural fixes; preserves user-customized non-default values)",
    category = "Edit",
    implemented = true,
    -- Runs Migrate.fix like the Fix banner: fills missing structure and attributes, keeps
    -- user values. Then re-wires each item, refreshes the banner and re-selects, as the
    -- banner's path does.
    handler = function(ctx)
        if not ctx or not ctx.Migrate or not ctx.ChangeHistoryService then
            return
        end
        if not ctx.currentTransformed or #ctx.currentTransformed == 0 then
            return
        end
        local items = {}
        for _, item in ipairs(ctx.currentTransformed) do
            table.insert(items, item)
        end
        ctx.ChangeHistoryService:SetWaypoint("Part-Icles: Before Repair")
        for _, item in ipairs(items) do
            pcall(function()
                ctx.Migrate.fix(item)
            end)
        end
        ctx.ChangeHistoryService:SetWaypoint("Part-Icles: Repair")
        for _, item in ipairs(items) do
            if ctx.connectPartEnabled then
                pcall(ctx.connectPartEnabled, item)
            end
            if ctx.connectRenderTemplateSync then
                pcall(ctx.connectRenderTemplateSync, item)
            end
        end
        if ctx.updateFixBanner then
            pcall(ctx.updateFixBanner, ctx.currentTransformed)
        end
        if ctx.Selection then
            task.defer(function()
                ctx.Selection:Set(ctx.Selection:Get())
            end)
        end
    end
}

Actions.DeleteSelection = {
    displayName = "Delete Selection",
    description = "Destroy selected transformed items (destructive  -  undo restores)",
    category = "Edit",
    implemented = true,
    -- Disabled BEFORE removal so ActiveLoops and ActiveAnimates clear at once. Removed by
    -- Parent = nil between waypoints: Studio's undo restores that, never a destroyed
    -- item. Transformed items only; raw PEs and Trails use Studio's own delete.
    handler = function(ctx)
        if not ctx or not ctx.ChangeHistoryService then
            return
        end
        if not ctx.currentTransformed or #ctx.currentTransformed == 0 then
            return
        end
        -- Copied first: removing an item fires SelectionChanged, which rebuilds
        -- ctx.currentTransformed.
        local localItems = table.create(#ctx.currentTransformed)
        for i, v in ipairs(ctx.currentTransformed) do
            localItems[i] = v
        end
        ctx.ChangeHistoryService:SetWaypoint("Part-Icles: Before Delete")
        for _, item in ipairs(localItems) do
            if ctx.Part then
                pcall(function()
                    ctx.Part:Disable(item)
                end)
            end
            pcall(function()
                item.Parent = nil
            end)
        end
        ctx.ChangeHistoryService:SetWaypoint("Part-Icles: Delete")
    end
}

-- Animate

Actions.ToggleAnimate = {
    displayName = "Toggle Animate Mode",
    description = "Toggle EmissionMode between Emit and Animate on Animate-capable selected items (skips PointLight/Trail)",
    category = "Animate",
    implemented = true,
    -- Animate-capable types only (PointLight and Trail have no Animate mode). Mixed
    -- selection: any Animate -> all Emit, else all Animate.
    handler = function(ctx)
        if not ctx or not ctx.ChangeHistoryService then
            return
        end
        if not ctx.currentTransformed or #ctx.currentTransformed == 0 then
            return
        end
        local capable = {}
        for _, item in ipairs(ctx.currentTransformed) do
            if not (item:IsA("Light") or item:IsA("Sound") or item:IsA("Trail")) then
                table.insert(capable, item)
            end
        end
        if #capable == 0 then
            Log.warn(
                "[Part-Icles] ToggleAnimate: no Animate-capable items in selection (Lights, Sounds and Trails are Animate-less by design)"
            )
            return
        end
        local anyAnimate = false
        for _, item in ipairs(capable) do
            if item:GetAttribute("EmissionMode") == "Animate" then
                anyAnimate = true
                break
            end
        end
        local target = anyAnimate and "Emit" or "Animate"
        ctx.ChangeHistoryService:SetWaypoint("Part-Icles: Before Toggle EmissionMode")
        for _, item in ipairs(capable) do
            -- Disabled first so the outgoing mode stops. The attribute stays when Disable
            -- fails, so it never disagrees with a loop that is still running.
            local disableOk = true
            if ctx.Part then
                disableOk = pcall(function()
                    ctx.Part:Disable(item)
                end)
            end
            if disableOk then
                pcall(function()
                    item:SetAttribute("EmissionMode", target)
                end)
            end
        end
        ctx.ChangeHistoryService:SetWaypoint("Part-Icles: Toggle EmissionMode")
    end
}

-- Replaced by ToggleEnable. Kept unimplemented so a saved binding to it is dropped on
-- load.
Actions.ToggleAnimateLoop = {
    displayName = "Toggle Animate Loop",
    description = "Retired  -  use Toggle Enable (Emit category) which auto-routes to AnimateLoop in Animate mode and Enabled in Emit mode.",
    category = "Animate",
    implemented = false,
    -- Animate-mode items only. Mixed: any true -> all false, else all true. Turning it on
    -- starts idle items with EmitAnimate; running cycles read AnimateLoop live.
    handler = function(ctx)
        if not ctx or not ctx.ChangeHistoryService or not ctx.Part then
            return
        end
        if not ctx.currentTransformed or #ctx.currentTransformed == 0 then
            return
        end
        local animateItems = {}
        for _, item in ipairs(ctx.currentTransformed) do
            if item:GetAttribute("EmissionMode") == "Animate" then
                table.insert(animateItems, item)
            end
        end
        if #animateItems == 0 then
            Log.warn("[Part-Icles] ToggleAnimateLoop: no Animate-mode items in selection")
            return
        end
        local anyOn = false
        for _, item in ipairs(animateItems) do
            if item:GetAttribute("AnimateLoop") == true then
                anyOn = true
                break
            end
        end
        local target = not anyOn
        ctx.ChangeHistoryService:SetWaypoint("Part-Icles: Before Toggle AnimateLoop")
        for _, item in ipairs(animateItems) do
            pcall(function()
                item:SetAttribute("AnimateLoop", target)
            end)
            if target and ctx.Part.ActiveAnimates and not ctx.Part.ActiveAnimates[item] then
                pcall(function()
                    ctx.Part:EmitAnimate(item)
                end)
            end
        end
        ctx.ChangeHistoryService:SetWaypoint("Part-Icles: Toggle AnimateLoop")
    end
}

-- Emit

Actions.ToggleEnable = {
    displayName = "Toggle Enable",
    description = "Toggle Enabled on selected items. Animate-mode items toggle AnimateLoop; Emit-mode items + raw PEs/Trails toggle Enabled. One shortcut covers both modes.",
    category = "Emit",
    implemented = true,
    -- toggleEnableAll is the toolbar's own path (duration clear, icons, panel toggles).
    handler = function(ctx)
        if ctx and ctx.UI and ctx.UI.toggleEnableAll then
            ctx.UI.toggleEnableAll()
        end
    end
}

-- toggleAutoEmit is the toolbar's own path.
Actions.ToggleAutoEmit = {
    displayName = "Toggle AutoEmit",
    description = "Start/stop the AutoEmit cycle on the current selection",
    category = "Emit",
    implemented = true,
    handler = function(ctx)
        if ctx and ctx.UI and ctx.UI.toggleAutoEmit then
            ctx.UI.toggleAutoEmit()
        end
    end
}

Actions.EmitNow = {
    displayName = "Emit Now",
    description = "Trigger one-off emit on the current selection (same as the Emit button)",
    category = "Emit",
    implemented = true,
    -- ctx.doEmitOnce is the Emit button's dispatch (init.server.lua), shared with
    -- AutoEmit.
    handler = function(ctx)
        if not ctx or not ctx.doEmitOnce then
            return
        end
        if
            not next(ctx.currentValidParents)
            and #ctx.selectedPEs == 0
            and #ctx.selectedTrails == 0
            and #(ctx.selectedBeamNatives or {}) == 0
        then
            Log.warn("Part-Icles: Nothing to emit")
            return
        end
        ctx.doEmitOnce(ctx.currentValidParents, ctx.selectedPEs, ctx.selectedTrails, ctx.selectedBeamNatives)
    end
}

Actions.StopEmit = {
    displayName = "Stop Emits",
    description = "Stop all active emissions on the current selection, cancel AutoEmit if running, and put every Reactor back as it was built",
    category = "Emit",
    implemented = true,
    -- Cancels AutoEmit first, disables every transformed item under the selection, and
    -- turns off raw selected PEs and Trails.
    handler = function(ctx)
        if not ctx or not ctx.Part then
            return
        end
        -- Cancelled first so its next tick does not emit again.
        if ctx.AutoEmitActive then
            ctx.AutoEmitActive = false
            if ctx._autoEmitThread then
                pcall(task.cancel, ctx._autoEmitThread)
                ctx._autoEmitThread = nil
            end
            if ctx.UI and ctx.UI.setAutoEmitLit then
                ctx.UI.setAutoEmitLit(false)
            end
            if ctx.UI and ctx.UI.StatusDot and ctx.UIBuilder and ctx.UIBuilder.Theme then
                ctx.UI.StatusDot.BackgroundColor3 = ctx.UIBuilder.Theme.DarkGold
            end
        end
        for _, item in pairs(ctx.currentValidParents or {}) do
            if item:GetAttribute("Transformed") then
                ctx.Part:Disable(item)
            end
            -- Descendants, so Folder and Model selections stop nested items.
            for _, desc in ipairs(item:GetDescendants()) do
                if desc:GetAttribute("Transformed") then
                    ctx.Part:Disable(desc)
                end
            end
        end
        for _, pe in ipairs(ctx.selectedPEs or {}) do
            pcall(function()
                pe.Enabled = false
            end)
        end
        for _, trail in ipairs(ctx.selectedTrails or {}) do
            pcall(function()
                trail.Enabled = false
            end)
        end
        for _, beam in ipairs(ctx.selectedBeamNatives or {}) do
            pcall(function()
                beam.Enabled = false
            end)
        end
        -- A Reactor is usually pushed by a Force that is selected in its place: all of
        -- them go back.
        ctx.Part:RestoreAllReactors()
    end
}

-- Editor

Actions.OpenGraphEditor = {
    displayName = "Open Graph Editor",
    description = "Open the Graph editor for the focused property (requires focus tracking  -  pending impl)",
    category = "Editor",
    implemented = false,
    -- Stub: needs ctx._lastGraphFocus = {item, propKey}, stamped when a graph input gains
    -- focus.
    handler = function(ctx)
        Log.warn("[Part-Icles Actions] OpenGraphEditor: requires focus-tracking infrastructure (v2)")
    end
}

Actions.OpenColorPicker = {
    displayName = "Open Color Picker",
    description = "Open the Color picker for the focused color property (requires focus tracking  -  pending impl)",
    category = "Editor",
    implemented = false,
    -- Stub: needs ctx._lastColorFocus, stamped when a colour swatch or hex input gains
    -- focus.
    handler = function(ctx)
        Log.warn("[Part-Icles Actions] OpenColorPicker: requires focus-tracking infrastructure (v2)")
    end
}

-- Selection

-- Direct: N alone opens it.
Actions.RenameSelection = {
    displayName = "Rename Selection",
    description = "Name every selected object at once by a pattern: {name} or $, {n} or *, {a}, {class}, {parent}",
    category = "Selection",
    implemented = true,
    direct = true,
    default = { key = "N", ctrl = false, alt = false, shift = false, meta = false },
    handler = function(ctx)
        _runUI(ctx, "openRename")
    end
}

-- Workspaces

-- Direct actions. Modules/Workspaces runs them from its own input listener, so the keys
-- work while the plugin UI is hidden.
local function workspaceAction(workspaceKey, displayName, description)
    return {
        displayName = displayName,
        description = description,
        category = "Workspaces",
        implemented = true,
        direct = true,
        workspaceKey = workspaceKey,
        default = WorkspaceKeys.DEFAULTS[workspaceKey],
        handler = function()
            Workspaces.run(workspaceKey)
        end
    }
end

Actions.WorkspaceNext =
    workspaceAction("next", "Next Workspace", "Go to the next workspace; makes one when there is only one")
Actions.WorkspaceSend = workspaceAction("send", "Send Window", "Send the window under the cursor to the next workspace")
Actions.WorkspaceNew = workspaceAction("new", "New Workspace", "Add a workspace after the current one")
Actions.WorkspaceMerge = workspaceAction("merge", "Merge Left", "Merge the current workspace into the one on its left")
Actions.WorkspaceBar = workspaceAction("bar", "Hide / Show Bar", "Hide or show the bar that lists the workspaces")

return Actions
