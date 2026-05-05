# Clean Writer TUI — Architecture

## Overview

Five independently publishable MoonBit modules in a workspace.
Each module fills a real gap in the MoonBit ecosystem.

```
clean-writer-tui/
├── moon.work
│
├── terminal/          senik/moon-terminal     ~300 LOC   C FFI to termios/ioctl
├── buffer/            senik/moon-buffer       ~200 LOC   Gap buffer + constraints
├── syntax/            senik/moon-syntax       ~400 LOC   Markdown tokenizer → styled spans
├── tui/               senik/moon-tui          ~500 LOC   Event loop + viewport + widgets
└── app/               senik/clean-writer-tui  ~800 LOC   The typewriter application
```

## Dependency graph

```
 app ────────────────► tui ────────► terminal
  │                     │
  ├─► syntax ──────────►│
  │   (parse_markdown)  │
  │                     │
  └─► buffer            │
      (gap_buffer)      │
                        │
              syntax ───┘
              (Style type for spans)
```

## Crate designs

### 1. moon-terminal — Terminal I/O

**Purpose:** Raw mode, keyboard/mouse/resize events, ANSI rendering.

**C FFI stubs:** `termios.h`, `sys/ioctl.h`, `unistd.h`, `signal.h`

**Public API:**

```
enable_raw_mode() -> Result[Unit, Error]
disable_raw_mode() -> Unit
terminal_size() -> (Int, Int)
poll_event(timeout_ms: Int) -> Option[Event]
next_event() -> Event

// Rendering (writes to stdout)
write(s: String) -> Unit
double_buffer_write(f: () -> String) -> Unit  // clear + write
clear_screen() -> Unit
flush() -> Unit

// Cursor
cursor_hide() -> Unit
cursor_show() -> Unit

// ANSI style helpers
style_from(styles: Array[StyleBit]) -> String  // e.g. "\x1b[1;9;31m"
reset_style() -> String                        // "\x1b[0m"
```

**Types:**

```
enum Event {
  Key(KeyEvent)
  Mouse(MouseEvent)
  Resize(Int, Int)  // cols, rows
}

struct KeyEvent {
  code: KeyCode
  ctrl: Bool
  alt: Bool
  shift: Bool
}

enum KeyCode {
  Char(Char)
  Backspace; Delete; Enter; Tab; Escape
  Up; Down; Left; Right
  Home; End; PageUp; PageDown
  F(Int)  // F1-F12
}

enum MouseEvent {
  Press(Int, Int, Button)     // x, y, button
  Release(Int, Int, Button)
  Drag(Int, Int, Button)
  ScrollUp(Int, Int)          // x, y
  ScrollDown(Int, Int)
}

enum Button { Left; Middle; Right }

enum StyleBit {
  Bold; Italic; Underline; Strikethrough; Dim
  Fg(Int)  // 0-255 color index
  Bg(Int)
}
```

### 2. moon-buffer — Text Buffer

**Purpose:** Gap buffer with configurable constraints. No I/O — pure data structure.

**Public API:**

```
enum Constraint {
  ForwardOnly  // backspace/delete blocked, insert only at end
  FullEdit     // unrestricted
}

struct Buffer {
  mut gap_start: Int
  mut gap_end: Int
  mut text: Array[Char]
  mut constraint: Constraint
  mut selection: Option[Selection]
  mut cursor: Int  // logical position (pre-gap)
}

struct Selection { start: Int; end: Int }

// Construction
Buffer::new(text: String, constraint: Constraint) -> Buffer

// Writing (respects constraint)
insert(c: Char) -> Result[Unit, String]
insert_string(s: String) -> Result[Unit, String]
delete_backward() -> Result[Unit, String]
delete_forward() -> Result[Unit, String]
insert_newline() -> Result[Unit, String]

// Navigation
move_left() -> Unit
move_right() -> Unit
move_up() -> Unit
move_down() -> Unit
move_to(pos: Int) -> Unit
move_to_start() -> Unit
move_to_end() -> Unit
move_to_line_start() -> Unit
move_to_line_end() -> Unit
word_left() -> Unit
word_right() -> Unit

// Selection
select(start: Int, end: Int) -> Unit
select_word_at_cursor() -> Unit
select_line_at_cursor() -> Unit
clear_selection() -> Unit
selection_text() -> Option[String]

// Selection wrapping (for strikethrough, bold, etc.)
wrap_selection(prefix: String, suffix: String) -> Result[Unit, String]

// Clean (remove all strikethrough blocks)
clean_strikethrough() -> Int  // returns count of removed blocks

// Query
full_text() -> String          // closes gap, returns complete text
cursor_pos() -> Int            // logical position
cursor_line() -> Int           // current line number
cursor_col() -> Int            // current column
line_count() -> Int
word_count() -> Int
char_count() -> Int

// Viewport (which line to start rendering from)
viewport_line(viewport_height: Int) -> Int
```

