local ContentProviced = game:GetService("ContentProvider")
local preloadList = {}

local function cleanUp()
    for i, v in preloadList do
        v:Destroy()
    end
    table.clear(preloadList)
end

for _, module in script:GetChildren() do
    local info = require(module)
    local frames = info.AllFrames or {}

    for _, imageId in frames do
        local imageLabel = Instance.new("ImageLabel")
        imageLabel.Image = imageId
        table.insert(preloadList, imageLabel)
    end
end

ContentProviced:PreloadAsync(preloadList)
-- print("Preloaded")
cleanUp()
