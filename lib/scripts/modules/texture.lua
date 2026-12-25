local M = {}

--- Converts a hex string ("#RRGGBB" or "RRGGBB") to 3 byte integers (0-255).
local function hex_to_rgb(hex)
    hex = hex:gsub("#", "")
    return tonumber(hex:sub(1, 2), 16),
           tonumber(hex:sub(3, 4), 16),
           tonumber(hex:sub(5, 6), 16)
end

--- Standard linear interpolation
local function lerp(a, b, t)
    return a + (b - a) * t
end

--- Linearly interpolates across an arbitrary multi-stop hex color list.
-- @param hex_list table Array of hex color strings (ordered dark to light)
-- @param t number Normalized position between 0.0 and 1.0
-- @return integer r, integer g, integer b
local function get_interpolated_color(hex_list, t)
    t = math.max(0, math.min(1, t))
    local num_colors = #hex_list
    if num_colors == 1 then
        return hex_to_rgb(hex_list[1])
    end

    local scaled_t = t * (num_colors - 1)
    local idx = math.floor(scaled_t) + 1
    if idx >= num_colors then
        return hex_to_rgb(hex_list[num_colors])
    end

    local frac = scaled_t - (idx - 1)
    local r1, g1, b1 = hex_to_rgb(hex_list[idx])
    local r2, g2, b2 = hex_to_rgb(hex_list[idx + 1])

    local r = math.floor(lerp(r1, r2, frac) + 0.5)
    local g = math.floor(lerp(g1, g2, frac) + 0.5)
    local b = math.floor(lerp(b1, b2, frac) + 0.5)

    return r, g, b
end

--- Merges multiple PNG layers (ordered bottom-to-top) into a single output image.
function M.merge_layers(layers, dest_path)
    if not layers or #layers < 2 then
        return false, "At least 2 layers are required to perform a merge"
    end

    local dir = dest_path:match("(.+)/[^/]+$")
    if dir then
        os.execute("mkdir -p " .. dir)
    end

    local escaped_layers = {}
    for i, path in ipairs(layers) do
        escaped_layers[i] = string.format("%q", path)
    end

    local input_chain = table.concat(escaped_layers, " ")
    local cmd = string.format("magick %s -colorspace sRGB -background none -flatten PNG32:%q", input_chain, dest_path)

    local ok = os.execute(cmd)
    if not ok then
        return false, string.format("Failed to merge %d layers into %s", #layers, dest_path)
    end

    return true
end

function M.merge(base_path, overlay_path, dest_path)
    return M.merge_layers({ base_path, overlay_path }, dest_path)
end

--- Applies a list of hex color anchors to a grayscale pixel-art template
--- using continuous LERP gradient mapping to preserve 100% of distinct texture details.
function M.apply_color_list(base_path, hex_list, dest_path)
    if not hex_list or #hex_list == 0 then
        return false, "hex_list must contain at least one hex color code"
    end

    local dir = dest_path:match("(.+)/[^/]+$")
    if dir then
        os.execute("mkdir -p " .. dir)
    end

    -- 1. Read image dimensions
    local dim_cmd = string.format("magick %q -format \"%%w %%h\" info:", base_path)
    local dim_handle = io.popen(dim_cmd)
    if not dim_handle then return false, "Failed to inspect image dimensions" end
    local dim_output = dim_handle:read("*a")
    dim_handle:close()

    local w_str, h_str = dim_output:match("(%d+)%s+(%d+)")
    if not w_str or not h_str then
        return false, "Failed to parse dimensions for " .. base_path
    end
    local width, height = tonumber(w_str), tonumber(h_str)

    -- 2. Stream raw 8-bit RGBA bytes into Lua memory
    local in_cmd = string.format("magick %q -depth 8 rgba:-", base_path)
    local in_handle = io.popen(in_cmd, "r")
    if not in_handle then return false, "Failed to stream raw bytes from " .. base_path end
    local bytes = in_handle:read("*a")
    in_handle:close()

    if #bytes == 0 then
        return false, "Read empty byte stream from " .. base_path
    end

    -- 3. Determine min and max grayscale range across visible pixels
    local min_gray, max_gray = 255, 0
    local visible_count = 0
    for i = 1, #bytes, 4 do
        local r, g, b, a = string.byte(bytes, i, i + 3)
        if a > 0 then
            visible_count = visible_count + 1
            if r < min_gray then min_gray = r end
            if r > max_gray then max_gray = r end
        end
    end

    if visible_count == 0 then
        return false, "No visible pixels found in " .. base_path
    end

    -- 4. Precompute smooth LERP color mapping for all byte levels (0-255)
    local color_map = {}
    local range = max_gray - min_gray
    for g_val = 0, 255 do
        local t
        if range == 0 then
            t = 0.5
        else
            t = math.max(0, math.min(1, (g_val - min_gray) / range))
        end
        local tr, tg, tb = get_interpolated_color(hex_list, t)
        color_map[g_val] = { tr, tg, tb }
    end

    -- 5. Re-color pixel buffer in Lua memory
    local out_chunks = {}
    for i = 1, #bytes, 4 do
        local r, g, b, a = string.byte(bytes, i, i + 3)
        if a > 0 and color_map[r] then
            local target = color_map[r]
            out_chunks[#out_chunks + 1] = string.char(target[1], target[2], target[3], a)
        else
            out_chunks[#out_chunks + 1] = string.char(r, g, b, a)
        end
    end
    local output_bytes = table.concat(out_chunks)

    -- 6. Pipe raw RGBA bytes directly out to PNG32
    local out_cmd = string.format("magick -size %dx%d -depth 8 rgba:- PNG32:%q", width, height, dest_path)
    local out_handle = io.popen(out_cmd, "w")
    if not out_handle then return false, "Failed to open write stream for " .. dest_path end
    out_handle:write(output_bytes)
    out_handle:close()

    return true
end

return M