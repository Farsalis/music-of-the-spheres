# Musica Universalis (~124 s, stereo) -- render, write a WAV, then play.
#
#     julia --project=. examples/musica_universalis.jl [outfile.wav]
#
# Defaults to writing mmr_music.wav in the repository root.

using MusicOfTheSpheres

song = musica_universalis()

outfile = isempty(ARGS) ? joinpath(@__DIR__, "..", "mmr_music.wav") : ARGS[1]
save_wav(outfile, song)
@info "wrote $(round(size(song, 1) / SAMPLE_RATE; digits = 1)) s to $(abspath(outfile))"

play(song)
