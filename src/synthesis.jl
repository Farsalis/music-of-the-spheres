# Single-voice sound primitives: one pluck, one chord, one gliding tone.

"""
    midi_frequency(note::Real) -> Float64

Frequency in hertz of a MIDI note number in 12-tone equal temperament, where
note 69 is A4 = 440 Hz.

Provided for reference tones alongside the orbital pitches; nothing in the
compositions is tuned this way.

# Examples

```jldoctest
julia> midi_frequency(69)
440.0

julia> round(midi_frequency(60); digits = 2)
261.63
```
"""
midi_frequency(note::Real) = 440.0 * 2.0^((note - 69) / 12)

# Sum of `harmonics` overtone amplitudes evaluated at `phase`, unnormalised.
function harmonic_sample(phase::Real, harmonics::Tuple{Vararg{Real}})
    s = 0.0
    for (k, a) in enumerate(harmonics)
        s += a * sin(k * phase)
    end
    return s
end

# The divisor that brings an overtone series back to unit amplitude. Checked
# rather than used blindly: a series summing to zero would otherwise divide by
# zero and push NaN silently through every layer built on it.
function harmonic_sum(harmonics::Tuple{Vararg{Real}})
    isempty(harmonics) &&
        throw(ArgumentError("`harmonics` must hold at least one amplitude"))
    total = sum(harmonics)
    total > 0 ||
        throw(DomainError(harmonics, "harmonic amplitudes must sum to a positive value"))
    return total
end

"""
    pluck(freq::Real, note_dur::Real; decay = 6.0, fs = SAMPLE_RATE) -> Vector{Float64}

One short plucked note at `freq`: a sine with a fast attack and an exponential
decay over `note_dur` seconds.

The attack and release shrink with the note, so grains a few milliseconds long
(the fused end of a [`pulse_train`](@ref)) still reach useful amplitude instead
of being ramped away.
"""
function pluck(freq::Real, note_dur::Real; decay::Real=6.0, fs::Real=SAMPLE_RATE)
    note_dur > 0 || throw(DomainError(note_dur, "note_dur must be positive"))
    n = round(Int, note_dur * fs)
    t = (0:(n - 1)) ./ fs
    edge = min(0.02, note_dur / 6)
    env =
        ramp.(t ./ edge) .* exp.(-decay .* t ./ note_dur) .* ramp.((note_dur .- t) ./ edge)
    return sin.(2π * freq .* t) .* env
end

"""
    chord_wave(freqs; dur, attack = 0.02, release = 0.05, harmonics = (1.0,),
               fs = SAMPLE_RATE) -> Vector{Float64}

Every frequency in `freqs` sounded together for `dur` seconds, normalised to
unit peak amplitude and shaped by a raised-cosine attack and release.

`harmonics` gives the amplitudes of the overtone series `(f, 2f, 3f, ...)`, so
`(1.0, 0.3, 0.1)` warms up the pure sine of the default `(1.0,)`. Its amplitudes
must sum to a positive value, since that sum is the normalising divisor.
"""
function chord_wave(
    freqs::AbstractVector{<:Real};
    dur::Real,
    attack::Real=0.02,
    release::Real=0.05,
    harmonics::Tuple{Vararg{Real}}=(1.0,),
    fs::Real=SAMPLE_RATE,
)
    isempty(freqs) && throw(ArgumentError("`freqs` must hold at least one frequency"))
    dur > 0 || throw(DomainError(dur, "dur must be positive"))
    attack > 0 || throw(DomainError(attack, "attack must be positive"))
    release > 0 || throw(DomainError(release, "release must be positive"))
    scale = harmonic_sum(harmonics)
    n = round(Int, dur * fs)
    t = (0:(n - 1)) ./ fs
    out = zeros(Float64, n)
    for f in freqs, (k, a) in enumerate(harmonics)
        out .+= a .* sin.(2π * k * f .* t)
    end
    out ./= length(freqs) * scale
    out .*= ramp.(t ./ attack) .* ramp.((dur .- t) ./ release)
    return out
end

