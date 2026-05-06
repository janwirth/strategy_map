import gleam/dict
import gleam/float
import gleam/int
import gleam/list
import map_renderer/types.{
  type AttackCellInfo, type AttackLine, type Cell, type Features, type Layer,
  type Line, type ProjectedMap, type Ring, type Selectable, type SquarePaint,
  AttackCellInfo, AttackLine, AttackPaint, Cell, Circle, Cross, GuidePaint, Line,
  LinePaint, ProjectedMap, Ring, RingPaint, SelectablePaint, Square, SquarePaint,
  Triangle,
}

pub fn project(features: Features, width: Int, height: Int) -> ProjectedMap {
  let line_squares =
    list.flat_map(features.lines, fn(line) {
      line_to_squares(line, width, height)
    })
  let ring_squares =
    list.flat_map(features.rings, fn(ring) {
      ring_to_squares(ring, width, height)
    })
  let guide_squares =
    list.flat_map(features.guides, fn(line) {
      guide_line_to_squares(line, width, height)
    })
  let attack_pairs =
    list.flat_map(features.attack_lines, fn(line) {
      attack_line_to_pairs(line, width, height)
    })
  let attack_squares =
    list.map(attack_pairs, fn(pair) {
      let #(sq, _) = pair
      sq
    })
  let attacks_dict =
    list.fold(attack_pairs, dict.new(), fn(d, pair) {
      let #(paint_sq, info) = pair
      case paint_sq {
        SquarePaint(x, y, ..) -> dict.insert(d, cell_key(x, y), info)
      }
    })
  let #(sel_squares, hit_list, label_dict) =
    selectables_to_squares_hits_labels(features.selectables, width, height)
  let paint_dict =
    squares_to_paint_dict(
      list.flatten([
        line_squares,
        ring_squares,
        guide_squares,
        attack_squares,
        sel_squares,
      ]),
    )
  let hits_dict = hits_list_to_dict(hit_list)
  ProjectedMap(
    width:,
    height:,
    paint: paint_dict,
    hits: hits_dict,
    labels: label_dict,
    attacks: attacks_dict,
  )
}

fn layer_rank(layer: Layer) -> Int {
  case layer {
    LinePaint -> 0
    RingPaint -> 1
    GuidePaint -> 2
    AttackPaint -> 3
    SelectablePaint -> 4
  }
}

fn attack_line_to_pairs(
  line: AttackLine,
  width: Int,
  height: Int,
) -> List(#(SquarePaint, AttackCellInfo)) {
  let AttackLine(
    start:,
    end:,
    color:,
    base_opacity:,
    pulse_count:,
    duration_ms:,
  ) = line
  let cells = bresenham_cells(start.x, start.y, end.x, end.y, width, height)
  let path_cells = list.length(cells)
  case path_cells {
    0 -> []
    _ -> {
      let pulses_clamped = int.clamp(pulse_count, min: 1, max: 4)
      list.index_map(cells, fn(cell, ix) {
        let sq = SquarePaint(cell.x, cell.y, color, base_opacity, AttackPaint)
        let info =
          AttackCellInfo(
            color:,
            base_opacity:,
            index: ix,
            path_len: path_cells,
            pulse_count: pulses_clamped,
            duration_ms: int.max(400, duration_ms),
          )
        #(sq, info)
      })
    }
  }
}

