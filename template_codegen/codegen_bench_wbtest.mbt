///|
/// Builds a template source with `sections` repeated markup blocks.
///
/// Kept local to this package so the codegen benchmark does not depend on the
/// parser test helpers.
fn bench_template_source(sections : Int32) -> String {
  let out = StringBuilder(capacity=sections * 96)
  for index in 0..<sections {
    out.write_string("<section class=\"row-")
    out.write_string(index.to_string())
    out.write_string(
      "\">\n  <h2><%= title |> trim |> upper %></h2>\n  <p><%- body %></p>\n</section>\n",
    )
  }
  out.to_string()
}

///|
/// Wraps a template source in the input shape used by the CLI.
fn bench_input(sections : Int32) -> TemplateInput {
  template_input(
    source_path="bench.mbt",
    template_path="bench.mtpl",
    struct_name="BenchPage",
    field_names=["title", "body"],
    content=bench_template_source(sections),
  )
}

///|
test "bench generate 500 sections" (it : @bench.T) {
  let input = bench_input(500)
  it.bench(fn() { it.keep(try! generate([input])) })
}

///|
test "bench generate 2000 sections" (it : @bench.T) {
  let input = bench_input(2000)
  it.bench(fn() { it.keep(try! generate([input])) })
}
