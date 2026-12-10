-- Studio-only: renders ClaudeTests.UnitDialogue into CoreGui inside a device-sized frame
-- with the measured match HUD zones. Call from Edit-mode execute_luau via a Clone so the
-- code is fresh. Cleanup: destroy CoreGui.ClaudeUnitDialoguePreview (the returned
-- function does it too).
const DEVICES = {
    Desktop = { Size = Vector2.new(1920, 1009), Small = false, Inset = 0 },
    Laptop = { Size = Vector2.new(1366, 768), Small = false, Inset = 0 },
    Tablet = { Size = Vector2.new(1024, 768), Small = false, Inset = 0 },
    Phone = { Size = Vector2.new(844, 390), Small = true, Inset = 47 }
}
const LINES = {
    { Unit = "Sabo", Mode = "Action", Text = "Pick me from your <b>hotbar</b>, then drop me near the path!" },
    {
        Unit = "Sabo",
        Mode = "Timed",
        Progress = 0.6,
        Text = "Enemies that reach the end damage your base. Don't let them through!"
    },
    {
        Unit = "Ichiraku",
        Mode = "Continue",
        Text = "I'm a farm unit! I earn extra yen every wave, so you can upgrade faster."
    }
}

return function(deviceName: string, lineIndex: number, uiScaleSetting: number?): string
    for _, gui in game.CoreGui:GetChildren() do
        if gui.Name == "ClaudeUnitDialoguePreview" then
            gui:Destroy()
        end
    end

    local pkg = game.ReplicatedStorage.FusionPackage:Clone()
    local Fusion = require("@packages/Fusion") :: any
    local State = require(pkg.State) :: any
    local UnitDialogue = require(pkg.Components.HUD.UnitDialogue) :: any

    local device = DEVICES[deviceName]
    local viewport = workspace.CurrentCamera.ViewportSize
    local fit = math.min((viewport.X - 40) / device.Size.X, (viewport.Y - 40) / device.Size.Y)
    local base = math.min(device.Size.X / 1920, device.Size.Y / 1009)
    local deviceScale = base * ((uiScaleSetting or 1) + if device.Small then 0.1 else 0)

    local gui = Instance.new("ScreenGui")
    gui.Name = "ClaudeUnitDialoguePreview"
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 2000
    gui.Parent = game.CoreGui

    local dim = Instance.new("Frame")
    dim.Size = UDim2.fromScale(1, 1)
    dim.BackgroundColor3 = Color3.new(0, 0, 0)
    dim.BackgroundTransparency = 0.55
    dim.Parent = gui

    local screen = Instance.new("Frame")
    screen.Size = UDim2.fromOffset(device.Size.X * fit, device.Size.Y * fit)
    screen.Position = UDim2.fromScale(0.5, 0.5)
    screen.AnchorPoint = Vector2.new(0.5, 0.5)
    screen.BackgroundColor3 = Color3.fromRGB(70, 92, 110)
    screen.ClipsDescendants = true
    screen.Parent = gui
    local screenStroke = Instance.new("UIStroke")
    screenStroke.Color = Color3.new(1, 1, 1)
    screenStroke.Thickness = 2
    screenStroke.Parent = screen

    local canvas = Instance.new("Frame")
    canvas.Size = UDim2.fromOffset(device.Size.X, device.Size.Y)
    canvas.BackgroundTransparency = 1
    canvas.Parent = screen
    local fitScale = Instance.new("UIScale")
    fitScale.Scale = fit
    fitScale.Parent = canvas

    local line = LINES[lineIndex] or LINES[1]
    local scope = Fusion.scoped(Fusion, State)
    local ui = UnitDialogue(scope, {
        Unit = line.Unit,
        Text = line.Text,
        Mode = line.Mode,
        Progress = line.Progress,
        Scale = deviceScale,
        Margin = Vector2.new(24 + device.Inset / deviceScale, 24)
    })
    ui.Parent = canvas

    gui.Destroying:Connect(function()
        scope:doCleanup()
        pkg:Destroy()
    end)
    task.wait(2.5)
    local bubble = ui:FindFirstChild("Bubble", true) :: GuiObject?
    return string.format(
        "%s line %d scale %.3f fit %.3f bubble %s",
        deviceName,
        lineIndex,
        deviceScale,
        fit,
        if bubble then tostring(bubble.AbsoluteSize / fit) else "?"
    )
end
