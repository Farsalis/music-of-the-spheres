# Placing mono signals in time and in the stereo field.

"""
    pan_gains(pos::Real) -> Tuple{Float64,Float64}

Constant-power left and right gains for a source at `pos`, where `-1` is hard
left, `0` centre and `+1` hard right. The two gains satisfy `gl^2 + gr^2 == 1`,
so a source keeps its loudness as it moves across the field.

# Examples

```jldoctest
julia> gl, gr = pan_gains(0.0);

julia> round(gl^2 + gr^2; digits = 12)
1.0
```
"""
function pan_gains(pos::Real)
    α = (clamp(pos, -1, 1) + 1) * π / 4
    return (cos(α), sin(α))
end

"""
    pan(x::AbstractVector{<:Real}, pos::Real) -> Matrix{Float64}

Mono signal `x` placed at stereo position `pos`, returned as an
`length(x) x 2` matrix of left and right channels.
"""
function pan(x::AbstractVector{<:Real}, pos::Real)
    gl, gr = pan_gains(pos)
    return hcat(gl .* x, gr .* x)
end

"""
    stereo_pair(a, b; bleed = 0.3) -> Matrix{Float64}

Two mono signals placed opposite each other, `a` left and `b` right, each
bleeding into the other channel at amplitude `bleed` so both patterns stay
audible in both ears. The result is normalised by `1 + bleed`.
"""
function stereo_pair(a::AbstractVector{<:Real}, b::AbstractVector{<:Real}; bleed::Real=0.3)
    length(a) == length(b) ||
        throw(DimensionMismatch("channels differ in length: $(length(a)) vs $(length(b))"))
    0 <= bleed <= 1 || throw(DomainError(bleed, "bleed must lie in [0, 1]"))
    return hcat(a .+ bleed .* b, b .+ bleed .* a) ./ (1 + bleed)
end

"""
    place(x::AbstractVector{<:Real}, t0::Real, n::Integer; fs = SAMPLE_RATE)

A rendered segment `x` dropped into an otherwise silent buffer of `n` samples,
starting at `t0` seconds. Anything past the end of the buffer is truncated.
"""
function place(x::AbstractVector{<:Real}, t0::Real, n::Integer; fs::Real=SAMPLE_RATE)
    t0 >= 0 || throw(DomainError(t0, "t0 must be non-negative"))
    n >= 0 || throw(DomainError(n, "n must be non-negative"))
    buf = zeros(Float64, n)
    start = round(Int, t0 * fs) + 1
    start > n && return buf
    stop = min(start + length(x) - 1, n)
    buf[start:stop] .= @view x[1:(stop - start + 1)]
    return buf
end
