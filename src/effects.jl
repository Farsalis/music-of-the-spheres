# Whole-mix processing: space, and levelling.

"""
    add_space(x::AbstractVector{<:Real}; delays = (0.211, 0.337), feedback = 0.4,
              mix = 0.35, fs = SAMPLE_RATE) -> Vector{Float64}

Simple comb reverb: two feedback delay lines at mutually prime intervals, mixed
back in at `mix`, give the mono signal `x` a sense of space without a full
convolution.
"""
function add_space(
    x::AbstractVector{<:Real};
    delays::Tuple{Vararg{Real}}=(0.211, 0.337),
    feedback::Real=0.4,
    mix::Real=0.35,
    fs::Real=SAMPLE_RATE,
)
    isempty(delays) && throw(ArgumentError("`delays` must hold at least one delay"))
    0 <= feedback < 1 || throw(DomainError(feedback, "feedback must lie in [0, 1)"))
    wet = zeros(Float64, length(x))
    for d in delays
        d > 0 || throw(DomainError(d, "delays must be positive"))
        nd = round(Int, d * fs)
        y = Vector{Float64}(x)
        for i in (nd + 1):length(y)
            y[i] += feedback * y[i - nd]
        end
        wet .+= y .- x
    end
    return x .+ mix .* wet ./ length(delays)
end

"""
    add_space(x::AbstractMatrix{<:Real}; channel_delays = ((0.211, 0.337), (0.223, 0.349)),
              feedback = 0.4, mix = 0.35, fs = SAMPLE_RATE) -> Matrix{Float64}

Comb reverb applied per channel of an `n x channels` signal. Giving each channel
its own delay times decorrelates the two reverb tails and widens the field.
"""
function add_space(
    x::AbstractMatrix{<:Real};
    channel_delays::Tuple{Vararg{Tuple{Vararg{Real}}}}=((0.211, 0.337), (0.223, 0.349)),
    feedback::Real=0.4,
    mix::Real=0.35,
    fs::Real=SAMPLE_RATE,
)
    size(x, 2) <= length(channel_delays) || throw(
        ArgumentError(
            "got $(size(x, 2)) channels but $(length(channel_delays)) delay settings"
        ),
    )
    out = similar(x, Float64)
    for j in axes(x, 2)
        out[:, j] = add_space(view(x, :, j); delays=channel_delays[j], feedback, mix, fs)
    end
    return out
end

"""
    normalize_peak(x::AbstractArray{<:Real}; peak = 1.0)

Signal scaled so its largest absolute sample equals `peak`. An all-zero or empty
signal is returned unchanged rather than producing `NaN`, which matters when a
composition is rendered too short for any of its layers to have entered.
"""
function normalize_peak(x::AbstractArray{<:Real}; peak::Real=1.0)
    peak > 0 || throw(DomainError(peak, "peak must be positive"))
    scale = isempty(x) ? 0.0 : maximum(abs, x)
    return scale == 0 ? float.(x) : x .* (peak / scale)
end
