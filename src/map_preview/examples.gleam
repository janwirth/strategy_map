import gleam/float
import gleam/int
import gleam/list
import gleam/order as ord
import map_renderer/types.{
  type AttackLine, type Cell, type Features, type Line, type Ring,
  type Selectable, type SelectableStyle, AttackLine, Cell, Circle, Cross,
  Features, Line, Ring, Selectable, Square, Triangle,
}

pub type Example {
  LinesFan
  LinesCross
  AttackMarch
  RingsNested
  RingsOverlap
  CirclesFilled
  GuidesOverlay
  SelectablesStyles
  SelectablesOverlap
  Combo
}

pub fn example_features(ex: Example) -> #(Features, Int, Int) {
  case ex {
    LinesFan -> lines_fan()
    LinesCross -> lines_cross()
    AttackMarch -> attack_march()
    RingsNested -> rings_nested()
    RingsOverlap -> rings_overlap()
    CirclesFilled -> circles_filled()
    GuidesOverlay -> guides_overlay()
    SelectablesStyles -> selectables_styles()
    SelectablesOverlap -> selectables_overlap()
    Combo -> combo()
  }
}

pub fn all_examples() -> List(Example) {
  [
    LinesFan, LinesCross, AttackMarch, RingsNested, RingsOverlap, CirclesFilled,
    GuidesOverlay, SelectablesStyles, SelectablesOverlap, Combo,
  ]
}

pub fn example_label(ex: Example) -> String {
  case ex {
    LinesFan -> "lines_fan"
    LinesCross -> "lines_cross"
    AttackMarch -> "attack_march"
    RingsNested -> "rings_nested"
    RingsOverlap -> "rings_overlap"
    CirclesFilled -> "circles_filled"
    GuidesOverlay -> "guides_overlay"
    SelectablesStyles -> "selectables_styles"
    SelectablesOverlap -> "selectables_overlap"
    Combo -> "combo"
  }
}

/// Demo palette index → hex (same as map_preview selectables / lines).
pub fn demo_player_color(index: Int) -> String {
  case index {
    0 -> "#fbbf24"
    1 -> "#38bdf8"
    2 -> "#e879f9"
    3 -> "#a3e635"
    4 -> "#fb7185"
    _ -> "#a3a3a3"
  }
}

/// Aim ray for games: belongs in `Features.attack_lines` (marching `AttackPaint`).
/// Do not put this geometry in `lines` or `guides`.
pub fn aim_attack_mark(start: Cell, end: Cell, color: String) -> AttackLine {
  AttackLine(
    start:,
    end:,
    color:,
    base_opacity: 0.5,
    pulse_count: 2,
    duration_ms: 1600,
  )
}

/// Faint orthogonal cross through the map centre (`combo` baseline).
pub fn subtle_map_cross(width: Int, height: Int) -> List(Line) {
  let w1 = int.max(0, width - 1)
  let h1 = int.max(0, height - 1)
  let mx = width / 2
  let my = height / 2
  [
    Line(Cell(0, my), Cell(w1, my), "#ffffff", 0.15),
    Line(Cell(mx, 0), Cell(mx, h1), "#ffffff", 0.15),
  ]
}

/// Rows for each non-empty section (projection input order).
pub fn features_sections(features: Features) -> List(#(String, List(String))) {
  let Features(lines:, attack_lines:, guides:, rings:, selectables:) = features
  list.flatten([
    section("Lines", lines, line_row),
    section("Attack lines", attack_lines, attack_row),
    section("Guides", guides, line_row),
    section("Rings", rings, ring_row),
    section("Selectables", selectables, selectable_row),
  ])
}

fn section(
  title: String,
  items: List(a),
  row: fn(a) -> String,
) -> List(#(String, List(String))) {
  case items {
    [] -> []
    _ -> [#(title, list.map(items, row))]
  }
}

fn cell_str(c: Cell) -> String {
  let Cell(x, y) = c
  "(" <> int.to_string(x) <> "," <> int.to_string(y) <> ")"
}

fn line_row(l: Line) -> String {
  let Line(start:, end:, color:, opacity:) = l
  cell_str(start)
  <> " → "
  <> cell_str(end)
  <> " "
  <> color
  <> " op "
  <> float.to_string(opacity)
}

fn attack_row(a: AttackLine) -> String {
  let AttackLine(
    start:,
    end:,
    color:,
    base_opacity:,
    pulse_count:,
    duration_ms:,
  ) = a
  cell_str(start)
  <> " → "
  <> cell_str(end)
  <> " "
  <> color
  <> " base "
  <> float.to_string(base_opacity)
  <> " pulses "
  <> int.to_string(pulse_count)
  <> " "
  <> int.to_string(duration_ms)
  <> "ms"
}

fn ring_row(r: Ring) -> String {
  let Ring(center:, radius_outer:, radius_inner:, color:, opacity:) = r
  let band = case float.compare(radius_inner, 0.0) {
    ord.Lt | ord.Eq -> "filled disk r≤" <> float.to_string(radius_outer)
    ord.Gt ->
      "annulus "
      <> float.to_string(radius_inner)
      <> "<r≤"
      <> float.to_string(radius_outer)
  }
  "center "
  <> cell_str(center)
  <> " "
  <> band
  <> " "
  <> color
  <> " op "
  <> float.to_string(opacity)
}

fn style_str(s: SelectableStyle) -> String {
  case s {
    Square -> "square"
    Circle -> "circle"
    Triangle -> "triangle"
    Cross -> "cross"
  }
}

fn selectable_row(s: Selectable) -> String {
  let Selectable(id:, position:, color:, opacity:, style:, label:) = s
  "\""
  <> id
  <> "\" @ "
  <> cell_str(position)
  <> " "
  <> style_str(style)
  <> " "
  <> color
  <> " op "
  <> float.to_string(opacity)
  <> " lbl \""
  <> label
  <> "\""
}

fn lines_fan() -> #(Features, Int, Int) {
  let hub = Cell(7, 7)
  let fan_lines =
    int.range(from: 0, to: 9, with: [], run: fn(ls, i) {
      let t = int.to_float(i) /. 8.0
      let op = 0.35 +. t *. 0.55
      [Line(hub, Cell(i, 0), "#38bdf8", op), ..ls]
    })
    |> list.reverse
  #(
    Features(
      lines: fan_lines,
      attack_lines: [],
      guides: [],
      rings: [],
      selectables: [],
    ),
    15,
    15,
  )
}

