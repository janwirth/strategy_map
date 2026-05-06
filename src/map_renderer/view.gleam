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
import map_renderer/types.{
  type AttackCellInfo, type MapMessage, type ProjectedMap, FeatureClicked,
  ProjectedMap,
}

pub fn map_view(projected: ProjectedMap) -> Element(MapMessage) {
  let ProjectedMap(width: w, height: h, paint:, hits:, labels:, attacks:) =
    projected
  let ws = int.to_string(w)
  let hs = int.to_string(h)
  let grid_style =
    "box-sizing:border-box;display:inline-grid;gap:1px;background-color:rgb(38 38 38);padding:1px;aspect-ratio:"
    <> ws
    <> "/"
    <> hs
    <> ";width:min(70vmax,calc(100vw - 1rem),calc((100vh - 1rem) * "
    <> ws
    <> " / "
    <> hs
    <> "));grid-template-columns:repeat("
    <> ws
    <> ",1fr);grid-template-rows:repeat("
    <> hs
    <> ",1fr)"
  let placements =
    list.filter_map(occupied_keys(paint, hits, labels, attacks), fn(k) {
      case parse_cell_key(k) {
        Error(_) -> Error(Nil)
        Ok(#(x, y)) ->
          case x >= 0 && x < w && y >= 0 && y < h {
            False -> Error(Nil)
            True -> Ok(#(k, x, y, dict.get(attacks, k)))
          }
      }
    })
  let sorted =
    list.sort(placements, fn(a, b) {
      let #(_, ax, ay, _) = a
      let #(_, bx, by, _) = b
      case int.compare(ay, by) {
        order.Eq -> int.compare(ax, bx)
        o -> o
      }
    })
  let cells =
    list.map(sorted, fn(quad) {
      let #(k, x, y, atk_opt) = quad
      cell_el(
        x,
        y,
        atk_opt,
        dict.get(paint, k),
        dict.get(hits, k),
        dict.get(labels, k),
      )
    })
  html.div(
    [
      attribute.class("rounded-sm"),
      attribute.attribute("style", grid_style),
    ],
    cells,
  )
}

fn occupied_keys(
  paint: dict.Dict(String, #(String, Float)),
  hits: dict.Dict(String, String),
  labels: dict.Dict(String, String),
  attacks: dict.Dict(String, AttackCellInfo),
) -> List(String) {
  let acc = dict.new()
  let acc = dict.fold(paint, acc, fn(d, k, _) { dict.insert(d, k, Nil) })
  let acc = dict.fold(hits, acc, fn(d, k, _) { dict.insert(d, k, Nil) })
  let acc = dict.fold(labels, acc, fn(d, k, _) { dict.insert(d, k, Nil) })
  let acc = dict.fold(attacks, acc, fn(d, k, _) { dict.insert(d, k, Nil) })
  dict.keys(acc)
}

fn parse_cell_key(k: String) -> Result(#(Int, Int), Nil) {
  case string.split(k, ",") {
    [sx, sy] ->
      case int.parse(sx), int.parse(sy) {
        Ok(x), Ok(y) -> Ok(#(x, y))
        _, _ -> Error(Nil)
      }
    _ -> Error(Nil)
  }
}

fn grid_placement(x: Int, y: Int) -> List(#(String, String)) {
  [
    #("grid-column", int.to_string(x + 1)),
    #("grid-row", int.to_string(y + 1)),
  ]
}

fn attack_delay_secs(info: AttackCellInfo) -> Float {
  let span = int.max(info.path_len - 1, 1)
  let dur = int.to_float(info.duration_ms)
  float.negate(dur /. 1000.0 *. int.to_float(info.index) /. int.to_float(span))
}

fn attack_animation_name(info: AttackCellInfo) -> String {
  "map_attack_march_" <> int.to_string(info.pulse_count)
}

fn attack_overlay_el(info: AttackCellInfo) -> Element(MapMessage) {
  html.div(
    [
      attribute.class(
        "pointer-events-none absolute inset-0 z-[1] min-h-0 min-w-0 overflow-hidden rounded-[1px]",
      ),
      attribute.styles([
        #("background-color", info.color),
        #("--atk-base-op", float.to_string(info.base_opacity)),
        #("opacity", float.to_string(info.base_opacity)),
        #("animation-name", attack_animation_name(info)),
        #("animation-duration", int.to_string(info.duration_ms) <> "ms"),
        #("animation-timing-function", "linear"),
        #("animation-iteration-count", "infinite"),
        #("animation-delay", float.to_string(attack_delay_secs(info)) <> "s"),
      ]),
    ],
    [],
  )
}

fn cell_el(
  x: Int,
  y: Int,
  attack_opt: Result(AttackCellInfo, Nil),
  paint_opt: Result(#(String, Float), Nil),
  hit_opt: Result(String, Nil),
  label_opt: Result(String, Nil),
) -> Element(MapMessage) {
  let placement = grid_placement(x, y)
  let labels = case label_opt {
    Ok(lbl) -> [
      html.span(
        [
          attribute.class(
            "pointer-events-none relative z-10 flex h-full items-center justify-center text-[0.55rem] font-medium leading-none text-neutral-950",
          ),
        ],
        [html.text(lbl)],
      ),
    ]
    Error(_) -> []
  }
  let #(wrap_cls, clickable, bg_styles) = case paint_opt, hit_opt {
    Ok(#(c, op)), Ok(id) -> #(
      "group relative isolate min-h-0 min-w-0 rounded-[1px]",
      Ok(id),
      [#("background-color", c), #("opacity", float.to_string(op))],
    )
    Ok(#(c, op)), Error(_) -> #(
      "relative isolate min-h-0 min-w-0 rounded-[1px]",
      Error(Nil),
      [#("background-color", c), #("opacity", float.to_string(op))],
    )
    Error(_), Ok(id) -> #(
      "group relative isolate min-h-0 min-w-0 rounded-[1px]",
      Ok(id),
      [#("background-color", "#171717"), #("opacity", "1")],
    )
    Error(_), Error(_) -> #(
      "relative isolate min-h-0 min-w-0 rounded-[1px]",
      Error(Nil),
      [#("background-color", "#171717"), #("opacity", "1")],
    )
  }
  let wrap_cls2 =
    wrap_cls
    <> case clickable {
      Ok(_) -> " cursor-pointer hover:opacity-80"
      Error(_) -> ""
    }
  let wrap_attrs_base = [
    attribute.class(wrap_cls2),
    attribute.styles(list.append(placement, [#("overflow", "hidden")])),
  ]
  let wrap_attrs = case clickable {
    Ok(id) -> [event.on_click(FeatureClicked(id)), ..wrap_attrs_base]
    Error(_) -> wrap_attrs_base
  }
  let underlay =
    html.div(
      [
        attribute.class(
          "pointer-events-none absolute inset-0 z-0 min-h-0 min-w-0 rounded-[1px]",
        ),
        attribute.styles(bg_styles),
      ],
      [],
    )
  let pulse_stack = case attack_opt {
    Ok(info) -> [underlay, attack_overlay_el(info)]
    Error(_) -> [underlay]
  }
  html.div(wrap_attrs, list.flatten([pulse_stack, labels]))
}
