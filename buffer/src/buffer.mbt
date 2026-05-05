///| Text buffer implementation with configurable constraints.

///| Create a new buffer with the given text and constraint.
pub fn Buffer::new(text : String, constraint : Constraint) -> Buffer {
  let chars = text.to_array()
  let len = chars.length()
  {
    chars,
    cursor: len,
    constraint,
    selection: None,
    dirty: false,
  }
}

///| Create an empty buffer.
pub fn Buffer::empty(constraint : Constraint) -> Buffer {
  Buffer::new("", constraint)
}

// --- Writing ---

///| Insert a character at the cursor position.
pub fn Buffer::insert_char(self : Buffer, c : Char) -> Unit {
  let idx = self.cursor
  if idx == self.chars.length() {
    self.chars.push(c)
  } else {
    self.chars.insert(idx, c)
  }
  self.cursor = self.cursor + 1
  self.selection = None
  self.dirty = true
}

///| Insert a string at the cursor position.
pub fn Buffer::insert_string(self : Buffer, s : String) -> Unit {
  let chars = s.to_array()
  for i = 0; i < chars.length(); i = i + 1 {
    self.insert_char(chars[i])
  }
}

///| Insert a newline at the cursor position.
pub fn Buffer::insert_newline(self : Buffer) -> Unit {
  self.insert_char('\n')
}

///| Delete the character before the cursor (backspace).
///| Blocked in ForwardOnly mode.
pub fn Buffer::delete_backward(self : Buffer) -> Result[Unit, String] {
  match self.constraint {
    ForwardOnly => Err("Backspace is disabled in forward-only mode")
    FullEdit => {
      if self.cursor > 0 {
        ignore(self.chars.remove(self.cursor - 1))
        self.cursor = self.cursor - 1
        self.dirty = true
      }
      self.selection = None
      Ok(())
    }
  }
}

///| Delete the character at the cursor (delete key).
///| Blocked in ForwardOnly mode.
pub fn Buffer::delete_forward(self : Buffer) -> Result[Unit, String] {
  match self.constraint {
    ForwardOnly => Err("Delete is disabled in forward-only mode")
    FullEdit => {
      if self.cursor < self.chars.length() {
        ignore(self.chars.remove(self.cursor))
        self.dirty = true
      }
      self.selection = None
      Ok(())
    }
  }
}

// --- Navigation ---

///| Move cursor left by one character.
pub fn Buffer::move_left(self : Buffer) -> Unit {
  if self.cursor > 0 {
    self.cursor = self.cursor - 1
  }
}

///| Move cursor right by one character.
pub fn Buffer::move_right(self : Buffer) -> Unit {
  if self.cursor < self.chars.length() {
    self.cursor = self.cursor + 1
  }
}

///| Move cursor up by one line.
pub fn Buffer::move_up(self : Buffer) -> Unit {
  let current_line = self.cursor_line()
  if current_line > 1 {
    let target_line = current_line - 1
    let line_start = self.line_start(target_line)
    let line_end = self.line_end(target_line)
    let line_len = line_end - line_start
    let current_col = self.cursor - self.line_start(current_line)
    let new_col = if current_col > line_len { line_len } else { current_col }
    self.cursor = line_start + new_col
  }
}

///| Move cursor down by one line.
pub fn Buffer::move_down(self : Buffer) -> Unit {
  let current_line = self.cursor_line()
  let total_lines = self.line_count()
  if current_line < total_lines {
    let target_line = current_line + 1
    let line_start = self.line_start(target_line)
    let line_end = self.line_end(target_line)
    let line_len = line_end - line_start
    let current_col = self.cursor - self.line_start(current_line)
    let new_col = if current_col > line_len { line_len } else { current_col }
    self.cursor = line_start + new_col
  }
}

///| Move cursor to the start of the current line.
pub fn Buffer::move_line_start(self : Buffer) -> Unit {
  let line = self.cursor_line()
  self.cursor = self.line_start(line)
}

///| Move cursor to the end of the current line.
pub fn Buffer::move_line_end(self : Buffer) -> Unit {
  let line = self.cursor_line()
  self.cursor = self.line_end(line)
}