fn lines_cross() -> #(Features, Int, Int) {
  #(
    Features(
      lines: [
        Line(Cell(0, 10), Cell(20, 10), "#fbbf24", 0.6),
        Line(Cell(10, 0), Cell(10, 20), "#e879f9", 0.55),
        Line(Cell(0, 0), Cell(20, 20), "#a3e635", 0.4),
      ],
      attack_lines: [],
      guides: [],
      rings: [],
      selectables: [],
    ),
    21,
    21,
  )
}

fn attack_march() -> #(Features, Int, Int) {
  #(
    Features(
      lines: [],
      attack_lines: [
        AttackLine(Cell(2, 15), Cell(18, 3), "#fb7185", 0.34, 3, 2100),
        AttackLine(Cell(1, 2), Cell(16, 17), "#fbbf24", 0.38, 2, 2600),
        AttackLine(Cell(18, 16), Cell(4, 4), "#38bdf8", 0.42, 1, 1800),
      ],
      guides: [],
      rings: [],
      selectables: [],
    ),
    20,
    20,
  )
}

fn rings_nested() -> #(Features, Int, Int) {
  let cen = Cell(12, 12)
  #(
    Features(
      lines: [],
      attack_lines: [],
      guides: [],
      rings: [
        Ring(cen, 8.0, 0.0, "#38bdf8", 0.25),
        Ring(cen, 5.0, 0.0, "#e879f9", 0.35),
        Ring(cen, 8.0, 5.0, "#fbbf24", 0.45),
      ],
      selectables: [],
    ),
    25,
    25,
  )
}

fn rings_overlap() -> #(Features, Int, Int) {
  #(
    Features(
      lines: [],
      attack_lines: [],
      guides: [],
      rings: [
        Ring(Cell(8, 8), 6.0, 0.0, "#38bdf8", 0.3),
        Ring(Cell(11, 8), 6.0, 0.0, "#fbbf24", 0.35),
      ],
      selectables: [],
    ),
    20,
    20,
  )
}

fn circles_filled() -> #(Features, Int, Int) {
  #(
    Features(
      lines: [],
      attack_lines: [],
      guides: [],
      rings: [
        Ring(Cell(15, 15), 4.0, 0.0, "#a3e635", 0.5),
        Ring(Cell(8, 8), 2.0, 0.0, "#e879f9", 0.6),
      ],
      selectables: [],
    ),
    24,
    24,
  )
}

fn guides_overlay() -> #(Features, Int, Int) {
  let cen = Cell(10, 10)
  #(
    Features(
      lines: [
        Line(Cell(0, 10), Cell(19, 10), "#fbbf24", 0.55),
        Line(Cell(10, 0), Cell(10, 19), "#38bdf8", 0.5),
      ],
      attack_lines: [],
      guides: [
        Line(cen, Cell(18, 4), "#ffffff", 0.22),
        Line(cen, Cell(4, 16), "#ffffff", 0.22),
      ],
      rings: [Ring(cen, 4.5, 0.0, "#e879f9", 0.28)],
      selectables: [],
    ),
    20,
    20,
  )
}

fn selectables_styles() -> #(Features, Int, Int) {
  #(
    Features(lines: [], attack_lines: [], guides: [], rings: [], selectables: [
      Selectable("sq", Cell(4, 4), "#fbbf24", 0.9, Square, ""),
      Selectable("ci", Cell(12, 6), "#38bdf8", 0.85, Circle, ""),
      Selectable("tr", Cell(8, 14), "#a3e635", 0.85, Triangle, ""),
      Selectable("xr", Cell(16, 14), "#e879f9", 0.88, Cross, ""),
    ]),
    20,
    20,
  )
}

fn selectables_overlap() -> #(Features, Int, Int) {
  #(
    Features(lines: [], attack_lines: [], guides: [], rings: [], selectables: [
      Selectable("first", Cell(10, 10), "#fbbf24", 0.5, Circle, ""),
      Selectable("second", Cell(10, 10), "#38bdf8", 0.7, Circle, ""),
    ]),
    21,
    21,
  )
}

fn combo() -> #(Features, Int, Int) {
  let w = 25
  let h = 25
  let hub = Cell(12, 12)
  #(
    Features(
      lines: subtle_map_cross(w, h),
      attack_lines: [
        AttackLine(hub, Cell(22, 6), "#fb7185", 0.35, 2, 2400),
      ],
      guides: [
        Line(hub, Cell(20, 18), "#ffffff", 0.18),
      ],
      rings: [Ring(hub, 7.0, 4.0, "#38bdf8", 0.4)],
      selectables: [
        Selectable("a", hub, "#fbbf24", 0.95, Square, ""),
        Selectable("b", Cell(18, 15), "#e879f9", 0.8, Triangle, ""),
      ],
    ),
    w,
    h,
  )
}
