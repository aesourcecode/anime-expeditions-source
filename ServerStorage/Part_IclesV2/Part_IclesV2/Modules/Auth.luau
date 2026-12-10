--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- Licence check and trial tracking against the server (server/worker.js, /verify). After
-- a 14-day trial the user is unregistered: everything works, a window asks for a licence
-- once a session and a faint mark sits in the 3D view (Auth.remind). Only a blocked
-- account is locked out. Auth.check() -> result; Auth.licenceOf(result) -> "paid" |
-- "trial" | "unregistered" | "blocked" The server keeps the trial by UserId, so it
-- survives a reinstall; LocalTrialStart counts it only when there is no network.

local Log = require(script.Parent.Part.Log)
local CopyText = require(script.Parent.CopyText)
local UIBuilder = script.Parent.UIBuilder
local W = require(UIBuilder.Widgets)
local C = require(UIBuilder.Constants)
local TypeScale = require(UIBuilder.TypeScale)
local PanelSizes = require(UIBuilder.PanelSizes)
local LAYOUT = C.LAYOUT

local HttpService = game:GetService("HttpService")
local StudioService = game:GetService("StudioService")

-- Custom domain first. Some networks SNI-filter it (SslConnectFail), so workers.dev, the
-- same worker, is the fallback; the host that answers is promoted for the session.
local BASE_URLS = {
    "https://auth.qwinkleparticles2.com",
    "https://partibles-auth.qwinkletee.workers.dev"
}

-- Sent as X-Plugin-Token on /trial-claim, /usage and /asset. Every copy carries it, so it
-- is public: it only marks a request as the plugin's, and the server bounds those routes.
local PLUGIN_AUTH_TOKEN = "v35tok_d8f3a1b9c2e7"

local Auth = {}
local _plugin = nil

-- The trial the offline fallback counts; the server's is TRIAL_MS in server/worker.js:
-- keep alike.
local TRIAL_DAYS = 14
-- A licence the server confirmed is remembered this long, so a paying user offline is not
-- asked.
local PAID_SETTING = "_LicenceSeen"
local PAID_REMEMBERED = 30 * 86400
-- Licences are given in the Discord server: /whitelist checks the gamepass or the shirt,
-- and Ko-fi buyers are whitelisted by the Roblox id they send.
local BUY_URL = "https://discord.gg/8uPUJMG84"
local MARK_FADE = 0.9
local CONTINUE_WAIT = 5
local CONTINUE_TEXT = "Stay broke"
-- The reminder window shows once in a Studio session (this module lives as long as the
-- plugin).
local _askedThisSession = false
-- Settings: the first time the plugin saw this user unregistered, and how many times it
-- has asked.
local SINCE_SETTING = "_UnregisteredSince"
local TURN_SETTING = "_ReminderTurn"
-- One a session, in turn. {days} is the days since the trial ended.
local JABS = {
    "{days} past your trial and still broke?",
    "Your effects look expensive. Your wallet doesn't.",
    "One commission pays for it. You've had {days} to land one.",
    "Still broke, or hoping this popup gives up first?",
    "Imagine using it every day and still not making $20. Couldn't be you.",
    "This popup will be back next session. So will your excuses.",
    "It's been {days}. At this point you're just broke."
}

function Auth.init(pluginRef)
    _plugin = pluginRef
end

function Auth.getUserId()
    local ok, id = pcall(function()
        return StudioService:GetUserId()
    end)
    return ok and id or 0
end

function Auth.getPluginToken()
    return PLUGIN_AUTH_TOKEN
end

local _lastError = nil

-- Last transport error (SslConnectFail, DnsResolve, TimedOut...), shown on the lockout UI
-- and console.
function Auth.getLastError()
    return _lastError
end

local function promoteHost(index)
    if index > 1 then
        table.insert(BASE_URLS, 1, table.remove(BASE_URLS, index))
    end
end

-- GET from the first host that answers: the body, or nil with _lastError set.
function Auth.httpGet(path)
    for i = 1, #BASE_URLS do
        local ok, result = pcall(function()
            return HttpService:GetAsync(BASE_URLS[i] .. path)
        end)
        if ok then
            promoteHost(i)
            return result
        end
        _lastError = tostring(result)
    end
    return nil
end

-- RequestAsync with host fallback (opts.Path replaces opts.Url). Only transport errors
-- try the next host: an HTTP failure means the server was reached.
function Auth.httpRequest(opts)
    local path = opts.Path
    opts.Path = nil
    for i = 1, #BASE_URLS do
        opts.Url = BASE_URLS[i] .. path
        local ok, response = pcall(function()
            return HttpService:RequestAsync(opts)
        end)
        if ok and response then
            promoteHost(i)
            return response
        end
        _lastError = tostring(response)
    end
    return nil
