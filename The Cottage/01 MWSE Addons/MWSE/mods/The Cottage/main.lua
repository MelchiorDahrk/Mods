local config = include("graphicHerbalism.config")
if not config then
    return
end

local ripePrefix = "thecottage_ripe"
local mushroomIngredients = {
    thecottage_glowchant = "AB_IngFlor_GlMuscaria_01",
    thecottage_scymyc = "AB_IngFlor_Scypha",
    thecottage_urnula = "AB_IngFlor_Urnula",
    thecottage_lumruss = "ingred_russula_01",
    thecottage_viocop = "ingred_coprinus_01",
    thecottage_bunbane = "ingred_bc_bungler's_bane",
    thecottage_hypfac = "ingred_bc_hypha_facia",
}
local mushroomContainers = {}

event.register("initialized", function()
    config.whitelist = config.whitelist or {}

    -- Graphic Herbalism needs an exemption for containers with regrowth scripts.
    for container in tes3.iterateObjects(tes3.objectType.container) do
        if container.organic then
            local id = container.id:lower()
            local prefix = id:match("^(thecottage_%a+)%d%d$")
            local ingredient = prefix and mushroomIngredients[prefix]
            if ingredient then
                mushroomContainers[id] = ingredient
            end
            if ingredient or id:sub(1, #ripePrefix) == ripePrefix then
                config.whitelist[id] = true
            end
        end
    end
end)

local activeLogCell

local function findActiveLogCell()
    activeLogCell = nil
    for _, cell in ipairs(tes3.getActiveCells()) do
        if not cell.isInterior and cell.gridX == -12 and cell.gridY == 11 then
            activeLogCell = cell
            return
        end
    end
end

event.register("loaded", findActiveLogCell)
event.register("cellChanged", findActiveLogCell)

event.register("simulated", function()
    if not activeLogCell then
        return
    end

    -- The ESP refills the same references, so reset Graphic Herbalism's saved picked state.
    for ref in activeLogCell:iterateReferences(tes3.objectType.container, false) do
        local ingredient = mushroomContainers[ref.baseObject.id:lower()]
        if ingredient and (ref.data.GH or ref.isEmpty)
            and tes3.getItemCount({ reference = ref, item = ingredient }) > 0 then
            ref.data.GH = nil
            ref.isEmpty = false
            local switch = ref.sceneNode and ref.sceneNode:getObjectByName("HerbalismSwitch")
            if switch then
                switch.switchIndex = 0
            end
        end
    end
end)
