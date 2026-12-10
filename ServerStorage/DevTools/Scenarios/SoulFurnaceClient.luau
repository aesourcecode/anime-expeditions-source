-- Soul Furnace HUD/forge wiring on Ricky's player, in steps so the live HUD can be
-- screenshotted between them. Start -> Breakthrough -> Forge -> End. End restores the
-- data snapshot taken by Start.
local function endActiveGame(H: any)
    local currentGame = H.GetGame()
    if currentGame and currentGame:IsActive() and currentGame:GetGamemode() ~= "Lobby" then
        H.DestroyGame()
    end
end

local function getFurnace(H: any): (any, any, string)
    local currentGame = H.GetGame()
    assert(currentGame and currentGame:GetGamemode() == "SoulFurnace", "Soul Furnace is not running")
    return currentGame, currentGame.SoulFurnaceState, tostring(H.GetPlayer().UserId)
end

local function waitFor(predicate: () -> boolean, timeout: number): boolean
    local deadline = os.clock() + timeout
    repeat
        if predicate() then
            return true
        end
        task.wait(0.25)
    until os.clock() > deadline
    return false
end

local Steps = {}

function Steps.Start(H: any)
    H.BeginSession()
    endActiveGame(H)
    pcall(H.StartStage, "SoulFurnace", "SoulFurnace", nil, "Hard")
    local currentGame = H.GetGame()
    H.Check("Soul Furnace started", currentGame ~= nil and currentGame:GetGamemode() == "SoulFurnace")
    waitFor(function()
        local votePrompt = currentGame.Maid.GameMaid and currentGame.Maid.GameMaid.VotePrompt
        if votePrompt and votePrompt.Request_Response then
            pcall(votePrompt.Request_Response, votePrompt, H.GetPlayer(), true)
        end
        return currentGame.Replica.Data.Active == true
    end, 20)
    H.Check("start vote passed", currentGame.Replica.Data.Active == true)
    currentGame:SetBaseHealth(1000000)

    local catalog = currentGame.Replica.Data.SoulFurnaceCatalog
    H.Check("catalog replicated", catalog ~= nil and catalog.Recipes ~= nil)
    H.Check("Hidan recipe removed", catalog ~= nil and catalog.Recipes.HidanEquipment == nil)
    H.Check("boosts marked available", catalog ~= nil and catalog.Recipes.DamageBoost.Available == true)
    H.Check("final boss available", catalog ~= nil and catalog.Recipes.FinalBoss.Available == true)
    H.Check("breakthrough text for 2 bars", catalog ~= nil and catalog.Breakthroughs["2"] ~= nil)
    return H.Summary()
end

function Steps.Breakthrough(H: any)
    local currentGame, state, owner = getFurnace(H)
    while state.HeatLevel < 2 do
        currentGame:AddSoulFurnaceSouls(state.Config.InitialHeatRequirement * 10)
    end
    currentGame:ReplicateSoulFurnace()
    local furnace = currentGame.Replica.Data.SoulFurnace
    H.Check("heat level 2 reached", furnace.HeatLevel >= 2, `heat {furnace.HeatLevel}`)
    H.Check(
        "breakthrough end time replicated",
        type(furnace.BreakthroughEndsAt) == "number" and furnace.BreakthroughEndsAt > currentGame:GetTime()
    )
    return { Summary = H.Summary(), Heat = furnace.HeatLevel, Souls = state.Wallets[owner].Souls }
end

