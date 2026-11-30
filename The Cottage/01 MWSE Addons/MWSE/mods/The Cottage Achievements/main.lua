if not tes3.isModActive("The Cottage.ESP") then
    return
end

event.register("initialized", function()
    local framework = include("sb_achievements.interop")
    if not framework then
        return
    end

    local category = framework.registerCategory("The Cottage")
    local iconPath = "Icons\\cottage\\ach_"

    local function registerAchievement(id, title, description, global, target, progress, hidden)
        local achievement = {
            id = "thecottage_" .. id,
            category = category,
            title = title,
            desc = description,
            icon = iconPath .. id .. ".tga",
            colour = framework.colours.blue,
        }

        local function readProgress()
            return tes3.getGlobal(global) or 0
        end

        if progress then
            achievement.conditionType = framework.conditionType.progressAmount
            achievement.progress = readProgress
            achievement.progressMax = function()
                return target
            end
        else
            achievement.conditionType = framework.conditionType.instant
            achievement.condition = function()
                return readProgress() == target
            end
        end

        if hidden then
            achievement.configDesc = framework.configDesc.groupHidden or framework.configDesc.hideDesc
            achievement.lockedDesc = framework.lockedMessage.psHidden
        end

        framework.registerAchievement(achievement)
    end

    registerAchievement("creature_comforts", "Creature Comforts", "Purchase every cottage upgrade.",
        "theCottage_achUpgrades", 10, true)
    registerAchievement("kindred_spirits", "Kindred Spirits", "Befriend the hearth spirit.",
        "theCottage_achKindred", 1, false, true)
    registerAchievement("home_hearth", "Home Is Where the Hearth Is", "Receive the upgraded rested blessing.",
        "theCottage_achHearthbound", 1)
    registerAchievement("open_invitation", "An Open Invitation", "Experience every unlocked-door event.",
        "theCottage_achEvents", 5, true)
    registerAchievement("interior_motives", "Interior Motives", "Try every available furnishing.",
        "theCottage_achFurnishings", 3, true)
    registerAchievement("keep_burning", "Keeping the Home Fires Burning", "Rest beside a lit hearth 30 times.",
        "theCottage_achLitRests", 30, true)
    registerAchievement("no_place", "There's No Place Like Home", "Return to the cottage after visiting Solstheim.",
        "theCottage_achHome", 2)
    registerAchievement("inherited_interest", "Inherited Interest", "Pay off the previous resident's debt.",
        "theCottage_foundTheTreasure", 2, false, true)
end)
