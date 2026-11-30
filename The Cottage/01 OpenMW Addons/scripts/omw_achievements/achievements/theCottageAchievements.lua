local iconPath = "Icons\\cottage\\ach_"

local function globalAchievement(id, name, description, variable, value, progress, hidden)
    return {
        type = "global_variable",
        id = "thecottage_" .. id,
        name = name,
        description = description,
        variable = variable,
        value = value,
        operator = function(self, givenValue)
            if self.enableProgress then
                return givenValue ~= nil and givenValue >= self.value
            end
            return givenValue == self.value
        end,
        enableProgress = progress == true,
        hidden = hidden == true,
        icon = iconPath .. id .. ".tga",
        bgColor = "blue",
    }
end

return {
    globalAchievement("creature_comforts", "Creature Comforts", "Purchase every cottage upgrade.",
        "theCottage_achUpgrades", 10, true),
    globalAchievement("kindred_spirits", "Kindred Spirits", "Befriend the hearth spirit.",
        "theCottage_achKindred", 1, false, true),
    globalAchievement("home_hearth", "Home Is Where the Hearth Is", "Receive the upgraded rested blessing.",
        "theCottage_achHearthbound", 1),
    globalAchievement("open_invitation", "An Open Invitation", "Experience every unlocked-door event.",
        "theCottage_achEvents", 5, true),
    globalAchievement("interior_motives", "Interior Motives", "Try every available furnishing.",
        "theCottage_achFurnishings", 3, true),
    globalAchievement("keep_burning", "Keeping the Home Fires Burning", "Rest beside a lit hearth 30 times.",
        "theCottage_achLitRests", 30, true),
    globalAchievement("no_place", "There's No Place Like Home", "Return to the cottage after visiting Solstheim.",
        "theCottage_achHome", 2),
    globalAchievement("inherited_interest", "Inherited Interest", "Pay off the previous resident's debt.",
        "theCottage_foundTheTreasure", 2, false, true),
}
