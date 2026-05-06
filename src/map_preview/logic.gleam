import map_preview/examples.{
  type Example, LinesFan, all_examples, example_features, example_label,
  features_sections,
}
import map_renderer/project as grid_project
import map_renderer/types.{FeatureClicked, type Features, type MapMessage}
import map_renderer/view as grid_view
import gleam/list
import lustre/attribute
import lustre/element.{type Element, fragment, map}
import lustre/element/html
import lustre/event

pub type Model {
  Model(example: Example, last_click: String)
}

pub type Message {
  UserPickedExample(Example)
  FromMap(MapMessage)
  DevRerenderView
}

pub fn dev_rerender_message() -> Message {
  DevRerenderView
}

pub fn init(_: Nil) -> Model {
  Model(example: LinesFan, last_click: "")
}

pub fn update(model: Model, msg: Message) -> Model {
  case msg {
    DevRerenderView -> model
    UserPickedExample(ex) -> Model(..model, example: ex)
    FromMap(FeatureClicked(id)) -> Model(..model, last_click: id)
  }
}

pub fn view(model: Model) -> Element(Message) {
  let #(features, w, h) = example_features(model.example)
  let proj = grid_project.project(features, w, h)
  html.div(
    [
      attribute.class(
        "min-h-screen font-mono text-[11px] text-neutral-100 px-2 py-2 pb-8",
      ),
    ],
    [
      html.div(
        [
          attribute.class(
            "text-sm font-medium tracking-tight text-neutral-50",
          ),
        ],
        [html.text("strategy_grid · map_renderer preview")],
      ),
      html.div([attribute.class("text-[10px] text-neutral-500")], [
        html.text(
          "Square projection only. Pick example; click colored selectables.",
        ),
      ]),
      html.div([attribute.class("mt-2 flex flex-wrap gap-3 items-start")], [
        html.div(
          [attribute.class("flex flex-col gap-1 min-w-[9rem]")],
          [
            html.div([attribute.class("text-neutral-500")], [html.text("last:")]),
            html.div([], [html.text(model.last_click)]),
            html.div([attribute.class("mt-2 text-neutral-500")], [
              html.text("examples"),
            ]),
            fragment(
              list.map(all_examples(), fn(ex) {
                let lbl = example_label(ex)
                let mark = case ex == model.example {
                  True -> "·"
                  False -> ""
                }
                html.button(
                  [
                    event.on_click(UserPickedExample(ex)),
                    attribute.class(
                      "block w-full text-left px-1 py-0.5 text-neutral-200 hover:opacity-70",
                    ),
                  ],
                  [html.text(lbl <> mark)],
                )
              }),
            ),
          ],
        ),
        html.div(
          [attribute.class("flex flex-col gap-2 min-w-0")],
          [
            map(grid_view.map_view(proj), FromMap),
            feature_data_panel(features),
          ],
        ),
      ]),
    ],
  )
}

fn feature_data_panel(features: Features) -> Element(Message) {
  let sections = features_sections(features)
  html.div(
    [attribute.class("flex flex-col gap-2 min-w-0 mt-2")],
    [
      html.div([attribute.class("text-neutral-500")], [
        html.text("projection input (this example)"),
      ]),
      fragment(
        list.map(sections, fn(pair) {
          let #(title, rows) = pair
          html.div([attribute.class("flex flex-col gap-0.5")], [
            html.div([attribute.class("text-neutral-500")], [html.text(title)]),
            fragment(
              list.map(rows, fn(row) {
                html.div([attribute.class("pl-2 text-[10px] leading-snug")], [
                  html.text(row),
                ])
              }),
            ),
          ])
        }),
      ),
    ],
  )
}