"""
    glide_voice(base_freq, ecc, orbit_dur, dur; harmonics = (1.0,), fs = SAMPLE_RATE)

One continuous tone whose pitch follows the body's angular velocity around its
elliptical orbit: high at perihelion, low at aphelion, exactly as Kepler's
second law prescribes. Returns `round(Int, dur * fs)` samples.

`base_freq` is either a number or a callable `t -> frequency`, which is how the
detune-and-lock entries of [`lock_freq`](@ref) drift a voice onto its true
pitch. `orbit_dur` is the compressed duration of one revolution in seconds, and
`ecc` the orbital eccentricity in `[0, 1)`. Because the pitch varies, phase is
accumulated sample by sample rather than evaluated from a closed form.
"""
function glide_voice(
    base_freq_fn,
    ecc::Real,
    orbit_dur::Real,
    dur::Real;
    harmonics::Tuple{Vararg{Real}}=(1.0,),
    fs::Real=SAMPLE_RATE,
)
    0 <= ecc < 1 || throw(DomainError(ecc, "eccentricity must lie in [0, 1)"))
    orbit_dur > 0 || throw(DomainError(orbit_dur, "orbit_dur must be positive"))
    mean_motion = 2π / orbit_dur
    θ = 0.0
    phase = 0.0
    gain = 1 / harmonic_sum(harmonics)
    out = Vector{Float64}(undef, max(round(Int, dur * fs), 0))
    for i in eachindex(out)
        ω = mean_motion * (1 + ecc * cos(θ))^2 / (1 - ecc^2)^(3 / 2)
        θ += ω / fs
        phase += 2π * base_freq_fn((i - 1) / fs) * (ω / mean_motion) / fs
        out[i] = harmonic_sample(phase, harmonics) * gain
    end
    return out
end

function glide_voice(base_freq::Real, ecc::Real, orbit_dur::Real, dur::Real; kwargs...)
    return glide_voice(Returns(float(base_freq)), ecc, orbit_dur, dur; kwargs...)
end

"""
    lock_freq(freq::Real, detune::Real, t_on::Real; τ = 3.0) -> Function

Frequency function that starts at `freq * (1 + detune)` and relaxes onto `freq`
with time constant `τ` once `t_on` has passed.

Fed to [`glide_voice`](@ref) it sonifies capture into resonance: beating that
slows down and resolves into consonance, the way orbital migration locks a
planet into a mean-motion resonance.
"""
function lock_freq(freq::Real, detune::Real, t_on::Real; τ::Real=3.0)
    τ > 0 || throw(DomainError(τ, "τ must be positive"))
    return t -> freq * (1 + detune * exp(-max(t - t_on, 0.0) / τ))
end

"""
    pulse_train(rate_fn, pitch::Real, dur::Real; max_note = 0.5, fs = SAMPLE_RATE)

Plucks at `pitch` scheduled by an integer-crossing phase accumulator driven by
`rate_fn(t)`, the pulse rate in hertz at time `t`.

This is the thesis of the package in one function: when `rate_fn` climbs into
the audio range the individual plucks fuse into a continuous tone at `pitch`,
and rhythm becomes pitch without a seam. Run forwards it is an accelerando, run
backwards a decelerando that dissolves a drone back into a beat.
"""
function pulse_train(
    rate_fn, pitch::Real, dur::Real; max_note::Real=0.5, fs::Real=SAMPLE_RATE
)
    max_note > 0 || throw(DomainError(max_note, "max_note must be positive"))
    buf = zeros(Float64, max(round(Int, dur * fs), 0))
    θ = 1.0                                        # fire a pluck on the downbeat
    for i in eachindex(buf)
        rate = rate_fn((i - 1) / fs)
        θ += rate / fs
        if θ >= 1.0
            θ -= 1.0
            note = pluck(pitch, min(max_note, 0.9 / max(rate, 1e-9)); fs)
            stop = min(i + length(note) - 1, length(buf))
            buf[i:stop] .+= @view note[1:(stop - i + 1)]
        end
    end
    return buf
end
