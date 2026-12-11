--[[
Converts colours between the 0xRRGGBB settings and the packed 0xRRGGBBAA integers canvases and PrettyUI take.
]]

local Colour = {}

---@param rgb integer 0xRRGGBB
---@return integer packed the same colour as 0xRRGGBBAA, fully opaque
function Colour.Opaque(rgb)
    return ((rgb & 0xFFFFFF) << 8) | 0xFF
end

---@param packed integer 0xRRGGBBAA
---@param alpha integer from 0, clear, to 255, opaque
---@return integer packed the same colour with that alpha
function Colour.WithAlpha(packed, alpha)
    return (packed & 0xFFFFFF00) | alpha
end

---@param packed integer 0xRRGGBBAA
---@return integer rgb the same colour as 0xRRGGBB, its alpha dropped
function Colour.FromPacked(packed)
    return (packed >> 8) & 0xFFFFFF
end

return Colour
