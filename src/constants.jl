# Physical and audio constants shared by every layer of the package.

"""
    SAMPLE_RATE

Default sampling rate in hertz. Every synthesis function takes an `fs` keyword
that defaults to this value, so a whole piece can be rendered at another rate by
threading a single argument through.
"""
const SAMPLE_RATE = 44100

"""
    SECONDS_PER_DAY

Seconds in a mean solar day. Orbital periods are quoted in days in the
literature and stored in seconds here.
"""
const SECONDS_PER_DAY = 86_400.0

"""
    DAYS_PER_YEAR

Days in a Julian year, used to convert the long Neptune and Pluto periods.
"""
const DAYS_PER_YEAR = 365.25
