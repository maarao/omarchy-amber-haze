-- Compact tiling with blur behind translucent surfaces.
hl.config({
  general = { gaps_in = 3, gaps_out = 6, border_size = 2 },
  decoration = {
    blur = { enabled = true, passes = 2 },
  },
})

-- Foot handles background alpha itself. Keep text and controls opaque.
o.window([[(foot|org\.codeberg\.dnkl\.foot|org\.omarchy\.terminal)]], { opacity = "1 1" })
