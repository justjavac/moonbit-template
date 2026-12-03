///|
/// Errors reported while scanning template tags.
///
/// `UnclosedTag` points at a `<%` tag without a matching `%>`, and
/// `InvalidInclude` reports include tags that do not contain a static quoted
/// path. The parser keeps these errors small so callers can format diagnostics
/// for their own tools.
#derive(Eq, Debug)
pub(all) suberror ParseError {
  UnclosedTag(path~ : String, offset~ : Int32)
  InvalidInclude(path~ : String, offset~ : Int32, content~ : String)
}

///|
pub extend ParseError with Eq::{equal, not_equal}

///|
pub extend ParseError with @debug.Debug::{to_repr}

///|
/// Parses Sailfish/EJS-style template tags into a template AST.
///
/// The parser recognizes text, escaped expressions, raw expressions,
/// statements, comments, and static includes. It preserves file/line/column
/// spans for every node and leaves embedded MoonBit syntax checking to the
/// generated source and MoonBit compiler.
///
/// The scan advances over a `StringView` of `source` and materializes only the
/// tag payloads that end up in the AST, so parsing stays linear in the input
/// size instead of copying the remaining suffix for every tag.
pub fn parse(path : String, source : String) -> @ast.Template raise ParseError {
  let nodes : Array[@ast.TemplateNode] = []
  let len = source.length()
  let view = source[:]
  let index = @ast.line_index(source)
  for offset = 0; offset < len; {
    let rest = view.unsafe_view(start=offset, end=len)
    match rest.find("<%") {
      None => {
        push_text(nodes, path, index, source, offset, len)
        continue len
      }
      Some(relative_open) => {
        let open = offset + relative_open
        push_text(nodes, path, index, source, offset, open)
        let body_start = open + 2
        let after_open = view.unsafe_view(start=body_start, end=len)
        match after_open.find("%>") {
          None => raise UnclosedTag(path~, offset=open)
          Some(relative_close) => {
            let close = body_start + relative_close
            let body = view.unsafe_view(start=body_start, end=close)
            nodes.push(parse_tag(path, index, body, open, close + 2))
            continue close + 2
          }
        }
      }
    }
  } nobreak {
    @ast.template(path~, nodes~)
  }
}

///|
/// Appends non-empty text ranges to the node list.
fn push_text(
  nodes : Array[@ast.TemplateNode],
  path : String,
  index : @ast.LineIndex,
  source : String,
  start : Int32,
  end : Int32,
) -> Unit {
  if start < end {
    let text = source.unsafe_substring(start~, end~)
    nodes.push(@ast.text_node(text, source_span(path, index, start, end)))
  }
}

///|
/// Parses the content between `<%` and `%>`.
fn parse_tag(
  path : String,
  index : @ast.LineIndex,
  body : StringView,
  start : Int32,
  end : Int32,
) -> @ast.TemplateNode raise ParseError {
  let span = source_span(path, index, start, end)
  if body.has_prefix("=") {
    @ast.escaped_expr_node(tag_payload(body), span)
  } else if body.has_prefix("-") {
    @ast.raw_expr_node(tag_payload(body), span)
  } else if body.has_prefix("#") {
    @ast.comment_node(tag_payload(body), span)
  } else if body.has_prefix("~") {
    let content = tag_payload(body)
    match parse_include_path(content) {
      Some(include_path) => @ast.include_node(include_path, span)
      None => raise InvalidInclude(path~, offset=start, content~)
    }
  } else {
    @ast.statement_node(body.trim().to_owned(), span)
  }
}

///|
/// Returns the trimmed tag payload without the one-character tag marker.
///
/// The slice is materialized exactly once, so a tag with surrounding spaces
/// costs one allocation instead of a copy plus a trim copy.
fn tag_payload(body : StringView) -> String {
  body.unsafe_view(start=1, end=body.length()).trim().to_owned()
}

///|
/// Extracts the static string path from an include tag body.
fn parse_include_path(content : String) -> String? {
  let len = content.length()
  if len >= 2 && content.has_prefix("\"") && content.has_suffix("\"") {
    Some(content.unsafe_substring(start=1, end=len - 1))
  } else {
    None
  }
}

///|
/// Builds a span for a range in the source string.
fn source_span(
  path : String,
  index : @ast.LineIndex,
  start : Int32,
  end : Int32,
) -> @ast.SourceSpan {
  @ast.span(file=path, start=index.position(start), end=index.position(end))
}
