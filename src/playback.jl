# Getting a finished buffer out of Julia: to the speakers, or to disk.

"""
    play(x::AbstractVecOrMat{<:Real}; fs = SAMPLE_RATE) -> nothing

Play a rendered signal on the default audio device, blocking until it finishes.

`x` is a mono vector or an `n x channels` matrix; the stream is opened with as
many output channels as `x` has. Requires a working PortAudio output device.
"""
function play(x::AbstractVecOrMat{<:Real}; fs::Real=SAMPLE_RATE)
    channels = size(x, 2)
    PortAudioStream(0, channels; samplerate=Float64(fs)) do stream
        return write(stream, x)
    end
    return nothing
end

"""
    save_wav(path::AbstractString, x::AbstractVecOrMat{<:Real}; fs = SAMPLE_RATE,
             nbits = 16, headroom = 0.99) -> String

Write a rendered signal to `path` as a PCM WAV file and return the path.

`headroom` scales the signal below full scale before quantisation, leaving room
for the inter-sample peaks that clip on conversion.
"""
function save_wav(
    path::AbstractString,
    x::AbstractVecOrMat{<:Real};
    fs::Real=SAMPLE_RATE,
    nbits::Integer=16,
    headroom::Real=0.99,
)
    0 < headroom <= 1 || throw(DomainError(headroom, "headroom must lie in (0, 1]"))
    wavwrite(headroom .* x, path; Fs=Int(fs), nbits, compression=WAVE_FORMAT_PCM)
    return path
end