**Gap buffer internals:**

```
Initial:  "Hello World"
Gap at end of insert:  "Hello W[   GAP    ]orld"
```

The gap slides to the cursor position. For ForwardOnly, the gap stays at the end after navigation but resets on each insertion. The `full_text()` method closes the gap (moves text after gap to before gap) and returns the complete string.

### 3. moon-syntax — Markdown Syntax Highlighting

**Purpose:** Tokenize Markdown text into styled spans for ANSI rendering.

No external dependencies. Pure moonbitlang/core only.

**Public API:**

```
struct Style {
  fg_color: Option[Int]    // 0-255 ANSI color
  bg_color: Option[Int]
  bold: Bool
  italic: Bool
  strikethrough: Bool
  dim: Bool
}

struct Span {
  text: String
  style: Style
}

struct Theme {
  heading: Style
  heading2: Style
  bold: Style
  italic: Style
  strikethrough: Style
  inline_code: Style
  code_block: Style
  link: Style
  link_url: Style
  list_marker: Style
  checkbox_checked: Style
  checkbox_unchecked: Style
  plain: Style
}

// Pre-built themes
fn default_theme() -> Theme
fn terminal_theme() -> Theme     // green-on-black
fn paper_theme() -> Theme        // warm paper-like
fn midnight_theme() -> Theme     // dark blue

// Main API
fn parse_markdown(text: String, theme: Theme) -> Array[Span]

// For preview mode: strip markdown syntax, return plain text
fn strip_markdown(text: String) -> String

// Internal tokenizer (exposed for reuse)
enum Token {
  Heading(Int, String)           // level 1-4, text
  Bold(String)
  Italic(String)
  Strikethrough(String)
  InlineCode(String)
  CodeBlock(String, Language)    // content, optional language
  Link(String, String)           // text, url
  HorizontalRule
  ListItem(Int, Bool, String)    // indent, checked?, text
  Blockquote(String)
  Plain(String)
}

fn tokenize(text: String) -> Array[Token]
```

**Syntax detection (by priority):**

1. `#` headings (H1-H4 at line start)
2. `~~strikethrough~~` (core feature)
3. `**bold**` and `__bold__`
4. `*italic*` and `_italic_`
5. `` `inline code` ``
6. ` ```code blocks``` `
7. `[link](url)`
8. `- [ ]` and `- [x]` checkboxes
9. `- `, `* `, `1. ` list markers
10. `>` blockquotes
11. `---` horizontal rules

All regex-based, compiled once at module init.

### 4. moon-tui — TUI Framework

**Purpose:** Event loop, double-buffer rendering, viewport management, widget composition.

**Public API:**

```
struct App {
  state: State
  on_event: (State, Event) -> State
  render: (State) -> String   // returns full ANSI screen
}

fn App::run(self) -> Unit     // blocking event loop
fn App::quit() -> Unit

// Utility: build ANSI screen from styled spans
fn screen_from_spans(
  spans: Array[Span],
  viewport_start: Int,
  width: Int,
  height: Int
) -> String

// Utility: status bar builder
fn status_bar(
  left: String,
  center: String,
  right: String,
  width: Int,
  style: Style
) -> String

// Utility: centered dialog
fn dialog(
  message: String,
  actions: Array[(String, Char)],   // (label, hotkey)
  width: Int,
  height: Int
) -> String
```

**Event loop design:**

```
loop:
  event = terminal::next_event()
  if event is Resize -> re-render
  if event is Key(Quit) -> break
  state = on_event(state, event)
  output = render(state)
  terminal::clear_screen()
  terminal::write(output)
  terminal::flush()
```

### 5. clean-writer-tui — The Application

