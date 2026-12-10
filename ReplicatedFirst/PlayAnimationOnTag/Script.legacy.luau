-- IDs of the textures to be loaded
local textureIDs = {
    "rbxassetid://85297029926169"

    -- Example texture IDs

    -- Add more texture IDs as needed
}

-- Speed of the animation (frames per second)
local animationSpeed = 7
-- Part and decal setup
local part = script.Parent -- Assuming the script is a child of the part
local decal = part

-- Function to load textures from IDs
local function loadTextures()
    local textures = {}
    for _, id in ipairs(textureIDs) do
        local texture = Instance.new("Texture")
        texture.Texture = id
        table.insert(textures, texture)
    end
    return textures
end

-- Function to play the animation
local function playAnimation()
    local textures = loadTextures()
    local currentIndex = 1

    local function updateTexture()
        decal.Texture = textures[currentIndex].Texture
        currentIndex = currentIndex % #textures + 1
    end

    local animationInterval = 1 / animationSpeed

    while true do
        updateTexture()
        wait(animationInterval)
    end
end

-- Start playing the animation
playAnimation()
