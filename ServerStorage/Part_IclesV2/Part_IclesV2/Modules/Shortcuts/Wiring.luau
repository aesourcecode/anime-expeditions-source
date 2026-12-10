--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Wiring  -  ShortcutKey panel state machine

    The Shortcuts panel: a row per implemented action (filtered by the search box), with a Bind
    button that captures the next key and an X that clears it, plus the leader row and Reset.
      require(Wiring)(deps) -> mod: open, close, isOpen, isCapturing, captureHoldsKeys, populate,
        reset, ensureSettings, getSettings, setOnChanged, destroy
      deps: ctx (plugin, Actions), panel = {panel, scrollList, searchBox, resetBtn, headerCloseBtn,
        leaderLabel, leaderSetBtn, leaderClearBtn}, Bindings, Connections, Widgets, Theme
    A capture ends on Esc, on a valid key (a modifier alone waits for one), or on another row's
    Bind. A combo another action holds on the same press moves to the new action, and the old row
    says so for 3 s. Every save calls the setOnChanged callback (Runtime rebuilds its index).
    Reset takes a second click within 3 s: chords unbound, direct actions back on their defaults.
    Direct actions (`direct = true`: the workspace keys) are bound without the leader.
    Shortcuts/WorkspaceKeys asks captureHoldsKeys() before acting, so the press that binds a key
    does not also run it. Settings load on first use, as Runtime reads them before the panel opens.
]]

local Log = require(script.Parent.Parent.Part.Log)

local UserInputService = game:GetService("UserInputService")

