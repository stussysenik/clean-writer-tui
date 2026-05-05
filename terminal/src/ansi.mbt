///| ANSI escape code helpers for text styling.

///| The standard 16 terminal colors.
pub let ansi_black : Int = 0
pub let ansi_red : Int = 1
pub let ansi_green : Int = 2
pub let ansi_yellow : Int = 3
pub let ansi_blue : Int = 4
pub let ansi_magenta : Int = 5
pub let ansi_cyan : Int = 6
pub let ansi_white : Int = 7
pub let ansi_bright_black : Int = 8
pub let ansi_bright_red : Int = 9
pub let ansi_bright_green : Int = 10
pub let ansi_bright_yellow : Int = 11
pub let ansi_bright_blue : Int = 12
pub let ansi_bright_magenta : Int = 13
pub let ansi_bright_cyan : Int = 14
pub let ansi_bright_white : Int = 15

///| Build an ANSI SGR escape sequence from style bits.
pub fn style_escape(bold : Bool, dim : Bool, italic : Bool, underline : Bool, strikethrough : Bool, fg : Int?, bg : Int?) -> String {
  let mut result = "\u{1b}["
  let mut need_sep = false

  if bold {
    result = result + "1"
    need_sep = true
  }
  if dim {
    if need_sep { result = result + ";" }
    result = result + "2"
    need_sep = true
  }
  if italic {
    if need_sep { result = result + ";" }
    result = result + "3"
    need_sep = true
  }
  if underline {
    if need_sep { result = result + ";" }
    result = result + "4"
    need_sep = true
  }
  if strikethrough {
    if need_sep { result = result + ";" }
    result = result + "9"
    need_sep = true
  }
  match fg {
    Some(c) => {
      if need_sep { result = result + ";" }
      result = result + "38;5;" + c.to_string()
      need_sep = true
    }
    None => ()
  }
  match bg {
    Some(c) => {
      if need_sep { result = result + ";" }
      result = result + "48;5;" + c.to_string()
      need_sep = true
    }
    None => ()
  }

  if need_sep { result + "m" } else { "" }
}

///| ANSI reset sequence.
pub fn reset() -> String { "\u{1b}[0m" }
