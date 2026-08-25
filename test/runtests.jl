using Test
using MusicOfTheSpheres

# The whole package is deterministic: no RNG is used anywhere, so every test
# below compares against exact or analytically known values.

@testset "MusicOfTheSpheres" begin
    @testset "orbital systems" begin
        @testset "construction and validation" begin
            system = OrbitalSystem("pair", [1, 2], [0, 0.1], 4)
            @test system isa OrbitalSystem{Float64}
            @test length(system) == 2
            @test system.periods == [1.0, 2.0]
            @test system.register == 4.0
            @test occursin("2 bodies", repr(system))

            @test_throws ArgumentError OrbitalSystem("bad", [1.0], [0.1, 0.2], 4.0)
            @test_throws ArgumentError OrbitalSystem("bad", Float64[], Float64[], 4.0)
            @test_throws DomainError OrbitalSystem("bad", [-1.0], [0.1], 4.0)
            @test_throws DomainError OrbitalSystem("bad", [1.0], [1.5], 4.0)
            @test_throws DomainError OrbitalSystem("bad", [1.0], [0.1], -4.0)
        end

        @testset "frequencies" begin
            @test frequencies([1.0, 2.0], 8.0) == [8.0, 4.0]
            @test frequencies(JUPITER_MOONS) == 2.0^26 ./ JUPITER_MOONS.periods
            @test frequencies(JUPITER_MOONS; register=2.0^27) ==
                2 .* frequencies(JUPITER_MOONS)
            @test_throws DomainError frequencies([1.0], -1.0)
            @test_throws DomainError frequencies([0.0], 1.0)
        end

        @testset "resonance ratios survive the register shift" begin
            # Pitch ratios must equal orbital frequency ratios, since that is the
            # entire premise of the package.
            jupiter = frequencies(JUPITER_MOONS)
            @test jupiter[1] / jupiter[3] ≈ 4 rtol = 0.02      # Io : Ganymede
            @test jupiter[2] / jupiter[3] ≈ 2 rtol = 0.02      # Europa : Ganymede

            neptune_pluto = frequencies(NEPTUNE_PLUTO)
            @test neptune_pluto[1] / neptune_pluto[2] ≈ 3 / 2 rtol = 0.01

            kepler = frequencies(KEPLER_223)
            @test kepler[1] ./ kepler ≈ [1, 4 / 3, 2, 8 / 3] rtol = 0.01
        end

        @testset "catalogue" begin
            @test keys(SYSTEMS) ==
                (:jupiter_moons, :trappist_1, :kepler_223, :k2_138, :neptune_pluto)
            @test all(system -> system isa OrbitalSystem, SYSTEMS)
            @test length(TRAPPIST_1) == 7
            @test NEPTUNE_PLUTO.eccentricities[2] == 0.2488   # Pluto stays untamed
        end

        @testset "orbit_durations" begin
            durations = orbit_durations(JUPITER_MOONS, 8.0)
            @test maximum(durations) == 8.0
            @test durations ./ durations[3] ≈
                JUPITER_MOONS.periods ./ JUPITER_MOONS.periods[3]
            @test_throws DomainError orbit_durations(JUPITER_MOONS, 0.0)
        end
    end

    @testset "envelopes" begin
        @test ramp(-1.0) == 0.0
        @test ramp(0.0) == 0.0
        @test ramp(2.0) == 1.0
        @test ramp(0.5) ≈ 0.5
        @test issorted(ramp.(range(0, 1; length=32)))

        @test swell(0.0, 10.0, 56.0) == 0.0
        @test swell(30.0, 10.0, 56.0) == 1.0
        @test swell(60.0, 10.0, 56.0) == 0.0
        @test_throws DomainError swell(0.0, 1.0, 2.0; rise=0.0)

        faded = fade_edges(ones(1000); fade_in=0.1, fade_out=0.1, fs=1000)
        @test length(faded) == 1000
        @test faded[1] == 0.0
        @test faded[end] < 0.01
        @test maximum(faded) ≈ 1.0
        stereo = fade_edges(ones(1000, 2); fade_in=0.1, fade_out=0.1, fs=1000)
        @test size(stereo) == (1000, 2)
        @test stereo[1, :] == [0.0, 0.0]
    end

    @testset "synthesis" begin
        @testset "midi_frequency" begin
            @test midi_frequency(69) == 440.0
            @test midi_frequency(81) ≈ 880.0
            @test midi_frequency(69) / midi_frequency(57) ≈ 2.0
        end

        @testset "pluck" begin
            note = pluck(440.0, 0.4)
            @test length(note) == round(Int, 0.4 * SAMPLE_RATE)
            @test all(abs.(note) .<= 1.0)
            @test note[1] == 0.0
            @test abs(note[end]) < 1e-6                       # release closes the note
            @test maximum(abs, pluck(440.0, 0.004)) > 0.1     # short grains stay audible
            @test_throws DomainError pluck(440.0, 0.0)
        end

        @testset "chord_wave" begin
            chord = chord_wave([220.0, 330.0]; dur=0.5)
            @test length(chord) == round(Int, 0.5 * SAMPLE_RATE)
            @test all(abs.(chord) .<= 1.0)
            @test chord_wave([220.0]; dur=0.5, harmonics=(1.0, 0.3)) !=
                chord_wave([220.0]; dur=0.5)
            @test_throws ArgumentError chord_wave(Float64[]; dur=0.5)
            @test_throws DomainError chord_wave([220.0]; dur=-1.0)
            # A series summing to zero is the one way to divide by zero here
            @test_throws ArgumentError chord_wave([220.0]; dur=0.5, harmonics=())
            @test_throws DomainError chord_wave([220.0]; dur=0.5, harmonics=(1.0, -1.0))
        end

        @testset "glide_voice" begin
            voice = glide_voice(220.0, 0.2, 4.0, 0.5)
            @test length(voice) == round(Int, 0.5 * SAMPLE_RATE)
            @test all(abs.(voice) .<= 1.0)
            # The scalar method is exactly the constant-frequency callable method
            @test voice == glide_voice(Returns(220.0), 0.2, 4.0, 0.5)
            # A circular orbit glides nowhere: it is a plain sine at base_freq.
            # Phase advances before the first sample is emitted, so the sine is
            # sampled from index 1 rather than 0.
            circular = glide_voice(100.0, 0.0, 4.0, 0.02)
            reference = sin.(2π * 100.0 .* (1:length(circular)) ./ SAMPLE_RATE)
            @test circular ≈ reference atol = 1e-6
            @test_throws DomainError glide_voice(220.0, 1.0, 4.0, 0.5)
            @test_throws DomainError glide_voice(220.0, 0.2, 0.0, 0.5)
            @test_throws ArgumentError glide_voice(220.0, 0.2, 4.0, 0.5; harmonics=())
            @test_throws DomainError glide_voice(
                220.0, 0.2, 4.0, 0.5; harmonics=(1.0, -1.0)
            )
            # Every layer built on these two inherits the guard, so no NaN can
            # reach a mix through the overtone normalisation
            @test all(isfinite, system_glide_layer(JUPITER_MOONS, 0.05))
            @test_throws DomainError system_glide_layer(
                JUPITER_MOONS, 0.05; harmonics=(1.0, -1.0)
            )
        end

        @testset "lock_freq" begin
            drifting = lock_freq(100.0, 0.02, 1.0; τ=0.5)
            @test drifting(0.0) ≈ 102.0                       # still detuned before t_on
            @test drifting(1.0) ≈ 102.0
            @test drifting(100.0) ≈ 100.0                     # locked long after
            @test drifting(1.5) < drifting(1.0)               # and approaching in between
            @test_throws DomainError lock_freq(100.0, 0.02, 1.0; τ=0.0)
        end

        @testset "pulse_train" begin
            train = pulse_train(Returns(4.0), 440.0, 1.0; max_note=0.1)
            @test length(train) == SAMPLE_RATE
            @test train[1] == 0.0                             # a pluck starts from silence
            @test count(!iszero, train) > 0
            # Four pulses a second means four attacks; count zero crossings of the
            # envelope by looking for silent gaps between grains.
            silent = train .== 0
            @test count(diff(silent) .== -1) == 4
            @test_throws DomainError pulse_train(Returns(4.0), 440.0, 1.0; max_note=0.0)
        end
    end

    @testset "stereo" begin
        @testset "pan_gains" begin
            for pos in (-1.0, -0.5, 0.0, 0.5, 1.0)
                gl, gr = pan_gains(pos)
                @test gl^2 + gr^2 ≈ 1.0                       # constant power
            end
            @test pan_gains(-1.0)[1] ≈ 1.0
            @test pan_gains(1.0)[2] ≈ 1.0
            @test pan_gains(-5.0) == pan_gains(-1.0)          # positions clamp
        end

        @testset "pan" begin
            stereo = pan([1.0, 2.0], 0.0)
            @test size(stereo) == (2, 2)
            @test stereo[:, 1] ≈ stereo[:, 2]
        end

        @testset "stereo_pair" begin
            paired = stereo_pair([1.0, 0.0], [0.0, 1.0]; bleed=0.5)
            @test size(paired) == (2, 2)
            @test paired[1, 1] ≈ 1 / 1.5
            @test paired[1, 2] ≈ 0.5 / 1.5
            @test paired[:, 1] ≈ reverse(paired[:, 2])        # symmetric inputs
            @test_throws DimensionMismatch stereo_pair([1.0], [1.0, 2.0])
            @test_throws DomainError stereo_pair([1.0], [1.0]; bleed=2.0)
        end

        @testset "place" begin
            @test place([1.0, 2.0], 1.0, 5; fs=1) == [0.0, 1.0, 2.0, 0.0, 0.0]
            @test place([1.0, 2.0], 0.0, 1; fs=1) == [1.0]    # truncated at the end
            @test place([1.0], 10.0, 5; fs=1) == zeros(5)     # entirely past the end
            @test_throws DomainError place([1.0], -1.0, 5)
        end
    end

    @testset "effects" begin
        @testset "add_space" begin
            dry = [1.0; zeros(999)]
            wet = add_space(dry; delays=(0.1,), feedback=0.5, mix=1.0, fs=1000)
            @test length(wet) == 1000
            @test wet[1] == 1.0                               # dry signal passes through
            @test wet[101] ≈ 0.5                              # first echo at the delay
            @test wet[201] ≈ 0.25                             # and its feedback

            stereo = add_space(ones(2000, 2); fs=1000)
            @test size(stereo) == (2000, 2)
            @test stereo[:, 1] != stereo[:, 2]                # channels decorrelate
            @test_throws DomainError add_space(dry; feedback=1.0)
            @test_throws ArgumentError add_space(ones(2000, 3); fs=1000)
        end

        @testset "normalize_peak" begin
            @test maximum(abs, normalize_peak([0.5, -0.25])) ≈ 1.0
            @test normalize_peak([0.5, -0.25]) ≈ [1.0, -0.5]
            @test normalize_peak([1.0, -2.0]; peak=0.5) ≈ [0.25, -0.5]
            @test normalize_peak(zeros(4)) == zeros(4)        # no NaN from a silent mix
            @test normalize_peak(Float64[]) == Float64[]
            @test_throws DomainError normalize_peak([1.0]; peak=0.0)
        end
    end

    @testset "layers" begin
        @testset "orbit_layer" begin
            layer = orbit_layer([1.0, 2.0], [440.0, 220.0], 4.0; slowest_beat=2.0)
            @test length(layer) == 4 * SAMPLE_RATE
            @test any(!iszero, layer)
            @test layer == orbit_layer([1.0, 2.0], [440.0, 220.0], 4.0; slowest_beat=2.0)
            @test length(orbit_layer(K2_138, 3.0)) == 3 * SAMPLE_RATE
            # A note still ringing at total_dur is clipped there, not dropped:
            # a pluck starts at 3.0 s and would run past the 3.2 s buffer end
            clipped = orbit_layer([1.0], [440.0], 3.2; note_dur=0.4, slowest_beat=1.0)
            @test any(!iszero, @view clipped[(round(Int, 3.0 * SAMPLE_RATE) + 1):end])
            @test_throws DimensionMismatch orbit_layer([1.0], [440.0, 220.0], 1.0)
            @test_throws ArgumentError orbit_layer(Float64[], Float64[], 1.0)
            @test_throws DomainError orbit_layer([0.0], [440.0], 1.0)
            @test_throws DomainError orbit_layer([1.0], [440.0], 1.0; slowest_beat=0.0)
        end

        @testset "pad_layer" begin
            chords = [[220.0], [330.0], [440.0]]
            pad = pad_layer(chords, 1.0; overlap=0.5)
            @test length(pad) == round(Int, (0.5 * 3 + 0.5) * SAMPLE_RATE)
            @test any(!iszero, pad)
            @test_throws ArgumentError pad_layer(Vector{Vector{Float64}}(), 1.0)
            @test_throws DomainError pad_layer(chords, 1.0; overlap=2.0)
        end

        @testset "system_glide_layer" begin
            layer = system_glide_layer(JUPITER_MOONS, 0.5)
            @test length(layer) == round(Int, 0.5 * SAMPLE_RATE)
            @test all(abs.(layer) .<= 1.0)
            # ecc_boost exaggerates the sweep but stays inside a bound orbit
            boosted = system_glide_layer(JUPITER_MOONS, 0.5; ecc_boost=200.0)
            @test boosted != layer
            @test all(isfinite, boosted)
            @test_throws DomainError system_glide_layer(JUPITER_MOONS, 0.5; ecc_boost=-1)
        end

        @testset "capture_voices" begin
            layer = capture_voices(
                JUPITER_MOONS, 0.5; t_ons=[0.0, 0.0, 0.0], t_off=10.0, pans=[-1.0, 0.0, 1.0]
            )
            @test size(layer) == (round(Int, 0.5 * SAMPLE_RATE), 2)
            @test all(abs.(layer) .<= 1.0)
            @test_throws DimensionMismatch capture_voices(
                JUPITER_MOONS, 0.5; t_ons=[0.0], t_off=10.0, pans=[-1.0, 0.0, 1.0]
            )
            @test_throws DimensionMismatch capture_voices(
                JUPITER_MOONS, 0.5; t_ons=[0.0, 0.0, 0.0], t_off=10.0, pans=[0.0]
            )
        end

        @testset "phase_pair and realign_time" begin
            a, b = phase_pair(JUPITER_MOONS, 2.0; beat_a=2.0, beat_b=2.08)
            @test length(a) == length(b) == 2 * SAMPLE_RATE
            @test a != b                                      # the copies have drifted
            @test realign_time(2.0, 2.08) ≈ 52.0
            @test realign_time(3.0, 3.25) ≈ 39.0
            @test_throws ArgumentError realign_time(2.0, 2.0)
        end
    end

    @testset "compositions" begin
        # Rendered short: the timeline is fixed, so this exercises the opening of
        # each piece without waiting two minutes.
        @testset "harmonices_mundi" begin
            song = harmonices_mundi(; total_dur=3.0)
            @test song isa Vector{Float64}
            @test length(song) == 3 * SAMPLE_RATE
            @test all(isfinite, song)
            @test maximum(abs, song) <= 1.0
            @test any(!iszero, song)
            @test_throws DomainError harmonices_mundi(; total_dur=0.0)
        end

        @testset "musica_universalis" begin
            song = musica_universalis(; total_dur=3.0)
            @test song isa Matrix{Float64}
            @test size(song) == (3 * SAMPLE_RATE, 2)
            @test all(isfinite, song)
            @test maximum(abs, song) <= 1.0
            @test any(!iszero, song)
            @test_throws DomainError musica_universalis(; total_dur=0.0)
        end
    end

    @testset "package hygiene" begin
        exported = filter(!=(nameof(MusicOfTheSpheres)), names(MusicOfTheSpheres))
        @test length(exported) == 37

        @testset "every export is documented" begin
            documented = Docs.meta(MusicOfTheSpheres)
            undocumented = filter(exported) do sym
                return !haskey(documented, Docs.Binding(MusicOfTheSpheres, sym))
            end
            @test undocumented == Symbol[]
        end

        @testset "docstring examples still hold" begin
            # No Documenter dependency: pull every `jldoctest` block out of the
            # docstrings, evaluate each `julia>` line and compare against the
            # recorded output, so a worked example cannot rot unnoticed.
            checked = 0
            for (_, multidoc) in Docs.meta(MusicOfTheSpheres), sig in multidoc.order
                text = join(
                    filter(s -> s isa AbstractString, collect(multidoc.docs[sig].text)), ""
                )
                for block in eachmatch(r"```jldoctest\n(.*?)```"s, text)
                    lines = split(block.captures[1], "\n")
                    i = firstindex(lines)
                    while i <= lastindex(lines)
                        if !startswith(lines[i], "julia> ")
                            i += 1
                            continue
                        end
                        expr = strip(chopprefix(lines[i], "julia> "))
                        i += 1
                        expected = String[]
                        while i <= lastindex(lines) &&
                              !startswith(lines[i], "julia> ") &&
                              !isempty(strip(lines[i]))
                            push!(expected, rstrip(lines[i]))
                            i += 1
                        end
                        value = include_string(Main, String(expr))
                        shown = if endswith(expr, ";")
                            ""
                        else
                            sprint(show, MIME"text/plain"(), value)
                        end
                        @test rstrip(shown) == rstrip(join(expected, "\n"))
                        checked += 1
                    end
                end
            end
            @test checked == 11                               # the extractor found them all
        end

        @testset "no method ambiguities" begin
            ambiguities = Test.detect_ambiguities(MusicOfTheSpheres)
            @test ambiguities == Tuple{Method,Method}[]
        end

        @testset "no unbound type parameters" begin
            @test Test.detect_unbound_args(MusicOfTheSpheres) == Method[]
        end
    end
end
