---
name: julia-style
description: Julia style and design conventions for production-quality packages - naming, formatting, multiple dispatch, type stability, error handling, docs, testing, packaging, and tooling. Use when writing, reviewing, refactoring, or formatting Julia code, including .jl files, Julia packages, Project.toml, and JuliaFormatter configs.
---

# Julia Code Style & Philosophy

Targets package developers (intermediate to advanced) building production-quality Julia
codebases. Scripts may relax the performance rules; packages demand full adherence.
Beginners: absorb the philosophy and non-negotiables before the detailed rules.

## Philosophy

Julia code optimizes for multiple dispatch as the core paradigm, enabling generic,
composable functions that work across types without over-specification. It balances
clarity (readable, intent-revealing code) with performance (type stability, minimal
allocations), favoring ecosystem extensibility via informal interfaces over rigid
hierarchies. This "Julian" approach prioritizes writing fast, clean code that leverages
compiler optimizations while remaining maintainable in large packages.

## Non-Negotiables

- **Write functions, not scripts** - performance-critical code lives inside functions;
  global scope prevents type inference.
- **Embrace type-generic programming** - avoid over-constraining types (e.g. use
  `AbstractVector{<:Real}` over `Vector{Float64}`).
- **Design for multiple dispatch clarity** - dispatch on type, not value; prefer method
  specialization over control flow.
- **Ensure type stability** - return types inferable from argument types; verify with
  `@code_warntype`.
- **Favor small, composable functions** - single responsibility; compose rather than nest
  deeply.
- **Define informal interfaces** - state the required methods (e.g. `iterate`, `length`)
  that generic code relies on.
- **Document with intent** - docstrings explain what and why; minimize inline comments.
- **Test interfaces and correctness** - unit tests, property tests, and interface-contract
  tests (ChainRulesTestUtils.jl-style patterns).
- **Avoid type piracy** - define methods only on owned types, or on qualified imports of
  your own types.
- **Prefer immutable structs** - use `mutable struct` only when mutation is required.
- **Consistent naming** - `CamelCase` types/modules, `snake_case` functions/variables,
  `SCREAMING_SNAKE_CASE` constants.
- **Auto-format code** - JuliaFormatter.jl driven by `.JuliaFormatter.toml`, enforced in CI
  or pre-commit.
- **No warnings from Aqua.jl or JET.jl** - ambiguities, type issues, and `Project.toml`
  hygiene all clean.

## Quick Reference

| Concern | Convention |
| --- | --- |
| Types, modules, structs | `PascalCase` (`LinearModel`, `MyModule`) |
| Functions, variables | `snake_case` (`compute_sum`, `raw_data`) |
| Constants | `UPPER_SNAKE_CASE` (`BIG_CONSTANT`) |
| Abbreviations | Only if standard (`idx` yes, `dat` no) |
| Indentation | 4 spaces |
| Line limit | 92 characters |
| Spacing | Around operators, after commas |
| Multiline collections/args | Trailing comma |
| Struct default | Immutable, parametric: `struct Foo{T} ... end` |
| Invalid input | `throw(ArgumentError(...))` / `throw(DomainError(...))` |
| Non-fatal conditions | `@warn` / `@info`, not `@assert` in production |
| Hot loops | Preallocate, use `view`/`@views`, no globals |
| Docstrings | Triple-quoted, before the definition, with a doctest |
| Tests | Nested `@testset`s in `test/runtests.jl`, seeded RNG |
| Formatter | JuliaFormatter.jl + `.JuliaFormatter.toml` (BlueStyle or SciMLStyle) |
| Static checks | Aqua.jl and JET.jl in the test suite |

## Common Anti-Patterns

| Anti-pattern | Fix |
| --- | --- |
| Global variables in hot paths | Move work into functions; pass state as arguments |
| Over-concrete signatures (`Vector{Float64}`) | Accept `AbstractVector{<:Real}` |
| `if typeof(x) == ...` branching | Add methods and let dispatch choose |
| `mutable struct` by default | Use `struct` unless mutation is required |
| No tests or no docs | Add both - they are part of the change |
| Type piracy | Wrap the foreign type, or own one side of the signature |

## Before You Open a PR

- Run the formatter (`JuliaFormatter.format(".")`).
- `Aqua.test_all(MyPkg)` clean.
- `JET.report_package(MyPkg)` clean.
- Doctests pass (`Documenter.doctest(MyPkg)`).
- Benchmarks stable versus baseline.
- Type stability checked on hot paths (`@code_warntype`).

## PR Review Checklist

- Functions over globals?
- Type-generic signatures (`Abstract*`, `<:` bounds)?
- `@code_warntype` clean on hot paths?
- Single-responsibility functions?
- Informal interfaces documented?
- Exported symbols have docstrings with examples?
- No type piracy (Aqua.jl)?
- Immutable structs by default?
- Naming conventions followed?
- Formatter passes with no diff?
- Test coverage includes interface contracts?
- JET.jl and Aqua.jl clean?
- `Project.toml` `[compat]` bounds present and correct?
- CI green, including benchmarks?
- No unnecessary allocations (`@allocated`, `@benchmark`)?

## References

- `references/style-rules.md` - the full rule set (rule, rationale, good/bad examples,
  exceptions) for naming, formatting, API design and multiple dispatch, types and data
  modeling, errors and logging, performance, documentation, testing, packaging, and tooling.
- `references/house-style.md` - the default `.JuliaFormatter.toml` and the glossary of
  Julia terms used throughout this skill.
