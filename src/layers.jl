# Whole systems turned into one buffer: a rhythm, a pad, a chorus of glides.

"""
    orbit_layer(periods, freqs, total_dur; note_dur = 0.4, slowest_beat = 2.0,
                decay = 6.0, fs = SAMPLE_RATE) -> Vector{Float64}

Each body plucks once per compressed orbit, so the resonance chain of the system
*is* the rhythm. The slowest body plucks every `slowest_beat` seconds and the
others keep their true ratios to it.

`periods` and `freqs` must have equal length; pass an
[`OrbitalSystem`](@ref) instead to take both from the catalogue. A note still
ringing at `total_dur` is truncated there rather than dropped, so the layer
sounds right up to its last sample.
"""
function orbit_layer(
    periods::AbstractVector{<:Real},
    freqs::AbstractVector{<:Real},
    total_dur::Real;
    note_dur::Real=0.4,
    slowest_beat::Real=2.0,
    decay::Real=6.0,
    fs::Real=SAMPLE_RATE,
)
    length(periods) == length(freqs) || throw(
        DimensionMismatch(
            "got $(length(periods)) periods and $(length(freqs)) " * "frequencies"
        ),
    )
    isempty(periods) && throw(ArgumentError("`periods` must hold at least one body"))
    all(>(0), periods) || throw(DomainError(periods, "orbital periods must be positive"))
    slowest_beat > 0 || throw(DomainError(slowest_beat, "slowest_beat must be positive"))
    time_scale = slowest_beat / maximum(periods)
    buf = zeros(Float64, max(round(Int, total_dur * fs), 0))
    for (period, freq) in zip(periods, freqs)
        note = pluck(freq, note_dur; decay, fs) ./ length(periods)
        beat = period * time_scale
        for t0 in 0:beat:total_dur
            start = round(Int, t0 * fs) + 1
            start > length(buf) && break
            stop = min(start + length(note) - 1, length(buf))   # clip at the last sample
            buf[start:stop] .+= @view note[1:(stop - start + 1)]
        end
    end
    return buf
end

"""
    orbit_layer(system::OrbitalSystem, total_dur; register = system.register, kwargs...)

Plucked rhythm layer for a catalogue system, using its own periods and register.
"""
function orbit_layer(
    system::OrbitalSystem, total_dur::Real; register::Real=system.register, kwargs...
)
    return orbit_layer(system.periods, frequencies(system; register), total_dur; kwargs...)
end

"""
    pad_layer(chords, chord_dur; overlap = 1.0, harmonics = (1.0,), fs = SAMPLE_RATE)

A sequence of sustained chords crossfading into one another every
`chord_dur - overlap` seconds.

`chords` is a vector of frequency vectors, so systems can be mixed freely within
one progression. The returned buffer runs
`(chord_dur - overlap) * length(chords) + overlap` seconds.
"""
function pad_layer(
    chords::AbstractVector{<:AbstractVector{<:Real}},
    chord_dur::Real;
    overlap::Real=1.0,
    harmonics::Tuple{Vararg{Real}}=(1.0,),
    fs::Real=SAMPLE_RATE,
)
    isempty(chords) && throw(ArgumentError("`chords` must hold at least one chord"))
    0 < overlap < chord_dur ||
        throw(DomainError(overlap, "overlap must satisfy 0 < overlap < chord_dur"))
    step = chord_dur - overlap
    total = step * length(chords) + overlap
    buf = zeros(Float64, round(Int, total * fs))
    for (k, chord_freqs) in enumerate(chords)
        chord = chord_wave(
            chord_freqs; dur=chord_dur, attack=overlap, release=overlap, harmonics, fs
        )
        start = round(Int, (k - 1) * step * fs) + 1
        stop = min(start + length(chord) - 1, length(buf))
        buf[start:stop] .+= @view chord[1:(stop - start + 1)]
    end
    return buf
end

"""
    system_glide_layer(system::OrbitalSystem, dur; register = system.register,
                       harmonics = (1.0,), slowest_orbit = 8.0, ecc_boost = 1.0,
                       fs = SAMPLE_RATE) -> Vector{Float64}

Every body of `system` sounding at once as a [`glide_voice`](@ref), summed and
normalised by the number of bodies.

The compressed orbit durations preserve the true resonance ratios: the slowest
body completes one glide cycle every `slowest_orbit` seconds. `ecc_boost`
exaggerates the pitch sweep of near-circular orbits, clamped to a physically
meaningful eccentricity below 0.9.
"""
function system_glide_layer(
    system::OrbitalSystem,
    dur::Real;
    register::Real=system.register,
    harmonics::Tuple{Vararg{Real}}=(1.0,),
    slowest_orbit::Real=8.0,
    ecc_boost::Real=1.0,
    fs::Real=SAMPLE_RATE,
)
    ecc_boost >= 0 || throw(DomainError(ecc_boost, "ecc_boost must be non-negative"))
    freqs = frequencies(system; register)
    durations = orbit_durations(system, slowest_orbit)
    buf = zeros(Float64, max(round(Int, dur * fs), 0))
    for (freq, ecc, orbit_dur) in zip(freqs, system.eccentricities, durations)
        buf .+= glide_voice(
            freq, clamp(ecc * ecc_boost, 0.0, 0.9), orbit_dur, dur; harmonics, fs
        )
    end
    return buf ./ length(system)