end

-- Server verify. Returns {status, daysLeft} or nil on network error.
local function remoteVerify(userId)
    local response = Auth.httpGet("/verify?userId=" .. tostring(userId))
    if not response then
        return nil
    end
    local decodeOk, data = pcall(function()
        return HttpService:JSONDecode(response)
    end)
    if not decodeOk or typeof(data) ~= "table" then
        return nil
    end
    return data
end

-- After /verify answers "not_found". Returns {status, daysLeft} or nil.
local function remoteTrialClaim(userId)
    local response = Auth.httpRequest({
        Path = "/trial-claim",
        Method = "POST",
        Headers = {
            ["Content-Type"] = "application/json",
            ["X-Plugin-Token"] = PLUGIN_AUTH_TOKEN
        },
        Body = HttpService:JSONEncode({ userId = tostring(userId) })
    })
    if not response or not response.Success then
        return nil
    end
    local decodeOk, data = pcall(function()
        return HttpService:JSONDecode(response.Body)
    end)
    if not decodeOk or typeof(data) ~= "table" then
        return nil
    end
    return data
end

-- The server's status as given (whitelist / blacklist / greylist / trial), or "expired"
-- when the offline trial runs out. Never cached, so a purchase counts at the next check.
function Auth.check()
    if not _plugin then
        return { status = "expired", daysLeft = 0 }
    end
    local userId = Auth.getUserId()

    if userId > 0 then
        local sv = remoteVerify(userId)
        if sv and sv.status then
            -- /verify does not create trials: a new user registers through /trial-claim.
            if sv.status == "not_found" then
                local claim = remoteTrialClaim(userId)
                if claim and claim.status then
                    return { status = claim.status, daysLeft = claim.daysLeft or 0, ended = claim.ended }
                end
                -- /trial-claim failed: fall through to the offline trial.
            else
                pcall(function()
                    _plugin:SetSetting(PAID_SETTING, sv.status == "whitelist" and os.time() or nil)
                end)
                return { status = sv.status, daysLeft = sv.daysLeft or 0, ended = sv.ended }
            end
        end
    end

    -- Server unreachable: the offline trial from LocalTrialStart, kept for the life of
    -- this install.
    if _lastError then
        Log.warn("[Part-Icles] Auth server unreachable: " .. _lastError)
    end
    local seen = _plugin:GetSetting(PAID_SETTING)
    if type(seen) == "number" and os.time() - seen < PAID_REMEMBERED then
        return { status = "whitelist", daysLeft = -1 }
    end
    local localTrialStart = _plugin:GetSetting("LocalTrialStart")
    if localTrialStart then
        local elapsed = os.time() - localTrialStart
        if elapsed >= TRIAL_DAYS * 86400 then
            local detail = _lastError and (" - " .. _lastError) or ""
            return { status = "expired", daysLeft = 0, error = "Trial over (offline)" .. detail }
        end
        local daysLeft = math.ceil((TRIAL_DAYS * 86400 - elapsed) / 86400)
        return { status = "trial", daysLeft = daysLeft }
    end
    _plugin:SetSetting("LocalTrialStart", os.time())
    return { status = "trial", daysLeft = TRIAL_DAYS }
end

-- Re-verify for the "I already purchased" button. Same statuses as Auth.check; on an
-- error, "expired" with the error string.
function Auth.reverify()
    if not _plugin then
        return { status = "expired", daysLeft = 0 }
    end
    local userId = Auth.getUserId()
    if userId <= 0 then
        return { status = "expired", daysLeft = 0, error = "Could not get UserId" }
    end
    local sv = remoteVerify(userId)
    if not sv then
        local detail = _lastError and (" (" .. _lastError .. ")") or ""
        return { status = "expired", daysLeft = 0, error = "Could not reach server" .. detail }
    end
    if sv.status == "blacklist" then
        return { status = "blacklist", daysLeft = 0, error = "Account banned" }
    elseif sv.status ~= "whitelist" then
        return {
            status = sv.status,
            daysLeft = sv.daysLeft or 0,
            ended = sv.ended,
            error = "No licence for this account yet"
        }
    end
    pcall(function()
        _plugin:SetSetting(PAID_SETTING, os.time())
    end)
    return { status = sv.status, daysLeft = sv.daysLeft or 0 }
