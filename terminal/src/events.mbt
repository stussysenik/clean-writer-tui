///| Event parser: reads raw bytes from stdin and produces structured events.

// Safe conversion from byte value to Char.
fn safe_char(code : Int) -> Option[Char] {
  if code >= 0 && code <= 0x10FFFF { Some(code.unsafe_to_char()) } else { None }
}

///| Poll for the next event. Returns None if no input is available.
pub fn poll_event() -> Option[Event] {
  let first = read_byte()
  if first < 0 { return None }
  let c_opt = safe_char(first)
  if c_opt is None { return None }
  let c = c_opt.unwrap()
  parse_event(c, false)
}

///| Block until an event is available.
pub fn next_event() -> Event {
  let mut result = Event::Key({ code: KeyCode::Escape, ctrl: false, alt: false, shift: false })
  let mut done = false
  while !done {
    match poll_event() {
      Some(e) => { result = e; done = true }
      None => ()
    }
  }
  result
}

fn parse_event(c : Char, alt_held : Bool) -> Option[Event] {
  if c == '\u{1b}' {
    let next = read_byte()
    if next < 0 {
      return Some(Event::Key({ code: KeyCode::Escape, ctrl: false, alt: false, shift: false }))
    }
    let nc_opt = safe_char(next)
    if nc_opt is None { return None }
    let nc = nc_opt.unwrap()
    if nc == '[' { return parse_csi() }
    if nc == 'O' { return parse_ss3() }
    if nc == '\u{1b}' {
      return Some(Event::Key({ code: KeyCode::Escape, ctrl: false, alt: true, shift: false }))
    }
    return parse_event(nc, true)
  }

  let code = c.to_int()

  if code >= 1 && code <= 26 && c != '\t' && c != '\r' && c != '\n' {
    let ctrl_char = (code + 96).unsafe_to_char()
    return Some(Event::Key({ code: KeyCode::Char(ctrl_char), ctrl: true, alt: alt_held, shift: false }))
  }

  if code == 13 {
    Some(Event::Key({ code: KeyCode::Enter, ctrl: false, alt: alt_held, shift: false }))
  } else if code == 9 {
    Some(Event::Key({ code: KeyCode::Tab, ctrl: false, alt: alt_held, shift: false }))
  } else if code == 127 {
    Some(Event::Key({ code: KeyCode::Backspace, ctrl: false, alt: alt_held, shift: false }))
  } else if c.is_control() {
    None
  } else {
    Some(Event::Key({ code: KeyCode::Char(c), ctrl: false, alt: alt_held, shift: false }))
  }
}

fn parse_csi() -> Option[Event] {
  let next = read_byte()
  if next < 0 { return None }
  let fc_opt = safe_char(next)
  if fc_opt is None { return None }
  let fc = fc_opt.unwrap()

  if fc == '<' { return parse_sgr_mouse() }

  let params : Array[Int] = []
  let mut current_num = ""
  let mut c = fc

      while c.is_ascii_digit() || c == ';' {
        if c == ';' {
          if current_num == "" {
            params.push(1)
          } else {
            params.push(parse_int_or(current_num, 1))
          }
          current_num = ""
        } else {
          current_num = current_num + c.to_string()
        }
        let n = read_byte()
        if n < 0 { return None }
        match safe_char(n) {
          Some(ch) => c = ch
          None => return None
        }
      }

      if current_num != "" {
        params.push(parse_int_or(current_num, 1))
      }

      match c {
        'A' => Some(make_key(KeyCode::Up))
        'B' => Some(make_key(KeyCode::Down))
        'C' => Some(make_key(KeyCode::Right))
        'D' => Some(make_key(KeyCode::Left))
        'H' => Some(make_key(KeyCode::Home))
        'F' => Some(make_key(KeyCode::End))
        'Z' => Some(make_key(KeyCode::BackTab))
        '~' => {
          if params.length() > 0 {
            match params[0] {
              1 | 7 => Some(make_key(KeyCode::Home))
              3      => Some(make_key(KeyCode::Delete))
              4 | 8 => Some(make_key(KeyCode::End))
              5      => Some(make_key(KeyCode::PageUp))
              6      => Some(make_key(KeyCode::PageDown))
              11     => Some(make_key(KeyCode::F(1)))
              12     => Some(make_key(KeyCode::F(2)))
              13     => Some(make_key(KeyCode::F(3)))
              14     => Some(make_key(KeyCode::F(4)))
              15     => Some(make_key(KeyCode::F(5)))
              17     => Some(make_key(KeyCode::F(6)))
              18     => Some(make_key(KeyCode::F(7)))
              19     => Some(make_key(KeyCode::F(8)))
              20     => Some(make_key(KeyCode::F(9)))
              21     => Some(make_key(KeyCode::F(10)))
              23     => Some(make_key(KeyCode::F(11)))
              24     => Some(make_key(KeyCode::F(12)))
              _ => None
            }
          } else { None }
        }
        _ => None
      }
}

fn parse_ss3() -> Option[Event] {
  let next = read_byte()
  if next < 0 { return None }
  let c_opt = safe_char(next)
  if c_opt is None { return None }
  let c = c_opt.unwrap()
  match c {
    'P' => Some(make_key(KeyCode::F(1)))
    'Q' => Some(make_key(KeyCode::F(2)))
    'R' => Some(make_key(KeyCode::F(3)))
    'S' => Some(make_key(KeyCode::F(4)))
    _ => None
  }
}

fn parse_sgr_mouse() -> Option[Event] {
  let params : Array[Int] = []
  let mut current_num = ""
  let next = read_byte()
  if next < 0 { return None }
  let fc_opt = safe_char(next)
  if fc_opt is None { return None }
  let fc = fc_opt.unwrap()
  let mut c = fc
      while c.is_ascii_digit() || c == ';' {
        if c == ';' {
          if current_num == "" {
            params.push(1)
          } else {
            params.push(parse_int_or(current_num, 1))
          }
          current_num = ""
        } else {
          current_num = current_num + c.to_string()
        }
        let n = read_byte()
        if n < 0 { return None }
        match safe_char(n) {
          Some(ch) => c = ch
          None => return None
        }
      }
      if current_num != "" {
        params.push(parse_int_or(current_num, 1))
      }

      if params.length() < 3 { return None }

      let button_code = params[0]
      let col = params[1] - 1
      let row = params[2] - 1

      let kind = if c == 'm' { MouseEventKind::Release } else { MouseEventKind::Press }
      let btn = match button_code & 3 {
        0 => MouseButton::Left
        1 => MouseButton::Middle
        2 => MouseButton::Right
        _ => MouseButton::None_
      }

      if button_code == 64 {
        Some(Event::Mouse({ kind, x: col, y: row, button: MouseButton::ScrollUp }))
      } else if button_code == 65 {
        Some(Event::Mouse({ kind, x: col, y: row, button: MouseButton::ScrollDown }))
      } else if (button_code & 32) != 0 {
        Some(Event::Mouse({ kind: MouseEventKind::Motion, x: col, y: row, button: btn }))
      } else {
        Some(Event::Mouse({ kind, x: col, y: row, button: btn }))
      }
}

fn make_key(code : KeyCode) -> Event {
  Event::Key({ code, ctrl: false, alt: false, shift: false })
}

fn parse_int_or(s : String, default : Int) -> Int {
  let chars = s.to_array()
  let mut result = 0
  for i = 0; i < chars.length(); i = i + 1 {
    let ch = chars[i]
    if ch.is_ascii_digit() {
      result = result * 10 + (ch.to_int() - 48)
    }
  }
  if result == 0 && s != "0" { default } else { result }
}
