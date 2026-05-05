///| Application state and mode definitions.

///| Editor modes.
pub(all) enum Mode {
  Write
  Edit
  Preview
}

///| Application state.
pub(all) struct AppState {
  running : Bool
  mode : Mode
  filename : String?
  theme : @stx.Theme
  spans : Array[@stx.Span]
  viewport_row : Int
  term_w : Int
  term_h : Int
  message : String?
}
