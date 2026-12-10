local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:FindFirstChild("Shared")
local InformationModule = Shared:FindFirstChild("Information")
local Modules = ServerStorage:FindFirstChild("Modules")
local AssetList = Modules and require(Modules:FindFirstChild("AssetList"))

require(script.MockSheetSync)

const CameraShaker = require("@packages/CameraShaker")
local GeneralUtils = require(Shared:FindFirstChild("Utils"))
local Information = require(InformationModule)
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local peek = Fusion.peek
local scope = Fusion.scoped(Fusion, State)
-- A place opened from a file has no LocalPlayer in edit mode, so stories mock one
local localPlayer = Players.LocalPlayer
if not localPlayer and not RunService:IsRunning() then
    localPlayer = { UserId = 0, Name = "Player", DisplayName = "Player" } :: any
end

Actions.ToggleControls = function()
    return function() end
end
Actions.SetMusic = function() end
Actions.SetMusicPool = function() end
Actions.ResetMusic = function() end
Actions.WhitelistInputs = function()
    return function() end
end
Actions.BuildUnitClient = function(...)
    local assetModel = Actions.GetAssetModel(...)
    if assetModel then
        return assetModel:Clone()
    end
end
Actions.GetTournamentPlacement = function()
    return 1
end
Actions.GetTournamentLeaderboardData = function(tournamentId: string)
    if tournamentId == "Duo" then
        return
    end

    local output = {}

    for index = 1, 100 do
        table.insert(output, {
            key = `{math.random(1000000000)},{math.random(1000000000)}`,
            value = math.random(1, 1000000000)
        })
    end
    return output
end

local function tryRequire(moduleScript: ModuleScript?, backup: any)
    if moduleScript then
        local success, result = pcall(require, moduleScript)
        if success then
            return result
        else
            warn(moduleScript, result)
        end
    end

    if typeof(backup) == "Instance" and backup:IsA("ModuleScript") then
        return require(backup)
    end
    return backup
end

local function optimizeAsset(asset: Folder?)
    if not asset then
        return
    end

    for _, descendant: Part in asset:QueryDescendants("BasePart") do
        descendant.Anchored = false
        descendant.CanCollide = false
        descendant.CanQuery = false
        descendant.CanTouch = false
    end
end

