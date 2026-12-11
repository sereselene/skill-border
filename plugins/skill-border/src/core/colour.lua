--[[
Converts and tints colours between settings, hex text and the packed 0xRRGGBBAA integers canvases take.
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
---@param amount number from -1, black, through 0, unchanged, to 1, white
---@return integer packed the tinted colour, with the same alpha
function Colour.Tint(packed, amount)
    local target = amount < 0 and 0 or 0xFF
    local weight = math.abs(amount)
    local tinted = packed & 0xFF
    for shift = 8, 24, 8 do
        local channel = (packed >> shift) & 0xFF
        tinted = tinted | (math.floor(channel + (target - channel) * weight + 0.5) << shift)
    end
    return tinted
end

---@param rgb integer 0xRRGGBB
---@return string hex six capital hex digits, with no #
function Colour.Hex(rgb)
    return string.format("%06X", rgb)
end

---@param text any
---@return integer|nil rgb the colour, nil unless the text is six hex digits, with or without #
function Colour.FromHex(text)
    local digits = type(text) == "string" and text:match("^#?(%x%x%x%x%x%x)$")
    return digits and tonumber(digits, 16) or nil
end

return Colour
