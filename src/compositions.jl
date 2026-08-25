# The two finished pieces, each a pure function of its arguments.
#
# Nothing here plays or writes anything: a composition returns a buffer, and the
# scripts in `examples/` decide what to do with it.

"""
    harmonices_mundi(; total_dur = 66.0, fs = SAMPLE_RATE) -> Vector{Float64}

*Harmonices Mundi*, roughly 66 seconds, mono.

An arch: layers accumulate over a permanent drone, peak when all five systems
sound together, then leave in reverse order.

| time | event |
|:-----|:------|
| 0 s | Neptune-Pluto glide drone; Pluto's wide sweep is the soloist throughout |
| 10 s | TRAPPIST-1 seven-voice glide pad enters |
| 22 s | Kepler-223 suspended chord swells in the mid register |
| 30 s | K2-138 sparse echoing plucks |
| 40 s | Jupiter moons octave shimmer: climax, all five systems sounding |
| 48 s | layers exit in reverse; the drone is alone by 58 s, then fades |

`total_dur` shortens or lengthens the piece against a fixed timeline, so values
below 66 truncate the form rather than compressing it. Useful for quick renders.
"""
function harmonices_mundi(; total_dur::Real=66.0, fs::Real=SAMPLE_RATE)
    total_dur > 0 || throw(DomainError(total_dur, "total_dur must be positive"))
    n = round(Int, total_dur * fs)
    t = (0:(n - 1)) ./ fs

    drone = system_glide_layer(NEPTUNE_PLUTO, total_dur; harmonics=(1.0, 0.4, 0.15), fs)
    trappist_pad = system_glide_layer(TRAPPIST_1, total_dur; harmonics=(1.0, 0.3, 0.1), fs)
    kepler_pad = system_glide_layer(KEPLER_223, total_dur; harmonics=(1.0, 0.3, 0.1), fs)
    shimmer = system_glide_layer(JUPITER_MOONS, total_dur; fs)
    plucks = orbit_layer(K2_138, total_dur; slowest_beat=3.0, fs)

    # Slow amplitude breathing keeps the sustained pads feeling alive
    breathing = 1 .+ 0.12 .* sin.(2π .* t ./ 13)

    song =
        0.30 .* swell.(t, 0.0, 64.0; rise=6.0, fall=10.0) .* drone .+
        0.25 .* swell.(t, 10.0, 56.0; rise=8.0, fall=8.0) .* breathing .* trappist_pad .+
        0.20 .* swell.(t, 22.0, 50.0; rise=8.0, fall=8.0) .* breathing .* kepler_pad .+
        0.30 .* swell.(t, 30.0, 54.0; rise=8.0, fall=8.0) .* plucks .+
        0.15 .* swell.(t, 40.0, 48.0; rise=6.0, fall=6.0) .* shimmer

    song = normalize_peak(add_space(song; fs))
    return fade_edges(song; fade_in=1.0, fade_out=4.0, fs)
end

