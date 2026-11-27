local config = include("graphicHerbalism.config")
if not config then
    return
end

local ripePrefix = "thecottage_ripe"

event.register("initialized", function()
    config.whitelist = config.whitelist or {}

    -- Ripe containers have a regrowth script, so Graphic Herbalism needs an exemption.
    for container in tes3.iterateObjects(tes3.objectType.container) do
        local id = container.id:lower()
        if container.organic and id:sub(1, #ripePrefix) == ripePrefix then
            config.whitelist[id] = true
        end
    end
end)
