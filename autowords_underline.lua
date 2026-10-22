--[[--
Draws the sentence underline directly onto the screen.

Why this exists
----------------
The guide could use KOReader's temporary highlight (`view.highlight.temp`), which
is convenient but is an internal mechanism: it is cleared by KOReader at
unpredictable moments, and on some builds (Kindle in particular) it does not take
effect at all.  This module instead registers itself as a view module through the
documented `ReaderView:registerViewModule()`, so its `paintTo` is called every
time the page is painted -- the same public hook KOReader's own perception
expander plugin uses.

What it draws is a list of rectangles ("bars") given in screen coordinates by the
guide.  When the list is empty nothing is drawn, so the cost is one function call
per repaint.
]]

local Blitbuffer = require("ffi/blitbuffer")
local Geom = require("ui/geometry")

local Underliner = {}
Underliner.__index = Underliner

--- @tparam table o { color = "#rrggbb" }
function Underliner:new(o)
    o = o or {}
    return setmetatable({
        bars = {},          -- { {x, y, w, h}, ... } in screen coordinates
        color = o.color or "#666666",
        thickness = o.thickness or 2,
        _color = nil,       -- resolved lazily
    }, self)
end

--- The colour, resolved once (Blitbuffer may not be ready when we are created).
function Underliner:getColor()
    if not self._color then
        self._color = Blitbuffer.colorFromString(self.color)
    end
    return self._color
end

--- Replace the bars to draw.
--- @tparam table bars list of screen boxes { x, y, w, h }
function Underliner:setBars(bars)
    self.bars = bars or {}
end

function Underliner:clear()
    self.bars = {}
end

--- @treturn boolean true when something is on screen
function Underliner:hasBars()
    return #self.bars > 0
end

--- Called by ReaderView for every paint.  Coordinates are relative to the view:
--- the boxes the guide works with are already screen coordinates, and the view
--- is painted at the origin, so they can be used as they are.
function Underliner:paintTo(bb, x, y)
    if #self.bars == 0 then return end
    local color = self:getColor()
    for _, bar in ipairs(self.bars) do
        local bx = x + (bar.x or 0)
        local by = y + (bar.y or 0) + (bar.h or 0) -- sit right under the line
        local bw = bar.w or 0
        if bw > 0 then
            bb:paintRect(math.floor(bx), math.floor(by),
                math.floor(bw), self.thickness, color)
        end
    end
end

return Underliner
