# Julia Style Rules (Full Reference)

Each rule states the convention, why it exists, a good and a bad example, and the
exceptions where deviating is acceptable.

## Naming Conventions

**Rule**: Use `PascalCase` (CamelCase) for types, modules, and structs; `snake_case` for
functions and variables; `UPPER_SNAKE_CASE` for constants; avoid abbreviations unless
standard (e.g. `idx` is fine, single-letter `i` for a meaningful index is not); no
underscores in names except as `snake_case` separators.

**Rationale**: Matches official Julia conventions for discoverability and reduces cognitive
load in dispatch-heavy code, where the case of a name signals whether it is a type or a
function. Source note: "Naming follows Julia conventions CamelCase types, snakecase
functions."

**Good example**:

```julia
module MyModule

const BIG_CONSTANT = 42

struct MyStruct{T}
    data::Vector{T}
end

function compute_sum(data::AbstractVector)
    sum(data)
end

end
```

**Bad example**:

```julia
module my_module  # lowercase module
myconstant = 42   # not UPPER_SNAKE_CASE

struct mystruct   # lowercase type
    dat::Array    # abbreviation, abstract untyped container
end

function mysum(dat)  # abbreviation-heavy
    sum(dat)
end

end
```

**Exceptions**: A team may choose `camelCase` over `snake_case` for functions if the choice
is documented and applied consistently. Scripts may use looser variable names.

## Formatting

**Rule**: 4-space indentation; 92-character line limit; spaces around operators and after
commas; trailing commas in multiline literals and argument lists; break `|>` chains with
the operator at end of line and consistent indentation.

**Rationale**: The official standard prevents horizontal scrolling, and trailing commas keep
git diffs to a single added line. Source note: "respect 92-character line limits" from the
Julia Manual.

**Good example**:

```julia
result = data |>
    (x -> filter(!isnan, x)) |>
    normalize |>
    mean

coefficients = [
    1.0,
    2.5,
    3.75,
]
```

**Bad example**:

```julia
result=data|>x->filter(!isnan,x)|>normalize|>mean  # no spaces, one long line
coefficients=[1.0,2.5,3.75]
```

**Exceptions**: The default is the Julia Manual style; a team may adopt BlueStyle or
SciMLStyle wholesale via the formatter configuration.

## API Design & Multiple Dispatch

**Rule**: Organize methods so each dispatches on one argument at a time; resolve ambiguities
with explicit specific overrides; design informal interfaces as small method sets; never
commit type piracy.

**Rationale**: Leverages multiple dispatch for generic and mathematical code, and prevents
collisions between packages that do not know about each other. Source notes:
"dispatch-on-one-argument-at-a-time and name cascade patterns"; "No type piracy - methods
only on owned types."

**Good example**:

```julia
# Informal interface: this function needs only `length` and `iterate` from `x`.
function myfun(x::AbstractVector)
    sum(x)
end

# Own type, so extending Base is not piracy.
struct MyType
    items::Vector{Int}
end

Base.length(x::MyType) = length(x.items)
```

**Bad example**:

```julia
# Tight coupling to concrete element types; both argument types are foreign,
# so any Base function extended this way is type piracy.
myfun(x::Vector{Float64}, y::Vector{Int}) = sum(x) + sum(y)
```

**Exceptions**: Domain-specific overloads are fine when qualified and at least one type in
the signature is owned by your package (e.g. `Base.length(::MyType)`).

## Types & Data Modeling

**Rule**: Prefer parametric immutable `struct{T}`; use abstract supertypes to declare
interfaces; minimize `mutable struct`.

**Rationale**: Parametric concrete fields enable type inference and stack allocation;
immutability aids parallelism and lets the compiler elide copies. Source note: "Prefer
immutable structs - use `struct` over `mutable struct` unless mutation required."

**Good example**:

```julia
abstract type AbstractModel end

struct LinearModel{T<:Real} <: AbstractModel
    weights::Vector{T}
end
```

**Bad example**:

```julia
mutable struct BadModel          # mutable by default
    weights::Vector{Float64}     # needlessly concrete element type
end
```

**Exceptions**: Mutable structs for genuinely stateful objects (caches, accumulators,
solver workspaces); more advanced parametrization when extra type parameters drive dispatch.

## Errors & Logging

**Rule**: Throw `ArgumentError` or `DomainError` for invalid inputs; return `nothing` or
`Union` types sparingly; use `@warn`/`@info` for non-fatal conditions; avoid `@assert` in
production code paths.

**Rationale**: Explicit failure modes make debugging tractable, and logging covers the
recoverable middle ground. `@assert` may be compiled out and is not a validation mechanism.

**Good example**:

```julia
function divide(x::Real, y::Real)
    y == 0 && throw(DomainError(y, "division by zero"))
    x / y
end
```

**Bad example**:

```julia
function divide(x::Real, y::Real)
    @assert y != 0    # not a user-facing error; may be disabled
    x / y             # otherwise silently returns NaN/Inf
end
```

**Exceptions**: A `Union{Result,T}`-style functional error channel is a legitimate team
choice when applied consistently across the API.

## Performance-Minded Style

**Rule**: Ensure type stability (`@code_warntype` shows no red); preallocate output arrays;
use `view`/`@views` instead of slicing copies; avoid globals; benchmark with
BenchmarkTools.jl.

**Rationale**: The compiler can only optimize code whose types it can infer; globals defeat
inference entirely, and slicing allocates on every iteration. Source notes: "Return types
are type-stable, verified with `@code_warntype`"; "avoid global variables."

**Good example**:

```julia
function sum_by_column(A::AbstractMatrix)
    s = zero(eltype(A))
    @views for col in eachcol(A)
        s += sum(col)
    end
    return s
end
```

**Bad example**:

```julia
global_sum = 0  # global variable, uninferable

function bad_sum(A)
    results = []                      # untyped container
    for j in axes(A, 2)
        push!(results, sum(A[:, j]))  # allocates a copy per column
    end
    return sum(results)
end
```

**Exceptions**: Prototypes and one-off scripts may ignore this; advanced code may reach for
`@simd`, `@inbounds`, or threading once correctness and stability are established.

## Documentation

**Rule**: Triple-quoted docstrings on every exported symbol, giving the signature, what it
computes, arguments, returns, and a runnable example or doctest; narrative documentation
lives in `docs/src`.

**Rationale**: Builds a discoverable API, and doctests keep the examples honest as the code
evolves. Source notes: "Docstrings present for all exported functions with examples or
usage"; "Use triple-quoted strings."

**Good example**:

````julia
"""
    myfun(x::AbstractVector) -> Number

Compute the sum of the elements of `x`.

# Arguments
- `x::AbstractVector`: any iterable vector-like collection of numbers.

# Examples

```jldoctest
julia> myfun([1, 2])
3
```
"""
myfun(x::AbstractVector) = sum(x)
````

**Bad example**: no docstring at all, or a docstring that describes the implementation
("loops over the array and adds") instead of the contract.

**Exceptions**: Internal, non-exported utilities may carry a single-line docstring or none.

## Testing

**Rule**: Organize `@testset`s in `test/runtests.jl`; cover unit behavior and properties;
seed RNGs for determinism; test the interface contracts your generic code assumes.

**Rationale**: Keeps CI reliable and catches regressions in both behavior and the dispatch
surface. Source notes: "Tests cover both correctness and interface contracts - unit tests,
property tests"; "Organize tests into testsets."

**Good example**:

```julia
using Test, Random

@testset "MyModule" begin
    @testset "sum" begin
        Random.seed!(1234)
        @test myfun([1, 2]) == 3
        @test myfun(Float64[]) == 0.0
    end
end
```

**Bad example**: loose top-level `@test` calls with no `@testset` grouping, and unseeded
random data that makes failures irreproducible.

**Exceptions**: Slow integration tests belong in a separate file or test target, gated
behind an environment variable.

## Packaging & Project Structure

**Rule**: Ship `Project.toml` (and `Manifest.toml` for applications); a single
`src/MyModule.jl` entry point that declares exports; `[compat]` bounds for every dependency;
CI via GitHub Actions.

**Rationale**: Reproducible, registrable packages. `[compat]` bounds are required by the
General registry. Source note: "Packages should contain modules, tests, and documentation -
use PkgTemplates."

**Good example**:

```
src/
  MyModule.jl
test/
  runtests.jl
docs/
  src/
Project.toml   # [compat] julia = "1.6"
.JuliaFormatter.toml
.github/workflows/CI.yml
```

**Bad example**: a bare directory of `.jl` files with no `Project.toml` and no `test/`.

**Exceptions**: Personal scripts may rely on `startup.jl` and a shared environment.

## Tooling Conventions

**Rule**: JuliaFormatter.jl configured by a checked-in `.JuliaFormatter.toml` (BlueStyle or
SciMLStyle); Aqua.jl and JET.jl run as part of the test suite; Documenter.jl for docs.

**Rationale**: Automates the hygiene that review would otherwise spend attention on. Source
notes: "Format code automatically - use JuliaFormatter with `.JuliaFormatter.toml`"; "No
warnings from Aqua.jl or JET.jl."

**Good example**:

```julia
# test/runtests.jl
using Aqua, JET, MyPkg

@testset "code quality" begin
    Aqua.test_all(MyPkg)
    JET.report_package(MyPkg; target_defined_modules = true)
end
```

**Bad example**: manual formatting by hand, and no static analysis in CI.

**Exceptions**: The choice between BlueStyle and SciMLStyle is a team decision; what matters
is that it is configured, not argued about per PR.