///| Move cursor to the start of the text.
pub fn Buffer::move_start(self : Buffer) -> Unit {
  self.cursor = 0
}

///| Move cursor to the end of the text.
pub fn Buffer::move_end(self : Buffer) -> Unit {
  self.cursor = self.chars.length()
}

///| Move cursor to a specific character offset.
pub fn Buffer::move_to(self : Buffer, pos : Int) -> Unit {
  let max = self.chars.length()
  if pos < 0 { self.cursor = 0 }
  else if pos > max { self.cursor = max }
  else { self.cursor = pos }
}

///| Move cursor left by one word boundary.
pub fn Buffer::word_left(self : Buffer) -> Unit {
  while self.cursor > 0 && self.chars[self.cursor - 1] == ' ' {
    self.cursor = self.cursor - 1
  }
  while self.cursor > 0 && self.chars[self.cursor - 1] != ' ' {
    self.cursor = self.cursor - 1
  }
}

///| Move cursor right by one word boundary.
pub fn Buffer::word_right(self : Buffer) -> Unit {
  let len = self.chars.length()
  while self.cursor < len && self.chars[self.cursor] != ' ' {
    self.cursor = self.cursor + 1
  }
  while self.cursor < len && self.chars[self.cursor] == ' ' {
    self.cursor = self.cursor + 1
  }
}

// --- Line tracking ---

fn Buffer::line_start(self : Buffer, line : Int) -> Int {
  let mut pos = 0
  let mut current = 1
  while current < line && pos < self.chars.length() {
    if self.chars[pos] == '\n' {
      current = current + 1
    }
    pos = pos + 1
  }
  pos
}

fn Buffer::line_end(self : Buffer, line : Int) -> Int {
  let mut pos = self.line_start(line)
  while pos < self.chars.length() && self.chars[pos] != '\n' {
    pos = pos + 1
  }
  pos
}

///| Get the current cursor line number (1-indexed).
pub fn Buffer::cursor_line(self : Buffer) -> Int {
  let mut line = 1
  for i = 0; i < self.cursor; i = i + 1 {
    if self.chars[i] == '\n' { line = line + 1 }
  }
  line
}

///| Get the current cursor column (1-indexed).
pub fn Buffer::cursor_col(self : Buffer) -> Int {
  let line = self.cursor_line()
  let line_start = self.line_start(line)
  self.cursor - line_start + 1
}

///| Get the total line count.
pub fn Buffer::line_count(self : Buffer) -> Int {
  let mut count = 1
  for i = 0; i < self.chars.length(); i = i + 1 {
    if self.chars[i] == '\n' { count = count + 1 }
  }
  count
}

///| Return the text content of the current line.
pub fn Buffer::current_line_text(self : Buffer) -> String {
  let line = self.cursor_line()
  let start = self.line_start(line)
  let end = self.line_end(line)
  chars_to_string(self.chars, start, end)
}

// --- Selection ---

///| Begin a selection at the current cursor position.
pub fn Buffer::select_begin(self : Buffer) -> Unit {
  self.selection = Some({ start: self.cursor, end: self.cursor })
}

///| Extend selection to the current cursor position.
pub fn Buffer::select_extend(self : Buffer) -> Unit {
  match self.selection {
    Some(sel) => self.selection = Some({ start: sel.start, end: self.cursor })
    None => self.selection = Some({ start: self.cursor, end: self.cursor })
  }
}

///| Clear the current selection.
pub fn Buffer::clear_selection(self : Buffer) -> Unit {
  self.selection = None
}

///| Get the currently selected text, if any.
pub fn Buffer::selected_text(self : Buffer) -> Option[String] {
  match self.selection {
    Some(sel) => {
      let start = if sel.start < sel.end { sel.start } else { sel.end }
      let end = if sel.start < sel.end { sel.end } else { sel.start }
      if start == end { None } else {
        Some(chars_to_string(self.chars, start, end))
      }
    }
    None => None
  }
}

///| Has an active selection?
pub fn Buffer::has_selection(self : Buffer) -> Bool {
  match self.selection {
    Some(sel) => sel.start != sel.end
    None => false
  }
}

