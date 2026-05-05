///| Screen rendering.

///| Render the full application screen.
pub fn render(state : AppState, buffer : @buf.Buffer) -> String {
  let w = state.term_w
  let h = state.term_h
  let editor_h = if h > 1 { h - 1 } else { 0 }

  // Build editor area from syntax spans
  let editor_area = @tui.screen_from_spans(
    state.spans,
    state.viewport_row,
    w,
    editor_h,
  )

  // Pad editor area if fewer lines than available
  let pad_lines = editor_h - line_count(state.spans) + state.viewport_row
  let mut full_editor = editor_area
  for _i = 0; _i < pad_lines; _i = _i + 1 {
    full_editor = full_editor + "\u{1b}[0m\n"
  }

  // Add cursor (only in Write and Edit modes, not Preview)
  let with_cursor = match state.mode {
    Mode::Preview => full_editor
    _ => {
      let cursor_row = buffer.cursor_line() - 1 - state.viewport_row
      let cursor_col = buffer.cursor_col() - 1
      if cursor_row >= 0 && cursor_row < editor_h {
        full_editor + "\u{1b}[" + (cursor_row + 1).to_string() + ";" + (cursor_col + 1).to_string() + "H"
      } else {
        full_editor
      }
    }
  }

  // Build status bar
  let mode_text = match state.mode {
    Mode::Write => "WRITE"
    Mode::Edit => "EDIT"
    Mode::Preview => "PREVIEW"
  }
  let mode_fg = match state.mode {
    Mode::Write => 2
    Mode::Edit => 3
    Mode::Preview => 4
  }

  let fname = match state.filename {
    Some(n) => n
    None => "untitled.md"
  }
  let words = buffer.word_count().to_string() + " words"

  let dirty = if buffer.is_dirty() { " [*]" } else { "" }

  let sb = @tui.status_bar(
    mode_text,
    fname,
    words,
    dirty,
    w,
    mode_fg,
    0,
  )

  with_cursor + sb
}

fn line_count(spans : Array[@stx.Span]) -> Int {
  let mut count = 0
  for i = 0; i < spans.length(); i = i + 1 {
    let chars = spans[i].text.to_array()
    for j = 0; j < chars.length(); j = j + 1 {
      if chars[j] == '\n' { count = count + 1 }
    }
  }
  count
}
