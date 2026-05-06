import gleam/int
import gleam/list
import gleam/order
import map_renderer/project.{annulus_cells, disk_cells}
import map_renderer/types.{type Cell, Cell}

fn sort_cells(cells: List(Cell)) -> List(Cell) {
  list.sort(cells, fn(a, b) {
    case int.compare(a.y, b.y) {
      order.Eq -> int.compare(a.x, b.x)
      o -> o
    }
  })
}

pub fn disk_r1_center_2_2_5x5_test() {
  let got =
    sort_cells(disk_cells(Cell(2, 2), 1.0, 5, 5))
  let want =
    sort_cells([
      Cell(1, 2),
      Cell(2, 1),
      Cell(2, 2),
      Cell(2, 3),
      Cell(3, 2),
    ])
  assert got == want
}

pub fn disk_r2_center_3_3_7x7_test() {
  let got = disk_cells(Cell(3, 3), 2.0, 7, 7)
  let assert True = list.length(got) == 13
}

pub fn annulus_non_empty_not_disk_test() {
  let disk = sort_cells(disk_cells(Cell(3, 3), 2.0, 7, 7))
  let ann = sort_cells(annulus_cells(Cell(3, 3), 2.0, 1.0, 7, 7))
  let assert True = ann != disk
  let assert True = ann != []
}

pub fn disk_clamps_to_map_bounds_test() {
  let got =
    sort_cells(disk_cells(Cell(0, 0), 50.0, 3, 3))
  let want =
    sort_cells([
      Cell(0, 0),
      Cell(0, 1),
      Cell(0, 2),
      Cell(1, 0),
      Cell(1, 1),
      Cell(1, 2),
      Cell(2, 0),
      Cell(2, 1),
      Cell(2, 2),
    ])
  assert got == want
}
