local ssqn = include("SSQN.interop") --Must come before function calls

local function setup()
    if (ssqn) then
    	ssqn.registerQIcon("mdWW","\\Icons\\mdWW\\q\\quest_whitewave.dds") --using several underscores in quest ID
    end
end

return setup