**State machine:**

```
enum Mode {
  Write     // forward-only typing
  Edit      // unrestricted editing
  Preview   // read-only rendered view
  Clean     // confirmation dialog
}

struct AppState {
  buffer: Buffer              // moon-buffer
  mode: Mode
  filename: Option[String]
  theme: Theme                // moon-syntax Theme
  syntax_spans: Array[Span]   // cached, recomputed on content change
  viewport_row: Int           // scroll position
  dirty: Bool                 // unsaved changes
  message: Option[String]     // transient status message
  term_w: Int
  term_h: Int
}
```

**Key bindings (mode-independent unless noted):**

| Key | Action |
|-----|--------|
| `Ctrl+Q` | Quit (prompt if dirty) |
| `Ctrl+S` | Save file |
| `Ctrl+O` | Open file |
| `Ctrl+W` | Switch to Write mode |
| `Ctrl+E` | Switch to Edit mode |
| `Ctrl+P` | Switch to Preview mode |
| `Ctrl+Shift+X` | Wrap selection in `~~...~~` (strikethrough) |
| `Ctrl+Shift+C` | Clean all strikethrough blocks (confirmation dialog) |
| `Escape` | Clear selection, dismiss dialog |

**Write mode specifics:**
- Cursor can navigate anywhere (arrows, mouse click)
- Typing inserts at cursor, but backspace/delete are blocked
- Selection + `Ctrl+Shift+X` wraps in `~~...~~`

**Preview mode specifics:**
- Read-only scroll
- Markdown rendered as ANSI-styled text (headings bold, etc.)
- `j`/`k` or arrows to scroll
- `Ctrl+P` or `Ctrl+W` to exit

**Rendering layout:**

```
┌──────────────────────────────────────────────────┐
│                                                  │
│  The cat ~~sat~~ purred on the mat.              │
│                                                  │
│  It was a dark and stormy night.                 │
│  █                                                │
│                                                  │
├──────────────────────────────────────────────────┤
│ WRITE │  myfile.md  │  342 words  │  [MODIFIED]  │
└──────────────────────────────────────────────────┘
```

**Status bar:**
- Left: Current mode indicator (color-coded: WRITE=green, EDIT=yellow, PREVIEW=blue)
- Center left: Filename
- Center right: Word count
- Right: Dirty indicator

## Data flow

```
Terminal Input (key/mouse/resize)
  │
  ▼
App::on_event(state, event) → new_state
  │
  ├──► Buffer::insert(), move_left(), etc.
  │      │
  │      ▼
  ├──► Syntax::parse_markdown(buffer.full_text(), theme) → spans
  │
  ▼
App::render(state)
  │
  ├──► TUI::screen_from_spans(spans, viewport, width, height - 1) → editor area
  ├──► TUI::status_bar(left, center, right, width, style) → status bar
  │
  ▼
Terminal::write(combined_output)
```

## Theme presets (v1)

| Name | Background | Text | Accent | Strikethrough |
|------|-----------|------|--------|---------------|
| Terminal | #000000 | #00FF00 | #FFFFFF | #555555 |
| Paper | ANSI white | ANSI black | #0000FF | #888888 |
| Midnight | #000010 | #CCCCDD | #FFDD00 | #555566 |

## MVP scope

- [x] Architecture design
- [ ] terminal crate
- [ ] buffer crate
- [ ] syntax crate
- [ ] tui crate
- [ ] app: write/edit/preview modes
- [ ] app: strikethrough + clean
- [ ] app: status bar with mouse
- [ ] app: file open/save
- [ ] app: 3 themes
- [ ] app: syntax highlighting
- [ ] app: preview mode

## Post-MVP

- [ ] Word-list semantic dimming (articles, prepositions, conjunctions)
- [ ] Session statistics (word count over time, time spent)
- [ ] More themes
- [ ] Config file (~/.cleanwriterrc)
- [ ] Song mode (rhyme detection)
- [ ] Code mode (fenced blocks)

## Constraints

- **Minimal dependencies:** moonbitlang/core only for the libraries. No third-party deps.
- **Native target only:** No WASM/JS. Single binary.
- **MoonBit pre-1.0:** Track breaking changes. Pin toolchain version in README.
- **Forward-only is not a suggestio;** it's a constraint enforced at the buffer layer.
