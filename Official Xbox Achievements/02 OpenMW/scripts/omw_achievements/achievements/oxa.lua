local catalog = require("scripts.oxa.catalog")
local pack = {}
for _, row in ipairs(catalog) do
    local key, name, description, _, hidden = unpack(row)
    pack[#pack + 1] = {
        id = "oxa_" .. key,
        type = "unique",
        name = name,
        description = description,
        icon = "Icons\\OXA\\q\\" .. key .. ".dds",
        hidden = hidden,
    }
end
return pack
