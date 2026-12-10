--[[
Turns colours from settings into the packed 0xRRGGBBAA integers canvases and PrettyUI take.
]]

local Colour = {}

---@param rgb integer 0xRRGGBB
---@return integer packed the same colour as 0xRRGGBBAA, fully opaque
function Colour.Opaque(rgb)
    return ((rgb & 0xFFFFFF) << 8) | 0xFF
end

return Colour
