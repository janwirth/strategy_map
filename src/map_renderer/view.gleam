import gleam/dict
import gleam/float
import gleam/int
import gleam/list
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html
import lustre/event
import map_renderer/project.{cell_key}
import map_renderer/types.{FeatureClicked, type MapMessage, type ProjectedMap, ProjectedMap}

pub fn map_view(projected: ProjectedMap) -> Element(MapMessage) {
  let ProjectedMap(width: w, height: h, paint:, hits:, labels:) = projected
  let grid_style =
    "display:inline-grid;gap:1px;background-color:rgb(38 38 38);padding:1px;grid-template-columns: repeat("
    <> int.to_string(w)
    <> ", minmax(0.45rem, 0.9vmin)); grid-template-rows: repeat("
    <> int.to_string(h)
    <> ", minmax(0.45rem, 0.9vmin))"
  html.div(
    [
      attribute.class("rounded-sm"),
      attribute.attribute("style", grid_style),
    ],
    grid_children(w, h, paint, hits, labels, 0, 0, []),
  )
}

fn grid_children(
  w: Int,
  h: Int,
  paint: dict.Dict(String, #(String, Float)),
  hits: dict.Dict(String, String),
  labels: dict.Dict(String, String),
  x: Int,
  y: Int,
  acc: List(Element(MapMessage)),
) -> List(Element(MapMessage)) {
  case y >= h {
    True -> list.reverse(acc)
    False ->
      case x >= w {
        True -> grid_children(w, h, paint, hits, labels, 0, y + 1, acc)
        False -> {
          let k = cell_key(x, y)
          let paint_opt = dict.get(paint, k)
          let hit_opt = dict.get(hits, k)
          let label_opt = dict.get(labels, k)
          let el = cell_el(paint_opt, hit_opt, label_opt)
          grid_children(w, h, paint, hits, labels, x + 1, y, [el, ..acc])
        }
      }
  }
}

fn cell_el(
  paint_opt: Result(#(String, Float), Nil),
  hit_opt: Result(String, Nil),
  label_opt: Result(String, Nil),
) -> Element(MapMessage) {
  let children = case label_opt {
    Ok(lbl) -> [
      html.span(
        [
          attribute.class(
            "pointer-events-none absolute inset-0 flex items-center justify-center text-[0.55rem] font-medium leading-none text-neutral-950",
          ),
        ],
        [html.text(lbl)],
      ),
    ]
    Error(_) -> []
  }
  let attrs = case paint_opt, hit_opt {
    Ok(#(c, op)), Ok(id) -> [
      attribute.class(
        "relative min-h-0 min-w-0 overflow-hidden rounded-[1px] cursor-pointer hover:opacity-80",
      ),
      attribute.styles([
        #("background-color", c),
        #("opacity", float.to_string(op)),
      ]),
      event.on_click(FeatureClicked(id)),
    ]
    Ok(#(c, op)), Error(_) -> [
      attribute.class(
        "relative min-h-0 min-w-0 overflow-hidden rounded-[1px]",
      ),
      attribute.styles([
        #("background-color", c),
        #("opacity", float.to_string(op)),
      ]),
    ]
    Error(_), Ok(id) -> [
      attribute.class(
        "relative min-h-0 min-w-0 overflow-hidden rounded-[1px] cursor-pointer hover:opacity-80",
      ),
      attribute.styles([#("background-color", "#171717")]),
      event.on_click(FeatureClicked(id)),
    ]
    Error(_), Error(_) -> [
      attribute.class(
        "relative min-h-0 min-w-0 overflow-hidden rounded-[1px]",
      ),
      attribute.styles([#("background-color", "#171717")]),
    ]
  }
  html.div(attrs, children)
}
