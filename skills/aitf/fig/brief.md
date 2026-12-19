FIGURES: at most 2, only where a figure explains a structure or a process better than the text. Write each as a code block marked aitf-fig, with a one-line caption under the block. A figure shows only what the text states, and a glyph (a small chart) shows no values unless the text has them. Write a verdict as its word, agree, disagree or hold, on a green, red or blue part, and an AI by its name: emoji such as the color marks cannot be drawn.
- First line: `width 89` for one column or `width 183` for the page width (mm).
- One panel or more: `panel A "Title"`, then its legend line (optional) and its grid. Place two or more panels first:
  panels
    A B
    C C
  end
- A grid places the parts of a panel: one row per line, `.` for an empty cell; an id repeated in a row or a column spans those cells.
  grid
    in  enc  .
    .   enc  out
  end
- One card per part, with its facts: `id: card blue "Name" "what it does; size or count with its unit"`. Options: `w="$a$"` (a weight or value at the right), `badge=A1`, `glyph=tree`.
- Steps of a process go in one row, left to right, with `badge=1`, `badge=2` and so on; use `width 183` for four steps or more.
- Give each step card an icon named by a plain English noun from the step itself, not by an object it brings to mind: `icon=microphone`, `icon=intent` for intent classification, `icon=reply` for reply generation, `icon=heart-monitor` for two words. Use it instead of a glyph; a box can take one too.
- Other parts: `id: box grey "label"`, `id: circle navy "$\Sigma$"`, `id: text "$y = f(x)$"`, `id: glyph fan "caption"`.
- Glyphs: tree, cube, fan, interval, timeline, bars, line, noise, trapezoid.
- Colors: orange, blue, grey, green, navy, red, purple. One color per kind of part, named in the panel's legend: `legend blue "learned" | orange "fixed"`.
- Arrows, one per line: `a b -> c : blue "label"`; add `dashed` for an optional or indirect path. Ids start with a letter, use letters, digits and _ only, and are not end, panel, legend or width; they are unique in the figure, so an arrow can join two panels.
- Math goes between $ signs; write a dollar sign as \$. No coordinates, sizes, fonts or styles: the renderer sets them.
