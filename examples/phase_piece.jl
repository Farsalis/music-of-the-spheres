# Orbital phasing (~56 s, stereo) -- no harmony, no progression; rhythm is the
# subject, after Reich's "Piano Phase".
#
#     julia --project=. examples/phase_piece.jl
#
#  0 s  Jupiter pair starts in unison, then drifts (full phase cycle 52 s)
#  8 s  Neptune-Pluto low pulse: an undetuned 3:2 heartbeat to measure drift against
# 18 s  K2-138 pair joins mid-drift in a higher register with sparser beats
# 44 s  K2-138 exits so the finale belongs to Jupiter
# 52 s  Jupiter pair clicks back into unison -- the arrival is the ending

using MusicOfTheSpheres

jupiter_beats = (2.0, 2.08)
k2_beats = (3.0, 3.25)

total_dur = realign_time(jupiter_beats...) + 4.0    # 52 s cycle plus a tail

jupiter_lr = stereo_pair(
    phase_pair(
        JUPITER_MOONS, total_dur; beat_a=jupiter_beats[1], beat_b=jupiter_beats[2]
    )...,
)
k2_lr = stereo_pair(
    phase_pair(K2_138, total_dur; beat_a=k2_beats[1], beat_b=k2_beats[2])...
)
pulse = orbit_layer(NEPTUNE_PLUTO, total_dur; note_dur=0.8, slowest_beat=4.0)

t = (0:(size(jupiter_lr, 1) - 1)) ./ SAMPLE_RATE

# Gain columns broadcast across both channels; the mono pulse sits centre
song =
    0.60 .* ramp.(t ./ 0.5) .* jupiter_lr .+ 0.35 .* swell.(t, 18.0, 44.0) .* k2_lr .+
    0.30 .* swell.(t, 8.0, total_dur - 2.0; rise=4.0, fall=4.0) .* pulse

song = fade_edges(normalize_peak(song); fade_in=0.5, fade_out=2.0)

play(song)
