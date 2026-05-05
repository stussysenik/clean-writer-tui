///| Main entry point for clean-writer-tui.

///| Application entry.
fn main {
  // Enable raw terminal mode
  match @term.enable_raw_mode() {
    Err(_) => {
      @term.write("Failed to enable raw mode\n")
      return
    }
    _ => ()
  }

  // Get terminal size
  let (cols, rows) = @term.terminal_size()

  // Hide cursor, enable mouse
  @term.cursor_hide()
  @term.enable_mouse()

  // Create initial buffer (empty, forward-only)
  let buffer = @buf.Buffer::empty(@buf.Constraint::ForwardOnly)

  // Set up initial state
  let theme = @stx.default_theme()
  let state = init_state(buffer, None, theme, cols, rows)

  // Event loop
  let mut current_state = state
  let mut current_buffer = buffer

  while current_state.running {
    // Render
    @term.clear_screen()
    let output = render(current_state, current_buffer)
    @term.write(output)
    @term.flush()

    // Handle event
    let event = @term.next_event()
    let (new_state, new_buffer) = handle_event(current_state, current_buffer, event)
    current_state = new_state
    current_buffer = new_buffer
  }

  // Cleanup
  @term.cursor_show()
  @term.disable_mouse()
  @term.clear_screen()
  @term.disable_raw_mode()
  @term.cursor_goto(0, 0)
  @term.write("Clean Writer closed. Goodbye.\n")
  @term.flush()
}
