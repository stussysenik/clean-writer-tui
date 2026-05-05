///| Lightweight TUI framework. Event loop, double-buffered rendering, viewport, status bar.

///| Build an ANSI screen from styled syntax spans.
pub fn screen_from_spans(
  spans : Array[@syntax.Span],
  viewport_start_line : Int,
  width : Int,
  height : Int
) -> String {
  let mut result = ""
  let mut line = 0
  let mut col = 0

  for i = 0; i < spans.length(); i = i + 1 {
    let span = spans[i]
    let chars = span.text.to_array()

    for j = 0; j < chars.length(); j = j + 1 {
      let c = chars[j]

      if c == '\n' {
        if line >= viewport_start_line && line < viewport_start_line + height {
          result = result + "\u{1b}[0m\n"
        }
        line = line + 1
        col = 0
        if line > viewport_start_line + height { return result }
      } else {
        if line >= viewport_start_line && line < viewport_start_line + height && col < width {
          if col == 0 {
            let style = build_span_style(span)
            result = result + style
          }
          result = result + c.to_string()
        }
        col = col + 1
      }
    }
  }

  result = result + "\u{1b}[0m"
  result
}

fn build_span_style(span : @syntax.Span) -> String {
  let mut style = "\u{1b}[0"

  if span.bold { style = style + ";1" }
  if span.dim { style = style + ";2" }
  if span.italic { style = style + ";3" }
  if span.strikethrough { style = style + ";9" }
  if span.fg >= 0 { style = style + ";38;5;" + span.fg.to_string() }
  if span.bg >= 0 { style = style + ";48;5;" + span.bg.to_string() }

  style + "m"
}

///| Build a status bar line.
pub fn status_bar(
  left : String,
  center_left : String,
  center_right : String,
  right : String,
  width : Int,
  fg : Int,
  bg : Int
) -> String {
  let bg_style = "\u{1b}[48;5;" + bg.to_string() + "m\u{1b}[38;5;" + fg.to_string() + "m"
  let reset = "\u{1b}[0m"

  let left_part = " " + left + " "
  let right_part = " " + right + " "

  let available = width - left_part.to_array().length() - right_part.to_array().length()
  let center_part = if available > 0 {
    let cl = " " + center_left + " "
    let cr = " " + center_right + " "
    let gap = available - cl.to_array().length() - cr.to_array().length()
    if gap > 0 { cl + spaces(gap) + cr } else { cl + cr }
  } else { "" }

  let bar = left_part + center_part + right_part
  let chars = bar.to_array()
  let mut result = bg_style
  for i = 0; i < chars.length(); i = i + 1 {
    result = result + chars[i].to_string()
  }
  for _i = chars.length(); _i < width; _i = _i + 1 {
    result = result + " "
  }
  result + reset
}

fn spaces(n : Int) -> String {
  let mut s = ""
  for _i = 0; _i < n; _i = _i + 1 {
    s = s + " "
  }
  s
}

///| Run a simple event loop. Calls on_event on each event, renders state.
pub fn run_event_loop(
  initial_state : State,
  on_event : (State, @terminal.Event) -> State,
  render : (State) -> String
) -> Unit {
  let mut state = initial_state

  while state.running {
    @terminal.clear_screen()
    let output = render(state)
    @terminal.write(output)
    @terminal.flush()

    let event = @terminal.next_event()
    state = on_event(state, event)
  }
}

///| Application state placeholder with running flag.
pub(all) struct State {
  running : Bool
}

///| Create initial app state.
pub fn State::new() -> State {
  { running: true }
}

///| Quit the event loop.
pub fn State::quit(_self : State) -> State {
  { running: false }
}
