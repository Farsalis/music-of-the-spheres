# Amplitude shaping: the raised-cosine ramp everything else is built from.

"""
    ramp(x::Real) -> Float64

Raised-cosine ramp rising from 0 at `x <= 0` to 1 at `x >= 1`.

Smoother than a linear fade because its derivative vanishes at both ends, which
is what keeps layer entries and exits from clicking. Call it with a normalised
time, e.g. `ramp(t / rise)`.

# Examples

```jldoctest
julia> round.(ramp.([-1.0, 0.0, 0.5, 1.0, 2.0]); digits = 3)
5-element Vector{Float64}:
 0.0
 0.0
 0.5
 1.0
 1.0
```
"""
ramp(x::Real) = (1 - cos(π * clamp(x, 0, 1))) / 2

"""
    swell(t::Real, on::Real, off::Real; rise = 6.0, fall = 6.0) -> Float64

Gain envelope for a layer that fades in over `rise` seconds starting at `on` and
fades out over `fall` seconds ending at `off`.

Scalar in, scalar out; broadcast it over a time vector to build a gain curve:
`swell.(t, 10.0, 56.0)`.

# Examples

```jldoctest
julia> swell(0.0, 10.0, 56.0), swell(30.0, 10.0, 56.0), swell(60.0, 10.0, 56.0)
(0.0, 1.0, 0.0)
```
"""
function swell(t::Real, on::Real, off::Real; rise::Real=6.0, fall::Real=6.0)
    rise > 0 || throw(DomainError(rise, "rise must be positive"))
    fall > 0 || throw(DomainError(fall, "fall must be positive"))
    return ramp((t - on) / rise) * ramp((off - t) / fall)
end

"""
    fade_edges(x; fade_in = 1.0, fade_out = 3.0, fs = SAMPLE_RATE)

Copy of the signal `x` with raised-cosine fades applied to its head and tail, so
a finished piece starts and ends in silence.

`x` may be a mono vector or an `n x channels` matrix; the same gain curve is
applied to every channel.
"""
function fade_edges(
    x::AbstractVecOrMat{<:Real}; fade_in::Real=1.0, fade_out::Real=3.0, fs::Real=SAMPLE_RATE
)
    fade_in > 0 || throw(DomainError(fade_in, "fade_in must be positive"))
    fade_out > 0 || throw(DomainError(fade_out, "fade_out must be positive"))
    out = float.(x)
    n = size(out, 1)
    dur = n / fs
    for i in 1:n
        t = (i - 1) / fs
        gain = ramp(t / fade_in) * ramp((dur - t) / fade_out)
        for j in axes(out, 2)
            out[i, j] *= gain
        end
    end
    return out
end
