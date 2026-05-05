///| Markdown tokenizer. Converts markdown text into a flat array of styled spans.

// --- String helpers (not available in stdlib) ---

fn has_prefix(s : String, prefix : String) -> Bool {
  let a = s.to_array()
  let b = prefix.to_array()
  if a.length() < b.length() { return false }
  for i = 0; i < b.length(); i = i + 1 {
    if a[i] != b[i] { return false }
  }
  true
}

fn trim(s : String) -> String {
  let chars = s.to_array()
  let mut start = 0
  let mut end = chars.length()
  while start < end && chars[start].is_whitespace() { start = start + 1 }
  while end > start && chars[end - 1].is_whitespace() { end = end - 1 }
  chars_to_string(chars, start, end)
}

fn slice(s : String, start : Int, end : Int) -> String {
  s[start:end].to_owned()
}

fn chars_to_string(chars : Array[Char], start : Int, end : Int) -> String {
  let mut s = ""
  for i = start; i < end; i = i + 1 {
    s = s + chars[i].to_string()
  }
  s
}

// --- Public API ---

///| Parse markdown text into styled spans for rendering.
pub fn parse(text : String, theme : Theme) -> Array[Span] {
  let tokens = tokenize(text)
  tokens_to_spans(tokens, theme)
}

///| Strip markdown formatting, returning plain text.
pub fn strip_markdown(text : String) -> String {
  let tokens = tokenize(text)
  tokens_to_plain(tokens)
}

// --- Tokenizer ---

fn tokenize(text : String) -> Array[Token] {
  let lines = split_lines(text)
  let tokens : Array[Token] = []
  let mut in_code_block = false
  let mut code_lang = ""
  let mut code_content = ""
  let mut i = 0

  while i < lines.length() {
    let line = lines[i]
    let trimmed = trim(line)

    if !in_code_block && has_prefix(trimmed, "```") {
      in_code_block = true
      code_lang = trim(slice(trimmed, 3, trimmed.to_array().length()))
      code_content = ""
      i = i + 1
    } else if in_code_block && has_prefix(trimmed, "```") {
      tokens.push(Token::CodeBlock(code_lang, code_content))
      in_code_block = false
      code_lang = ""
      code_content = ""
      i = i + 1
    } else if in_code_block {
      if code_content != "" { code_content = code_content + "\n" }
      code_content = code_content + line
      i = i + 1
    } else if trimmed == "---" || trimmed == "***" || trimmed == "___" {
      tokens.push(Token::HorizontalRule)
      i = i + 1
    } else if has_prefix(trimmed, "#") && !is_heading_line(trimmed) {
      tokens.push(Token::Paragraph(parse_inline(line)))
      i = i + 1
    } else if has_prefix(trimmed, "#### ") {
      tokens.push(Token::Heading(4, parse_inline(slice(trimmed, 5, trimmed.to_array().length()))))
      i = i + 1
    } else if has_prefix(trimmed, "### ") {
      tokens.push(Token::Heading(3, parse_inline(slice(trimmed, 4, trimmed.to_array().length()))))
      i = i + 1
    } else if has_prefix(trimmed, "## ") {
      tokens.push(Token::Heading(2, parse_inline(slice(trimmed, 3, trimmed.to_array().length()))))
      i = i + 1
    } else if has_prefix(trimmed, "# ") {
      tokens.push(Token::Heading(1, parse_inline(slice(trimmed, 2, trimmed.to_array().length()))))
      i = i + 1
    } else if has_prefix(trimmed, ">") {
      let content = if trimmed.to_array().length() > 1 { slice(trimmed, 1, trimmed.to_array().length()) } else { "" }
      tokens.push(Token::Blockquote(parse_inline(trim(content))))
      i = i + 1
    } else if has_prefix(trimmed, "- [ ]") || has_prefix(trimmed, "- [x]") {
      let checked = has_prefix(trimmed, "- [x]")
      let content = if trimmed.to_array().length() > 5 { trim(slice(trimmed, 5, trimmed.to_array().length())) } else { "" }
      tokens.push(Token::ListItem(0, checked, parse_inline(content)))
      i = i + 1
    } else if is_list_item(trimmed) {
      let indent = count_indent(line)
      let content = trim(trimmed_list_content(trimmed))
      tokens.push(Token::ListItem(indent, false, parse_inline(content)))
      i = i + 1
    } else if trimmed == "" {
      i = i + 1
    } else {
      let para = parse_inline(line)
      i = i + 1
      while i < lines.length() && lines[i].to_array().length() > 0 && !is_block_element(trim(lines[i])) {
        para.push(InlineToken::Text(" "))
        let more = parse_inline(lines[i])
        for j = 0; j < more.length(); j = j + 1 { para.push(more[j]) }
        i = i + 1
      }
      tokens.push(Token::Paragraph(para))
    }
  }

  if in_code_block {
    tokens.push(Token::CodeBlock(code_lang, code_content))
  }

  tokens
}

