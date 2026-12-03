///|
/// A line-start index over one source string.
///
/// `line_starts[i]` stores the UTF-16 offset where line `i + 1` begins, so the
/// index costs one linear scan to build and each lookup costs `O(log lines)`
/// instead of re-scanning the prefix of the file. Parser and scanner
/// diagnostics stay linear in the input size because of this.
///
/// `column` counts UTF-16 code units from the line start, which matches the
/// offsets used by `String::unsafe_substring`.
pub struct LineIndex {
  line_starts : Array[Int32]
}

///|
/// Builds a line index for `source`.
///
/// The scan visits raw UTF-16 code units, so it does not allocate and does not
/// depend on character decoding. Only `\n` starts a new line, matching the
/// line counting used by the parser and codegen diagnostics.
pub fn line_index(source : String) -> LineIndex {
  let starts : Array[Int32] = [0]
  let len = source.length()
  for offset = 0; offset < len; offset = offset + 1 {
    if source.unsafe_get(offset).to_int() == '\n'.to_int() {
      starts.push(offset + 1)
    }
  }
  { line_starts: starts, }
}

///|
/// Returns the 1-based line and column of `offset`.
///
/// Offsets are clamped to the indexed source range by the binary search, so a
/// position past the end of the file reports the last line instead of failing.
pub fn LineIndex::position(self : LineIndex, offset : Int32) -> SourcePos {
  let starts = self.line_starts
  let mut low = 0
  let mut high = starts.length() - 1
  while low < high {
    let mid = (low + high + 1) / 2
    if starts[mid] <= offset {
      low = mid
    } else {
      high = mid - 1
    }
  }
  pos(offset~, line=low + 1, column=offset - starts[low] + 1)
}

///|
test "line index reports 1-based line and column" {
  let index = line_index("ab\ncd\n\nef")
  let positions = Array::makei(9, offset => index.position(offset))
  json_inspect(positions, content=[
    { "offset": 0, "line": 1, "column": 1 },
    { "offset": 1, "line": 1, "column": 2 },
    { "offset": 2, "line": 1, "column": 3 },
    { "offset": 3, "line": 2, "column": 1 },
    { "offset": 4, "line": 2, "column": 2 },
    { "offset": 5, "line": 2, "column": 3 },
    { "offset": 6, "line": 3, "column": 1 },
    { "offset": 7, "line": 4, "column": 1 },
    { "offset": 8, "line": 4, "column": 2 },
  ])
}

///|
test "line index clamps offsets past the end" {
  let index = line_index("x")
  json_inspect(index.position(99), content={
    "offset": 99,
    "line": 1,
    "column": 100,
  })
}
