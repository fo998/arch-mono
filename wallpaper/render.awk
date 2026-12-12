# Turns the dot-art text (creation-of-adam.txt) into an SVG wallpaper.
#   awk -v gap=3 -f render.awk creation-of-adam.txt > wallpaper.svg
# "O" is a big dot, "." a small one. gap = empty columns left between the two
# fingertips (the original art has 22; 3 makes them almost touch, as in the fresco).
BEGIN {
  if (gap == "") gap = 3
  W = 3840; H = 2160
  ROW = 26.986 / 14.345        # row pitch / column pitch of the original grid
  BIG = 0.697; SMALL = 0.279   # dot diameters / column pitch
  DY = 5.0 / 14.345            # small dots sit lower, like a period on a baseline
}
{ line[NR] = $0; if (length($0) > w) w = length($0) }
END {
  rows = NR
  for (r = 1; r <= rows; r++) while (length(line[r]) < w) line[r] = line[r] " "
  # Find the widest run of empty columns: the space between the hands.
  best = -1; start = 0
  for (c = 1; c <= w + 1; c++) {
    empty = (c <= w)
    for (r = 1; r <= rows && empty; r++) if (substr(line[r], c, 1) != " ") empty = 0
    if (empty && !start) start = c
    if (!empty && start) { if (c - start > best) { best = c - start; s = start; e = c - 1 }; start = 0 }
  }
  # Keep `gap` of those columns and drop the rest.
  cols = 0
  for (c = 1; c <= w; c++) if (!(c >= s + gap && c <= e)) keep[++cols] = c
  cw = W / cols; rh = cw * ROW; top = H / 2 - (rows - 1) * rh / 2
  printf "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 %d %d\" width=\"%d\" height=\"%d\">\n", W, H, W, H
  printf "<rect width=\"%d\" height=\"%d\" fill=\"#000\"/>\n<g fill=\"#fff\">\n", W, H
  for (r = 1; r <= rows; r++) for (i = 1; i <= cols; i++) {
    ch = substr(line[r], keep[i], 1)
    if (ch == " ") continue
    x = (i - 0.5) * cw; y = top + (r - 1) * rh
    if (ch == "O") d = BIG * cw; else { d = SMALL * cw; y += DY * cw }
    printf "<circle cx=\"%.1f\" cy=\"%.1f\" r=\"%.2f\"/>\n", x, y, d / 2
  }
  print "</g>\n</svg>"
}
