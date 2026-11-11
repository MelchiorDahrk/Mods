local ashfall = include("mer.ashfall.interop")

if ashfall == nil then
    return
end

ashfall.registerClimates {
    mdWW_Region_SoG = "cold",
}

ashfall.registerHeatSources {
    mdWW_Light_Pitfire = 100,
}

event.register("Ashfall:Interop", function()
    local common = require("mer.ashfall.common.common")

    local function setIceCaveTemperature()
        if tes3.player.cell.id:lower() == "sea of ghosts, icy cave" then
            common.data.intWeatherEffect = -65
        end
    end

    -- Apply the ice cave temperature after Ashfall classifies the interior.
    event.register("cellChanged", setIceCaveTemperature, { priority = -1 })
    event.register("loaded", setIceCaveTemperature, { priority = -1 })
end)
