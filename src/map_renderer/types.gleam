import gleam/dict.{type Dict}

pub type Cell {
  Cell(x: Int, y: Int)
}

pub type SelectableStyle {
  Square
  Circle
  Triangle
}

pub type Selectable {
  Selectable(
    id: String,
    position: Cell,
    color: String,
    opacity: Float,
    style: SelectableStyle,
    /// If non-empty, drawn on `position` (black text); use `Square` for one tile.
    label: String,
  )
}

/// `radius_inner` ≤ 0 → filled disk up to `radius_outer`.
/// Otherwise annulus: `radius_inner` < dist ≤ `radius_outer` (grid units).
pub type Ring {
  Ring(
    center: Cell,
    radius_outer: Float,
    radius_inner: Float,
    color: String,
    opacity: Float,
  )
}

pub type Line {
  Line(start: Cell, end: Cell, color: String, opacity: Float)
}

pub type Features {
  Features(
    lines: List(Line),
    /// Move / aim vectors — drawn above rings, below selectables.
    guides: List(Line),
    rings: List(Ring),
    selectables: List(Selectable),
  )
}

pub type Layer {
  LinePaint
  RingPaint
  GuidePaint
  SelectablePaint
}

pub type SquarePaint {
  SquarePaint(x: Int, y: Int, color: String, opacity: Float, layer: Layer)
}

pub type ProjectedMap {
  ProjectedMap(
    width: Int,
    height: Int,
    /// Key `"x,y"` → background color + opacity for that cell (last layer wins).
    paint: Dict(String, #(String, Float)),
    /// Key `"x,y"` → selectable id if clickable.
    hits: Dict(String, String),
    /// Optional label on cell (`"x,y"`); black text.
    labels: Dict(String, String),
  )
}

pub type MapMessage {
  FeatureClicked(id: String)
}
