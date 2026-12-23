-- Font picker: one row per font family, each in its own typeface. A tapped font
-- applies at once, for the Appearance page's preview to show, and the picker stays open.

local _ = require("gettext")
local T = require("ffi/util").template

local FontPicker = {}

-- The lower, the closer to the family's plain style.
local function rank(file, info)
    local regular = file:match("[^/]*$"):lower():find("regular", 1, true)
    return (info.bold and 2 or 0) + (info.italic and 2 or 0) + (regular and 0 or 1)
end

--- Maps each family in a FontList.fontinfo to its plainest file.
function FontPicker.families(fontinfo)
    local files = {}
    for file, faces in pairs(fontinfo) do
        local info = faces[1]
        local best = info and files[info.name]
        if info and not best then
            files[info.name] = file
        elseif best then
            local a, b = rank(file, info), rank(best, fontinfo[best][1])
            -- Ties go to the shorter path: "Foo.ttf" over "Foo-Light.ttf".
            if a < b or (a == b and (#file < #best or (#file == #best and file < best))) then
                files[info.name] = file
            end
        end
    end
    return files
end

--- The display name of a font file, or nil when KOReader doesn't have it.
function FontPicker.name(file)
    local FontList = require("fontlist")
    local info = file and FontList.fontinfo[file] and FontList.fontinfo[file][1]
    if not info then return nil end
    local full = FontList:getLocalizedFontName(file, 0)
    if full then return (full:gsub(" Regular$", "")) end
    return info.name .. (info.bold and " " .. _("bold") or "") .. (info.italic and " " .. _("italic") or "")
end

-- KOReader's UI font, or nil when it isn't among the listed fonts.
local function defaultFile(fontinfo)
    local cfont = require("ui/font").fontmap.cfont
    for file in pairs(fontinfo) do
        if file:match("[^/]*$") == cfont:match("[^/]*$") then return file end
    end
end

-- Rows for every family, the default first. `current` keeps a row even when it
-- isn't its family's plain file, such as a bold one chosen in an older version.
local function fontRows(fontinfo, default, current)
    local files = FontPicker.families(fontinfo)
    if default then files[fontinfo[default][1].name] = nil end
    local rows, listed = {}, current == nil
    for _i, file in pairs(files) do
        table.insert(rows, { label = FontPicker.name(file), font = file, id = file })
        listed = listed or file == current
    end
    if not listed then table.insert(rows, { label = FontPicker.name(current), font = current, id = current }) end
    local strcoll = require("ffi/util").strcoll
    table.sort(rows, function(a, b)
        if a.label ~= b.label then return strcoll(a.label, b.label) end
        return a.font < b.font
    end)
    local name = FontPicker.name(default)
    table.insert(
        rows,
        1,
        { label = name and T(_("%1 (default)"), name) or _("Default"), font = default, id = "default" }
    )
    table.insert(rows, 2, { separator = true })
    return rows
end

function FontPicker.show(on_close)
    local Preview = require("minimenu/ui/preview")
    local RowView = require("minimenu/ui/row")
    local Store = require("minimenu/store")
    local fontinfo = require("fontlist").fontinfo
    local default = defaultFile(fontinfo)

    --- The set font, or nil when the default shows.
    local function current()
        local file = Store.setting("font")
        return file ~= default and fontinfo[file] and file or nil
    end

    local rows = fontRows(fontinfo, default, current())
    local start
    for i, row in ipairs(rows) do
        if row.id == (current() or "default") then start = i end
        row.run = function()
            Store.setSetting("font", row.id ~= "default" and row.id or nil)
        end
    end
    local room = Preview.roomAbove()
    local sheet = require("minimenu/ui/sheet").show {
        build = function()
            local checked = current() or "default"
            for _i, row in ipairs(rows) do
                row.value = row.id == checked and RowView.CHECK or nil
            end
            return { title = _("Font"), rows = rows }
        end,
        watch = true,
        width = 0.8,
        height = room,
        start = start,
        on_close = on_close,
    }
    if not room then Preview.hideUnder(sheet) end
end

return FontPicker
