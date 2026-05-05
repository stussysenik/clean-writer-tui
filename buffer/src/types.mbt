///| Text buffer types.

///| Editing constraint mode.
pub(all) enum Constraint {
  ForwardOnly
  FullEdit
}

///| Text selection range (character offsets).
pub(all) struct Selection {
  start : Int
  end : Int
}

///| A text buffer with configurable editing constraints.
///| Stores text as Array[Char] for efficient mutation.
pub(all) struct Buffer {
  mut chars : Array[Char]
  mut cursor : Int
  mut constraint : Constraint
  mut selection : Option[Selection]
  mut dirty : Bool
}
