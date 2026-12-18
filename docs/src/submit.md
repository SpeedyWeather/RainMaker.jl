# Submit to the RainMaker challenge

Submit by creating a pull request that adds a julia script `file_name.jl`
to the folder `/submissions` of the repository. It contains exactly three things

```julia
author = "Kermit the Frog"
description = "rainy convection"    # a few words describing your setup
parameters = (
    convection_relative_humidity = 0.9,
    convection_time_scale = 2,
)
```

- `author::String`, your name
- `description::String`, a few words, used in the [List of submissions](@ref) and the [Leaderboard](@ref)
- `parameters::NamedTuple`, the parameters you change, see [Parameters](@ref) for names and allowed ranges.
  Parameters not listed keep their default values. For a single parameter
  don't forget the trailing comma `(co2 = 500,)` so that it's a `NamedTuple`.

The documentation then runs the challenge with your parameters
(see [`run_challenge`](@ref)) and ranks your submission.
Try it locally first with `run_challenge(parameters)` as in [Try it out](@ref).

## Rules

1. Only the parameters in [Parameters](@ref) can be changed, within their allowed range.
2. The simulation must remain stable over the 20-day period.
3. The total precipitation measured in Cape Town after the 5-day spin-up is what counts.
