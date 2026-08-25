# Harmonices Mundi (~66 s, mono) -- render and play.
#
#     julia --project=. examples/harmonices_mundi.jl [outfile.wav]
#
# With an argument the piece is written to that WAV file as well as played.

using MusicOfTheSpheres

song = harmonices_mundi()

if !isempty(ARGS)
    save_wav(ARGS[1], song)
    @info "wrote $(round(length(song) / SAMPLE_RATE; digits = 1)) s to $(abspath(ARGS[1]))"
end

play(song)
