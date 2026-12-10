--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    InventoryAutosave  -  every AUTOSAVE_INTERVAL seconds, when the local inventory changed, shows a
    countdown banner (Now / Skip), then writes the export into ServerStorage._PartIclesInventoryAutosave
    (tagged ExportPart_Icle, which Import scans for). The explicit-save backup is untouched. Ends when
    the plugin ScreenGui is destroyed.
]]

local Log = require(script.Parent.Part.Log)

local AUTOSAVE_INTERVAL = 30 * 60
local COUNTDOWN = 30
local MODULE_NAME = "_PartIclesInventoryAutosave"
local HASH_YIELD_EVERY = 200000

return function(ctx, deps)
    local LocalInventoryData = deps.LocalInventoryData
    local ChangeHistoryService = deps.ChangeHistoryService
    local lastHash = nil

    local function alive()
        return ctx.UI ~= nil and ctx.UI.ScreenGui ~= nil and ctx.UI.ScreenGui.Parent ~= nil
    end

    -- FNV-1a over the export text, yielding periodically so a large inventory never
    -- hitches a frame.
    local function hashOf(text)
        local h = 2166136261
        for i = 1, #text do
            h = bit32.bxor(h, string.byte(text, i))
            h = (h * 16777619) % 4294967296
            if i % HASH_YIELD_EVERY == 0 then
                task.wait()
            end
        end
        return #text .. ":" .. h
    end

    -- Same shape the Export button produces: plain JSON when it fits, else the PICZ:
    -- compressed form.
    local function exportText(json)
        if #json <= LocalInventoryData.getMaxTextbox() then
            return json
        end
        return LocalInventoryData.compressExport(json)
    end

    local function writeModule(text)
        local serverStorage = game:GetService("ServerStorage")
        local mod = serverStorage:FindFirstChild(MODULE_NAME)
        ChangeHistoryService:SetWaypoint("Part-Icles: Before Inventory Autosave")
        if not mod or not mod:IsA("ModuleScript") then
            -- Taken out, not destroyed: Studio's undo gives back only what was not
            -- destroyed.
            if mod then
                mod.Parent = nil
            end
            mod = Instance.new("ModuleScript")
            mod.Name = MODULE_NAME
            mod:SetAttribute("ExportPart_Icle", true)
        end
        -- A fresh write is importable again by everyone (Import stamps UsedBy_<uid> after
        -- a read).
        for name in pairs(mod:GetAttributes()) do
            if string.sub(name, 1, 7) == "UsedBy_" then
                mod:SetAttribute(name, nil)
            end
        end
        mod.Source = text
        mod.Parent = serverStorage
        ChangeHistoryService:SetWaypoint("Part-Icles: Inventory Autosave")
    end

    -- Non-modal top banner with a countdown; resolves true (save) or false (skip).
    local function prompt()
        local coreGui = game:GetService("CoreGui")
        local existing = coreGui:FindFirstChild("PartIclesAutosave")
        if existing then
            existing:Destroy()
        end
        local banner = Instance.new("ScreenGui")
        banner.Name = "PartIclesAutosave"
        banner.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        banner.Parent = coreGui
        local frame = Instance.new("Frame")
        frame.BackgroundColor3 = Color3.fromRGB(60, 50, 20)
        frame.BackgroundTransparency = 0.1
        frame.Size = UDim2.new(1, 0, 0, 32)
        frame.BorderSizePixel = 0
        frame.Parent = banner
        local label = Instance.new("TextLabel")
        label.BackgroundTransparency = 1
        label.Size = UDim2.new(1, -160, 1, 0)
        label.Position = UDim2.new(0, 12, 0, 0)
        label.TextColor3 = Color3.new(1, 1, 1)
        label.Font = Enum.Font.GothamBold
        label.TextSize = 12
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Parent = frame
        local decision = nil
        local function makeButton(text, x, value)
            local btn = Instance.new("TextButton")
            btn.BackgroundTransparency = 1
            btn.Text = text
            btn.TextColor3 = Color3.fromRGB(255, 230, 160)
            btn.Font = Enum.Font.GothamBold
            btn.TextSize = 11
            btn.Size = UDim2.new(0, 60, 1, 0)
            btn.Position = UDim2.new(1, x, 0, 0)
            btn.Parent = frame
            btn.Activated:Connect(function()
                decision = value
            end)
        end
        makeButton("Now", -140, true)
        makeButton("Skip", -70, false)
        local deadline = os.clock() + COUNTDOWN
        while decision == nil and alive() do
            local left = math.max(0, math.ceil(deadline - os.clock()))
            label.Text = ("Part-Icles: autosaving the local inventory to ServerStorage in %ds"):format(left)
            if left <= 0 then
                decision = true
            end
            task.wait(0.25)
        end
        banner:Destroy()
        return decision == true
    end

    task.spawn(function()
        local baseline = LocalInventoryData.exportJSON()
        lastHash = hashOf(baseline)
        while alive() do
            task.wait(AUTOSAVE_INTERVAL)
            if not alive() then
                break
            end
            local json = LocalInventoryData.exportJSON()
            local currentHash = hashOf(json)
            if currentHash ~= lastHash and json ~= "{}" then
                if prompt() and alive() then
                    local ok, err = pcall(writeModule, exportText(json))
                    if ok then
                        lastHash = currentHash
                    else
                        Log.warn("[Part-Icles] inventory autosave failed: " .. tostring(err))
                    end
                end
            end
        end
    end)
end