end

"""
    capture_voices(system::OrbitalSystem, dur; t_ons, t_off, pans,
                   register = system.register, harmonics = (1.0,), slowest_orbit = 8.0,
                   detune = 0.02, τ_lock = 3.0, rise = 4.0, fall = 8.0,
                   fs = SAMPLE_RATE) -> Matrix{Float64}

A whole system entering voice by voice as a stereo `n x 2` layer: body `j`
enters at `t_ons[j]` detuned by `±detune`, slides onto its true frequency with
time constant `τ_lock`, sits at stereo position `pans[j]`, and leaves by
`t_off`.

Successive voices approach from alternating sides, sharp then flat, so the
beating of an entry is audible against the voices already locked. `t_ons` and
`pans` must each hold one entry per body.
"""
function capture_voices(
    system::OrbitalSystem,
    dur::Real;
    t_ons::AbstractVector{<:Real},
    t_off::Real,
    pans::AbstractVector{<:Real},
    register::Real=system.register,
    harmonics::Tuple{Vararg{Real}}=(1.0,),
    slowest_orbit::Real=8.0,
    detune::Real=0.02,
    τ_lock::Real=3.0,
    rise::Real=4.0,
    fall::Real=8.0,
    fs::Real=SAMPLE_RATE,
)
    nbodies = length(system)
    length(t_ons) == nbodies ||
        throw(DimensionMismatch("got $(length(t_ons)) entry times for $nbodies bodies"))
    length(pans) == nbodies ||
        throw(DimensionMismatch("got $(length(pans)) pan positions for $nbodies bodies"))
    n = max(round(Int, dur * fs), 0)
    t = (0:(n - 1)) ./ fs
    buf = zeros(Float64, n, 2)
    freqs = frequencies(system; register)
    durations = orbit_durations(system, slowest_orbit)
    for (j, (freq, ecc, orbit_dur, t_on, pos)) in
        enumerate(zip(freqs, system.eccentricities, durations, t_ons, pans))
        δ = detune * (isodd(j) ? 1 : -1)           # alternate sharp and flat approaches
        voice = glide_voice(
            lock_freq(freq, δ, t_on; τ=τ_lock), ecc, orbit_dur, dur; harmonics, fs
        )
        voice .*= swell.(t, t_on, t_off; rise, fall)
        gl, gr = pan_gains(pos)
        buf[:, 1] .+= gl .* voice
        buf[:, 2] .+= gr .* voice
    end
    return buf ./ nbodies
end

"""
    phase_pair(periods, freqs, dur; beat_a, beat_b, note_dur = 0.4, fs = SAMPLE_RATE)

Two copies of the same orbit pattern, one slightly slower than the other, in the
manner of Reich's *Piano Phase*.

Both copies keep the true resonance ratios internally; the only detuning is
between the copies, which start in unison, drift apart and realign after
[`realign_time`](@ref)`(beat_a, beat_b)` seconds. Returns the two mono buffers,
ready for [`stereo_pair`](@ref).
"""
function phase_pair(
    periods::AbstractVector{<:Real},
    freqs::AbstractVector{<:Real},
    dur::Real;
    beat_a::Real,
    beat_b::Real,
    note_dur::Real=0.4,
    fs::Real=SAMPLE_RATE,
)
    a = orbit_layer(periods, freqs, dur; note_dur, slowest_beat=beat_a, fs)
    b = orbit_layer(periods, freqs, dur; note_dur, slowest_beat=beat_b, fs)
    return a, b
end

"""
    phase_pair(system::OrbitalSystem, dur; register = system.register, kwargs...)

Phasing pair built from a catalogue system's own periods and register.
"""
function phase_pair(
    system::OrbitalSystem, dur::Real; register::Real=system.register, kwargs...
)
    return phase_pair(system.periods, frequencies(system; register), dur; kwargs...)
end

"""
    realign_time(beat_a::Real, beat_b::Real) -> Float64

Seconds after which two patterns beating every `beat_a` and `beat_b` seconds
return to unison, i.e. when the slower copy has lost exactly one beat.

# Examples

```jldoctest
julia> round(realign_time(2.0, 2.08); digits = 6)
52.0
```
"""
function realign_time(beat_a::Real, beat_b::Real)
    beat_a == beat_b &&
        throw(ArgumentError("identical beats never drift apart, so never realign"))
    return beat_a * beat_b / (beat_b - beat_a)
end