function Steps.Forge(H: any)
    local currentGame, state, owner = getFurnace(H)
    local player = H.GetPlayer()
    if state.HeatLevel < 4 then
        local ok, reason = currentGame:Request_SoulFurnaceForge(player, "OpenPath")
        H.Check("Unlock Path refused below Tier II", ok == false, tostring(reason))
        task.wait(0.3)
    end
    local ok, reason = currentGame:Request_SoulFurnaceForge(player, "FinalBoss")
    H.Check("Final Boss refused (not built)", ok == false, tostring(reason))
    task.wait(0.3)

    while state.HeatLevel < 4 do
        currentGame:AddSoulFurnaceSouls(state.Config.InitialHeatRequirement * 10)
    end
    currentGame:ReplicateSoulFurnace()
    H.Check("forge tier II at 4 bars", currentGame.Replica.Data.SoulFurnace.ForgeTier == 2)

    local soulsBefore = state.Wallets[owner].Souls
    ok, reason = currentGame:Request_SoulFurnaceForge(player, "OpenPath")
    H.Check("Unlock Path accepted at Tier II", ok == true, tostring(reason))
    local gamePlayer = currentGame:GetGamePlayer(player)
    local job = gamePlayer.Replica.Data.SoulFurnace.Forge
    H.Check("forge job replicated to the player", job ~= nil and job.RecipeId == "OpenPath")
    H.Check("souls spent", state.Wallets[owner].Souls == soulsBefore - state.Config.Recipes.OpenPath.Cost)
    task.wait(0.3)
    local busyOk, busyReason = currentGame:Request_SoulFurnaceForge(player, "ClosePath")
    H.Check("second forge refused while busy", busyOk == false and busyReason == "ForgeBusy", tostring(busyReason))
    return { Summary = H.Summary(), Job = job }
end

-- Queues more recipes behind the current forge, so the HUD queue shows waiting items.
function Steps.QueueMore(H: any, ...)
    local currentGame, state, owner = getFurnace(H)
    local player = H.GetPlayer()
    local results = {}
    for _, recipeId in { ... } do
        local ok, reason = currentGame:Request_SoulFurnaceForge(player, recipeId)
        H.Check(`{recipeId} queued`, ok == true, tostring(reason))
        table.insert(results, `{recipeId}: {ok} {reason}`)
        task.wait(0.3)
    end
    return { Summary = H.Summary(), Results = results }
end

function Steps.WaitForge(H: any)
    local currentGame, state, owner = getFurnace(H)
    pcall(H.SetSpeed, 3)
    local done = waitFor(function()
        return state.Jobs[owner] == nil
    end, 40)
    H.Check("forge finished", done)
    H.Check("extra path opened", state.AdditionalPaths == 1, `paths {state.AdditionalPaths}`)
    H.Check("path 4 enabled", not currentGame.MapClass:IsPathDisabled(4))
    return H.Summary()
end

-- Fills bars up to `target`, then checks what the heat bar's bonus line and the forge
-- tier strip read.
function Steps.Bonuses(H: any, target: number?)
    local currentGame, state, owner = getFurnace(H)
    local goal = target or 3
    local config = state.Config
    while state.HeatLevel < goal do
        -- Exactly the souls left in the current bar, so it stops on the target level.
        local required = math.ceil(config.InitialHeatRequirement * config.HeatRequirementGrowth ^ state.HeatLevel)
        currentGame:AddSoulFurnaceSouls(math.max(required - state.HeatSouls, 1))
    end
    currentGame:ReplicateSoulFurnace()
    local furnace = currentGame.Replica.Data.SoulFurnace
    H.Check(`heat level {goal}`, furnace.HeatLevel == goal, `heat {furnace.HeatLevel}`)
    H.Check(
        "health multiplier replicated",
        math.abs(furnace.HealthMultiplier - config.HealthGrowthPerHeat ^ furnace.HeatLevel) < 1e-9,
        tostring(furnace.HealthMultiplier)
    )
    H.Check(
        "candy multiplier replicated",
        math.abs(furnace.CandyMultiplier - config.CandyGrowthPerHeat ^ furnace.HeatLevel) < 1e-9,
        tostring(furnace.CandyMultiplier)
    )
    H.Check(
        "tier gates replicated",
        furnace.Breakthroughs.ForgeTierII == config.Breakthroughs.ForgeTierII
            and furnace.Breakthroughs.ForgeTierIII == config.Breakthroughs.ForgeTierIII
    )
    return {
        Summary = H.Summary(),
        Heat = furnace.HeatLevel,
        ForgeTier = furnace.ForgeTier,
        ExpectedHealth = `+{math.round((furnace.HealthMultiplier - 1) * 100)}%`,
        ExpectedCandy = `+{math.round((furnace.CandyMultiplier - 1) * 100)}%`,
        Souls = state.Wallets[owner].Souls
    }
