describe("font families", function()
    local FontPicker = require("minimenu/ui/pickers/fonts")

    local function face(name, bold, italic)
        return { { name = name, bold = bold or false, italic = italic or false } }
    end

    it("lists one file per family, preferring its Regular", function()
        assert.same(
            { Noto = "/f/Noto-Regular.ttf", Inter = "/f/Inter.ttf" },
            FontPicker.families {
                ["/f/Noto-Bold.ttf"] = face("Noto", true),
                ["/f/Noto-Italic.ttf"] = face("Noto", false, true),
                ["/f/Noto-Light.ttf"] = face("Noto"),
                ["/f/Noto-Regular.ttf"] = face("Noto"),
                ["/f/Inter.ttf"] = face("Inter"),
                ["/f/Inter-Light.ttf"] = face("Inter"),
            }
        )
    end)

    it("keeps a family that has no plain style", function()
        assert.same(
            { Caveat = "/f/Caveat-Bold.ttf" },
            FontPicker.families {
                ["/f/Caveat-Bold.ttf"] = face("Caveat", true),
                ["/f/Caveat-BoldItalic.ttf"] = face("Caveat", true, true),
            }
        )
    end)

    it("skips files without a face", function()
        assert.same({}, FontPicker.families { ["/f/broken.ttf"] = {} })
    end)
end)