fn is_heading_line(trimmed : String) -> Bool {
  let chars = trimmed.to_array()
  if chars.length() < 2 { return false }
  if chars[0] != '#' { return false }
  chars[1] == ' '
}

fn is_block_element(trimmed : String) -> Bool {
  let chars = trimmed.to_array()
  if chars.length() == 0 { return false }
  let first = chars[0]
  if first == '#' || first == '>' { return true }
  if has_prefix(trimmed, "```") { return true }
  if has_prefix(trimmed, "- [") { return true }
  starts_with_list_marker(trimmed) ||
  trimmed == "---" || trimmed == "***" || trimmed == "___"
}

fn starts_with_list_marker(s : String) -> Bool {
  let chars = s.to_array()
  if chars.length() < 2 { return false }
  if (chars[0] == '-' || chars[0] == '*') && chars[1] == ' ' { return true }
  let mut i = 0
  while i < chars.length() && chars[i].is_ascii_digit() { i = i + 1 }
  i > 0 && i < chars.length() && chars[i] == '.' && i + 1 < chars.length() && chars[i + 1] == ' '
}

fn is_list_item(trimmed : String) -> Bool {
  starts_with_list_marker(trimmed)
}

fn count_indent(line : String) -> Int {
  let chars = line.to_array()
  let mut count = 0
  for i = 0; i < chars.length(); i = i + 1 {
    if chars[i] == ' ' { count = count + 1 } else { break }
  }
  count / 2
}

fn trimmed_list_content(trimmed : String) -> String {
  let chars = trimmed.to_array()
  let mut i = 0
  while i < chars.length() {
    let c = chars[i]
    if c == ' ' { break }
    if c.is_ascii_digit() {
      i = i + 1
      if i < chars.length() && chars[i] == '.' { i = i + 1; break }
    }
    i = i + 1
  }
  while i < chars.length() && chars[i] == ' ' { i = i + 1 }
  if i < chars.length() { chars_to_string(chars, i, chars.length()) } else { "" }
}

// --- Inline tokenizer ---