fn squares_to_paint_dict(
  squares: List(SquarePaint),
) -> dict.Dict(String, #(String, Float)) {
  let sorted =
    list.sort(squares, fn(a, b) {
      int.compare(layer_rank(a.layer), layer_rank(b.layer))
    })
  list.fold(sorted, dict.new(), fn(d, s) {
    dict.insert(d, cell_key(s.x, s.y), #(s.color, s.opacity))
  })
}

pub fn cell_key(x: Int, y: Int) -> String {
  int.to_string(x) <> "," <> int.to_string(y)
}

fn radius_search_extent(radius: Float) -> Int {
  float.ceiling(radius) |> float.round |> int.max(0)
}

/// Cell centers vs disk centered at `(center.x+0.5, center.y+0.5)`; `d <= radius`.
pub fn disk_cells(
  center: Cell,
  radius: Float,
  width: Int,
  height: Int,
) -> List(Cell) {
  let cx = center.x
  let cy = center.y
  let re = radius_search_extent(radius)
  let lo_x = int.max(0, cx - re)
  let hi_x = int.min(width - 1, cx + re)
  let lo_y = int.max(0, cy - re)
  let hi_y = int.min(height - 1, cy + re)
  int.range(from: lo_x, to: hi_x + 1, with: [], run: fn(acc, x) {
    int.range(from: lo_y, to: hi_y + 1, with: acc, run: fn(acc2, y) {
      let d = center_point_dist_to_cell_center(cx, cy, x, y)
      case d <=. radius {
        True -> [Cell(x, y), ..acc2]
        False -> acc2
      }
    })
  })
}

fn center_point_dist_to_cell_center(ax: Int, ay: Int, x: Int, y: Int) -> Float {
  let sx = int.to_float(ax) +. 0.5
  let sy = int.to_float(ay) +. 0.5
  let tx = int.to_float(x) +. 0.5
  let ty = int.to_float(y) +. 0.5
  let dx = tx -. sx
  let dy = ty -. sy
  let assert Ok(root) = float.square_root(dx *. dx +. dy *. dy)
  root
}

/// Annulus: `radius_inner` < dist ≤ `radius_outer`.
pub fn annulus_cells(
  center: Cell,
  radius_outer: Float,
  radius_inner: Float,
  width: Int,
  height: Int,
) -> List(Cell) {
  let cx = center.x
  let cy = center.y
  let re = radius_search_extent(radius_outer)
  let lo_x = int.max(0, cx - re)
  let hi_x = int.min(width - 1, cx + re)
  let lo_y = int.max(0, cy - re)
  let hi_y = int.min(height - 1, cy + re)
  int.range(from: lo_x, to: hi_x + 1, with: [], run: fn(acc, x) {
    int.range(from: lo_y, to: hi_y + 1, with: acc, run: fn(acc2, y) {
      let d = center_point_dist_to_cell_center(cx, cy, x, y)
      case d <=. radius_outer && d >. radius_inner {
        True -> [Cell(x, y), ..acc2]
        False -> acc2
      }
    })
  })
}

fn ring_to_squares(ring: Ring, width: Int, height: Int) -> List(SquarePaint) {
  let Ring(center:, radius_outer:, radius_inner:, color:, opacity:) = ring
  let cells = case radius_inner <=. 0.0 {
    True -> disk_cells(center, radius_outer, width, height)
    False -> annulus_cells(center, radius_outer, radius_inner, width, height)
  }
  list.map(cells, fn(c) {
    SquarePaint(c.x, c.y, color:, opacity:, layer: RingPaint)
  })
}

fn line_to_squares(line: Line, width: Int, height: Int) -> List(SquarePaint) {
  let Line(start:, end:, color:, opacity:) = line
  let cells = bresenham_cells(start.x, start.y, end.x, end.y, width, height)
  list.map(cells, fn(c) {
    SquarePaint(c.x, c.y, color:, opacity:, layer: LinePaint)
  })
}

fn guide_line_to_squares(
  line: Line,
  width: Int,
  height: Int,
) -> List(SquarePaint) {
  let Line(start:, end:, color:, opacity:) = line
  let cells = bresenham_cells(start.x, start.y, end.x, end.y, width, height)
  list.map(cells, fn(c) {
    SquarePaint(c.x, c.y, color:, opacity:, layer: GuidePaint)
  })
}

fn bresenham_cells(
  x0: Int,
  y0: Int,
  x1: Int,
  y1: Int,
  width: Int,
  height: Int,
) -> List(Cell) {
  let dx = int.absolute_value(x1 - x0)
  let dy = -int.absolute_value(y1 - y0)
  let sx = case x0 < x1 {
    True -> 1
    False -> -1
  }
  let sy = case y0 < y1 {
    True -> 1
    False -> -1
  }
  bres_iter(x0, y0, x1, y1, dx, dy, sx, sy, dx + dy, [], width, height)
}

fn bres_iter(
  x: Int,
  y: Int,
  x1: Int,
  y1: Int,
  dx: Int,
  dy: Int,
  sx: Int,
  sy: Int,
  err: Int,
  acc: List(Cell),
  width: Int,
  height: Int,
) -> List(Cell) {
  let acc2 = case in_bounds(x, y, width, height) {
    True -> [Cell(x, y), ..acc]
    False -> acc
  }
  case x == x1 && y == y1 {
    True -> list.reverse(acc2)
    False -> {
      let e2 = 2 * err
      let #(mx, merr) = case e2 >= dy {
        True -> #(x + sx, err + dy)
        False -> #(x, err)
      }
      let #(ny, nerr) = case e2 <= dx {
        True -> #(y + sy, merr + dx)
        False -> #(y, merr)
      }
      bres_iter(mx, ny, x1, y1, dx, dy, sx, sy, nerr, acc2, width, height)
    }
  }
}

