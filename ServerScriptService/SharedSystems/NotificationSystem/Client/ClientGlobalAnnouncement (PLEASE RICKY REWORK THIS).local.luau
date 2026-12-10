local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Nodes = require(ReplicatedStorage.Nodes)

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- // Tunables
local NAME_COLOR = Color3.fromRGB(255, 80, 80)
local MSG_COLOR = Color3.fromRGB(255, 255, 255)
local STROKE_COLOR = Color3.fromRGB(0, 0, 0)
local STROKE_THICKNESS = 2.5
local FONT = Enum.Font.FredokaOne
local TEXT_SIZE = 26
local SHOW_VERIFIED = true
local DISPLAY_TIME = 10
local TWEEN_TIME = 0.15
local MAX_ON_SCREEN = 5

-- // Build (or reuse) the persistent gui + stacking container
local gui = PlayerGui:FindFirstChild("AnnouncementGui")
local container
if gui then
    container = gui:FindFirstChild("Container")
else
    gui = Instance.new("ScreenGui")
    gui.Name = "AnnouncementGui"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 50
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = PlayerGui

    container = Instance.new("Frame")
    container.Name = "Container"
    container.AnchorPoint = Vector2.new(0.5, 0)
    container.Position = UDim2.new(0.5, 0, 0, 16)
    container.Size = UDim2.new(0.9, 0, 0, 0)
    container.AutomaticSize = Enum.AutomaticSize.Y
    container.BackgroundTransparency = 1
    container.Parent = gui

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Vertical
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 4)
    layout.Parent = container
end

-- // Helpers
local function escapeRichText(s: string): string
    s = string.gsub(s, "&", "&amp;")
    s = string.gsub(s, "<", "&lt;")
    s = string.gsub(s, ">", "&gt;")
    return s
end

local function avatarFor(userId: number): string
    return string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", userId)
end

local order = 0

local function onMsgReceived(userId: number, msg: string)
    if type(userId) ~= "number" then
        return
    end

    -- Trim the feed to the cap (drop oldest)
    local rows = {}
    for _, child in container:GetChildren() do
        if child:IsA("Frame") then
            table.insert(rows, child)
        end
    end
    table.sort(rows, function(a, b)
        return a.LayoutOrder < b.LayoutOrder
    end)
    while #rows >= MAX_ON_SCREEN do
        table.remove(rows, 1):Destroy()
    end

    order += 1

    -- Row auto-sizes to its contents so the outlined text centers like overhead chat
    local row = Instance.new("Frame")
    row.Name = "Announcement"
    row.LayoutOrder = order
    row.AutomaticSize = Enum.AutomaticSize.XY
    row.Size = UDim2.new(0, 0, 0, TEXT_SIZE + 8)
    row.BackgroundTransparency = 1
    row.Position = UDim2.new(0, 16, 0, 0) -- starts nudged right for slide-in
    row.Parent = container

    local rowLayout = Instance.new("UIListLayout")
    rowLayout.FillDirection = Enum.FillDirection.Horizontal
    rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
    rowLayout.Padding = UDim.new(0, 8)
    rowLayout.Parent = row

    -- Small circular avatar
    local avatar = Instance.new("ImageLabel")
    avatar.Name = "Avatar"
    avatar.LayoutOrder = 1
    avatar.Size = UDim2.new(0, TEXT_SIZE + 6, 0, TEXT_SIZE + 6)
    avatar.BackgroundTransparency = 1
    avatar.Image = avatarFor(userId)
    avatar.ImageTransparency = 1
    avatar.Parent = row

    local avatarCorner = Instance.new("UICorner")
    avatarCorner.CornerRadius = UDim.new(1, 0)
    avatarCorner.Parent = avatar

    -- Outlined text (name + verified + message)
    local label = Instance.new("TextLabel")
    label.Name = "Text"
    label.LayoutOrder = 2
    label.AutomaticSize = Enum.AutomaticSize.X
    label.Size = UDim2.new(0, 0, 0, TEXT_SIZE + 8)
    label.BackgroundTransparency = 1
    label.RichText = true
    label.Font = FONT
    label.TextSize = TEXT_SIZE
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextYAlignment = Enum.TextYAlignment.Center
    label.TextColor3 = MSG_COLOR
    label.TextTransparency = 1
    label.Parent = row

    -- Heavy outline like the reference
    local textStroke = Instance.new("UIStroke")
    textStroke.Color = STROKE_COLOR
    textStroke.Thickness = STROKE_THICKNESS
    textStroke.LineJoinMode = Enum.LineJoinMode.Round
    textStroke.Transparency = 1
    textStroke.Parent = label

    local nr = math.floor(NAME_COLOR.R * 255 + 0.5)
    local ng = math.floor(NAME_COLOR.G * 255 + 0.5)
    local nb = math.floor(NAME_COLOR.B * 255 + 0.5)

    local function setLabel(displayName: string)
        local verified = ""
        if SHOW_VERIFIED then
            -- inline blue verified badge (Roblox built-in texture), sized to the text
            verified = string.format(
                ' <img src="rbxasset://textures/ui/PlayerList/VerifiedBadgeIcon.png" width="%d" height="%d"/>',
                TEXT_SIZE,
                TEXT_SIZE
            )
        end
        label.Text = string.format(
            '<font color="rgb(%d,%d,%d)">%s</font>%s: %s',
            nr,
            ng,
            nb,
            escapeRichText(displayName),
            verified,
            escapeRichText(msg)
        )
    end

    -- Resolve the name
    local existing = Players:GetPlayerByUserId(userId)
    if existing then
        setLabel(existing.DisplayName)
    else
        setLabel("...")
        task.spawn(function()
            local ok, name = pcall(function()
                return Players:GetNameFromUserIdAsync(userId)
            end)
            if label.Parent then
                setLabel(ok and name or ("Player " .. userId))
            end
        end)
    end

    -- // Animate in
    local inInfo = TweenInfo.new(TWEEN_TIME, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
    TweenService:Create(row, inInfo, { Position = UDim2.new(0, 0, 0, 0) }):Play()
    TweenService:Create(avatar, inInfo, { ImageTransparency = 0 }):Play()
    TweenService:Create(label, inInfo, { TextTransparency = 0 }):Play()
    TweenService:Create(textStroke, inInfo, { Transparency = 0 }):Play()

    -- // Hold, then animate out and clean up
    task.spawn(function()
        task.wait(TWEEN_TIME + DISPLAY_TIME)
        if not row.Parent then
            return
        end
        local outInfo = TweenInfo.new(TWEEN_TIME, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
        TweenService:Create(row, outInfo, { Position = UDim2.new(0, 16, 0, 0) }):Play()
        TweenService:Create(avatar, outInfo, { ImageTransparency = 1 }):Play()
        TweenService:Create(textStroke, outInfo, { Transparency = 1 }):Play()
        local last = TweenService:Create(label, outInfo, { TextTransparency = 1 })
        last:Play()
        last.Completed:Wait()
        row:Destroy()
    end)
end

Nodes.ANNOUNCE_MESSAGE_CLIENT:Connect(onMsgReceived)
