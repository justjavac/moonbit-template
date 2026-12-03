///|
/// Sample row rendered by the page benchmark.
struct BenchItem {
  name : String
  price : Int32
}

///|
/// Hand-written renderer that mirrors the code emitted by `template_codegen`.
///
/// Benchmarking this shape measures what a generated page actually pays at
/// render time: escaped writes for untrusted values, a raw write for trusted
/// HTML, and `Show` formatting for numbers.
struct BenchPage {
  title : String
  items : Array[BenchItem]
  footer : @template.SafeHtml
}

///|
impl @template.Render for BenchPage with fn render(self) {
  let out = StringBuilder()
  out.write_string("<article>\n  <h1>")
  @template.write_escaped(out, @template.render_value(self.title))
  out.write_string("</h1>\n  <ul>\n")
  for item in self.items {
    out.write_string("    <li>")
    @template.write_escaped(out, @template.render_value(item.name))
    out.write_string(" - ")
    @template.write_escaped(out, @template.render_value(item.price))
    out.write_string("</li>\n")
  }
  out.write_string("  </ul>\n  ")
  @template.write_raw(out, @template.render_value(self.footer))
  out.write_string("\n</article>\n")
  out.to_string()
}

///|
/// Calls per benchmark iteration for the small string helpers.
///
/// `Bench::keep` allocates a box per call, so timing a single sub-100 ns
/// operation per iteration would mostly measure the harness. Looping keeps the
/// reported mean proportional to the helper under test; divide by this number
/// for the per-call cost.
let bench_rounds : Int32 = 100

///|
/// Text without any HTML-sensitive character, the common template payload.
let bench_plain : String = "Ordinary product description without markup"

///|
/// Text that forces the escaping slow path.
let bench_markup : String = "<b>Bold</b> & \"quoted\" 'text'"

///|
/// A typical paragraph-length value: mostly plain text with a couple of
/// characters that need escaping.
let bench_paragraph : String = "Hand-thrown stoneware mug in a matte glaze. Holds 350 ml & fits most cup holders. Dishwasher safe, though \"hand washing\" is kinder to the finish."

///|
test "bench escape_html plain text (x100)" (it : @bench.T) {
  it.bench(fn() {
    let mut chars = 0
    for _ in 0..<bench_rounds {
      chars = chars + @template.escape_html(bench_plain).length()
    }
    it.keep(chars)
  })
}

///|
test "bench escape_html markup text (x100)" (it : @bench.T) {
  it.bench(fn() {
    let mut chars = 0
    for _ in 0..<bench_rounds {
      chars = chars + @template.escape_html(bench_markup).length()
    }
    it.keep(chars)
  })
}

///|
test "bench write_escaped into builder (x100)" (it : @bench.T) {
  it.bench(fn() {
    let out = StringBuilder(capacity=64)
    for _ in 0..<bench_rounds {
      @template.write_escaped(out, bench_markup)
    }
    it.keep(out.to_string())
  })
}

///|
test "bench escape_html paragraph with 2 escapes (x100)" (it : @bench.T) {
  it.bench(fn() {
    let mut chars = 0
    for _ in 0..<bench_rounds {
      chars = chars + @template.escape_html(bench_paragraph).length()
    }
    it.keep(chars)
  })
}

///|
test "bench render_value int (x100)" (it : @bench.T) {
  it.bench(fn() {
    let mut chars = 0
    for _ in 0..<bench_rounds {
      chars = chars + @template.render_value(42).length()
    }
    it.keep(chars)
  })
}

///|
test "bench trim and upper filters (x100)" (it : @bench.T) {
  it.bench(fn() {
    let mut chars = 0
    for _ in 0..<bench_rounds {
      chars = chars +
        (bench_plain |> @template.trim |> @template.upper).length()
    }
    it.keep(chars)
  })
}

///|
test "bench render page with 20 items" (it : @bench.T) {
  let items = Array::makei(20, index => BenchItem::{
    name: "Item \{index} <tag>",
    price: 100 + index,
  })
  let page = BenchPage::{
    title: "Catalog & <Co>",
    items,
    footer: @template.safe_html("<p>footer</p>"),
  }
  it.bench(fn() { it.keep(try! @template.Render::render(page)) })
}
