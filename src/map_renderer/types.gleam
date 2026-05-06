import gleam/dict.{type Dict}

pub type Cell {
  Cell(x: Int, y: Int)
}

pub type SelectableStyle {
  Square
  Circle
  Triangle
  /// Center tile plus N/E/S/W neighbors when in bounds (plus-sign cross).
  Cross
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

/// Marching bright pulses along a Bresenham segment (danger / attack rays).
pub type AttackLine {
  AttackLine(
    start: Cell,
    end: Cell,
    color: String,
    base_opacity: Float,
    /// Clamped to 1..4 in projection (keyframes `map_attack_march_*`).
    pulse_count: Int,
    duration_ms: Int,
  )
}

pub type Features {
  Features(
    lines: List(Line),
    attack_lines: List(AttackLine),
    /// Move / aim vectors — drawn above rings, below selectables.
    guides: List(Line),
    rings: List(Ring),
    selectables: List(Selectable),
  )
}

pub type AttackCellInfo {
  AttackCellInfo(
    color: String,
    base_opacity: Float,
    index: Int,
    path_len: Int,
    pulse_count: Int,
    duration_ms: Int,
  )
}

pub type Layer {
  LinePaint
  RingPaint
  GuidePaint
  AttackPaint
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
    /// `"x,y"` → attack pulse overlay (`AttackPaint` tint lives in `paint`).
    attacks: Dict(String, AttackCellInfo),
  )
}

pub type MapMessage {
  FeatureClicked(id: String)
}
