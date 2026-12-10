local playerGuis = {}

return function(context, displayOder: number, color: string?)
    local player: Player = context.Executor
    local playerGui = player.PlayerGui

    if playerGuis[player] then
        playerGuis[player]:Destroy()
    end

    if not color then
        return `Destroyed`
    end

    local gui = Instance.new("ScreenGui", playerGui)
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = displayOder
    gui:AddTag("AlwaysEnabled")
    playerGuis[player] = gui

    local frame = Instance.new("Frame", gui)
    frame.Size = UDim2.fromScale(1, 1)

    local success, color3 = pcall(function()
        return Color3.fromHex(color)
    end)

    if not success then
        return `unable to convert {color} to Hex`
    end

    frame.BackgroundColor3 = color3
    return "Success"
end
