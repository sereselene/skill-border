--[[
Converts colours between the 0xRRGGBB settings and the packed 0xRRGGBBAA integers canvases and PrettyUI take, and blends them.
]]

local Colour = {}

---@param rgb integer 0xRRGGBB
---@return integer packed 0xRRGGBBAA, opaque
function Colour.Opaque(rgb)
    return ((rgb & 0xFFFFFF) << 8) | 0xFF
end

---@param packed integer 0xRRGGBBAA
---@param alpha integer 0 clear to 255 opaque
---@return integer packed
function Colour.WithAlpha(packed, alpha)
    return (packed & 0xFFFFFF00) | alpha
end

---@param from integer 0xRRGGBBAA
---@param to integer 0xRRGGBBAA
---@param amount number 0 for all from, 1 for all to
---@return integer packed keeping from's alpha
function Colour.Blend(from, to, amount)
    local blended = from & 0xFF
    for shift = 8, 24, 8 do
        local start = (from >> shift) & 0xFF
        local channel = start + (((to >> shift) & 0xFF) - start) * amount
        blended = blended | (math.floor(channel + 0.5) << shift)
    end
    return blended
end

---@param packed integer 0xRRGGBBAA
---@return integer rgb 0xRRGGBB, the alpha dropped
function Colour.FromPacked(packed)
    return (packed >> 8) & 0xFFFFFF
end

return Colour
