import hot_skeleton
import map_preview/app
import map_preview/logic

pub fn main() -> Nil {
  hot_skeleton.start(app.component, logic.dev_rerender_message)
}
