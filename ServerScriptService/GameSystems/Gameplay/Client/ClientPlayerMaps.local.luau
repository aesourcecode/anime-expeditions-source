local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local teleportData = TeleportService:GetLocalPlayerTeleportData()
Nodes.CLIENT_TELEPORT_DATA:Set(teleportData or {})
