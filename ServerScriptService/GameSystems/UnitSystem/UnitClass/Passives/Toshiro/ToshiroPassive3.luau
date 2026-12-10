const ByakuyaKit = require("@game/ServerScriptService/GameSystems/UnitSystem/UnitClass/Passives/Byakuya/ByakuyaKit")
const Maid = require("@packages/Maid")
const PassiveUtils = require("@game/ServerScriptService/GameSystems/UnitSystem/PassiveUtils")
const ToshiroKit = require("./ToshiroKit")
const UnitClass = require("@game/ServerScriptService/GameSystems/UnitSystem/UnitClass")

const BYAKUYA = "ByakuyaEVO"

const KENPACHI = "KenpachiEVO"
const ENHANCED_DOMAIN = "ToshiroByakuyaAbility1"
const ENHANCED_SAVAGE_REBOUND = "ToshiroKenpachiPassive2"
const ENHANCED_KENPACHI_PASSIVES = {
    KenpachiPassive1 = "ToshiroKenpachiPassive1",
    KenpachiPassive2 = ENHANCED_SAVAGE_REBOUND
}
const ROAR_SKILL = "Skill4"
const RED_ROAR_EFFECTS = "ToshiroKenpachi"

const SELECTION_ABILITIES = {
    [BYAKUYA] = "ToshiroByakuyaSelectionAbility1",
    [KENPACHI] = "ToshiroKenpachiSelectionAbility1"
}

const function enhanceByakuya(byakuya: UnitClass.Class): () -> ()
    ByakuyaKit.SetDomainAbility(byakuya, ENHANCED_DOMAIN)
    return function()
        if next(byakuya) and not byakuya.IsDestroying then
            ByakuyaKit.SetDomainAbility(byakuya, nil)
        end
    end
end

const function enhanceKenpachi(kenpachi: UnitClass.Class): () -> ()
    const enhancementMaid = Maid.new()
    const roarDebuff = (kenpachi:GetPassiveParameters(ENHANCED_SAVAGE_REBOUND)[2] or 25) / 100

    const replacedPassives = kenpachi:GetPassives()
    for original, enhanced in ENHANCED_KENPACHI_PASSIVES do
        if not table.find(replacedPassives, original) then
            continue
        end

        kenpachi:DisablePassive(original)
        enhancementMaid:Add(kenpachi:GrantPassive(enhanced))
        enhancementMaid:Add(function()
            if next(kenpachi) and not kenpachi.IsDestroying then
                kenpachi:EnablePassive(original)
            end
        end)
    end

    enhancementMaid:Add(kenpachi:BeforeAttackStarted(function(attackParams)
        if attackParams.SkillName == ROAR_SKILL then
            attackParams.VFXName = RED_ROAR_EFFECTS
        end
    end))

    enhancementMaid:Add(kenpachi.Stunned:Connect(function()
        for _, nearbyUnit in PassiveUtils:GetUnitsInRange(kenpachi) do
            if not PassiveUtils:IsValidUnit(nearbyUnit) or nearbyUnit.IsDestroying or nearbyUnit:IsClone() then
                continue
            end

            kenpachi:ApplyBuff(nearbyUnit, {
                Stat = "Damage",
                Type = "Multiply",
                Value = -roarDebuff,
                IsDebuff = true,
                StackId = ENHANCED_SAVAGE_REBOUND,
                SourceText = "$" .. ENHANCED_SAVAGE_REBOUND
            })
        end
    end))

    return function()
        enhancementMaid:Destroy()
    end
end

const ENHANCEMENTS: { [string]: (chosenUnit: UnitClass.Class) -> () -> () } = {
    [BYAKUYA] = enhanceByakuya,
    [KENPACHI] = enhanceKenpachi
}

return function(unit: UnitClass.Class, _parameters, maid: Maid.Class)
    const state = ToshiroKit.GetState(unit)
    const offerMaids: { [UnitClass.Class]: Maid.Class } = {}

    const function isCandidate(otherUnit: UnitClass.Class): boolean
        if not PassiveUtils:IsValidUnit(otherUnit) or otherUnit.IsDestroying or otherUnit:IsClone() then
            return false
        end
        if not SELECTION_ABILITIES[otherUnit:GetUnitName()] or otherUnit:GetOwner() ~= unit:GetOwner() then
            return false
        end
        return otherUnit:GetGameID() == unit:GetGameID() and otherUnit:GetMapID() == unit:GetMapID()
    end

    const function withdrawOffer(candidate: UnitClass.Class)
        offerMaids[candidate]:Destroy()
        offerMaids[candidate] = nil
    end

    const function offer(candidate: UnitClass.Class)
        if state.ChosenUnit or offerMaids[candidate] or not isCandidate(candidate) then
            return
        end

        const offerMaid = Maid.new()
        offerMaids[candidate] = offerMaid
        offerMaid:Add(ToshiroKit.OfferChoice(unit, candidate))
        offerMaid:Add(candidate.Destroying:Once(function()
            withdrawOffer(candidate)
        end))

        const selectionAbility = SELECTION_ABILITIES[candidate:GetUnitName()]
        if candidate:GetUnitName() ~= BYAKUYA then
            offerMaid:Add(candidate:GrantAbility(selectionAbility))
            return
        end

        const byakuyaState = ByakuyaKit.GetState(candidate)
        const function offerOnceFullyReleased()
            offerMaid.SelectionAbility = if byakuyaState.IsFullyReleased
                then candidate:GrantAbility(selectionAbility)
                else nil
        end
        offerMaid:Add(byakuyaState.Changed:Connect(offerOnceFullyReleased))
        offerOnceFullyReleased()
    end

    const function withdrawOffers()
        for candidate in offerMaids do
            withdrawOffer(candidate)
        end
    end

    const function enhanceChosenUnit()
        const chosenUnit = state.ChosenUnit
        if not chosenUnit or not PassiveUtils:IsValidUnit(chosenUnit) or chosenUnit.IsDestroying then
            return
        end

        const enhance = ENHANCEMENTS[chosenUnit:GetUnitName()]
        if enhance then
            maid:Add(enhance(chosenUnit))
        end
    end
    enhanceChosenUnit()

    for _, otherUnit in UnitClass.GetAll(unit:GetGameID(), unit:GetMapID()) do
        offer(otherUnit)
    end
    -- Created fires before the new unit's subclass has finished setting it up
    maid:Add(UnitClass.Created:Connect(function(createdUnit)
        task.defer(offer, createdUnit)
    end))
    maid:Add(state.UnitChosen:Connect(function()
        withdrawOffers()
        enhanceChosenUnit()
    end))
    maid:Add(withdrawOffers)
end
