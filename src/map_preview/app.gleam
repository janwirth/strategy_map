import lustre.{type App}
import map_preview/logic

pub type Model =
  logic.Model

pub type Message =
  logic.Message

pub fn component() -> App(Nil, Model, Message) {
  lustre.simple(logic.init, logic.update, logic.view)
}
