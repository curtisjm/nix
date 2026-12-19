local function capture(keys, description, action)
  hl.bind(keys, hl.dsp.exec_cmd("desktop-capture " .. action), { description = description })
end
capture("Print", "Annotate a region", "region")
capture("SHIFT + Print", "Capture screen", "screen")
capture("ALT + Print", "Start or stop recording", "record")
capture("SUPER + Print", "Copy a color", "color")
capture("SUPER + CTRL + Print", "Copy text from a region", "ocr")
capture("SUPER + CTRL + C", "Capture menu", "menu")
