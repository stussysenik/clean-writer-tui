///| Terminal I/O primitives for raw mode, reading input, and writing output.

///| Types for keyboard events
pub(all) enum KeyCode {
  Char(Char)
  Enter
  Tab
  Backspace
  Delete
  Escape
  Up
  Down
  Left
  Right
  Home
  End
  PageUp
  PageDown
  F(Int)
  BackTab
} derive(Eq)

pub(all) struct KeyEvent {
  code : KeyCode
  ctrl : Bool
  alt : Bool
  shift : Bool
} derive(Eq)

pub(all) enum MouseButton {
  Left
  Middle
  Right
  None_
  ScrollUp
  ScrollDown
} derive(Eq)

pub(all) enum MouseEventKind {
  Press
  Release
  Drag
  Motion
} derive(Eq)

pub(all) struct MouseEvent {
  kind : MouseEventKind
  x : Int
  y : Int
  button : MouseButton
} derive(Eq)

pub(all) enum Event {
  Key(KeyEvent)
  Mouse(MouseEvent)
  Resize(Int, Int)
} derive(Eq)

// --- C FFI declarations ---

extern "C" fn moonbit_terminal_enable_raw_mode() -> Int = "moonbit_terminal_enable_raw_mode"
extern "C" fn moonbit_terminal_disable_raw_mode() -> Unit = "moonbit_terminal_disable_raw_mode"
extern "C" fn moonbit_terminal_read_byte() -> Int = "moonbit_terminal_read_byte"
#borrow(_bytes)
extern "C" fn moonbit_terminal_write_bytes(_bytes : Bytes) -> Unit = "moonbit_terminal_write_bytes"
extern "C" fn moonbit_terminal_flush() -> Unit = "moonbit_terminal_flush"
extern "C" fn moonbit_terminal_get_size() -> Int = "moonbit_terminal_get_size"

// --- Public API ---

///| Enable raw terminal mode.
pub fn enable_raw_mode() -> Result[Unit, Int] {
  let result = moonbit_terminal_enable_raw_mode()
  if result == 0 { Ok(()) } else { Err(result) }
}

///| Restore the original terminal settings.
pub fn disable_raw_mode() -> Unit {
  moonbit_terminal_disable_raw_mode()
}

///| Read a single byte from stdin. Returns -1 if no byte available.
fn read_byte() -> Int {
  moonbit_terminal_read_byte()
}

///| Write a string to stdout.
pub fn write(s : String) -> Unit {
  let bytes = @utf8.encode(s)
  moonbit_terminal_write_bytes(bytes)
}

///| Flush stdout.
pub fn flush() -> Unit {
  moonbit_terminal_flush()
}

///| Get the current terminal size as (columns, rows).
pub fn terminal_size() -> (Int, Int) {
  let packed = moonbit_terminal_get_size()
  let cols = packed >> 16
  let rows = packed & 0xFFFF
  (cols, rows)
}

///| Clear the screen and move cursor to home.
pub fn clear_screen() -> Unit {
  write("\u{1b}[2J\u{1b}[H")
}

///| Hide the cursor.
pub fn cursor_hide() -> Unit {
  write("\u{1b}[?25l")
}

///| Show the cursor.
pub fn cursor_show() -> Unit {
  write("\u{1b}[?25h")
}

///| Move cursor to (row, col), 0-indexed.
pub fn cursor_goto(row : Int, col : Int) -> Unit {
  write("\u{1b}[" + (row + 1).to_string() + ";" + (col + 1).to_string() + "H")
}

///| Enable mouse tracking (SGR extended mode).
pub fn enable_mouse() -> Unit {
  write("\u{1b}[?1000h\u{1b}[?1002h\u{1b}[?1015h\u{1b}[?1006h")
}

///| Disable mouse tracking.
pub fn disable_mouse() -> Unit {
  write("\u{1b}[?1000l\u{1b}[?1002l\u{1b}[?1015l\u{1b}[?1006l")
}
