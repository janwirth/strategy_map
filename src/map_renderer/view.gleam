import gleam/dict
import gleam/float
import gleam/int
import gleam/list
import gleam/order
import gleam/string
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html
import lustre/event
import map_renderer/project.{cell_key}
import map_renderer/types.{
  type AttackCellInfo, type MapMessage, type ProjectedMap, AttackCellInfo,
  FeatureClicked, ProjectedMap,
}

pub fn map_view(projected: ProjectedMap) -> Element(MapMessage) {
  let ProjectedMap(width: _, height: _, paint:, hits:, labels:, attacks:) =
    projected
  let grid_style =
    "border-radius:0.25rem;display:grid;gap:1px;background-color:rgb(38 38 38);padding:1px;width:80vmin;height:80vmin;grid-template-columns:repeat(150, 1fr);grid-template-rows:repeat(150, 1fr)"
  let coords = occupied_coords(paint, hits, labels, attacks)
  let children = list.map(coords, fn(pair) {
    let #(x, y) = pair
    let k = cell_key(x, y)
    feature_cell(
      x,
      y,
      dict.get(paint, k),
      dict.get(hits, k),
      dict.get(labels, k),
      dict.get(attacks, k),
    )
  })
  html.div([attribute.attribute("style", grid_style)], children)
}

fn absorb_keys(into: dict.Dict(String, Nil), pairs: List(#(String, a))) -> dict.Dict(String, Nil) {
  list.fold(pairs, into, fn(d, p) { dict.insert(d, p.0, Nil) })
}

fn occupied_coords(
  paint: dict.Dict(String, #(String, Float)),
  hits: dict.Dict(String, String),
  labels: dict.Dict(String, String),
  attacks: dict.Dict(String, AttackCellInfo),
) -> List(#(Int, Int)) {
  let d = dict.new()
  let d = absorb_keys(d, dict.to_list(paint))
  let d = absorb_keys(d, dict.to_list(hits))
  let d = absorb_keys(d, dict.to_list(labels))
  let d = absorb_keys(d, dict.to_list(attacks))
  dict.to_list(d)
  |> list.filter_map(fn(pair) { parse_cell_key(pair.0) })
  |> list.sort(coord_cmp)
}

fn parse_cell_key(k: String) -> Result(#(Int, Int), Nil) {
  case string.split(k, ",") {
    [xs, ys] ->
      case int.parse(xs), int.parse(ys) {
        Ok(x), Ok(y) -> Ok(#(x, y))
        _, _ -> Error(Nil)
      }
    _ -> Error(Nil)
  }
}

fn coord_cmp(a: #(Int, Int), b: #(Int, Int)) -> order.Order {
  let #(ax, ay) = a
  let #(bx, by) = b
  case int.compare(ay, by) {
    order.Eq -> int.compare(ax, bx)
    o -> o
  }
}

const cell_box: String =
  "position:relative;min-width:0;min-height:0;overflow:hidden;border-radius:1px"

const label_overlay: String =
  "pointer-events:none;position:absolute;inset:0;display:flex;align-items:center;justify-content:center;font-size:0.55rem;font-weight:500;line-height:1;color:#0a0a0a"

fn grid_place(x: Int, y: Int, inner: String) -> String {
  "grid-column:"
  <> int.to_string(x + 1)
  <> ";grid-row:"
  <> int.to_string(y + 1)
  <> ";"
  <> inner
}

fn cell_style_bg(bg: String, opacity: Float) -> String {
  cell_box
  <> ";background-color:"
  <> bg
  <> ";opacity:"
  <> float.to_string(opacity)
}

fn cell_style_plain(bg: String) -> String {
  cell_box <> ";background-color:" <> bg
}

fn cell_style_attack(bg: String, info: AttackCellInfo) -> String {
  let AttackCellInfo(
    color: _,
    base_opacity:,
    index: i,
    path_len: pl,
    pulse_count:,
    duration_ms:,
  ) = info
  let n = int.clamp(pulse_count, min: 1, max: 4)
  let delay_ms =
    case pl {
      _ if pl <= 1 -> 0
      _ -> {
        let offset = i * duration_ms / pl
        0 - offset
      }
    }
  cell_box
  <> ";background-color:"
  <> bg
  <> ";--atk-base-op:"
  <> float.to_string(base_opacity)
  <> ";animation:map_attack_march_"
  <> int.to_string(n)
  <> " "
  <> int.to_string(duration_ms)
  <> "ms linear infinite"
  <> ";animation-delay:"
  <> int.to_string(delay_ms)
  <> "ms"
}

fn painted_inner(
  paint_opt: Result(#(String, Float), Nil),
  attack_opt: Result(AttackCellInfo, Nil),
) -> String {
  case paint_opt, attack_opt {
    Ok(#(c, _)), Ok(info) -> cell_style_attack(c, info)
    Ok(#(c, op)), Error(_) -> cell_style_bg(c, op)
    Error(_), Ok(info) -> cell_style_attack(info.color, info)
    Error(_), Error(_) -> cell_style_plain("#171717")
  }
}

fn feature_cell(
  x: Int,
  y: Int,
  paint_opt: Result(#(String, Float), Nil),
  hit_opt: Result(String, Nil),
  label_opt: Result(String, Nil),
  attack_opt: Result(AttackCellInfo, Nil),
) -> Element(MapMessage) {
  let children = case label_opt {
    Ok(lbl) -> [
      html.span([attribute.attribute("style", label_overlay)], [html.text(lbl)]),
    ]
    Error(_) -> []
  }
  let attrs = case hit_opt {
    Ok(id) -> [
      attribute.class("hover:opacity-80"),
      attribute.attribute(
        "style",
        grid_place(
          x,
          y,
          painted_inner(paint_opt, attack_opt) <> ";cursor:pointer",
        ),
      ),
      event.on_click(FeatureClicked(id)),
    ]
    Error(_) -> [
      attribute.attribute(
        "style",
        grid_place(x, y, painted_inner(paint_opt, attack_opt)),
      ),
    ]
  }
  html.div(attrs, children)
}
