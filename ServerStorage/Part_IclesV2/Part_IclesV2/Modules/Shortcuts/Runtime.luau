--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Runtime  -  ShortcutKey UIS dispatch

    Turns key presses into actions through an index comboKey -> actionId, built from
    wiring.getSettings() and rebuilt after every save (wiring.setOnChanged).
      start(deps) -> {stop}; deps: ctx (Actions), wiring (getSettings, isOpen, isCapturing,
        captureHoldsKeys, setOnChanged), Bindings, Connections, dispatcher, workspacesLabel
        (optional: the Settings panel's Workspaces row).
    Leader: while the leader key (default P, set in Settings, or none) is held, each other key
    pressed fires its chord, so one hold can fire several actions. The leader alone fires nothing.
    Direct actions fire on their key alone, never while the leader is held. The workspace keys go to
    Shortcuts/WorkspaceKeys instead, which Modules/Workspaces reads from its own listener.
    Gates: nothing fires while a shortcut is being captured or a TextBox has focus; while the
    Shortcuts panel is open only ToggleShortcuts (to close it) and ToggleUI (to show a hidden UI) do.
    gameProcessedEvent is not used: Studio sets it for nearly every key in Edit mode.
]]

local Log = require(script.Parent.Parent.Part.Log)
local WorkspaceKeys = require(script.Parent.WorkspaceKeys)

local UserInputService = game:GetService("UserInputService")

-- The keys the Settings panel's Workspaces row names, by their WorkspaceKeys name.
local WORKSPACE_ROW_KEYS = { "next", "new", "merge" }

-- Used when the saved leader is no KeyCode name.
local DEFAULT_LEADER_KEYCODE = Enum.KeyCode.P

local Runtime = {}