fn parse_inline(text : String) -> Array[InlineToken] {
  let chars = text.to_array()
  let tokens : Array[InlineToken] = []
  let mut i = 0
  let len = chars.length()
  let mut buf = ""

  while i < len {
    let c = chars[i]

    if c == '`' {
      if buf != "" { tokens.push(InlineToken::Text(buf)); buf = "" }
      i = i + 1
      let mut code = ""
      while i < len && chars[i] != '`' {
        code = code + chars[i].to_string()
        i = i + 1
      }
      i = i + 1
      tokens.push(InlineToken::Code(code))
    } else if c == '~' && i + 1 < len && chars[i + 1] == '~' {
      if buf != "" { tokens.push(InlineToken::Text(buf)); buf = "" }
      i = i + 2
      let mut struck = ""
      while i + 1 < len && !(chars[i] == '~' && chars[i + 1] == '~') {
        struck = struck + chars[i].to_string()
        i = i + 1
      }
      i = i + 2
      tokens.push(InlineToken::Strikethrough(struck))
    } else if c == '*' && i + 1 < len && chars[i + 1] == '*' {
      if buf != "" { tokens.push(InlineToken::Text(buf)); buf = "" }
      i = i + 2
      let mut bold = ""
      while i + 1 < len && !(chars[i] == '*' && chars[i + 1] == '*') {
        bold = bold + chars[i].to_string()
        i = i + 1
      }
      i = i + 2
      tokens.push(InlineToken::Bold(bold))
    } else if c == '_' && i + 1 < len && chars[i + 1] == '_' {
      if buf != "" { tokens.push(InlineToken::Text(buf)); buf = "" }
      i = i + 2
      let mut bold = ""
      while i + 1 < len && !(chars[i] == '_' && chars[i + 1] == '_') {
        bold = bold + chars[i].to_string()
        i = i + 1
      }
      i = i + 2
      tokens.push(InlineToken::Bold(bold))
    } else if c == '*' && i + 1 < len && chars[i + 1] != '*' && chars[i + 1] != ' ' {
      if buf != "" { tokens.push(InlineToken::Text(buf)); buf = "" }
      i = i + 1
      let mut italic = ""
      while i < len && chars[i] != '*' {
        italic = italic + chars[i].to_string()
        i = i + 1
      }
      i = i + 1
      tokens.push(InlineToken::Italic(italic))
    } else if c == '_' && i + 1 < len && chars[i + 1] != '_' && chars[i + 1] != ' ' {
      if buf != "" { tokens.push(InlineToken::Text(buf)); buf = "" }
      i = i + 1
      let mut italic = ""
      while i < len && chars[i] != '_' {
        italic = italic + chars[i].to_string()
        i = i + 1
      }
      i = i + 1
      tokens.push(InlineToken::Italic(italic))
    } else if c == '[' {
      if buf != "" { tokens.push(InlineToken::Text(buf)); buf = "" }
      i = i + 1
      let mut link_text = ""
      while i < len && chars[i] != ']' {
        link_text = link_text + chars[i].to_string()
        i = i + 1
      }
      i = i + 1
      let mut link_url = ""
      if i < len && chars[i] == '(' {
        i = i + 1
        while i < len && chars[i] != ')' {
          link_url = link_url + chars[i].to_string()
          i = i + 1
        }
        i = i + 1
      }
      tokens.push(InlineToken::Link(link_text, link_url))
    } else {
      buf = buf + c.to_string()
      i = i + 1
    }
  }

  if buf != "" { tokens.push(InlineToken::Text(buf)) }
  tokens
}

// --- Token to Span conversion ---

fn tokens_to_spans(tokens : Array[Token], theme : Theme) -> Array[Span] {
  let spans : Array[Span] = []
  for i = 0; i < tokens.length(); i = i + 1 {
    match tokens[i] {
      Token::Heading(level, content) => {
        let fg = match level {
          1 => theme.heading1_fg
          2 => theme.heading2_fg
          3 => theme.heading3_fg
          _ => theme.heading4_fg
        }
        let marker = repeat_str("#", level) + " "
        spans.push(make_span_text(marker, fg, theme.plain_bg, true, false, false, true))
        for j = 0; j < content.length(); j = j + 1 {
          spans.push(inline_to_span(content[j], theme))
        }
        spans.push(make_span_text("\n", theme.plain_fg, theme.plain_bg, false, false, false, false))
      }
      Token::Paragraph(content) => {
        for j = 0; j < content.length(); j = j + 1 {
          spans.push(inline_to_span(content[j], theme))
        }
        spans.push(make_span_text("\n", theme.plain_fg, theme.plain_bg, false, false, false, false))
      }
      Token::Blockquote(content) => {
        spans.push(make_span_text("> ", theme.blockquote_fg, theme.plain_bg, false, false, false, true))
        for j = 0; j < content.length(); j = j + 1 {
          let s = inline_to_span(content[j], theme)
          spans.push({ ..s, dim: true })
        }
        spans.push(make_span_text("\n", theme.plain_fg, theme.plain_bg, false, false, false, false))
      }
      Token::ListItem(_indent, checked, content) => {
        let marker = if checked { "- [x] " } else { "- [ ] " }
        let marker_fg = if checked { theme.checkbox_checked_fg } else { theme.checkbox_unchecked_fg }
        spans.push(make_span_text(marker, marker_fg, theme.plain_bg, false, false, false, false))
        for j = 0; j < content.length(); j = j + 1 {
          spans.push(inline_to_span(content[j], theme))
        }
        spans.push(make_span_text("\n", theme.plain_fg, theme.plain_bg, false, false, false, false))
      }
      Token::HorizontalRule => {
        spans.push(make_span_text("\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\n", theme.hr_fg, theme.plain_bg, false, false, false, true))
      }
      Token::CodeBlock(lang, content) => {
        if lang != "" {
          spans.push(make_span_text("```" + lang + "\n", theme.code_fg, theme.code_bg, false, false, false, true))
        } else {
          spans.push(make_span_text("```\n", theme.code_fg, theme.code_bg, false, false, false, true))
        }
        let code_chars = content.to_array()
        for j = 0; j < code_chars.length(); j = j + 1 {
          spans.push(make_span_text(code_chars[j].to_string(), theme.code_fg, theme.code_bg, false, false, false, false))
        }
        spans.push(make_span_text("\n```\n", theme.code_fg, theme.code_bg, false, false, false, true))
      }
    }
  }
  spans
}

