#!/usr/bin/env lua

-- 1. Load pipeline environment and modules
local lib_dir = os.getenv("LIB_DIR") or error("LIB_DIR environment variable is not set!")
package.path = lib_dir .. "/scripts/modules/?.lua;" .. package.path

local texture = require("texture")

-- 2. Define source template paths from LIB_DIR
local asset_dir = lib_dir .. "/assets/textures/entity/chest"
local inside_layer = string.format("%s/xmas_normal_inside.png", asset_dir)
local body_layer   = string.format("%s/xmas_normal_body.png", asset_dir)
local ribbon_layer = string.format("%s/xmas_normal_ribbon.png", asset_dir)

-- Temporary staging path for colored intermediate layers
local tmp_dir = "/tmp/xmas_chest_etf_build"
os.execute("mkdir -p " .. tmp_dir)

local dest_dir = "assets/minecraft/etf/entity/chest/palette"
os.execute("mkdir -p " .. dest_dir)

-- 3. 16 Minecraft dye palettes (dark-to-light hex ramps for ImageMagick -clut)
local CHEST_PALETTES = {
    white      = { primary = { "#4F565D", "#8C939A", "#CFD5D6", "#FFFFFF" }, secondary = { "#8E8E8E", "#C5C5C5", "#FFFFFF", "#FFFFFF" } },
    orange     = { primary = { "#5E2200", "#A03800", "#E05E00", "#FF881A" }, secondary = { "#8E8E8E", "#C5C5C5", "#FFFFFF", "#FFFFFF" } },
    magenta    = { primary = { "#4A1243", "#8B257D", "#B938A4", "#E358CB" }, secondary = { "#8E8E8E", "#C5C5C5", "#FFFFFF", "#FFFFFF" } },
    light_blue = { primary = { "#113856", "#226B9C", "#3AB3DA", "#70D0FA" }, secondary = { "#8E8E8E", "#C5C5C5", "#FFFFFF", "#FFFFFF" } },
    yellow     = { primary = { "#5C4200", "#9E7500", "#F0B700", "#FFE038" }, secondary = { "#8E8E8E", "#C5C5C5", "#FFFFFF", "#FFFFFF" } },
    lime       = { primary = { "#213D03", "#4C780A", "#70B919", "#9AE033" }, secondary = { "#8E8E8E", "#C5C5C5", "#FFFFFF", "#FFFFFF" } },
    pink       = { primary = { "#541B32", "#9E3C66", "#D96896", "#FF99C2" }, secondary = { "#8E8E8E", "#C5C5C5", "#FFFFFF", "#FFFFFF" } },
    gray       = { primary = { "#121314", "#292C2E", "#3E4347", "#5E646B" }, secondary = { "#8E8E8E", "#C5C5C5", "#FFFFFF", "#FFFFFF" } },
    light_gray = { primary = { "#323335", "#5D6063", "#8E9396", "#B8BDC1" }, secondary = { "#8E8E8E", "#C5C5C5", "#FFFFFF", "#FFFFFF" } },
    cyan       = { primary = { "#062429", "#10525A", "#158991", "#2BB8C4" }, secondary = { "#8E8E8E", "#C5C5C5", "#FFFFFF", "#FFFFFF" } },
    purple     = { primary = { "#260A42", "#50178A", "#7B2FBE", "#A755F5" }, secondary = { "#8E8E8E", "#C5C5C5", "#FFFFFF", "#FFFFFF" } },
    blue       = { primary = { "#0B0E30", "#1A1E66", "#2D34A3", "#4A52E3" }, secondary = { "#8E8E8E", "#C5C5C5", "#FFFFFF", "#FFFFFF" } },
    brown      = { primary = { "#211209", "#482813", "#73421E", "#9C5E2E" }, secondary = { "#8E8E8E", "#C5C5C5", "#FFFFFF", "#FFFFFF" } },
    green      = { primary = { "#132106", "#324C0D", "#587C1A", "#7CA82B" }, secondary = { "#8E8E8E", "#C5C5C5", "#FFFFFF", "#FFFFFF" } },
    red        = { primary = { "#330A09", "#6E1311", "#B02E26", "#E34940" }, secondary = { "#8E8E8E", "#C5C5C5", "#FFFFFF", "#FFFFFF" } },
    black      = { primary = { "#06070A", "#141519", "#1D1D21", "#33353D" }, secondary = { "#8E8E8E", "#C5C5C5", "#FFFFFF", "#FFFFFF" } }
}

print("[+] Generating 16 ETF Christmas Chest textures...")

for color_name, colors in pairs(CHEST_PALETTES) do
    local tmp_body   = string.format("%s/body_%s.png", tmp_dir, color_name)
    local tmp_ribbon = string.format("%s/ribbon_%s.png", tmp_dir, color_name)
    local dest_file  = string.format("%s/%s.png", dest_dir, color_name)

    -- Step A: Apply primary color ramp to body layer
    local ok, err = texture.apply_color_list(body_layer, colors.primary, tmp_body)
    if not ok then
        io.stderr:write(string.format("Error processing body for %s: %s\n", color_name, tostring(err)))
        goto continue
    end

    -- Step B: Apply secondary color ramp to ribbon layer
    ok, err = texture.apply_color_list(ribbon_layer, colors.secondary, tmp_ribbon)
    if not ok then
        io.stderr:write(string.format("Error processing ribbon for %s: %s\n", color_name, tostring(err)))
        goto continue
    end

    -- Step C: Composite layers [Inside (bottom) -> Body -> Ribbon (top)]
    local layers = { inside_layer, tmp_body, tmp_ribbon }
    ok, err = texture.merge_layers(layers, dest_file)
    if not ok then
        io.stderr:write(string.format("Error merging layers for %s: %s\n", color_name, tostring(err)))
    else
        print(string.format("  [+] Generated ETF chest texture: %s", dest_file))
    end

    ::continue::
end

-- Cleanup temporary staging directory
os.execute("rm -rf " .. tmp_dir)

print("Successfully generated all 16 ETF Christmas Chest palette textures!")