return function(Dependencies)
    Dependencies.Information.Update = 1

    local function createMockPlayerQuests()
        local playerQuestData = {}
        local pinCount = 0
        local maxPinCount = 5

        for questCategory, quests in Dependencies.Information.Quests.Quests do
            local categoryQuests = {}
            playerQuestData[questCategory] = { Quests = categoryQuests }

            for questId in quests do
                categoryQuests[questId] = {
                    Completed = math.random() > 0.5,
                    Claimed = math.random() > 0.5,
                    Pinned = if math.random() > 0.9 and pinCount < maxPinCount
                        then os.time() - math.random(1, 100)
                        else nil,

                    ObjectiveProgress = {
                        Test = 25
                    }
                }

                if questCategory == "Achievement_Raid" and questId == "SpiritCity" then
                    categoryQuests[questId].Pinned = os.time()
                end
                if categoryQuests[questId].Pinned then
                    pinCount += 1
                end
            end
        end
        peek(Dependencies.PlayerData).QuestData = playerQuestData
        Dependencies.QuestData:set(playerQuestData)
    end

    local function createMockEventData()
        local eventData = {}

        for eventName, eventInfo in Information.Events do
            eventData[eventName] = {}
        end

        Dependencies.EventData:set(eventData)
    end

    function Dependencies.FindFirstUnitId(unitName: string)
        local playerUnitData = peek(Dependencies.UnitData) or {}
        local playerEquipmentData = peek(Dependencies.EquipmentData) or {}
        local unitId, equipmentId

        for assetId, assetData in playerUnitData do
            if assetData.Asset == unitName then
                unitId = assetId
                break
            end
        end
        return unitId
    end

    function Dependencies.SetYen(amount: number)
        local gamePlayerState = peek(Dependencies.GamePlayerState) or {}
        gamePlayerState.Yen = amount
        Dependencies.GamePlayerState:set(gamePlayerState)
    end

    function Dependencies.CreateMockGameUnit(
        scope: typeof(scope),
        unitName: string,
        callback: ((gameUnitModel: Model, gameUnitData: {}) -> ())?
    )
        table.insert(
            scope,
            task.spawn(function()
                local gameTime = scope:KeyOf(Dependencies.GameState, "GameTime")
                local unitId = Dependencies.FindFirstUnitId(unitName) or 1
                local gameUnitId = unitId

                local meters = peek(Dependencies.Meters)
                local counters = peek(Dependencies.Counters)
                local timers = peek(Dependencies.Timers)
                local gameUnits = peek(Dependencies.GameUnits) or {}
                local gameUnitModels = peek(Dependencies.GameUnitModels) or {}
                local gamePlayerState = peek(Dependencies.GamePlayerState) or {}

                -- Model
                local unitModel = Actions.BuildUnitClient(unitName)
                if not unitModel then
                    warn(`Unable to build unit model {unitModel}`)
                    return
                end

                local cameraCFrame = workspace.CurrentCamera.CFrame
                local groundPos = GeneralUtils:GetPositionOnGround(cameraCFrame.Position) or cameraCFrame.Position
                local cframe =
                    CFrame.lookAt(CFrame.new(groundPos) * CFrame.new(0, 0, -8).Position, cameraCFrame.Position)
                local x, y, z = cframe:ToOrientation()

                unitModel:AddTag("Hoverable")
                unitModel:AddTag("Selectable")
                unitModel:PivotTo(CFrame.new(cframe.Position) * CFrame.fromOrientation(0, y, 0))
                unitModel.Parent = workspace.CurrentCamera
                gameUnitModels[unitModel] = gameUnitId
                table.insert(scope, unitModel)

                gameUnits[unitModel] = {
                    UnitData = peek(scope:KeyOf(Dependencies.UnitData, unitId)),
                    Upgrade = 0,
                    TotalFarmYen = 10000,
                    Owner = Players.LocalPlayer,
                    -- CanRelocate = true,
                    ID = peek(unitId),

                    Abilities = { SparkleAbility1 = {} }
                }
                gamePlayerState.AutoUpgradePriorities = {
                    [gameUnitId] = 1
                }
                meters[gameUnitId] = {
                    -- scope:Value({ DisplayName = "Mana", Value = 65, MaxValue = 100,

                    --  FillGradient = "Cyan", TooltipTitle = "Mana", TooltipDescription =
                    --  `At 100 Mana, Elf Mage will unleash Destructive Lightning: Judradjim.`,
                    --  }),
                    scope:Value({
                        DisplayName = "Showtime Meter",
                        Value = 60,
                        MaxValue = 100,

                        FillGradient = "KitsuneRed",
                        TooltipTitle = "Showtime Meter",
                        TooltipDescription = `At 100 Mana, Elf Mage will unleash Destructive Lightning: Judradjim.`,
                        Passive = "SparklePassive3",
                        Hidden = true
                    })
                }
                counters[gameUnitId] = {
                    scope:Value({
                        DisplayName = "Skill Points",
                        Value = 2,
                        MaxValue = 5,

                        FillGradient = "KitsuneRed",
                        TooltipTitle = "Skill Points",
                        TooltipDescription = `At 100 Mana, Elf Mage will unleash Destructive Lightning: Judradjim.`,
                        Theme = "SkillPoints"
                    })
                    -- scope:Value({ DisplayName = "Mana", Value = 65, MaxValue = 100,

                    --  FillGradient = "Cyan", TooltipTitle = "Mana", TooltipDescription =
                    --  `At 100 Mana, Elf Mage will unleash Destructive Lightning: Judradjim.`,
                    --  }),
                }
                timers[gameUnitId] = {
                    -- scope:Value({ DisplayName = "Timer", StartTime = 0, Interval = 10,

                    --  FillGradient = "Cyan", TooltipTitle = "Mana", TooltipDescription =
                    --  `At 100 Mana, Elf Mage will unleash Destructive Lightning: Judradjim.`,
                    --  }), scope:Value({ DisplayName = "Timer", StartTime = 0, Interval =
                    --  10,

                    --  FillGradient = "Cyan", TooltipTitle = "Mana", TooltipDescription =
                    --  `At 100 Mana, Elf Mage will unleash Destructive Lightning: Judradjim.`,
                    --  }),
                }

                table.insert(
                    scope,
                    task.delay(7, function()
                        local state = peek(timers[gameUnitId][1])
                        state.Paused = peek(gameTime)
                        timers[gameUnitId][1]:set(state)
                    end)
                )

                Dependencies.Meters:set(meters)
                Dependencies.Counters:set(counters)
                Dependencies.Timers:set(timers)
                Dependencies.GameUnits:set(gameUnits)
                Dependencies.GamePlayerState:set(gamePlayerState)
                Dependencies.GameUnitModels:set(gameUnitModels)

                if callback then
                    callback(unitModel, gameUnits[unitModel])
                end
            end)
        )
    end

    function Dependencies.CreateMockGame(scope: typeof(scope), parameters: {}?)
        local intermission = scope:Value()
        local gameTime = scope:Value(0)
        local sessionTime = scope:Value(0)
        local wave = scope:Value(8)

        Dependencies.SetYen(1000)
        Dependencies.GameState:set({
            GameTime = gameTime,
            SessionTime = sessionTime,
            SessionStats = { MatchesPlayed = 0, MatchesWon = 0, MatchesLost = 0 },
            Intermission = intermission,
            FarmIncomeEnabled = true,
            WaveIncomeEnabled = true,
            Parameters = parameters or {
                MapName = "Dressrosa",
                ActName = "Act One",
                Gamemode = "Story",
                Difficulty = "Hard"
            },
            BaseHealth = 3,
            BaseShield = 1,
            Wave = wave,
            EnemyCount = 14,

            GameResistances = {
                Storm = 50,
                Gale = -50,
                Physical = -50
            }
        })

        table.insert(
            scope,
            task.spawn(function()
                while true do
                    task.wait(1)

                    gameTime:set(peek(gameTime) + 1)
                    sessionTime:set(peek(sessionTime) + 1)
                end
            end)
        )
        table.insert(
            scope,
            task.spawn(function()
                while true do
                    task.wait(1)

                    for i = 3, 1, -1 do
                        intermission:set(i)
                        task.wait(1)
                    end
                    intermission:set(nil)
                    wave:set(peek(wave) + 1)

                    task.wait(10)
                end
            end)
        )

        return Dependencies.GameState
    end

    function Dependencies.CreateMockShop(dataKey: string, shopKey: string, items: {}?)
        local shops = peek(Dependencies.ShopData) or {}
        local shopData = shops[dataKey] or {
            Shops = {},
            Refreshes = {}
        }

        shopData.Shops[shopKey] = {
            Name = "Expedition Shop",
            Currency = "Gem",
            Unit = "Sabo",
            RestockTime = 10,
            MaxRefreshes = 1,

            Items = items or {
                {
                    Name = "Gem",
                    Amount = 10,
                    Price = 10,
                    Stock = 10,
                    Discount = 5
                },
                {
                    Name = "Gem",
                    Price = 200,
                    Stock = 0
                },
                {
                    Name = "FoodItem1",
                    Price = 200,
                    Stock = 0
                },
                {
                    Name = "FoodItem1",
                    Price = 200,
                    Stock = 0
                },
                {
                    Name = "FoodItem1",
                    Price = 200,
                    Stock = 0
                },
                {
                    Name = "FoodItem1",
                    Price = 200,
                    Stock = 0
                },
                {
                    Name = "FoodItem1",
                    Price = 200,
                    Stock = 0
                },
                {
                    Name = "FoodItem1",
                    Price = 200,
                    Stock = 0
                },
                {
                    Name = "Kunai",
                    Price = 200,
                    Stock = 1
                }
            }
        }

        shops[dataKey] = shopData
        Dependencies.ShopData:set(shops)
    end

    function Dependencies.SetupMockHoverable(scope: typeof(scope))
        local currentCamera = workspace.CurrentCamera
        local raycastParams = RaycastParams.new()

        table.insert(
            scope,
            RunService.RenderStepped:Connect(function()
                raycastParams.IncludeInstances = CollectionService:GetTagged("Hoverable")

                local mousePosition = UserInputService:GetMouseLocation()
                local ray = currentCamera:ViewportPointToRay(mousePosition.X, mousePosition.Y)
                local raycastResult = workspace:Raycast(ray.Origin, ray.Direction * 1000, raycastParams)
                local hitInstance = raycastResult and raycastResult.Instance

                if hitInstance and not hitInstance:HasTag("Hoverable") then
                    repeat
                        hitInstance = hitInstance.Parent
                    until not hitInstance or hitInstance:HasTag("Hoverable")
                end

                local maxDistance = hitInstance and hitInstance:GetAttribute("MaxInteractionDistance")
                if maxDistance and raycastResult.Distance > maxDistance then
                    hitInstance = nil
                end

                local lastInstance = peek(Dependencies.HoveringInstance)
                if hitInstance ~= lastInstance then
                    Dependencies.HoveringInstance:set(hitInstance)
                end
            end)
        )
    end

    function Dependencies.SetupMockSelectable(scope: typeof(scope))
        scope:BindInputEnded("SelectInstance", function()
            local hoveringInstance = peek(Dependencies.HoveringInstance)
            local selectedInstance = peek(Dependencies.SelectedInstance)

            if hoveringInstance and hoveringInstance:HasTag("Selectable") and selectedInstance ~= hoveringInstance then
                Dependencies.SelectedInstance:set(hoveringInstance)
            else
                Dependencies.SelectedInstance:set(nil)
            end
        end)
    end

    function Dependencies.BindMockInput(scope: typeof(scope))
        local inputContext = game.ServerScriptService.SharedSystems.InputSystem.ServerInputHandler.PlayContext

        for _, inputAction: InputAction in inputContext:GetChildren() do
            local inputName = inputAction.Name

            table.insert(
                scope,
                inputAction.Pressed:Connect(function()
                    Actions[`{inputName}InputAction`](true)
                end)
            )
            table.insert(
                scope,
                inputAction.Released:Connect(function()
                    Actions[`{inputName}InputAction`](false)
                end)
            )
        end
    end

    function Dependencies.EquipEquipmentToUnit(unitName: string, equipmentName: string)
        local playerUnitData = peek(Dependencies.UnitData) or {}
        local playerEquipmentData = peek(Dependencies.EquipmentData) or {}
        local unitId = Dependencies.FindFirstUnitId(unitName)
        local equipmentId

        for assetId, assetData in playerEquipmentData do
            if assetData.Asset == equipmentName then
                equipmentId = assetId
            end
        end
        if unitId and equipmentId then
            playerUnitData[unitId].Equipment = {
                ["1"] = equipmentId
            }
        end
        Dependencies.SetUnitData(playerUnitData)
        peek(Dependencies.PlayerData).UnitData = playerUnitData

        return unitId
    end

    function Dependencies.CreateMockPartyData(queueData: {}?, maxPlayers: number?)
        local data = peek(Dependencies.PartyData) or {}
        local queueData = queueData
            or {
                Gamemode = "Story",
                MapName = "Dressrosa",
                ActName = "Act 1",
                Difficulty = "Normal"
            }

        data.QueueData = queueData
        data.Players = {
            localPlayer,
            Players:GetPlayers()[1],
            Players:GetPlayers()[2],
            Players:GetPlayers()[3],
            localPlayer,
            localPlayer,
            localPlayer
        }
        data.MaxPlayers = maxPlayers or 4
        data.Leader = localPlayer
        Dependencies.PartyData:set(data)
    end

    local function createMockUnitData()
        local unitArray, traitArray, playerUnitData = {}, {}, {}

        for unitName, unitInfo in Information.Units do
            table.insert(unitArray, unitName)
        end

        for traitName in Information.Traits.TraitData do
            table.insert(traitArray, traitName)
        end
        table.sort(unitArray)
        table.sort(traitArray)

        for i = 1, 500 do
            local unitName = unitArray[i % #unitArray + 1]
            local unitId = tostring(i)

            playerUnitData[unitId] = {
                Asset = unitName,
                Trait = traitArray[math.random(#traitArray)],
                Level = i,
                EXP = 50,
                Worthiness = 50,

                Locked = if math.random() > 0.5 then true else nil,
                Favorited = if math.random() > 0.5 then os.clock() else nil,
                Equipped = i <= 5,
                HotbarSlot = i <= 5 and i or nil,
                StatPotential = {
                    Damage = {
                        Potential = if i % 2 == 1 then "Z" else "SSS",
                        Range = 0
                    },
                    SPA = {
                        Potential = if i % 2 == 1 then "SS" else "S",
                        Range = 0.5
                    },
                    Range = {
                        Potential = if i % 2 == 1 then "A" else "B",
                        Range = 0.75
                    }
                },
                Equipment = {
                    [1] = "1"
                },
                Shiny = i % 5 == 0
            }
        end

        playerUnitData["500"].Favorited = nil
        playerUnitData["500"].InTrainingGrounds = true
        Dependencies.SetUnitData(playerUnitData)
        peek(Dependencies.PlayerData).UnitData = playerUnitData
    end

    function Dependencies.ReconcileSet(path: { string }, value: any)
        local playerData = peek(Dependencies.PlayerData)
        local currentValue = playerData

        for index, key in path do
            local keyValue = currentValue[key]
            if keyValue == nil then
                currentValue[key] = {}
            end
            if index < #path then
                currentValue = currentValue[key]
            else
                currentValue[key] = value
            end
        end
        Dependencies.PlayerData:set(playerData)
    end

    function Dependencies.Get(path: { string })
        local playerData = peek(Dependencies.PlayerData)
        local currentValue = playerData

        for index, key in path do
            currentValue = currentValue[key]

            if currentValue == nil then
                break
            end
        end
        return currentValue
    end

    local function createMockEquipmentData()
        local assetArray, inventoryData = {}, {}

        for assetName, assetInfo in Information.Equipment.Info do
            table.insert(assetArray, assetName)
        end
        table.sort(assetArray)

        for i = 1, 500 do
            local assetName = assetArray[i % #assetArray + 1]
            local assetId = tostring(i)

            inventoryData[assetId] = {
                Asset = assetName,
                Equipped = if i == 1 then "1" else nil,

                Stats = {
                    [1] = {
                        Type = 1,
                        Value = math.random()
                    },
                    [2] = {
                        Type = 1,
                        Value = math.random()
                    }
                },
                Passives = {
                    [1] = {
                        Type = 1,
                        Values = { math.random() }
                    }
                }
            }
        end

        inventoryData["500"].Favorited = nil
        inventoryData["500"].InTrainingGrounds = true
        Dependencies.SetEquipmentData(inventoryData)
        peek(Dependencies.PlayerData).EquipmentData = inventoryData
    end

    local function createMockPortalData()
        local assetArray, inventoryData = {}, {}

        for assetName, assetInfo in Information.Portals.List do
            table.insert(assetArray, assetName)
        end
        table.sort(assetArray)

        for i = 1, 500 do
            local assetName = assetArray[i % #assetArray + 1]
            local assetId = tostring(i)

            inventoryData[assetId] = {
                Asset = assetName,
                Tier = math.random(1, 5),
                Losses = math.random(0, 3),
                Augment = math.random(0, 3)
            }
        end

        Dependencies.SetPortalData(inventoryData)
        peek(Dependencies.PlayerData).PortalData = inventoryData
    end

    local function createMockEmoteData()
        local inventoryData = {}

        for assetName, assetInfo in Information.Emotes do
            inventoryData[assetName] = {
                Asset = assetName
            }
        end

        Dependencies.SetEmoteData(inventoryData)
        peek(Dependencies.PlayerData).EmoteData = inventoryData
    end

    local function createMockMountData()
        local inventoryData = {}

        for assetName, assetInfo in Information.Mounts do
            inventoryData[assetName] = {
                Asset = assetName
            }
        end

        Dependencies.SetMountData(inventoryData)
        peek(Dependencies.PlayerData).MountData = inventoryData
    end

    local function createMockGuildData()
        local guildData = {
            Name = "TheBestGuildEVER",
            Motto = "This is the BEST guild ever!",
            Image = "127345120309392",
            ColorPalette = {
                Primary = Colors.DarkerGray:ToHex()
            },

            Members = {
                [tostring(localPlayer.UserId)] = {
                    Role = "Owner", -- "Member",Owner
                    Level = 0,
                    Exp = 0
                },
                [9457601908] = {
                    Role = "Officer",
                    Level = 0,
                    Exp = 0
                }
            },
            Vault = {
                Gold = 10000
            },
            Announcements = {
                [os.time() - 1] = {
                    Id = 1,
                    Message = "This is a guild message! This is a guild message! This is a guild message! This is a guild message! This is a guild message! This is a guild message! This is a guild message! This is a guild message! This is a guild message! This is a guild message! This is a guild message! This is a guild message! This is a guild message! This is a guild message! ",
                    AuthorId = localPlayer.UserId,
                    CreatedAt = os.time()
                },
                [os.time() - 2] = {
                    Id = 2,
                    Message = "This is a guild message!",
                    AuthorId = localPlayer.UserId,
                    CreatedAt = os.time()
                },
                [os.time() - 3] = {
                    Id = 3,
                    Message = "This is a guild message! This is a guild message! This is a guild message! This is a guild message! This is a guild message! This is a guild message! This is a guild message! This is a guild message! This is a guild message! ",
                    AuthorId = localPlayer.UserId,
                    CreatedAt = os.time()
                }
            },

            Level = 0,
            Exp = 0,
            Stats = {},

            Disbanded = false,
            Version = 1,
            SeenOps = {}
        }
        for i = 1, 50 do
            guildData.Members[math.random(1000000000)] = {
                Role = if math.random() < 0.5 then "Member" elseif math.random() < 0.4 then "Owner" else "High Officer",
                Level = math.random(100),
                Exp = math.random(1000)
            }
        end
        Dependencies.GuildData:set(guildData)
    end

    Dependencies = Utils.merge(Dependencies, {
        -- Preview fixture only; live summons are registered directly in ClientData.
        GameEnemies = scope:Value({}),
        GameSummons = scope:Value({}),
        Assets = Information.Assets,
        CameraShaker = CameraShaker,

        Keywords = Information.Keywords,
        PlayerData = scope:Value(require(script.MockPlayerData)),
        Stats = Information.StatPotential,
        Maps = Information.Maps,
        DamageTypes = Information.DamageTypes,
        -- PartyData = scope:Value({ Leader = game.Players:FindFirstChild("UmbralNV"),
        -- Players = { game.Players:FindFirstChild("UmbralNV"),
        -- game.Players:FindFirstChild("nox0116"), } }),

        Crafting = Information.Crafting,

        -- StatusEffects = Information.StatusEffects.Effects,

        BannerData = scope:Value({
            VillainInvasion = {
                CurrentPool = {
                    Mythic = {
                        {
                            Asset = "InumakiFrogSkin",
                            Chance = 100
                        }
                    },
                    Secret = {
                        [1] = {
                            Asset = "Gabimaru",
                            Chance = 100
                        }
                    }
                },
                BannerInfo = Information.BannerInfo.Banners.VillainInvasion
            }
        }),

        Traits = Information.Traits.TraitData,
        Units = Information.Units,
        Skins = Information.Skins,
        Items = Information.Items,
        Products = Information.Products.List,
        Battlepass = Information.Battlepass,

        Elements = Information.Elements,
        Archetypes = Information.Archetypes,
        Evolutions = Information.Evolutions,

        StageDrops = Information.StageDrops,
        Equipment = Information.Equipment.Info,
        Passives = Information.Passives,
        Abilities = Information.Abilities,
        UnitLevelInfo = Information.UnitLevelInfo,
        UpdateSchedule = scope:Value({
            Updates = {
                ["0"] = {
                    StartTime = os.time() - (6 * 24 * 60 * 60),
                    EndTime = os.time() + (9 * 24 * 60 * 60)
                }
            }
        })
    })

    for assetType, typeInfo in Information.AssetTypes do
        if not typeInfo.DataKey then
            continue
        end

        Dependencies[typeInfo.DataKey] = scope:KeyOf(Dependencies.PlayerData, typeInfo.DataKey)
        Dependencies[`Set{typeInfo.DataKey}`] = function() end
        Dependencies[`Set{typeInfo.DataKey}Path`] = function() end
    end

    -- Banners
    local banners = peek(Dependencies.BannerData) or {}

    for bannerId, stylingInfo in Information.BannerInfo.Styling do
        local models = stylingInfo.Models
        if not models then
            continue
        end
        if banners[bannerId] then
            continue
        end

        local currentPool = {}
        local bannerInfo = Information.BannerInfo.Banners[bannerId]
        local summonableAssets = table.clone(Information:GetSummonableAssets(bannerId, bannerInfo))

        if bannerInfo.ForcedPool then
            currentPool = bannerInfo.ForcedPool
        else
            for rarity, rarityModels in models do
                local rarityPool = {}
                currentPool[rarity] = rarityPool

                for _ in rarityModels do
                    for index, assetName in summonableAssets do
                        local assetRarity = Information:GetAssetRarity(assetName)
                        if assetRarity ~= rarity then
                            continue
                        end

                        table.remove(summonableAssets, index)
                        table.insert(rarityPool, {
                            Asset = assetName,
                            Chance = math.round(100 / #rarityModels),
                            Featured = index == 1
                        })
                        break
                    end
                end
            end
        end

        banners[bannerId] = {
            CurrentPool = currentPool,
            BannerInfo = bannerInfo
        }
    end

    local playerData = peek(Dependencies.PlayerData)
    for bannerId, bannerInfo in Information.BannerInfo.Banners do
        Dependencies.ReconcileSet({ "BannerData", bannerId }, {
            SummonCount = math.random(1, 100)
        })
    end

    -- Battlepass
    Dependencies.BattlepassData = {}
    for battlepass, battlepassInfo in Information.Battlepass.Battlepasses do
        Dependencies.BattlepassData[battlepass] = {
            BattlepassInfo = battlepassInfo
        }
    end

    -- Tournament
    local tournaments = peek(Dependencies.TournamentData) or {}
    local playerTournamentData = {}

    for _, tournamentId in { "Infinite_1", "TowerOfGod" } do
        local tournamentType = string.split(tournamentId, "_")[1]
        local activeBrackets = playerTournamentData.ActiveBrackets or {}
        playerTournamentData.ActiveBrackets = activeBrackets

        activeBrackets[tournamentId] = {
            ["1"] = {
                BracketName = "1234",
                HighestScore = 100
            }
        }
        tournaments[tournamentId] = {
            DisplayName = tournamentType,
            MapName = "SchoolGrounds",
            Season = 2,

            Rewards = {},
            Modifiers = {
                Traitless = true,
                Resistance = 0.5
            },
            Milestones = {
                {
                    Floor = 5,
                    Rewards = {
                        { Asset = "TraitReroll", Amount = 5 },
                        { Asset = "StatReroll", Amount = 5 }
                    }
                },
                {
                    Floor = 10,
                    Rewards = {
                        { Asset = "TraitReroll", Amount = 5 },
                        { Asset = "StatReroll", Amount = 5 }
                    }
                },
                {
                    Floor = 20,
                    Rewards = {
                        { Asset = "TraitReroll", Amount = 5 },
                        { Asset = "StatReroll", Amount = 5 }
                    }
                },
                {
                    Floor = 30,
                    Rewards = {
                        { Asset = "TraitReroll", Amount = 5 },
                        { Asset = "StatReroll", Amount = 5 }
                    }
                },
                {
                    Floor = 40,
                    Rewards = {
                        { Asset = "TraitReroll", Amount = 5 },
                        { Asset = "StatReroll", Amount = 5 }
                    }
                },
                {
                    Floor = 50,
                    Rewards = {
                        { Asset = "Tobirama", Data = { Shiny = false } },
                        { Asset = "TraitReroll", Amount = 5 },
                        { Asset = "StatReroll", Amount = 5 }
                    }
                },
                {
                    Floor = 60,
                    Rewards = {
                        { Asset = "TraitReroll", Amount = 5 },
                        { Asset = "StatReroll", Amount = 5 }
                    }
                },
                {
                    Floor = 70,
                    Rewards = {
                        { Asset = "TraitReroll", Amount = 5 },
                        { Asset = "StatReroll", Amount = 5 }
                    }
                },
                {
                    Floor = 80,
                    Rewards = {
                        { Asset = "TraitReroll", Amount = 5 },
                        { Asset = "StatReroll", Amount = 5 }
                    }
                },
                {
                    Floor = 90,
                    Rewards = {
                        { Asset = "TraitReroll", Amount = 5 },
                        { Asset = "StatReroll", Amount = 5 }
                    }
                },
                {
                    Floor = 100,
                    Rewards = {
                        { Asset = "TraitReroll", Amount = 5 },
                        { Asset = "StatReroll", Amount = 5 }
                    }
                },
                {
                    Floor = 110,
                    Rewards = {
                        { Asset = "TraitReroll", Amount = 5 },
                        { Asset = "StatReroll", Amount = 5 }
                    }
                },
                {
                    Floor = 120,
                    Rewards = {
                        { Asset = "TraitReroll", Amount = 5 },
                        { Asset = "StatReroll", Amount = 5 }
                    }
                },
                {
                    Floor = 130,
                    Rewards = {
                        { Asset = "TraitReroll", Amount = 5 },
                        { Asset = "StatReroll", Amount = 5 }
                    }
                },
                {
                    Floor = 140,
                    Rewards = {
                        { Asset = "TraitReroll", Amount = 5 },
                        { Asset = "StatReroll", Amount = 5 }
                    }
                },
                {
                    Floor = 150,
                    Rewards = {
                        { Asset = "TraitReroll", Amount = 5 },
                        { Asset = "StatReroll", Amount = 5 }
                    }
                }
            }
        }
    end

    for _, rewardBracket in { "1", "2-5", "6-20", "21-50", "51-100", "101" } do
        for _, data in tournaments do
            if typeof(data) ~= "table" then
                continue
            end

            data.Season = 2
            data.BracketName = "ABCD"
        end
    end

    for _, tournamentModule in game.ServerScriptService.SharedSystems.TournamentSystem.Tournaments:GetChildren() do
        local parameterModule = tournamentModule:FindFirstChild("Parameters")
        local rewardsDirectory = parameterModule and parameterModule:FindFirstChild("Rewards")
        if not rewardsDirectory then
            continue
        end

        for _, child in rewardsDirectory:GetChildren() do
            local success, result = pcall(require, child)
            if success then
                local tournamentData = tournaments[tournamentModule.Name] or {}
                tournamentData.Rewards = tournamentData.Rewards or {}
                tournamentData.Rewards[child.Name] = result
            end
        end
    end
    Dependencies.TournamentData:set(tournaments)
    peek(Dependencies.PlayerData).TournamentData = playerTournamentData

    -- for index = 1, 5 do local tournamentId = `Infinite_{index}` local newInfo =
    -- table.clone(Dependencies.TournamentData.Infinite) newInfo.DisplayName =
    -- `Global Tournament #{index}` Dependencies.TournamentData[tournamentId] = newInfo
    -- end Dependencies.TournamentData.Infinite = nil

    -- for _, tournamentInfo in Dependencies.TournamentData do tournamentInfo.MapName =
    -- "Dressrosa" end

    for key, value in Dependencies.Passives.Passives do
        Dependencies.Information.Passives.Passives[key] = value
    end
    for key, value in Dependencies.Abilities.Abilities do
        Dependencies.Information.Abilities.Abilities[key] = value
    end

    local accessoryArray = {}
    for accessoryName in Dependencies.Information.Accessories do
        table.insert(accessoryArray, accessoryName)
    end
    table.sort(accessoryArray)
    local accessories = {}
    for i = 1, 100 do
        accessories[tostring(i)] = {
            Asset = accessoryArray[i % #accessoryArray + 1],
            -- Locked = math.random() > 0.5, Favorited = if math.random() > 0.5 then
            -- os.clock() else nil,
            Equipped = if i == 1 then "1" else nil
        }
    end

    peek(Dependencies.PlayerData).AccessoryData = accessories
    createMockEquipmentData()
    createMockPortalData()
    createMockEmoteData()
    createMockMountData()
    createMockUnitData()
    createMockGuildData()
    createMockEventData()

    Dependencies.HotbarState = {
        UnitManagement = true,
        Slots = {
            ["1"] = {
                ID = "1",
                AssetType = "Unit",
                Disabled = true
            }
        }
    }

    for slotIndex, unitId in peek(Dependencies.PlayerData).HotbarData do
        Dependencies.HotbarState.Slots[tostring(slotIndex)] = {
            ID = unitId,
            AssetType = "Unit"
        }
    end
    Dependencies.HotbarState.Slots["3"] = {
        AssetType = "Unit",
        ID = Dependencies.FindFirstUnitId("Itachi")
    }

    -- Products
    local timedProducts = Information.Products:GetTimedProducts()
    playerData.Products = {}

    for assetName, assetInfo in timedProducts do
        local startTime = os.time()
        local resetKey = assetInfo.PurchaseResetKey or ""

        playerData.Products[assetName .. resetKey] = {
            StartTime = startTime,
            ExpireTime = startTime + math.random(10 * 60, 60 * 60)
        }
    end

    -- Quests
    Nodes.QUEST_CATEGORY_LOADED:Connect(GeneralUtils:GetDeferredCallback(createMockPlayerQuests, 0.1))

    for _, eventModule in ServerScriptService.SharedSystems.EventSystem.Events:GetChildren() do
        local quests = eventModule:FindFirstChild("Quests")
        if not quests then
            continue
        end

        for _, categoryModule in quests:GetChildren() do
            Information.Quests:LoadCategoryModule(categoryModule)
        end
    end

    peek(Dependencies.PlayerData).Index = {
        Unit = {
            Sabo = true
        }
    }

    -- Overhead Data
    Dependencies.PlayerOverheadData = {}

    for _, player in Players:GetPlayers() do
        Dependencies.PlayerOverheadData[player] = {
            Level = 10,
            GuildName = "Test Guild",
            GuildColor = "000000",
            GuildImage = string.gsub(Images.MenuIcons.Guild, "rbxassetid://", ""),
            TitleData = {
                Asset = "TournamentConquerorTitle"
            }
        }
    end

    -- Mock Nodes
    local mockNodes = {}

    Actions.FireNode = function(node: string, _, ...)
        if not mockNodes[node] then
            return
        end

        return mockNodes[node](...)
    end

    Actions.BindMockNode = function(node: string, callback: () -> ())
        mockNodes[node] = callback
    end

    local assetCache = {}

    local function getPreferredMapEnemies(assetName: string)
        local enemyInfo = Information.Enemies.List[assetName] or {}
        local maps = enemyInfo.Maps or {}

        for _, gamemode in { "Story", "Raid" } do
            for mapName, mapEnemyInfo in maps do
                if table.find(mapEnemyInfo.Gamemodes, gamemode) then
                    return mapName
                end
            end
        end
    end

    local function getEnemyAssetModel(assetName: string, extraData: {}?)
        local storedAsset = ServerStorage.Assets.Enemies:FindFirstChild(assetName, true)
        if storedAsset then
            return storedAsset
        end

        local mapName = getPreferredMapEnemies(assetName)
        local mapEnemyAsset = `{mapName}Enemies`
        local assetId = AssetList:GetAssetIdFromName(`{mapName}Enemies`)
        if not assetId then
            return
        end

        local mapEnemies = assetCache[mapEnemyAsset]
        if not mapEnemies then
            mapEnemies = GeneralUtils:TryDownloadAsset(assetId, true, 1)
            assetCache[mapEnemyAsset] = mapEnemies
        end

        if mapEnemies then
            return mapEnemies:FindFirstChild(assetName, true)
        end
    end

    local directories = {
        Accessory = ServerStorage.Assets.Accessories,
        Payload = ServerStorage.Assets.Payloads,
        Mount = ServerStorage.Assets.Mounts
    }

    Actions.GetUIAsset = function(assetName: string)
        return Actions.GetAssetModel(assetName, nil, "UI")
    end
    Actions.GetAsset = function(assetName: string)
        local toDispatchDirectory = game.ServerScriptService.ToDispatch:FindFirstChild(assetName, true)
        local asset = toDispatchDirectory and toDispatchDirectory:FindFirstChild(assetName) or toDispatchDirectory
        asset = asset or game.ServerStorage.Assets:FindFirstChild(assetName, true)
        return asset
    end
    Actions.GetAssetModel = function(assetName: string, extraData: {}?, assetType: string?)
        -- return game.ServerStorage.Assets.Units.Template.Model
        local assetType = assetType or Information:GetAssetType(assetName)
        if assetType == "Enemy" then
            return getEnemyAssetModel(assetName, extraData)
        elseif assetType == "Payload" then
            return ServerStorage.Assets.Payloads:FindFirstChild(assetName) or ServerStorage.Assets.Payloads.Template
        elseif assetType == "UI" then
            return ServerStorage.Assets.UI:FindFirstChild(assetName)
        end

        local assetDirectory = directories[assetType]
        if assetDirectory then
            local model = assetDirectory:FindFirstChild(assetName)
            if model then
                return model:FindFirstChild("Model", true) or model
            end
        end

        local extraData = extraData or {}
        local assetId = AssetList:GetAssetIdFromName(assetName)
        local cacheTag = assetName .. HttpService:JSONEncode(extraData)
        if not assetCache[cacheTag] then
            local asset, model

            if assetId then
                asset = GeneralUtils:TryDownloadAsset(assetId, true, 1)
            else
                local model = game.ServerScriptService.ToDispatch:QueryDescendants(`Folder#{assetName} > Model`)[1]
                local toDispatchDirectory = model and model.Parent
                asset = toDispatchDirectory and toDispatchDirectory:FindFirstChild(assetName) or toDispatchDirectory
                asset = asset or game.ServerStorage.Assets:FindFirstChild(assetName, true)
            end
            model = if asset and asset:IsA("Model")
                then asset
                else asset and (asset:FindFirstChild("Model") or asset:FindFirstChildOfClass("Model")) or asset

            if extraData.Shiny then
                model = asset and asset:FindFirstChild("Shiny") or model
            end
            if not model then
                return
            end

            assetCache[cacheTag] = model
            optimizeAsset(model)
        end
        return assetCache[cacheTag]
    end

    Actions.GetVFXAsset = function(assetName: string, skillName: string?)
        local assetName = `{assetName}VisualEffects`
        local assetId = AssetList:GetAssetIdFromName(assetName)
        local cacheTag = assetName

        if not assetCache[cacheTag] and assetId then
            assetCache[cacheTag] = GeneralUtils:TryDownloadAsset(assetId, true, 1)
        end
        if assetCache[cacheTag] and skillName then
            return assetCache[cacheTag]:FindFirstChild(skillName, true)
        end
        return assetCache[cacheTag]
    end

    Actions.GetAssetInfo = function(assetName: string)
        local assetInfo = Dependencies.Assets[assetName]
        if not assetInfo then
            local _, fallback = next(Dependencies.Assets)
            assetInfo = fallback
        end
        return assetInfo
    end
    Actions.GetAssetType = function(assetName: string)
        local assetInfo = Actions.GetAssetInfo(assetName)
        return assetInfo.Type
    end

    -- All preview/live selection happens here; components always use ClientData.
    Dependencies.ClientDataMocks = require(Package.ClientData.Mock).BindDependencies(scope, Dependencies)

    return Dependencies
end