"""
    musica_universalis(; total_dur = 124.0, fs = SAMPLE_RATE) -> Matrix{Float64}

*Musica Universalis*, roughly 124 seconds, stereo (`n x 2`).

The thesis: pitch and rhythm are the same phenomenon at different time scales. A
frequency of one cycle per 248 years, compressed by `2^39`, is a 70 Hz bass
note; compressed less, it is a slow pulse. The piece starts as rhythm,
accelerates continuously into pitch, blooms into the full resonant chorus, and
decelerates back into rhythm — a palindrome whose middle movement is resonance
capture, the migration that locks planets into mean-motion resonance.

| time | event |
|:-----|:------|
| 0 s | I: Neptune-Pluto pulse in its real 3:2, rate doubling every 3 s |
| 22 s | the pulse rate reaches the pitch itself; plucks fuse into the bass fifth |
| 30 s | II: TRAPPIST-1 voices enter low to high, detuned, each locking into resonance |
| 58 s | Kepler-223 suspended voices capture in the mid register |
| 75 s | III: K2-138 orbit plucks, a stacked-fifth arpeggio on the right |
| 78 s | Jupiter moons shimmer on the left: climax, one ratio as both rhythm and harmony |
| 90 s | peak; layers exit in reverse entry order |
| 104 s | Coda: the drone decelerates back into plucks, movement I reversed |
| 118 s | Pluto's lone pulses, then silence |

As with [`harmonices_mundi`](@ref), `total_dur` truncates a fixed timeline.
"""
function musica_universalis(; total_dur::Real=124.0, fs::Real=SAMPLE_RATE)
    total_dur > 0 || throw(DomainError(total_dur, "total_dur must be positive"))
    n = round(Int, total_dur * fs)
    t = (0:(n - 1)) ./ fs
    f_neptune, f_pluto = frequencies(NEPTUNE_PLUTO)   # ~105.7 Hz, ~70.3 Hz

    # Movement I: accelerando. Both rates double every τ_acc seconds, so the 3:2
    # holds at every instant and both voices fuse with their pitch at ~22 s.
    τ_acc = 3.0
    rate_pluto = 1 / 2.4                              # a pulse every 2.4 s at the start
    rate_neptune = rate_pluto * (NEPTUNE_PLUTO.periods[2] / NEPTUNE_PLUTO.periods[1])
    accelerando(rate0, cap) = t -> min(rate0 * 2.0^(t / τ_acc), cap)
    accel_pluto = pulse_train(accelerando(rate_pluto, f_pluto), f_pluto, 30.0; fs)
    accel_neptune = pulse_train(accelerando(rate_neptune, f_neptune), f_neptune, 30.0; fs)

    # Coda: the same gesture reversed, with a slightly faster time constant
    τ_dec = 2.5
    t_dec = 104.0
    decelerando(cap) = t -> cap * 2.0^(-t / τ_dec)
    coda_dur = total_dur - t_dec
    decel_pluto = pulse_train(decelerando(f_pluto), f_pluto, coda_dur; fs)
    decel_neptune = pulse_train(decelerando(f_neptune), f_neptune, coda_dur; fs)

    # The bass fifth the pulses fuse into. No detune: this pair was always in
    # tune with itself, it only changed time scale.
    drone = capture_voices(
        NEPTUNE_PLUTO,
        total_dur;
        t_ons=[20.0, 20.0],
        t_off=110.0,
        pans=[0.15, -0.15],
        harmonics=(1.0, 0.4, 0.15),
        slowest_orbit=16.0,
        detune=0.0,
        rise=6.0,
        fall=6.0,
        fs,
    )

    # Movement II: staggered detune-and-lock entries, lowest voice first
    trappist = capture_voices(
        TRAPPIST_1,
        total_dur;
        t_ons=[54.0, 50.0, 46.0, 42.0, 38.0, 34.0, 30.0],
        t_off=108.0,
        pans=collect(range(-0.8, 0.8; length=7)),
        harmonics=(1.0, 0.3, 0.1),
        detune=0.02,
        fs,
    )
    kepler = capture_voices(
        KEPLER_223,
        total_dur;
        t_ons=[64.0, 62.0, 60.0, 58.0],
        t_off=104.0,
        pans=[-0.3, -0.1, 0.1, 0.3],
        harmonics=(1.0, 0.3, 0.1),
        detune=0.02,
        fs,
    )

    # Movement III: the two bright systems complete the chorus
    jupiter = capture_voices(
        JUPITER_MOONS,
        total_dur;
        t_ons=[82.0, 80.0, 78.0],
        t_off=96.0,
        pans=[-0.7, -0.6, -0.5],
        detune=0.015,
        fall=6.0,
        fs,
    )
    k2_plucks = orbit_layer(K2_138, total_dur; slowest_beat=3.0, fs)
    k2 = pan(k2_plucks .* swell.(t, 75.0, 100.0), 0.6)

    # Pulse crossfades complement the drone's rise (20-26 s) and fall (104-110 s);
    # Neptune's decelerating pulses bow out early so Pluto gets the last word. The
    # crescendo compensates for the shorter, quieter grains near the fusion.
    accel_gain = (1 .+ 0.6 .* ramp.(t ./ 22.0)) .* (1 .- ramp.((t .- 20.0) ./ 6.0))
    decel_gain = ramp.((t .- t_dec) ./ 6.0)
    neptune_tail = 1 .- ramp.((t .- 114.0) ./ 4.0)
    pulses =
        accel_gain .* (
            pan(place(accel_pluto, 0.0, n; fs), -0.15) .+
            pan(place(accel_neptune, 0.0, n; fs), 0.15)
        ) .+
        decel_gain .* (
            pan(place(decel_pluto, t_dec, n; fs), -0.15) .+
            pan(place(decel_neptune, t_dec, n; fs) .* neptune_tail, 0.15)
        )

    breathing = 1 .+ 0.10 .* sin.(2π .* t ./ 13)
    song =
        0.45 .* pulses .+ 0.32 .* drone .+ 0.28 .* breathing .* trappist .+
        0.20 .* breathing .* kepler .+ 0.16 .* jupiter .+ 0.30 .* k2

    song = normalize_peak(add_space(song; fs))
    return fade_edges(song; fade_in=1.0, fade_out=3.0, fs)
end