end

-- What a check's answer means for the user. "trial" has days left; "unregistered" is a
-- trial that is over (the server answers it as a trial with none left and `ended`, a
-- greylist, or the offline fallback's "expired"): everything works and the reminder
-- shows.
function Auth.licenceOf(result)
    local status = result and result.status
    if status == "whitelist" then
        return "paid"
    elseif status == "blacklist" then
        return "blocked"
    elseif status == "trial" and not result.ended and (result.daysLeft or 0) > 0 then
        return "trial"
    end
    return "unregistered"
end

-- Lockout UI, for a blocked account (init.server)
function Auth.buildLockoutUI(authResult, pluginRef, onVerified, onClose)
    local sg = Instance.new("ScreenGui")
    sg.Name = "PartIclesLockout"
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.ResetOnSpawn = false
    sg.Parent = game:GetService("CoreGui")
    local f = Instance.new("Frame")
    f.BackgroundColor3 = Color3.fromRGB(35, 22, 12)
    f.Size = UDim2.new(0, 300, 0, 200)
    f.AnchorPoint = Vector2.new(0.5, 0.5)
    f.Position = UDim2.new(0.5, 0, 0.5, 0)
    f.Parent = sg
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 8)
    local st = Instance.new("UIStroke")
    st.Color = Color3.fromRGB(180, 130, 70)
    st.Thickness = 1
    st.Parent = f
    local isBanned = authResult.status == "blacklist"
    local title = "Access Denied"
    local subtitle = "Your account has been banned."
    local t = Instance.new("TextLabel")
    t.BackgroundTransparency = 1
    t.Text = title
    t.TextColor3 = Color3.fromRGB(196, 162, 101)
    t.Font = Enum.Font.FredokaOne
    t.TextSize = 16
    t.Size = UDim2.new(1, 0, 0, 30)
    t.Position = UDim2.new(0, 0, 0, 14)
    t.Parent = f
    local sub = Instance.new("TextLabel")
    sub.BackgroundTransparency = 1
    sub.Text = subtitle
    sub.TextColor3 = Color3.fromRGB(154, 122, 72)
    sub.Font = Enum.Font.FredokaOne
    sub.TextSize = 10
    sub.TextWrapped = true
    sub.Size = UDim2.new(1, -20, 0, 30)
    sub.Position = UDim2.new(0, 10, 0, 46)
    sub.Parent = f
    if authResult.error then
        local err = Instance.new("TextLabel")
        err.BackgroundTransparency = 1
        err.Text = authResult.error
        err.TextColor3 = Color3.fromRGB(200, 80, 80)
        err.Font = Enum.Font.FredokaOne
        err.TextSize = 9
        err.Size = UDim2.new(1, -20, 0, 14)
        err.Position = UDim2.new(0, 10, 0, 78)
        err.Parent = f
    end
    local function makeBtn(text, color, y)
        local b = Instance.new("TextButton")
        b.BackgroundColor3 = color
        b.Text = text
        b.TextColor3 = Color3.new(1, 1, 1)
        b.Font = Enum.Font.FredokaOne
        b.TextSize = 11
        b.Size = UDim2.new(1, -30, 0, 28)
        b.Position = UDim2.new(0, 15, 0, y)
        b.BorderSizePixel = 0
        b.Parent = f
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
        return b
    end
    local verifyBtn = makeBtn("I Already Purchased", Color3.fromRGB(30, 18, 10), isBanned and 96 or 130)
    local closeBtn = makeBtn("Close", Color3.fromRGB(30, 18, 10), isBanned and 130 or 164)
    verifyBtn.Activated:Connect(function()
        verifyBtn.Text = "Checking..."
        local result = Auth.reverify()
        if result.status == "whitelist" then
            sg:Destroy()
            onVerified()
        else
            verifyBtn.Text = result.error or "Not verified"
            task.delay(2, function()
                if verifyBtn.Parent then
                    verifyBtn.Text = "I Already Purchased"
                end
            end)
        end
    end)
    closeBtn.Activated:Connect(function()
        sg:Destroy()
        onClose()
    end)
    return sg
end

-- Startup line for the Output panel (gated by the Console Output setting through Log).
function Auth.announce(result, pluginVersion)
    if result.status == "whitelist" then
        Log.print("[Part-Icles v" .. pluginVersion .. "] License verified. Welcome!")
    elseif Auth.licenceOf(result) == "trial" then
        Log.print("[Part-Icles] Trial active: " .. (result.daysLeft or 0) .. " day(s) remaining.")
    elseif Auth.licenceOf(result) == "unregistered" then
        Log.print("[Part-Icles] Unregistered: everything works; a licence removes the reminder.")
    else
        Log.print("[Part-Icles] " .. (result.status or "expired") .. ": " .. (result.error or "Trial ended."))
    end
