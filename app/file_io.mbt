///| File I/O operations (save only for MVP — write via terminal).

///| Output content to stdout for copy-paste or redirection.
pub fn output_content(content : String) -> Unit {
  @term.write(content)
  @term.write("\n")
}
