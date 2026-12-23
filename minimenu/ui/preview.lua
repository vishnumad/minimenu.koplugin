--[[--
A sample menu in the bottom-left corner while the Appearance page is open,
redrawn on every settings change. A toast, so taps reach the settings below;
it closes itself once its TouchMenu leaves the page. Toasts paint above
every dialog, so one opened next to it stays in Preview.roomAbove or, when
there is too little, covers it with Preview.hideUnder.
]]

local Device = require("device")
local Geom = require("ui/geometry")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local _ = require("gettext")
local Screen = Device.screen

local Anchor = require("minimenu/ui/anchor")
local Folder = require("minimenu/kinds/folder")
local Index = require("minimenu/icons/index")
local Metrics = require("minimenu/ui/metrics")
local Panel = require("minimenu/ui/panel")
local Store = require("minimenu/store")

local Preview = WidgetContainer:extend {
    name = "MiniMenuPreview",
    toast = true,
    menu = nil, -- the TouchMenu
    page = nil, -- its item table this preview belongs to
    cover = nil, -- see Preview.hideUnder
}

local function rows()
    return {
        { label = _("Wi-Fi connection"), icon = Index.glyph("wifi"), checked = true },
        { label = _("Night mode"), icon = Index.glyph("weather-night"), checked = false },
        { separator = true },
        {
            label = _("Device"),
            icon = Folder.ICON,
            children = function()
                return {}
            end,
        },
    }
end

function Preview.show(page)
    local top = UIManager:getTopmostVisibleWidget()
    local menu = top and top[1]
    if not (menu and menu.item_table) then return end
    local preview = Preview:new { menu = menu, page = page }
    UIManager:show(preview, "ui", preview.dimen)
    Preview.current = preview
    return preview
end

--- The height above the open preview, or nil without one or when it is under half the screen.
function Preview.roomAbove()
    local y = Preview.current and Preview.current.dimen.y
    return y and y >= Screen:getHeight() / 2 and y or nil
end

--- Hides the open preview, if any, for as long as `widget` is shown.
function Preview.hideUnder(widget)
    if not Preview.current then return end
    Preview.current.cover = widget
    UIManager:setDirty("all", "ui", Preview.current.dimen)
end

function Preview:init()
    self:build()
    self.unsubscribe = Store.subscribe(function(ev)
        if ev.type == "settings_changed" then self:rebuild() end
    end)
end

function Preview:build()
    local cfg = Metrics.get()
    local screen = { w = Screen:getWidth(), h = Screen:getHeight() }
    local bounds = Metrics.widthBounds(screen.w, cfg)
    self.panel = Panel.new {
        rows = rows(),
        cfg = cfg,
        title = _("Preview"),
        min_w = bounds.min_w,
        max_w = bounds.max_w,
    }
    local w, h = self.panel:measure(screen.h)
    local r = Anchor.fixed("bottom_left", { w = w, h = h }, screen, cfg.margin)
    self.panel:layout(r.x, r.y, r.w, r.h)
    local d = self.panel:dirtyRect()
    self.dimen = Geom:new { x = d.x, y = d.y, w = d.w, h = d.h }
end

function Preview:rebuild()
    local before = self.dimen
    self.panel:free()
    self:build()
    UIManager:setDirty("all", "ui", before:combine(self.dimen))
end

function Preview:paintTo(bb)
    if self.cover and UIManager:isWidgetShown(self.cover) then return end
    self.panel:paintTo(bb)
end

function Preview:handleEvent(event)
    if not self.check_pending then
        self.check_pending = true
        UIManager:nextTick(function()
            self.check_pending = false
            if self.closed then return end
            if UIManager:isWidgetShown(self.menu.show_parent) and self.menu.item_table == self.page then return end
            self.closed = true
            UIManager:close(self, "ui", self.dimen)
        end)
    end
    return WidgetContainer.handleEvent(self, event)
end

function Preview:onCloseWidget()
    self.closed = true
    if Preview.current == self then Preview.current = nil end
    self.panel:free()
    self.unsubscribe()
end

return Preview
