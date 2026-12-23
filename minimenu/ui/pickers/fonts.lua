-- Font picker: one row per font file, each in its own typeface. A tapped font
-- applies at once, for the Appearance page's preview to show, and the picker stays open.

local _ = require("gettext")
local T = require("ffi/util").template

local FontPicker = {}

-- The full name in KOReader's language or English, with the style spelled out.
local function displayName(file, info)
    local english = info.names and info.names.en
    local name = require("fontlist"):getLocalizedFontName(file, 0) or english and english[4] or info.name
    local lower = name:lower()
    if info.bold and not lower:find("bold", 1, true) then name = name .. " " .. _("bold") end
    if info.italic and not (lower:find("italic", 1, true) or lower:find("oblique", 1, true)) then
        name = name .. " " .. _("italic")
    end
    return (name:gsub(" Regular$", ""))
end

--- The display name of a font file, or nil when KOReader doesn't have it.
function FontPicker.name(file)
    local faces = file and require("fontlist").fontinfo[file]
    return faces and faces[1] and displayName(file, faces[1])
end

-- KOReader's UI font, or nil when it isn't among the listed fonts.
local function defaultFile(fontinfo)
    local cfont = require("ui/font").fontmap.cfont
    for file in pairs(fontinfo) do
        if file:match("[^/]*$") == cfont:match("[^/]*$") then return file end
    end
end

-- Rows for every font, the default first, then by family.
local function fontRows(fontinfo, default)
    local rows = {}
    for file, faces in pairs(fontinfo) do
        if faces[1] and file ~= default then
            table.insert(rows, { label = FontPicker.name(file), family = faces[1].name, font = file, id = file })
        end
    end
    local strcoll = require("ffi/util").strcoll
    table.sort(rows, function(a, b)
        if a.family ~= b.family then return strcoll(a.family, b.family) end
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

    local rows = fontRows(fontinfo, default)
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
