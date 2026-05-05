///| Syntax highlighting types.

///| A styled text span.
pub(all) struct Span {
  text : String
  fg : Int
  bg : Int
  bold : Bool
  italic : Bool
  strikethrough : Bool
  dim : Bool
}

///| A theme maps token types to styles.
pub(all) struct Theme {
  heading1_fg : Int
  heading2_fg : Int
  heading3_fg : Int
  heading4_fg : Int
  bold_fg : Int
  italic_fg : Int
  strikethrough_fg : Int
  code_fg : Int
  code_bg : Int
  link_fg : Int
  link_url_fg : Int
  list_marker_fg : Int
  checkbox_checked_fg : Int
  checkbox_unchecked_fg : Int
  blockquote_fg : Int
  hr_fg : Int
  plain_fg : Int
  plain_bg : Int
}

///| Pre-built terminal theme (green on black).
pub fn terminal_theme() -> Theme {
  {
    heading1_fg: 10,   heading2_fg: 10,  heading3_fg: 10, heading4_fg: 10,
    bold_fg: 15,        italic_fg: 7,     strikethrough_fg: 8,
    code_fg: 3,         code_bg: 0,
    link_fg: 4,         link_url_fg: 6,
    list_marker_fg: 8,  checkbox_checked_fg: 2, checkbox_unchecked_fg: 8,
    blockquote_fg: 8,   hr_fg: 8,
    plain_fg: 7,        plain_bg: 0,
  }
}

///| Paper theme (warm colors).
pub fn paper_theme() -> Theme {
  {
    heading1_fg: 3,    heading2_fg: 3,   heading3_fg: 3, heading4_fg: 3,
    bold_fg: 0,         italic_fg: 8,     strikethrough_fg: 8,
    code_fg: 1,         code_bg: 15,
    link_fg: 4,         link_url_fg: 6,
    list_marker_fg: 8,  checkbox_checked_fg: 2, checkbox_unchecked_fg: 8,
    blockquote_fg: 8,   hr_fg: 8,
    plain_fg: 0,        plain_bg: 15,
  }
}

///| Midnight theme (dark blue).
pub fn midnight_theme() -> Theme {
  {
    heading1_fg: 11,   heading2_fg: 11,  heading3_fg: 11, heading4_fg: 11,
    bold_fg: 15,        italic_fg: 7,     strikethrough_fg: 8,
    code_fg: 3,         code_bg: 0,
    link_fg: 12,        link_url_fg: 6,
    list_marker_fg: 8,  checkbox_checked_fg: 2, checkbox_unchecked_fg: 8,
    blockquote_fg: 8,   hr_fg: 8,
    plain_fg: 7,        plain_bg: 0,
  }
}

///| Default theme.
pub fn default_theme() -> Theme {
  terminal_theme()
}

// Token types for internal use
priv enum Token {
  Heading(Int, Array[InlineToken])
  ListItem(Int, Bool, Array[InlineToken])  // indent, checked?, content
  Blockquote(Array[InlineToken])
  HorizontalRule
  CodeBlock(String, String)  // language, content
  Paragraph(Array[InlineToken])
}

priv enum InlineToken {
  Text(String)
  Bold(String)
  Italic(String)
  Strikethrough(String)
  Code(String)
  Link(String, String)  // text, url
}