///| Wrap the current selection in the given prefix and suffix strings.
///| Used for applying markdown formatting (e.g., "~~...~~" for strikethrough).
pub fn Buffer::wrap_selection(self : Buffer, prefix : String, suffix : String) -> Result[Unit, String] {
  match self.selection {
    Some(sel) => {
      let start = if sel.start < sel.end { sel.start } else { sel.end }
      let end = if sel.start < sel.end { sel.end } else { sel.start }
      if start == end { return Err("No text selected") }

      let selected = chars_to_string(self.chars, start, end)
      let before = chars_to_string(self.chars, 0, start)
      let after = chars_to_string(self.chars, end, self.chars.length())
      let new_text = before + prefix + selected + suffix + after
      self.chars = new_text.to_array()
      self.cursor = end + prefix.length() + suffix.length()
      self.selection = None
      self.dirty = true
      Ok(())
    }
    None => Err("No text selected")
  }
}

///| Remove all strikethrough markup (~~...~~) from the text.
///| This is the "magic clean" — leaves clean prose.
///| Returns the number of strikethrough blocks removed.
pub fn Buffer::clean_strikethrough(self : Buffer) -> Int {
  let result : Array[Char] = []
  let len = self.chars.length()
  let mut i = 0
  let mut count = 0

  while i < len {
    if i + 1 < len && self.chars[i] == '~' && self.chars[i + 1] == '~' {
      let start = i + 2
      let mut end = -1
      let mut j = start
      while j + 1 < len {
        if self.chars[j] == '~' && self.chars[j + 1] == '~' {
          end = j
          break
        }
        j = j + 1
      }
      if end > 0 {
        for k = start; k < end; k = k + 1 {
          result.push(self.chars[k])
        }
        i = end + 2
        count = count + 1
      } else {
        result.push('~')
        result.push('~')
        i = i + 2
      }
    } else {
      result.push(self.chars[i])
      i = i + 1
    }
  }

  self.chars = result
  if self.cursor > self.chars.length() {
    self.cursor = self.chars.length()
  }
  self.dirty = true
  count
}

// --- Query ---

///| Get the full text content as a String.
pub fn Buffer::full_text(self : Buffer) -> String {
  String::from_array(self.chars[:])
}

///| Get the current cursor position (character offset).
pub fn Buffer::cursor_pos(self : Buffer) -> Int {
  self.cursor
}

///| Get the word count.
pub fn Buffer::word_count(self : Buffer) -> Int {
  let mut count = 0
  let mut in_word = false
  for i = 0; i < self.chars.length(); i = i + 1 {
    let c = self.chars[i]
    if c == ' ' || c == '\n' || c == '\t' {
      in_word = false
    } else if !in_word {
      count = count + 1
      in_word = true
    }
  }
  count
}

///| Get the character count.
pub fn Buffer::char_count(self : Buffer) -> Int {
  self.chars.length()
}

///| Is the buffer dirty (unsaved changes)?
pub fn Buffer::is_dirty(self : Buffer) -> Bool {
  self.dirty
}

///| Mark the buffer as clean (saved).
pub fn Buffer::mark_clean(self : Buffer) -> Unit {
  self.dirty = false
}

///| Which line should the viewport start at to keep the cursor visible?
pub fn Buffer::viewport_line(self : Buffer, viewport_height : Int) -> Int {
  let cursor_line = self.cursor_line()
  let half = viewport_height / 2
  let total_lines = self.line_count()

  if total_lines <= viewport_height {
    0
  } else if cursor_line <= half + 1 {
    0
  } else if cursor_line >= total_lines - half {
    total_lines - viewport_height
  } else {
    cursor_line - half - 1
  }
}

///| Set the constraint mode.
pub fn Buffer::set_constraint(self : Buffer, c : Constraint) -> Unit {
  self.constraint = c
}

///| Get the current constraint mode.
pub fn Buffer::constraint_mode(self : Buffer) -> Constraint {
  self.constraint
}

// --- Helpers ---

fn chars_to_string(chars : Array[Char], start : Int, end : Int) -> String {
  let mut s = ""
  for i = start; i < end; i = i + 1 {
    s = s + chars[i].to_string()
  }
  s
}
