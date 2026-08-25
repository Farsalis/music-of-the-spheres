# House Style Appendix

## Default `.JuliaFormatter.toml`

Drop this at the package root. It is BlueStyle with the line margin and indentation this
guide assumes, and it is what CI should enforce.

```toml
# .JuliaFormatter.toml (BlueStyle default)
style = "blue"
indent = 4
margin = 92
normalize_line_endings = "unix"
short_to_long_function_def = false
always_use_return = true
trailing_comma = true
```

For SciMLStyle, swap the first line for `style = "sciml"` and keep the rest; SciMLStyle
overrides some defaults on its own.

Source note: "Use BlueStyle or SciMLStyle - configure JuliaFormatter."

### Deviation from the source rule

The original Cursor rule listed the snippet as:

```
style = :bluestyle
indent = 4
lineends = :lf
short_function_def = 40
always_for_exported_functions = true
margin = 92
```

That block is not usable as written: `:bluestyle` and `:lf` are Julia symbols, not TOML
values (TOML requires quoted strings), and `lineends`, `short_function_def`, and
`always_for_exported_functions` are not JuliaFormatter.jl options. The config above is the
validated equivalent - `style = "blue"`, `normalize_line_endings = "unix"`,
`short_to_long_function_def`, `always_use_return`.

## Glossary

- **Multiple dispatch**: method selection based on the types of all arguments, not just the
  first.
- **Type stability**: a function whose return type is inferable statically from its argument
  types alone.
- **Type piracy**: extending a function you do not own with a method whose argument types you
  also do not own - it silently changes behavior for unrelated packages.
- **Informal interface**: the set of methods a generic function requires of its arguments
  (e.g. `iterate`, `length`, `eltype`), documented rather than enforced by the type system.
- **`@code_warntype`**: the macro that diagnoses type instability; unstable inferences show
  as highlighted (red) `Any`/`Union` types in the output.
