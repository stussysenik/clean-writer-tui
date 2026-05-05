///| State initialization and event handling.

///| Create initial app state.
pub fn init_state(buffer : @buf.Buffer, filename : String?, theme : @stx.Theme, term_w : Int, term_h : Int) -> AppState {
  let text = buffer.full_text()
  let spans = @stx.parse(text, theme)
  {
    running: true,
    mode: Mode::Write,
    filename,
    theme,
    spans,
    viewport_row: 0,
    term_w,
    term_h,
    message: None,
  }
}

///| Handle a terminal event, returning the new state.
pub fn handle_event(state : AppState, buffer : @buf.Buffer, event : @term.Event) -> (AppState, @buf.Buffer) {
  match event {
    @term.Event::Key(key) => handle_key(state, buffer, key)
    @term.Event::Resize(w, h) => (
      { ..state, term_w: w, term_h: h, message: None },
      buffer,
    )
    @term.Event::Mouse(mouse) => handle_mouse(state, buffer, mouse)
  }
}

fn handle_key(state : AppState, buffer : @buf.Buffer, key : @term.KeyEvent) -> (AppState, @buf.Buffer) {
  let ctrl = key.ctrl
  let code = key.code

  // Global shortcuts (work in all modes)
  if ctrl && code == @term.KeyCode::Char('q') {
    return ({ ..state, running: false }, buffer)
  }

  if ctrl && code == @term.KeyCode::Char('s') {
    let text = buffer.full_text()
    @term.write(text)
    return ({ ..state, message: Some("Content written to stdout") }, buffer)
  }

  // Mode-specific handling
  match state.mode {
    Mode::Write => handle_write_mode(state, buffer, key)
    Mode::Edit => handle_edit_mode(state, buffer, key)
    Mode::Preview => handle_preview_mode(state, buffer, key)
  }
}

fn handle_write_mode(state : AppState, buffer : @buf.Buffer, key : @term.KeyEvent) -> (AppState, @buf.Buffer) {
  let ctrl = key.ctrl
  let code = key.code

  // Mode switching
  if ctrl && code == @term.KeyCode::Char('e') {
    buffer.set_constraint(@buf.Constraint::FullEdit)
    return update_spans({ ..state, mode: Mode::Edit }, buffer)
  }
  if ctrl && code == @term.KeyCode::Char('p') {
    return update_spans({ ..state, mode: Mode::Preview }, buffer)
  }
  if code == @term.KeyCode::Escape {
    buffer.clear_selection()
    return (state, buffer)
  }

  // Strikethrough
  if ctrl && code == @term.KeyCode::Char('x') {
    match buffer.wrap_selection("~~", "~~") {
      Ok(_) => return update_spans(state, buffer)
      Err(_) => return ({ ..state, message: Some("No text selected") }, buffer)
    }
  }

  // Clean strikethrough
  if ctrl && code == @term.KeyCode::Char('c') {
    let count = buffer.clean_strikethrough()
    return update_spans({ ..state, message: Some("Cleaned " + count.to_string() + " blocks") }, buffer)
  }

  // Navigation
  match code {
    @term.KeyCode::Up => buffer.move_up()
    @term.KeyCode::Down => buffer.move_down()
    @term.KeyCode::Left => buffer.move_left()
    @term.KeyCode::Right => buffer.move_right()
    @term.KeyCode::Home => buffer.move_line_start()
    @term.KeyCode::End => buffer.move_line_end()
    @term.KeyCode::PageUp => {
      for _i = 0; _i < state.term_h; _i = _i + 1 { buffer.move_up() }
    }
    @term.KeyCode::PageDown => {
      for _i = 0; _i < state.term_h; _i = _i + 1 { buffer.move_down() }
    }
    @term.KeyCode::Enter => buffer.insert_newline()
    @term.KeyCode::Tab => buffer.insert_string("    ")
    @term.KeyCode::Char(c) => {
      if ctrl {
        // Ctrl+char combos handled above
        return (state, buffer)
      }
      if c == '\n' {
        buffer.insert_newline()
      } else {
        buffer.insert_char(c)
      }
    }
    @term.KeyCode::Backspace => {
      match buffer.delete_backward() {
        Ok(_) => ()
        Err(msg) => return ({ ..state, message: Some(msg) }, buffer)
      }
    }
    _ => return (state, buffer)
  }

  // Update viewport
  let vp = buffer.viewport_line(state.term_h - 1)
  update_spans({ ..state, viewport_row: vp, message: None }, buffer)
}