fn in_bounds(x: Int, y: Int, width: Int, height: Int) -> Bool {
  x >= 0 && x < width && y >= 0 && y < height
}

fn triangle_cells(center: Cell, width: Int, height: Int) -> List(Cell) {
  let px = center.x
  let py = center.y
  let candidates = [Cell(px, py), Cell(px, py - 1), Cell(px + 1, py)]
  list.filter(candidates, fn(c) { in_bounds(c.x, c.y, width, height) })
}

fn cross_cells(center: Cell, width: Int, height: Int) -> List(Cell) {
  let px = center.x
  let py = center.y
  let candidates = [
    Cell(px, py),
    Cell(px - 1, py),
    Cell(px + 1, py),
    Cell(px, py - 1),
    Cell(px, py + 1),
  ]
  list.filter(candidates, fn(c) { in_bounds(c.x, c.y, width, height) })
}

fn selectable_cells(s: Selectable, width: Int, height: Int) -> List(Cell) {
  let p = s.position
  case s.style {
    Square ->
      case in_bounds(p.x, p.y, width, height) {
        True -> [p]
        False -> []
      }
    Circle -> disk_cells(p, 0.5, width, height)
    Triangle -> triangle_cells(p, width, height)
    Cross -> cross_cells(p, width, height)
  }
}

fn selectables_to_squares_hits_labels(
  selectables: List(Selectable),
  width: Int,
  height: Int,
) -> #(List(SquarePaint), List(#(Cell, String)), dict.Dict(String, String)) {
  list.fold(selectables, #([], [], dict.new()), fn(acc, sel) {
    let #(sqs, hlist, labels) = acc
    let cells = selectable_cells(sel, width, height)
    let new_sq =
      list.map(cells, fn(c) {
        SquarePaint(c.x, c.y, sel.color, sel.opacity, SelectablePaint)
      })
    let new_hits = list.map(cells, fn(c) { #(c, sel.id) })
    let labels2 = case sel.label != "" {
      True ->
        case in_bounds(sel.position.x, sel.position.y, width, height) {
          True ->
            dict.insert(
              labels,
              cell_key(sel.position.x, sel.position.y),
              sel.label,
            )
          False -> labels
        }
      False -> labels
    }
    #(list.append(sqs, new_sq), list.append(hlist, new_hits), labels2)
  })
}

fn hits_list_to_dict(hits: List(#(Cell, String))) -> dict.Dict(String, String) {
  list.fold(hits, dict.new(), fn(d, pair) {
    let #(c, id) = pair
    dict.insert(d, cell_key(c.x, c.y), id)
  })
}