return function(deps)
    local ctx = deps.ctx
    local plugin = ctx.plugin
    local Actions = ctx.Actions
    local panel = deps.panel.panel
    local scrollList = deps.panel.scrollList
    local searchBox = deps.panel.searchBox
    local resetBtn = deps.panel.resetBtn
    local leaderLabel = deps.panel.leaderLabel
    local leaderSetBtn = deps.panel.leaderSetBtn
    local leaderClearBtn = deps.panel.leaderClearBtn
    local Bindings = deps.Bindings
    local Widgets = deps.Widgets
    local Theme = deps.Theme
    local Connections = deps.Connections

    local W = Widgets
    local T = Theme
    local mod = {}

    local _settings -- Bindings.load's table
    local _open = false
    local _captureActionId = nil
    local _captureConn = nil
    -- When the last capture ended. The press that ends a capture reaches the other input
    -- listeners in the same frame, in an order the engine does not promise.
    local _captureEndedAt = -math.huge
    local CAPTURE_SETTLE_SECONDS = 0.1
    -- Declared here so _startCapture can stop a leader capture.
    local _leaderCapturing = false
    local _leaderCaptureConn = nil
    local _rows = {} -- actionId -> {frame, comboLabel, bindBtn, unbindBtn}
    local _conflictTimer = nil
    local _destroyed = false
    -- Runtime's callback, fired after every save (bind, clear, reset, leader).
    local _onChanged = nil
    local function _fireChanged()
        if _onChanged then
            pcall(_onChanged)
        end
    end
    -- Labels say Cmd instead of Win when the plugin setting DisplayCmdAsMeta is true (the
    -- plugin API cannot tell the OS); read on every open.
    local _isMac = false
    local function _refreshIsMac()
        local v = plugin:GetSetting("DisplayCmdAsMeta")
        _isMac = (type(v) == "boolean") and v or false
    end

    -- The leader an action's combo is shown and captured with: none for a direct action.
    local function _leaderFor(actionId)
        if Bindings.isDirect(Actions, actionId) then
            return false
        end
        return Bindings.getLeaderKey(_settings)
    end

    local function _stopCapture(reason)
        if _captureConn then
            _captureConn:Disconnect()
            _captureConn = nil
            _captureEndedAt = os.clock()
        end
        _captureActionId = nil
        -- Rebuilding the rows restores their labels.
        mod.populate()
    end

    -- {actionId, expiresAt, message}: populate shows the message in red on that row until
    -- expiresAt.
    local _conflictNotice = nil

    local function _commitCombo(actionId, combo)
        -- nil when an InputBegan in flight races _stopCapture.
        if type(actionId) ~= "string" or actionId == "" then
            return false
        end
        if not Bindings.isValidCombo(combo) then
            return false
        end
        mod.ensureSettings()
        local owner = Bindings.findOwner(_settings, combo, Actions, actionId)
        if owner and owner ~= actionId then
            Log.warn(
                ("[Part-Icles Shortcuts] %s overrides previous binding %s -> %s"):format(
                    tostring(actionId),
                    tostring(owner),
                    Bindings.formatCombo(combo, _isMac, _leaderFor(actionId))
                )
            )
            Bindings.clear(_settings, Actions, owner)
            -- The row that lost its binding says so for 3 s.
            local newName = (Actions[actionId] and Actions[actionId].displayName) or actionId
            _conflictNotice = {
                actionId = owner,
                expiresAt = os.clock() + 3,
                message = "Reassigned to " .. newName
            }
            if _conflictTimer then
                pcall(task.cancel, _conflictTimer)
                _conflictTimer = nil
            end
            _conflictTimer = task.delay(3, function()
                _conflictTimer = nil
                if _destroyed then
                    return
                end
                if _conflictNotice and _conflictNotice.actionId == owner then
                    _conflictNotice = nil
                    mod.populate()
                end
            end)
        end
        Bindings.assign(_settings, actionId, combo)
        Bindings.save(plugin, _settings)
        _fireChanged()
        return true
    end

    local function _startCapture(actionId)
        -- Any armed capture stops first, or a double-click would leave its listener
        -- alive.
        if _captureConn then
            _stopCapture("rearm")
        end
        -- A leader capture stops too: the next key must commit as a chord.
        if _leaderCaptureConn then
            _leaderCaptureConn:Disconnect()
            _leaderCaptureConn = nil
            _leaderCapturing = false
            -- _refreshLeaderLabel is defined below this function.
            if leaderLabel then
                local lk = Bindings.getLeaderKey(_settings)
                leaderLabel.Text = lk == false and "Leader: (none)" or ("Leader: " .. tostring(lk))
                leaderLabel.TextColor3 = lk == false and T.MutedGold or T.BrightGold
            end
        end
        _captureActionId = actionId
        local row = _rows[actionId]
        if row and row.comboLabel then
            local leaderName = _leaderFor(actionId)
            local hint = leaderName == false and "Press key... (Esc cancels)"
                or ("Press key... (hold " .. tostring(leaderName) .. " + key; Esc cancels)")
            row.comboLabel.Text = hint
        end
        -- Pinned here, so an InputBegan in flight when _stopCapture clears
        -- _captureActionId still commits to the right action.
        local capturingActionId = actionId
        -- InputBegan sees combos Studio binds too; modifiers are read with IsKeyDown.
        _captureConn = UserInputService.InputBegan:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.Keyboard then
                return
            end
            -- Escape cancels even with a TextBox focused; other keys typed in a TextBox
            -- are not chords.
            if input.KeyCode == Enum.KeyCode.Escape then
                _stopCapture("escape")
                return
            end
            if UserInputService:GetFocusedTextBox() then
                return
            end
            -- The leader is held first, so its own press is never the chord key.
            local leaderName = Bindings.getLeaderKey(_settings)
            if leaderName ~= false and input.KeyCode.Name == leaderName then
                return
            end
            local kcName = input.KeyCode.Name
            -- Built as Runtime's _buildComboFromInput builds it, so the comboKeys match.
            local combo = {
                key = kcName,
                ctrl = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
                    or UserInputService:IsKeyDown(Enum.KeyCode.RightControl),
                alt = UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt)
                    or UserInputService:IsKeyDown(Enum.KeyCode.RightAlt),
                shift = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
                    or UserInputService:IsKeyDown(Enum.KeyCode.RightShift),
                meta = false
            }
            -- pcall: LeftMeta is missing on some Studio runtimes.
            pcall(function()
                combo.meta = UserInputService:IsKeyDown(Enum.KeyCode.LeftMeta)
                    or UserInputService:IsKeyDown(Enum.KeyCode.RightMeta)
            end)
            if not Bindings.isValidCombo(combo) then
                return
            end -- a modifier alone: wait for the key
            if _commitCombo(capturingActionId, combo) then
                _stopCapture("commit")
            end
        end)
        -- Through ConnectionManager too, so unloading mid-capture disconnects it.
        if Connections then
            Connections["ShortcutsCapture"] = _captureConn
        end
    end

    -- Leader capture: like chord capture, but a KeyCode alone, no modifiers.

    local function _refreshLeaderLabel()
        if not leaderLabel then
            return
        end
        local lk = Bindings.getLeaderKey(_settings)
        if lk == false then
            leaderLabel.Text = "Leader: (none)"
            leaderLabel.TextColor3 = T.MutedGold
        else
            leaderLabel.Text = "Leader: " .. tostring(lk)
            leaderLabel.TextColor3 = T.BrightGold
        end
    end

    local function _stopLeaderCapture(_reason)
        if _leaderCaptureConn then
            _leaderCaptureConn:Disconnect()
            _leaderCaptureConn = nil
            _captureEndedAt = os.clock()
        end
        _leaderCapturing = false
        _refreshLeaderLabel()
    end

    -- A modifier as leader would leave no key to press with it.
    local LEADER_MODIFIER_REJECT = {
        LeftControl = true,
        RightControl = true,
        LeftAlt = true,
        RightAlt = true,
        LeftShift = true,
        RightShift = true,
        LeftMeta = true,
        RightMeta = true,
        LeftSuper = true,
        RightSuper = true
    }

    local function _startLeaderCapture()
        if _leaderCaptureConn then
            _stopLeaderCapture("rearm")
        end
        -- Stops a chord capture, or the next key would bind both.
        if _captureConn then
            _stopCapture("leader-rearm")
        end
        mod.ensureSettings()
        _leaderCapturing = true
        if leaderLabel then
            leaderLabel.Text = "Press leader key... (Esc cancels)"
            leaderLabel.TextColor3 = T.BrightGold
        end
        _leaderCaptureConn = UserInputService.InputBegan:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.Keyboard then
                return
            end
            if input.KeyCode == Enum.KeyCode.Escape then
                _stopLeaderCapture("escape")
                return
            end
            if UserInputService:GetFocusedTextBox() then
                return
            end
            local kcName = input.KeyCode.Name
            if LEADER_MODIFIER_REJECT[kcName] then
                return
            end
            local clean, ok = Bindings.isValidLeader(kcName)
            if not ok then
                return
            end
            _settings.leaderKey = clean
            -- A direct action on the new leader's key gives it up.
            Bindings.normalize(_settings, Actions)
            Bindings.save(plugin, _settings)
            _fireChanged()
            _stopLeaderCapture("commit")
            mod.populate() -- chords show the new leader
        end)
        if Connections then
            Connections["ShortcutsLeaderCapture"] = _leaderCaptureConn
        end
    end

    local function _clearLeader()
        mod.ensureSettings()
        if _leaderCaptureConn then
            _stopLeaderCapture("clear")
        end
        _settings.leaderKey = false
        -- Without a leader a combo has one owner: a chord keeps it over a direct action.
        Bindings.normalize(_settings, Actions)
        Bindings.save(plugin, _settings)
        _fireChanged()
        _refreshLeaderLabel()
        mod.populate()
    end

    local function _makeRow(parent, actionId, def, layoutOrder)
        -- Row height 24, as the Settings panel's rows.
        local row = Instance.new("Frame")
        row.Name = "Row_" .. actionId
        row.BackgroundTransparency = 1
        row.Size = UDim2.new(1, -4, 0, 24)
        row.LayoutOrder = layoutOrder
        row.Parent = parent

        -- Name 130 px; the combo fills the rest but the 74 px the Bind and X buttons take
        -- on the right.
        local nameBlob = W.makeBlob("Name", row, UDim2.new(0, 130, 1, -2))
        nameBlob.Position = UDim2.new(0, 0, 0, 1)
        W.addPadding(nameBlob, 6, 4, 0, 0)
        local nameLabel = W.makeLabel("L", nameBlob, def.displayName or actionId, T.MutedGold, T.Font, 10)
        nameLabel.TextXAlignment = Enum.TextXAlignment.Left
        nameLabel.TextTruncate = Enum.TextTruncate.AtEnd

        local comboBlob = W.makeBlob("Combo", row, UDim2.new(1, -208, 1, -2))
        comboBlob.Position = UDim2.new(0, 134, 0, 1)
        W.addPadding(comboBlob, 6, 4, 0, 0)
        local comboLabel = W.makeLabel("L", comboBlob, "(unbound)", T.BrightGold, T.Font, 10)
        comboLabel.TextXAlignment = Enum.TextXAlignment.Left
        comboLabel.TextTruncate = Enum.TextTruncate.AtEnd

        -- Anchored right: X at -4, Bind at -(4 + 22 + 4).
        local unbindBtn = W.makeButton("Unbind_" .. actionId, row, "X", UDim2.new(0, 22, 1, -4), T.DarkGold)
        unbindBtn.AnchorPoint = Vector2.new(1, 0)
        unbindBtn.Position = UDim2.new(1, -4, 0, 2)
        unbindBtn.TextSize = 10

        local bindBtn = W.makeButton("Bind_" .. actionId, row, "Bind", UDim2.new(0, 40, 1, -4), T.DarkGold)
        bindBtn.AnchorPoint = Vector2.new(1, 0)
        bindBtn.Position = UDim2.new(1, -30, 0, 2)
        bindBtn.TextSize = 10

        bindBtn.Activated:Connect(function()
            _startCapture(actionId)
        end)
        unbindBtn.Activated:Connect(function()
            -- Stops any capture, not just this row's: populate is about to destroy its
            -- prompt.
            if _captureConn then
                _stopCapture("unbind")
            end
            Bindings.clear(_settings, Actions, actionId)
            Bindings.save(plugin, _settings)
            _fireChanged()
            mod.populate()
        end)

        _rows[actionId] = {
            frame = row,
            comboLabel = comboLabel,
            bindBtn = bindBtn,
            unbindBtn = unbindBtn
        }
        return row
    end

    local function _makeCategoryHeader(parent, name, layoutOrder, text)
        local hdr = Instance.new("Frame")
        hdr.Name = "Cat_" .. name
        hdr.BackgroundTransparency = 1
        hdr.Size = UDim2.new(1, -4, 0, 20)
        hdr.LayoutOrder = layoutOrder
        hdr.Parent = parent
        W.addPadding(hdr, 4, 0, 4, 0)
        local lbl = W.makeLabel("L", hdr, text or name, T.Gold, T.Font, 11)
        lbl.TextXAlignment = Enum.TextXAlignment.Left
    end

    function mod.populate()
        for _, child in ipairs(scrollList:GetChildren()) do
            if
                child:IsA("Frame")
                or (child:IsA("TextLabel") and child.Name:sub(1, 4) == "Cat_")
                or child.Name == "Placeholder"
            then
                child:Destroy()
            end
        end
        _rows = {}
        local filter = (searchBox and searchBox.Text or ""):lower()
        -- Group by category, in this order.
        local categoryOrder = { "UI", "Tools", "Edit", "Animate", "Emit", "Editor", "Selection", "Workspaces" }
        local byCat = {}
        for actionId, def in pairs(Actions) do
            if def.implemented == true then
                local matchesFilter = filter == ""
                    or (def.displayName or actionId):lower():find(filter, 1, true) ~= nil
                    or actionId:lower():find(filter, 1, true) ~= nil
                if matchesFilter then
                    local cat = def.category or "Other"
                    byCat[cat] = byCat[cat] or {}
                    table.insert(byCat[cat], { actionId = actionId, def = def })
                end
            end
        end
        local layoutOrder = 0
        for _, cat in ipairs(categoryOrder) do
            local rows = byCat[cat]
            if rows and #rows > 0 then
                -- A category of direct actions says so: its rows show a key without the
                -- leader.
                local headerText = cat
                if rows[1].def.direct then
                    headerText = cat .. "  (key alone, no leader)"
                end
                _makeCategoryHeader(scrollList, cat, layoutOrder, headerText)
                layoutOrder = layoutOrder + 1
                table.sort(rows, function(a, b)
                    return a.actionId < b.actionId
                end)
                for _, entry in ipairs(rows) do
                    _makeRow(scrollList, entry.actionId, entry.def, layoutOrder)
                    -- An active conflict notice shows instead of the combo, in red.
                    local combo = _settings.bindings[entry.actionId]
                    local cl = _rows[entry.actionId].comboLabel
                    if
                        _conflictNotice
                        and _conflictNotice.actionId == entry.actionId
                        and os.clock() < _conflictNotice.expiresAt
                    then
                        cl.Text = _conflictNotice.message
                        cl.TextColor3 = Color3.fromRGB(220, 80, 80)
                    else
                        cl.Text = combo and Bindings.formatCombo(combo, _isMac, _leaderFor(entry.actionId))
                            or "(unbound)"
                        cl.TextColor3 = T.MutedGold
                    end
                    layoutOrder = layoutOrder + 1
                end
            end
        end
    end

    function mod.ensureSettings()
        if _settings == nil then
            -- An error in load() must not stop the plugin's start: fall back to fresh
            -- bindings.
            local ok, result = pcall(Bindings.load, plugin, Actions)
            if ok and type(result) == "table" then
                _settings = result
            else
                Log.warn("[Part-Icles Shortcuts] Bindings.load failed; using defaults: " .. tostring(result))
                _settings = {
                    version = Bindings.VERSION,
                    overlayEnabled = true,
                    bindings = Bindings._copyDefaults(),
                    unbound = {}
                }
                pcall(Bindings.normalize, _settings, Actions)
            end
        end
        return _settings
    end

    local _resetArmed = false
    local _resetArmedAt = 0
    local _resetConfirmWindow = 3
    local _resetOriginalText = resetBtn and resetBtn.Text or "Reset all"
    local function _disarmReset()
        _resetArmed = false
        if resetBtn then
            resetBtn.Text = _resetOriginalText
        end
    end
    function mod.reset()
        mod.ensureSettings()
        Bindings.reset(_settings, Actions)
        Bindings.save(plugin, _settings)
        _disarmReset()
        -- A key pressed after Reset must not bind the row just cleared.
        if _captureConn then
            _stopCapture("reset")
        end
        _fireChanged()
        mod.populate()
    end
    local function _onResetClick()
        if not _open then
            return
        end
        if _resetArmed and (os.clock() - _resetArmedAt) <= _resetConfirmWindow then
            mod.reset()
            return
        end
        _resetArmed = true
        _resetArmedAt = os.clock()
        if resetBtn then
            resetBtn.Text = "Click again to confirm"
        end
        task.delay(_resetConfirmWindow, function()
            -- Skips when Reset already ran or a later click armed it again.
            if _resetArmed and (os.clock() - _resetArmedAt) >= _resetConfirmWindow - 0.05 then
                _disarmReset()
            end
        end)
    end

    function mod.open()
        if _open then
            return
        end
        _open = true
        mod.ensureSettings()
        _refreshIsMac() -- DisplayCmdAsMeta may have changed
        _refreshLeaderLabel()
        panel.Visible = true
        mod.populate()
    end

    function mod.close()
        if not _open then
            return
        end
        _open = false
        _stopCapture("close")
        _stopLeaderCapture("close")
        _disarmReset()
        panel.Visible = false
    end

    -- Plugin unload: cancels the conflict timer and any capture's listener.
    function mod.destroy()
        _destroyed = true
        if _captureConn then
            _captureConn:Disconnect()
            _captureConn = nil
        end
        _captureActionId = nil
        if _leaderCaptureConn then
            _leaderCaptureConn:Disconnect()
            _leaderCaptureConn = nil
        end
        _leaderCapturing = false
        if _conflictTimer then
            pcall(task.cancel, _conflictTimer)
            _conflictTimer = nil
        end
        _conflictNotice = nil
    end

    function mod.isOpen()
        return _open
    end
    function mod.isCapturing()
        return _captureActionId ~= nil or _leaderCapturing
    end

    -- True while a key press belongs to a capture: one is armed, or one just ended.
    function mod.captureHoldsKeys()
        if mod.isCapturing() then
            return true
        end
        return os.clock() - _captureEndedAt < CAPTURE_SETTLE_SECONDS
    end

    function mod.getSettings()
        return mod.ensureSettings()
    end

    function mod.setOnChanged(callback)
        _onChanged = callback
    end

    -- Through ConnectionManager, so plugin teardown disconnects them.
    if Connections then
        if searchBox then
            Connections["ShortcutsSearchChanged"] = searchBox:GetPropertyChangedSignal("Text"):Connect(function()
                if _open then
                    mod.populate()
                end
            end)
        end
        if resetBtn then
            Connections["ShortcutsReset"] = resetBtn.Activated:Connect(_onResetClick)
        end
        if leaderSetBtn then
            Connections["ShortcutsLeaderSet"] = leaderSetBtn.Activated:Connect(_startLeaderCapture)
        end
        if leaderClearBtn then
            Connections["ShortcutsLeaderClear"] = leaderClearBtn.Activated:Connect(_clearLeader)
        end
    else
        -- Without Connections (Bootstrap always passes them) these never disconnect.
        Log.warn("[Part-Icles Shortcuts] Wiring built without Connections  -  search/reset signals are dangling")
        if searchBox then
            searchBox:GetPropertyChangedSignal("Text"):Connect(function()
                if _open then
                    mod.populate()
                end
            end)
        end
        if resetBtn then
            resetBtn.Activated:Connect(_onResetClick)
        end
        if leaderSetBtn then
            leaderSetBtn.Activated:Connect(_startLeaderCapture)
        end
        if leaderClearBtn then
            leaderClearBtn.Activated:Connect(_clearLeader)
        end
    end

    return mod
end
