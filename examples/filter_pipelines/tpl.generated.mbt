// Generated using `template_codegen`, DON'T EDIT IT

///|
/// Generated render implementation for templates/filters.mtpl.
pub impl @template.Render for FiltersPage with render(self) {
  let out = StringBuilder()
  out.write_string("<article class=\"filters\">\n  <h1>")
  @template.write_escaped(out, @template.render_value(self.title |> @template.trim |> @template.upper))
  out.write_string("</h1>\n  <p>")
  @template.write_escaped(out, @template.render_value(self.summary |> @template.default(fallback="Untitled") |> @template.lower))
  out.write_string("</p>\n  <code>")
  @template.write_escaped(out, @template.render_value(self.slug |> @template.trim |> @template.lower |> @template.replace(old=" ", new="-")))
  out.write_string("</code>\n</article>\n")
  out.to_string()
}
