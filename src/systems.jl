# The orbital data the whole package is built on, and the type that carries it.
#
# Every pitch ratio, rhythm ratio and glide contour in this package descends
# from these numbers. Human choices are limited to the octave registers below
# and to the arrangement decisions made in `compositions.jl` and `examples/`.

"""
    OrbitalSystem{T<:Real}

A set of bodies in (or near) mean-motion resonance, together with the octave
register that lifts them into the audible range.

# Fields
- `name::String`: display name of the system.
- `periods::Vector{T}`: orbital periods in seconds, in orbital order.
- `eccentricities::Vector{T}`: orbital eccentricities, one per body, each in `[0, 1)`.
- `register::T`: power-of-two factor mapping orbital frequency to audio frequency.

A body's audio frequency is `register / period`, so the ratios between the
pitches of a system are exactly the ratios between its orbital frequencies;
`register` only chooses the octave.

# Examples

```jldoctest
julia> length(JUPITER_MOONS)
3

julia> round.(frequencies(JUPITER_MOONS); digits = 2)
3-element Vector{Float64}:
 439.07
 218.73
 108.56
```
"""
struct OrbitalSystem{T<:Real}
    name::String
    periods::Vector{T}
    eccentricities::Vector{T}
    register::T

    function OrbitalSystem{T}(name, periods, eccentricities, register) where {T<:Real}
        if length(periods) != length(eccentricities)
            throw(
                ArgumentError(
                    "got $(length(periods)) periods but " *
                    "$(length(eccentricities)) eccentricities",
                ),
            )
        end
        isempty(periods) && throw(ArgumentError("a system needs at least one body"))
        all(>(0), periods) ||
            throw(DomainError(periods, "orbital periods must be positive"))
        all(e -> 0 <= e < 1, eccentricities) ||
            throw(DomainError(eccentricities, "eccentricities must lie in [0, 1)"))
        register > 0 || throw(DomainError(register, "register must be positive"))
        return new{T}(name, periods, eccentricities, register)
    end
end

function OrbitalSystem(
    name::AbstractString,
    periods::AbstractVector{<:Real},
    eccentricities::AbstractVector{<:Real},
    register::Real,
)
    T = float(promote_type(eltype(periods), eltype(eccentricities), typeof(register)))
    return OrbitalSystem{T}(
        String(name), Vector{T}(periods), Vector{T}(eccentricities), convert(T, register)
    )
end

"""
    length(system::OrbitalSystem) -> Int

Number of bodies in `system`.
"""
Base.length(system::OrbitalSystem) = length(system.periods)

function Base.show(io::IO, system::OrbitalSystem)
    return print(io, "OrbitalSystem(", repr(system.name), ", ", length(system), " bodies)")
end

"""
    frequencies(system::OrbitalSystem; register = system.register) -> Vector

Audio frequencies in hertz for every body of `system`, one octave register above
its orbital frequency.

`register` overrides the system's own register, which is how the same system can
sit in the bass in one piece and in the treble in another.

# Examples

```jldoctest
julia> round.(frequencies(NEPTUNE_PLUTO); digits = 1)
2-element Vector{Float64}:
 105.7
  70.3
```
"""
function frequencies(system::OrbitalSystem; register::Real=system.register)
    return frequencies(system.periods, register)
end

"""
    frequencies(periods::AbstractVector{<:Real}, register::Real) -> Vector

Audio frequencies for raw `periods` (in seconds) shifted by `register`.
"""
function frequencies(periods::AbstractVector{<:Real}, register::Real)
    register > 0 || throw(DomainError(register, "register must be positive"))
    all(>(0), periods) || throw(DomainError(periods, "orbital periods must be positive"))
    return register ./ periods
end

"""
    orbit_durations(system::OrbitalSystem, slowest_orbit::Real) -> Vector

Compressed orbit durations in seconds: the slowest body takes `slowest_orbit`
seconds to complete one revolution and the rest keep their true ratios to it.
"""
function orbit_durations(system::OrbitalSystem, slowest_orbit::Real)
    slowest_orbit > 0 || throw(DomainError(slowest_orbit, "slowest_orbit must be positive"))
    return slowest_orbit .* system.periods ./ maximum(system.periods)
end

# --- The systems themselves ---------------------------------------------------
#
# Registers are the one free parameter here; they are chosen so that the five
# systems occupy five distinct registers and can all sound at once.

"""
    JUPITER_MOONS

Io, Europa and Ganymede in the 4:2:1 Laplace resonance. Register `2^26` puts the
trio in the octave shimmer above the middle of the texture.
"""
const JUPITER_MOONS = OrbitalSystem(
    "Jupiter (Galilean moons)",
    [1.769, 3.551, 7.155] .* SECONDS_PER_DAY,
    [0.0041, 0.009, 0.0013],
    2.0^26,
)

"""
    TRAPPIST_1

The seven TRAPPIST-1 planets, a resonant chain from b to h. Register `2^26`
places the chain as a mid-register pad.
"""
const TRAPPIST_1 = OrbitalSystem(
    "TRAPPIST-1",
    [1.511, 2.422, 4.049, 6.099, 9.206, 12.352, 18.773] .* SECONDS_PER_DAY,
    [0.006, 0.007, 0.008, 0.005, 0.010, 0.003, 0.006],
    2.0^26,
)

"""
    KEPLER_223

Kepler-223's four planets in a 3:4:6:8 chain, heard as a suspended chord at
register `2^28`.

The eccentricities are tamed to 0.012-0.015: the published values are weak
estimates near 0.05, which make the glide contour wobble far more than the
measurement supports.
"""
const KEPLER_223 = OrbitalSystem(
    "Kepler-223",
    [7.384, 9.846, 14.789, 19.726] .* SECONDS_PER_DAY,
    [0.015, 0.015, 0.012, 0.015],
    2.0^28,
)

"""
    K2_138

K2-138's five planets in a chain of near 3:2 resonances, used for the high
plucked arpeggio at register `2^27`. Eccentricities are tamed for the same
reason as [`KEPLER_223`](@ref).
"""
const K2_138 = OrbitalSystem(
    "K2-138",
    [2.353, 3.560, 5.405, 8.261, 12.758] .* SECONDS_PER_DAY,
    fill(0.015, 5),
    2.0^27,
)

"""
    NEPTUNE_PLUTO

Neptune and Pluto in their 3:2 resonance: a bass fifth near 105.7 Hz and
70.3 Hz at register `2^39`. Pluto's real eccentricity of 0.2488 is kept
untouched, and its wide pitch sweep is the soloist of these pieces.
"""
const NEPTUNE_PLUTO = OrbitalSystem(
    "Neptune-Pluto",
    [164.8, 247.94] .* DAYS_PER_YEAR .* SECONDS_PER_DAY,
    [0.0086, 0.2488],
    2.0^39,
)

"""
    SYSTEMS

Named tuple of every system shipped with the package, in ascending register
order, for iterating over the whole catalogue.

# Examples

```jldoctest
julia> keys(SYSTEMS)
(:jupiter_moons, :trappist_1, :kepler_223, :k2_138, :neptune_pluto)
```
"""
const SYSTEMS = (
    jupiter_moons=JUPITER_MOONS,
    trappist_1=TRAPPIST_1,
    kepler_223=KEPLER_223,
    k2_138=K2_138,
    neptune_pluto=NEPTUNE_PLUTO,
)
