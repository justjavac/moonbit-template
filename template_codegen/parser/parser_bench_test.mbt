///|
/// Builds a template source with `sections` repeated markup blocks.
///
/// Each block contributes a text run, an escaped expression with a filter
/// pipeline, and a raw expression, which is the shape most pages use.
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
test "bench parse template with 2000 tags" (it : @bench.T) {
  let source = bench_template_source(2000)
  it.bench(fn() { it.keep(try! @parser.parse("bench.mtpl", source)) })
}