function Runtime.start(deps)
    local ctx = deps.ctx
    local wiring = deps.wiring
    local Bindings = deps.Bindings
    local Connections = deps.Connections
    local dispatcher = deps.dispatcher

    local runtime = {}
    local _index = {} -- comboKey -> actionId
    local _directIndex = {} -- comboKey -> a direct actionId that is no workspace key

    function runtime._rebuildIndex()
        _index = {}
        _directIndex = {}
        local settings = wiring.getSettings()
        if not settings or settings.overlayEnabled == false then
            return
        end
        local Actions = ctx.Actions
        for actionId, combo in pairs(settings.bindings or {}) do
            local def = Actions and Actions[actionId]
            -- Stub actions are left out; Dispatcher checks again when firing.
            if def and def.implemented == true and not def.direct and Bindings.isValidCombo(combo) then
                _index[Bindings.comboKey(combo)] = actionId
            elseif
                def
                and def.implemented == true
                and def.direct
                and not def.workspaceKey
                and Bindings.isValidCombo(combo)
            then
                _directIndex[Bindings.comboKey(combo)] = actionId
            end
        end
    end

    -- Hands the workspace keys to Shortcuts/WorkspaceKeys and names them on the Settings
    -- row.
    function runtime._pushWorkspaceKeys()
        local settings = wiring.getSettings()
        if not settings then
            return
        end
        local combos = {}
        for actionId, def in pairs(ctx.Actions or {}) do
            local combo = settings.bindings[actionId]
            if def.workspaceKey and combo and Bindings.isValidCombo(combo) then
                combos[def.workspaceKey] = combo
            end
        end
        WorkspaceKeys.set(combos, Bindings.getLeaderKey(settings))

        local rowLabel = deps.workspacesLabel
        if not rowLabel then
            return
        end
        local names = {}
        for _, workspaceKey in ipairs(WORKSPACE_ROW_KEYS) do
            if combos[workspaceKey] then
                table.insert(names, Bindings.formatCombo(combos[workspaceKey], false, false))
            end
        end
        if #names > 0 then
            rowLabel.Text = "Workspaces ( " .. table.concat(names, "  ") .. " )"
        else
            rowLabel.Text = "Workspaces"
        end
    end

    -- Built as Wiring's capture builds it, so the comboKey matches the saved one.
    local function _buildComboFromInput(input)
        local combo = {
            key = input.KeyCode.Name,
            ctrl = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
                or UserInputService:IsKeyDown(Enum.KeyCode.RightControl),
            alt = UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt) or UserInputService:IsKeyDown(Enum.KeyCode.RightAlt),
            shift = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
                or UserInputService:IsKeyDown(Enum.KeyCode.RightShift),
            meta = false
        }
        pcall(function()
            combo.meta = UserInputService:IsKeyDown(Enum.KeyCode.LeftMeta)
                or UserInputService:IsKeyDown(Enum.KeyCode.RightMeta)
        end)
        return combo
    end

    -- The leader's KeyCode, or nil with no leader.
    local function _currentLeaderKeyCode()
        local settings = wiring.getSettings()
        local lk = Bindings.getLeaderKey(settings)
        if lk == false then
            return nil
        end
        local ok, kc = pcall(function()
            return Enum.KeyCode[lk]
        end)
        if ok and kc then
            return kc
        end
        return DEFAULT_LEADER_KEYCODE
    end

    -- True with no leader, so chords fire on their key alone.
    local function _isLeaderHeld()
        local kc = _currentLeaderKeyCode()
        if kc == nil then
            return true
        end
        return UserInputService:IsKeyDown(kc)
    end

    local function _dispatchActionId(actionId)
        if not actionId then
            return
        end
        if dispatcher then
            dispatcher.dispatch(actionId)
            return
        end
        -- Without a dispatcher there is no dedup.
        Log.warn("[Part-Icles Shortcuts] Runtime built without dispatcher; firing direct (dedup absent)")
        local def = ctx.Actions and ctx.Actions[actionId]
        if def and def.implemented == true then
            local ok, err = pcall(def.handler, ctx)
            if not ok then
                Log.warn(("[Part-Icles Shortcuts] handler error for %q: %s"):format(actionId, tostring(err)))
            end
        end
    end

    function runtime._onInputBegan(input, _gameProcessedEvent)
        if input.UserInputType ~= Enum.UserInputType.Keyboard then
            return
        end
        if wiring.isCapturing and wiring.isCapturing() then
            return
        end
        if UserInputService:GetFocusedTextBox() then
            return
        end

        -- The leader alone fires nothing.
        local leaderKC = _currentLeaderKeyCode()
        if leaderKC and input.KeyCode == leaderKC then
            return
        end
        -- A direct action on its key alone: never while the leader is held, and not while
        -- the Shortcuts panel is open (it may be binding that key).
        if not (leaderKC and UserInputService:IsKeyDown(leaderKC)) then
            local pressed = _buildComboFromInput(input)
            local direct = Bindings.isValidCombo(pressed) and _directIndex[Bindings.comboKey(pressed)]
            if direct then
                if not wiring.isOpen() then
                    _dispatchActionId(direct)
                end
                return
            end
        end
        if not _isLeaderHeld() then
            return
        end
        local combo = _buildComboFromInput(input)
        if not Bindings.isValidCombo(combo) then
            return
        end
        local actionId = _index[Bindings.comboKey(combo)]
        if not actionId then
            return
        end
        -- Panel open: only ToggleShortcuts and ToggleUI (see the header).
        if wiring.isOpen() and actionId ~= "ToggleShortcuts" and actionId ~= "ToggleUI" then
            return
        end
        _dispatchActionId(actionId)
    end

    -- Bootstrap has called ensureSettings, so the settings are loaded.
    runtime._rebuildIndex()
    runtime._pushWorkspaceKeys()
    wiring.setOnChanged(function()
        runtime._rebuildIndex()
        runtime._pushWorkspaceKeys()
    end)
    WorkspaceKeys.setGate(wiring.captureHoldsKeys)

    local conn = UserInputService.InputBegan:Connect(runtime._onInputBegan)
    if Connections then
        Connections["ShortcutsRuntime"] = conn
    end

    function runtime.stop()
        if conn then
            conn:Disconnect()
            conn = nil
        end
        wiring.setOnChanged(nil)
        -- The workspace keys stay as they are: Modules/Workspaces runs on without this
        -- UI.
        WorkspaceKeys.setGate(nil)
        _index = {}
    end

    return runtime
end

return Runtime