fn handle_edit_mode(state : AppState, buffer : @buf.Buffer, key : @term.KeyEvent) -> (AppState, @buf.Buffer) {
  let ctrl = key.ctrl
  let code = key.code

  // Mode switching
  if ctrl && code == @term.KeyCode::Char('w') {
    buffer.set_constraint(@buf.Constraint::ForwardOnly)
    return update_spans({ ..state, mode: Mode::Write }, buffer)
  }
  if ctrl && code == @term.KeyCode::Char('p') {
    return update_spans({ ..state, mode: Mode::Preview }, buffer)
  }
  if code == @term.KeyCode::Escape {
    buffer.clear_selection()
    return (state, buffer)
  }

  // Strikethrough (same as write mode)
  if ctrl && code == @term.KeyCode::Char('x') {
    match buffer.wrap_selection("~~", "~~") {
      Ok(_) => return update_spans(state, buffer)
      Err(_) => return ({ ..state, message: Some("No text selected") }, buffer)
    }
  }

  // In edit mode, everything works including delete
  match code {
    @term.KeyCode::Up => buffer.move_up()
    @term.KeyCode::Down => buffer.move_down()
    @term.KeyCode::Left => buffer.move_left()
    @term.KeyCode::Right => buffer.move_right()
    @term.KeyCode::Home => buffer.move_line_start()
    @term.KeyCode::End => buffer.move_line_end()
    @term.KeyCode::Enter => buffer.insert_newline()
    @term.KeyCode::Tab => buffer.insert_string("    ")
    @term.KeyCode::Char(c) => {
      if ctrl { return (state, buffer) }
      buffer.insert_char(c)
    }
    @term.KeyCode::Backspace => { ignore(buffer.delete_backward()) }
    @term.KeyCode::Delete => { ignore(buffer.delete_forward()) }
    _ => return (state, buffer)
  }

  let vp = buffer.viewport_line(state.term_h - 1)
  update_spans({ ..state, viewport_row: vp, message: None }, buffer)
}

fn handle_preview_mode(state : AppState, buffer : @buf.Buffer, key : @term.KeyEvent) -> (AppState, @buf.Buffer) {
  let ctrl = key.ctrl
  let code = key.code

  if ctrl && code == @term.KeyCode::Char('w') {
    buffer.set_constraint(@buf.Constraint::ForwardOnly)
    return update_spans({ ..state, mode: Mode::Write }, buffer)
  }
  if ctrl && code == @term.KeyCode::Char('e') {
    buffer.set_constraint(@buf.Constraint::FullEdit)
    return update_spans({ ..state, mode: Mode::Edit }, buffer)
  }
  if code == @term.KeyCode::Escape || (ctrl && code == @term.KeyCode::Char('p')) {
    return update_spans({ ..state, mode: Mode::Write }, buffer)
  }

  // Scroll in preview mode
  match code {
    @term.KeyCode::Up | @term.KeyCode::Char('k') => {
      let vp = state.viewport_row
      if vp > 0 {
        ({ ..state, viewport_row: vp - 1 }, buffer)
      } else { (state, buffer) }
    }
    @term.KeyCode::Down | @term.KeyCode::Char('j') => {
      let vp = state.viewport_row
      let max_vp = state.spans.length()
      if vp < max_vp {
        ({ ..state, viewport_row: vp + 1 }, buffer)
      } else { (state, buffer) }
    }
    @term.KeyCode::PageUp => {
      let vp = state.viewport_row
      let nh = state.term_h - 1
      if vp > nh {
        ({ ..state, viewport_row: vp - nh }, buffer)
      } else {
        ({ ..state, viewport_row: 0 }, buffer)
      }
    }
    @term.KeyCode::PageDown => {
      let vp = state.viewport_row
      let nh = state.term_h - 1
      ({ ..state, viewport_row: vp + nh }, buffer)
    }
    _ => (state, buffer)
  }
}

fn handle_mouse(state : AppState, buffer : @buf.Buffer, mouse : @term.MouseEvent) -> (AppState, @buf.Buffer) {
  if mouse.kind == @term.MouseEventKind::Press {
    let target_line = mouse.y + state.viewport_row
    let chars_in_line = count_chars_in_line(buffer.full_text(), target_line)
    let col = if mouse.x < chars_in_line { mouse.x } else { chars_in_line }
    let pos = line_col_to_pos(buffer.full_text(), target_line, col)
    buffer.move_to(pos)
    buffer.clear_selection()
    (state, buffer)
  } else if mouse.kind == @term.MouseEventKind::Drag {
    let target_line = mouse.y + state.viewport_row
    let col = mouse.x
    let pos = line_col_to_pos(buffer.full_text(), target_line, col)
    buffer.move_to(pos)
    buffer.select_extend()
    (state, buffer)
  } else {
    (state, buffer)
  }
}

// --- Helpers ---

fn update_spans(state : AppState, buffer : @buf.Buffer) -> (AppState, @buf.Buffer) {
  let text = buffer.full_text()
  let new_spans = @stx.parse(text, state.theme)
  ({ ..state, spans: new_spans }, buffer)
}

// Count characters in a specific line
fn count_chars_in_line(text : String, line : Int) -> Int {
  let chars = text.to_array()
  let mut current_line = 0
  let mut count = 0
  let mut i = 0
  while i < chars.length() && current_line < line {
    if chars[i] == '\n' { current_line = current_line + 1 }
    i = i + 1
  }
  while i < chars.length() && chars[i] != '\n' {
    count = count + 1
    i = i + 1
  }
  count
}

fn line_col_to_pos(text : String, line : Int, col : Int) -> Int {
  let chars = text.to_array()
  let mut current_line = 0
  let mut pos = 0
  while pos < chars.length() && current_line < line {
    if chars[pos] == '\n' { current_line = current_line + 1 }
    pos = pos + 1
  }
  let mut c = 0
  while pos < chars.length() && chars[pos] != '\n' && c < col {
    pos = pos + 1
    c = c + 1
  }
  pos
}