end

-- The heat bar's "next bar" preview reads the per-bar growth from the replicated catalog.
function Steps.HeatCatalog(H: any)
    local currentGame, state = getFurnace(H)
    local catalog = currentGame.Replica.Data.SoulFurnaceCatalog
    H.Check(
        "health growth in catalog",
        catalog.HealthGrowthPerHeat == state.Config.HealthGrowthPerHeat,
        tostring(catalog.HealthGrowthPerHeat)
    )
    H.Check(
        "candy growth in catalog",
        catalog.CandyGrowthPerHeat == state.Config.CandyGrowthPerHeat,
        tostring(catalog.CandyGrowthPerHeat)
    )
    return {
        Summary = H.Summary(),
        HealthGrowth = catalog.HealthGrowthPerHeat,
        CandyGrowth = catalog.CandyGrowthPerHeat,
        Heat = state.HeatLevel
    }
end

-- Part-fills the current heat bar (never completes it), so the HUD shows a fill over the
-- last bar's colour.
function Steps.HeatSouls(H: any, fraction: number?)
    local currentGame, state, owner = getFurnace(H)
    local config = state.Config
    local required = math.ceil(config.InitialHeatRequirement * config.HeatRequirementGrowth ^ state.HeatLevel)
    local goal = math.clamp(math.floor(required * (fraction or 0.5)), 0, required - 1)
    if goal > state.HeatSouls then
        currentGame:AddSoulFurnaceSouls(goal - state.HeatSouls)
    end
    currentGame:ReplicateSoulFurnace()
    H.Check("bar part-filled", state.HeatSouls == goal, `{state.HeatSouls} / {required}`)
    return { Summary = H.Summary(), Heat = state.HeatLevel, HeatSouls = state.HeatSouls, Required = required }
end

