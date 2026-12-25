#!/usr/bin/env lua

-- Generates stonecutter recipe for each cut able copper item.

local waxStates = { "", "waxed_" }
local oxidationStages = { "", "exposed_", "oxidized_", "weathered_" }
local itemTypes = {
    { type = "copper_door", count = 3 },
    { type = "copper_trapdoor", count = 6 },
    { type = "lightning_rod", count = 3 },
    { type = "copper_chain", count = 8 },
    { type = "copper_bars", count = 24 },
    { type = "copper_golem_statue", count = 1 }
}

os.execute("mkdir -p data/crafting/recipe")

for _, waxState in ipairs(waxStates) do
    for _, oxidationStage in ipairs(oxidationStages) do
        for _, item in ipairs(itemTypes) do
            local itemId = string.format("%s%s%s", waxState, oxidationStage, item.type)
            local blockSuffix = (oxidationStage == "") and "copper_block" or "copper"
            local fileName = string.format("data/crafting/recipe/%s.json", itemId)
            local file = io.open(fileName, "w")
            if file then
                file:write(string.format([[
{
  "type": "minecraft:stonecutting",
  "ingredient": "minecraft:%s%s%s",
  "result": {
    "id": "minecraft:%s",
    "count": %d
  }
}
]], waxState, oxidationStage, blockSuffix, itemId, item.count))
                file:close()
                print(string.format("Generated: %s.json", itemId))
            else
                error(string.format("Failed to write recipe JSON for: %s", itemId))
            end
        end
    end
end