end

-- A line of text that wraps, as tall as it needs; a body label unless role / colorRole
-- say.
local function makeParagraph(parent, name, text, order, role, colorRole)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.BackgroundTransparency = 1
    label.RichText = true
    label.Text = text
    label.TextWrapped = true
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.AutomaticSize = Enum.AutomaticSize.Y
    label.LayoutOrder = order
    W.lay(label, "Size", function()
        return UDim2.new(1, 0, 0, LAYOUT.Text + 4)
    end)
    TypeScale.style(label, role or "Label")
    W.paint(label, "TextColor3", colorRole or "TextLabel")
    label.Parent = parent
    W.addPadding(label, 0, 0, 0, 6)
    return label
end

-- The faint mark at the bottom right of the 3D view, under every panel and click-through.
local function makeMark(screenGui)
    local mark = Instance.new("Frame")
    mark.Name = "UnregisteredMark"
    mark.BackgroundTransparency = 1
    mark.AnchorPoint = Vector2.new(1, 1)
    mark.Position = UDim2.new(1, -32, 1, -28)
    mark.AutomaticSize = Enum.AutomaticSize.XY
    mark.Size = UDim2.new()
    mark.ZIndex = 0
    mark.Parent = screenGui
    W.addListLayout(mark, 2)
    for index, line in ipairs({
        { "Part-Icles is unregistered", "Title" },
        { "Buy a licence to remove this mark.", "Caption" }
    }) do
        local label = Instance.new("TextLabel")
        label.Name = line[2]
        label.BackgroundTransparency = 1
        label.Text = line[1]
        label.TextColor3 = Color3.new(1, 1, 1)
        label.TextTransparency = MARK_FADE
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.AutomaticSize = Enum.AutomaticSize.XY
        label.Size = UDim2.new()
        label.LayoutOrder = index
        label.ZIndex = 0
        label:SetAttribute("_noColorRemap", true)
        TypeScale.style(label, line[2])
        label.Parent = mark
    end
    return mark
end