-- Fills to the next breakthrough and records every SendGameWarning the match sends (test
-- server only).
function Steps.BreakthroughProbe(H: any)
    local currentGame, state, owner = getFurnace(H)
    local sent = {}
    currentGame.SendGameWarning = function(self, params)
        table.insert(sent, {
            Label = params.Label,
            Text = params.Text,
            Now = self:GetTime(),
            Duration = params.Duration
        })
        return getmetatable(self).SendGameWarning(self, params)
    end
    local before = state.HeatLevel
    local config = state.Config
    repeat
        local required = math.ceil(config.InitialHeatRequirement * config.HeatRequirementGrowth ^ state.HeatLevel)
        currentGame:AddSoulFurnaceSouls(math.max(required - state.HeatSouls, 1))
    until state.HeatLevel >= 2 and state.HeatLevel % 2 == 0
    currentGame.SendGameWarning = nil
    local furnace = currentGame.Replica.Data.SoulFurnace
    H.Check("warning sent on breakthrough", #sent > 0, `heat {before} -> {state.HeatLevel}`)
    return {
        Summary = H.Summary(),
        Sent = sent,
        EndsAt = furnace.BreakthroughEndsAt,
        GameTime = currentGame.Replica.Data.GameTime,
        Heat = state.HeatLevel
    }
end

-- Sets the wallet to an exact amount, so the souls/Yen row can be checked with short and
-- long numbers.
function Steps.SetSouls(H: any, amount: number?)
    local currentGame, state, owner = getFurnace(H)
    state.Wallets[owner].Souls = amount or 0
    currentGame:ReplicateSoulFurnace()
    local gamePlayer = currentGame:GetGamePlayer(H.GetPlayer())
    local replicated = gamePlayer.Replica.Data.SoulFurnace.Souls
    H.Check(`souls set to {amount}`, replicated == amount, tostring(replicated))
    return { Summary = H.Summary(), Souls = replicated }
end

-- Checks the forge shop data the forge menu reads, and installs DevTools.EventActionProbe
-- so the client can open the forge and forge through the game's own Actions.
function Steps.Shop(H: any)
    local currentGame, state, owner = getFurnace(H)
    local player = H.GetPlayer()
    local Information = require(game:GetService("ReplicatedStorage").Shared.Information) :: any
    local shop = currentGame.SoulFurnaceShops and currentGame.SoulFurnaceShops[player]
    local shopInfo = shop and shop:GetShopInfo("Forge")
    H.Check("forge shop found", shopInfo ~= nil)
    if shopInfo then
        H.Check("shop currency is HalloweenSouls", shopInfo.Currency == "HalloweenSouls", tostring(shopInfo.Currency))
        local path = shopInfo.CurrencyPaths and shopInfo.CurrencyPaths.HalloweenSouls
        H.Check("souls balance path declared", path ~= nil and path[1] == "SoulFurnace" and path[2] == "Souls")
        for _, item in shopInfo.Items do
            local info = Information:GetAsset(item.Name)
            H.Check(
                `{item.RecipeId} asset {item.Name}`,
                info ~= nil and info.DisplayName ~= nil and info.Icon ~= nil and info.Icon ~= "",
                info and `{info.DisplayName} / {info.Rarity} / {info.Icon}` or "missing"
            )
            H.Check(`{item.RecipeId} priced in HalloweenSouls`, item.Currency == "HalloweenSouls")
        end
    end
    local souls = Information:GetAsset("HalloweenSouls")
    H.Check(
        "HalloweenSouls asset synced",
        souls ~= nil and souls.DisplayName == "Souls" and souls.Unobtainable == true,
        souls and `{souls.DisplayName} / {souls.SubType} / icon '{tostring(souls.Icon)}'` or "missing"
    )
    local playerGui = player:WaitForChild("PlayerGui")
    if not playerGui:FindFirstChild("EventActionProbe") then
        game:GetService("ServerStorage").DevTools.EventActionProbe:Clone().Parent = playerGui
    end
    return {
        Summary = H.Summary(),
        Souls = state.Wallets[owner].Souls,
        SoulsAsset = souls
            and { DisplayName = souls.DisplayName, SubType = souls.SubType, Icon = souls.Icon, Rarity = souls.Rarity }
    }
end

-- Swaps the Soul Furnace match for a Story match in the same session, to check the Yen
-- row without souls.
function Steps.Story(H: any)
    endActiveGame(H)
    pcall(H.StartStage, "Story", "SchoolGrounds", 1, "Normal")
    local currentGame = H.GetGame()
    H.Check("story match started", currentGame ~= nil and currentGame:GetGamemode() == "Story")
    waitFor(function()
        local votePrompt = currentGame.Maid.GameMaid and currentGame.Maid.GameMaid.VotePrompt
        if votePrompt and votePrompt.Request_Response then
            pcall(votePrompt.Request_Response, votePrompt, H.GetPlayer(), true)
        end
        return currentGame.Replica.Data.Active == true
    end, 20)
    H.Check("story start vote passed", currentGame.Replica.Data.Active == true)
    currentGame:SetBaseHealth(1000000)
    return H.Summary()
end

function Steps.End(H: any)
    local probe = H.GetPlayer():WaitForChild("PlayerGui"):FindFirstChild("EventActionProbe")
    if probe then
        probe:Destroy()
    end
    local result = H.EndSession()
    H.Check("data restored to the snapshot", #result.Remaining == 0, table.concat(result.Remaining, ", "))
    return { Summary = H.Summary(), Restored = result.Restored }
end

return function(H: any, step: string, ...)
    local callback = Steps[step]
    assert(callback, `unknown step {step}`)
    local ok, result = pcall(callback, H, ...)
    if not ok then
        H.Check(`{step} ran without throwing`, false, tostring(result))
        return H.Summary()
    end
    return result
end
