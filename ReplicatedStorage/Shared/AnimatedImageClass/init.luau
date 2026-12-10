local RunService = game:GetService("RunService")
local AnimatedImage = {}
AnimatedImage.__index = AnimatedImage

export type Params = {
    TotalFrames: number,
    Rows: number,
    Collumns: number,
    TotalTime: number,
    ImageId: string,

    Looped: boolean?
}

export type Class = typeof(setmetatable(
    {} :: {
        Frame: Frame,
        Connection: RBXScriptConnection
    } & Params,
    AnimatedImage
))

function AnimatedImage.New(params: Params): Class
    local self = setmetatable({
        -- Data
        TotalFrames = params.TotalFrames,
        Rows = params.Rows,
        Collumns = params.Collumns,
        TotalTime = params.TotalTime,
        ImageId = params.Image,

        -- Setting
        Looped = params.Looped,

        -- Internal
        Frame = nil :: Frame
    }, AnimatedImage)

    -- Frame
    self.Frame = Instance.new("Frame", self.Parent)
    self.Frame.Size = UDim2.fromScale(1, 1)
    self.Frame.BackgroundTransparency = 1
    self.Frame.ClipsDescendants = true

    -- Image
    local imageLabel = Instance.new("ImageLabel", self.Frame)
    imageLabel.Size = UDim2.fromScale(self.Collumns, self.Rows)
    imageLabel.Image = self.ImageId
    imageLabel.BackgroundTransparency = 1

    return self
end

function AnimatedImage.Play(self: Class)
    if self.Connection then
        self.Connection:Disconnect()
        self.Connection = nil
    end

    local frameDuration = self.TotalTime / self.TotalFrames
    local startTime = os.clock()

    self.Connection = RunService.RenderStepped:Connect(function()
        local elapsed = os.clock() - startTime
        local frameIndex = math.floor(elapsed / frameDuration)

        if frameIndex >= self.TotalFrames then
            if self.Looped then
                startTime = os.clock()
                frameIndex = 0
            else
                self.Connection:Disconnect()
                self.Connection = nil
                return
            end
        end

        local row = math.floor(frameIndex / self.Collumns)
        local col = frameIndex % self.Collumns
        self.Frame.ImageLabel.Position = UDim2.fromScale(-col, -row)
    end)
end

function AnimatedImage.Destroy(self: Class)
    if self.Connection then
        self.Connection:Disconnect()
        self.Connection = nil
    end

    self.Frame:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return AnimatedImage