-- The jab for the turn-th time of asking (from 0, wrapping), with the days since the
-- trial ended.
function Auth.jabOf(turn, days)
    local jab = JABS[turn % #JABS + 1]
    return (string.gsub(jab, "{days}", days == 1 and "1 day" or (days .. " days")))
end

-- The next jab for this user, counting the days from the first time the plugin saw the
-- trial over.
local function nextJab(pluginRef)
    local now = os.time()
    local since = pluginRef:GetSetting(SINCE_SETTING)
    if type(since) ~= "number" then
        since = now
        pluginRef:SetSetting(SINCE_SETTING, now)
    end
    local turn = pluginRef:GetSetting(TURN_SETTING)
    if type(turn) ~= "number" then
        turn = 0
    end
    pluginRef:SetSetting(TURN_SETTING, turn + 1)
    return Auth.jabOf(turn, math.floor((now - since) / 86400) + 1)
end

local function makeGoldenRule(panel, order)
    local plate = Instance.new("Frame")
    plate.Name = "GoldenRule"
    plate.BorderSizePixel = 0
    plate.BackgroundTransparency = 0.88
    plate.AutomaticSize = Enum.AutomaticSize.Y
    plate.Size = UDim2.fromScale(1, 0)
    plate.LayoutOrder = order
    W.paint(plate, "BackgroundColor3", "Accent")
    W.addCorner(plate)
    W.addPadding(plate, "PanelPad", "PanelPad", "PanelPad", "PanelPad")
    W.addListLayout(plate, 4)
    plate.Parent = panel

    local tag = Instance.new("Frame")
    tag.Name = "Tag"
    tag.BackgroundTransparency = 1
    tag.AutomaticSize = Enum.AutomaticSize.Y
    tag.Size = UDim2.fromScale(1, 0)
    tag.LayoutOrder = 1
    tag.Parent = plate
    W.addListLayout(tag, 8, Enum.FillDirection.Horizontal).VerticalAlignment = Enum.VerticalAlignment.Center
    local tagText = Instance.new("TextLabel")
    tagText.Name = "Label"
    tagText.BackgroundTransparency = 1
    tagText.Text = "The golden rule"
    tagText.AutomaticSize = Enum.AutomaticSize.XY
    tagText.Size = UDim2.new()
    TypeScale.style(tagText, "Caption")
    W.paint(tagText, "TextColor3", "Accent")
    tagText.Parent = tag
    local line = Instance.new("Frame")
    line.Name = "Line"
    line.BorderSizePixel = 0
    line.Size = UDim2.new(0, 0, 0, 1)
    line.LayoutOrder = 2
    W.paint(line, "BackgroundColor3", "Accent")
    line.Parent = tag
    local fade = Instance.new("UIGradient")
    fade.Transparency = NumberSequence.new(0.4, 1)
    fade.Parent = line
    local fill = Instance.new("UIFlexItem")
    fill.FlexMode = Enum.UIFlexMode.Fill
    fill.Parent = line

    -- The two halves in two colours: rich text, written again with the accent on a theme
    -- change.
    local motto = Instance.new("TextLabel")
    motto.Name = "Motto"
    motto.BackgroundTransparency = 1
    motto.RichText = true
    motto.TextWrapped = true
    motto.TextXAlignment = Enum.TextXAlignment.Left
    motto.AutomaticSize = Enum.AutomaticSize.Y
    motto.Size = UDim2.fromScale(1, 0)
    motto.LayoutOrder = 2
    TypeScale.style(motto, "Display")
    W.paint(motto, "TextColor3", "TextPrimary")
    local function paintMotto()
        motto.Text = string.format('Use it to <font color="#%s">earn it.</font>', C.T.Accent:ToHex())
    end
    paintMotto()
    table.insert(W.getThemed().repaints, paintMotto)
    motto.Parent = plate

    makeParagraph(
        plate,
        "Why",
        "That's what your " .. TRIAL_DAYS .. " days were for. Sell one effect and it's paid for.",
        3
    )
    return plate
end

-- The asking window. Continue wakes after CONTINUE_WAIT seconds; a scrim holds clicks
-- until then. onRegistered() runs when the check finds a licence.
local function askForLicence(screenGui, pluginRef, onRegistered)
    local scrim = Instance.new("TextButton")
    scrim.Name = "ReminderScrim"
    scrim.Text = ""
    scrim.AutoButtonColor = false
    scrim.BackgroundColor3 = Color3.new(0, 0, 0)
    scrim.BackgroundTransparency = 0.6
    scrim.BorderSizePixel = 0
    scrim.Size = UDim2.new(1, 0, 1, 0)
    scrim.ZIndex = 60
    scrim:SetAttribute("_noColorRemap", true)
    scrim.Parent = screenGui

    -- A theme's panel image sits on the ScreenGui under every panel
    -- (Widgets.attachPanelBackground): this window's is lifted above the scrim and goes
    -- with it.
    local before = {}
    for _, child in ipairs(screenGui:GetChildren()) do
        before[child] = true
    end
    local panel = W.makePanel(screenGui, "Reminder", PanelSizes.of("Reminder"))
    panel.AnchorPoint = Vector2.new(0.5, 0.5)
    panel.Position = UDim2.fromScale(0.5, 0.45)
    panel.ZIndex = 62
    local image = nil
    for _, child in ipairs(screenGui:GetChildren()) do
        if not before[child] and child.Name == "PanelBackgroundImage" then
            image = child
            image.ZIndex = 61
        end
    end
    local bar = W.makeTitleBar(panel, "Part-Icles is unregistered", 0)
    bar.close.Visible = false
    makeGoldenRule(panel, 1)
    makeParagraph(panel, "Jab", nextJab(pluginRef), 2, "Group", "TextPrimary")
    makeParagraph(panel, "Ask", "Nothing's locked, and it never will be. $20 once and you'll never see this again.", 3)

    local idRow = W.makeRowFrame(panel, "UserId", 4)
    W.addListLayout(idRow, "RowGap", Enum.FillDirection.Horizontal).VerticalAlignment = Enum.VerticalAlignment.Center
    local idLabel = Instance.new("TextLabel")
    idLabel.Name = "Label"
    idLabel.BackgroundTransparency = 1
    idLabel.Text = "Your Roblox user ID, for the licence"
    idLabel.AutomaticSize = Enum.AutomaticSize.X
    idLabel.Size = UDim2.fromScale(0, 1)
    TypeScale.style(idLabel, "Caption")
    W.paint(idLabel, "TextColor3", "TextSecondary")
    idLabel.Parent = idRow
    local idBox, idField = W.makeTextField(idRow, "Id", tostring(Auth.getUserId()), Enum.TextXAlignment.Left)
    idField.LayoutOrder = 2
    idBox.TextEditable = false
    W.lay(idField, "Size", function()
        return UDim2.new(0, LAYOUT.Text * 7, 1, 0)
    end)
    local copy = W.makeTextButton(idRow, "Copy", "Copy", 3, "TextSecondary")
    copy.Activated:Connect(function()
        CopyText.select(idBox)
    end)

    W.makeGroupBreak(panel, 5)
    local actions = W.makeRowFrame(panel, "Actions", 6)
    W.addListLayout(actions, "RowGap", Enum.FillDirection.Horizontal).VerticalAlignment = Enum.VerticalAlignment.Center
    local buy = W.makeTextButton(actions, "Buy", "Buy a licence", 1, "Accent")
    local bought = W.makeTextButton(actions, "Bought", "I've bought it", 2, "TextPrimary")
    local gap = Instance.new("Frame")
    gap.Name = "Gap"
    gap.BackgroundTransparency = 1
    gap.LayoutOrder = 3
    gap.Parent = actions
    local fill = Instance.new("UIFlexItem")
    fill.FlexMode = Enum.UIFlexMode.Fill
    fill.Parent = gap
    local continueButton =
        W.makeTextButton(actions, "Continue", CONTINUE_TEXT .. " (" .. CONTINUE_WAIT .. ")", 4, "TextSecondary")
    continueButton.TextTransparency = 0.5

    -- Buy shows the Discord link selected for Ctrl+C (CopyText: a plugin cannot open a
    -- web page).
    local linkRow = W.makeRowFrame(panel, "BuyLink", 7)
    linkRow.Visible = false
    W.addListLayout(linkRow, "RowGap", Enum.FillDirection.Horizontal).VerticalAlignment = Enum.VerticalAlignment.Center
    local linkBox, linkField = W.makeTextField(linkRow, "Link", BUY_URL, Enum.TextXAlignment.Left)
    linkBox.TextEditable = false
    W.lay(linkField, "Size", function()
        return UDim2.new(0, LAYOUT.Text * 15, 1, 0)
    end)
    local linkHint =
        makeParagraph(panel, "BuyHint", "Ctrl+C, then paste it in your browser", 8, "Caption", "TextSecondary")
    linkHint.Visible = false

    local function close()
        scrim:Destroy()
        panel:Destroy()
        if image then
            image:Destroy()
        end
    end
    -- Counted from the clock: a lagging Studio resumes each wait late, and added-up waits
    -- run long.
    local ready = false
    local opened = os.clock()
    task.spawn(function()
        while continueButton.Parent do
            local waited = os.clock() - opened
            local left = CONTINUE_WAIT - math.floor(waited)
            if left <= 0 then
                continueButton.Text = CONTINUE_TEXT
                continueButton.TextTransparency = 0
                ready = true
                return
            end
            continueButton.Text = CONTINUE_TEXT .. " (" .. left .. ")"
            task.wait(1 - waited % 1)
        end
    end)
    continueButton.Activated:Connect(function()
        if ready then
            close()
        end
    end)
    local function showBuyLink()
        linkRow.Visible = true
        linkHint.Visible = true
        CopyText.select(linkBox)
    end
    buy.Activated:Connect(showBuyLink)
    -- What the window's clicks do, for checks: a click cannot be simulated in edit mode.
    Auth.reminderClicks = { buy = showBuyLink }
    bought.Activated:Connect(function()
        bought.Text = "Checking..."
        local result = Auth.reverify()
        if result.status == "whitelist" then
            close()
            onRegistered()
        elseif bought.Parent then
            bought.Text = result.error or "No licence yet"
            task.delay(2.5, function()
                if bought.Parent then
                    bought.Text = "I've bought it"
                end
            end)
        end
    end)
    return { panel = panel, scrim = scrim, close = close }
end

-- For an unregistered user, in the plugin's ScreenGui: the mark while the UI lives, and
-- the window once a Studio session (a rebuild of the UI does not ask again). Returns {
-- mark, window? }; both go when the user turns out to have a licence.
function Auth.remind(screenGui, pluginRef)
    local shown = {}
    shown.mark = makeMark(screenGui)
    local function registered()
        if shown.mark then
            shown.mark:Destroy()
        end
        Log.print("[Part-Icles] License verified. Thank you!")
    end
    if not _askedThisSession then
        _askedThisSession = true
        shown.window = askForLicence(screenGui, pluginRef, registered)
    end
    return shown
end

return Auth