fn inline_to_span(token : InlineToken, theme : Theme) -> Span {
  match token {
    InlineToken::Text(s) =>
      make_span_text(s, theme.plain_fg, theme.plain_bg, false, false, false, false)
    InlineToken::Bold(s) =>
      make_span_text(s, theme.bold_fg, theme.plain_bg, true, false, false, false)
    InlineToken::Italic(s) =>
      make_span_text(s, theme.italic_fg, theme.plain_bg, false, true, false, false)
    InlineToken::Strikethrough(s) =>
      make_span_text("~~" + s + "~~", theme.strikethrough_fg, theme.plain_bg, false, false, true, false)
    InlineToken::Code(s) =>
      make_span_text("`" + s + "`", theme.code_fg, theme.code_bg, false, false, false, true)
    InlineToken::Link(text, _url) =>
      make_span_text(text, theme.link_fg, theme.plain_bg, false, false, false, false)
  }
}

fn make_span_text(text : String, fg : Int, bg : Int, bold : Bool, italic : Bool, strikethrough : Bool, dim : Bool) -> Span {
  { text, fg, bg, bold, italic, strikethrough, dim }
}

fn tokens_to_plain(tokens : Array[Token]) -> String {
  let mut result = ""
  for i = 0; i < tokens.length(); i = i + 1 {
    match tokens[i] {
      Token::Heading(_level, content) => {
        result = result + inline_tokens_to_string(content) + "\n"
      }
      Token::Paragraph(content) => {
        result = result + inline_tokens_to_string(content) + "\n"
      }
      Token::Blockquote(content) => {
        result = result + inline_tokens_to_string(content) + "\n"
      }
      Token::ListItem(_indent, _checked, content) => {
        result = result + inline_tokens_to_string(content) + "\n"
      }
      Token::HorizontalRule => {
        result = result + "\n"
      }
      Token::CodeBlock(_lang, content) => {
        result = result + content + "\n"
      }
    }
  }
  result
}

fn inline_tokens_to_string(tokens : Array[InlineToken]) -> String {
  let mut s = ""
  for i = 0; i < tokens.length(); i = i + 1 {
    match tokens[i] {
      InlineToken::Text(t) => s = s + t
      InlineToken::Bold(t) => s = s + t
      InlineToken::Italic(t) => s = s + t
      InlineToken::Strikethrough(t) => s = s + t
      InlineToken::Code(t) => s = s + t
      InlineToken::Link(t, _) => s = s + t
    }
  }
  s
}

// --- Helpers ---

fn split_lines(text : String) -> Array[String] {
  let chars = text.to_array()
  let lines : Array[String] = []
  let mut current = ""
  for i = 0; i < chars.length(); i = i + 1 {
    if chars[i] == '\n' {
      lines.push(current)
      current = ""
    } else {
      current = current + chars[i].to_string()
    }
  }
  lines.push(current)
  lines
}

fn repeat_str(s : String, n : Int) -> String {
  let mut r = ""
  for _i = 0; _i < n; _i = _i + 1 {
    r = r + s
  }
  r
}
