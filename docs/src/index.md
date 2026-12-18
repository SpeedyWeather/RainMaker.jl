```@meta
CurrentModule = RainMaker
```

# RainMaker

Documentation for [RainMaker](https://github.com/SpeedyWeather/RainMaker.jl),
a repository to measure precipitation inside a
[SpeedyWeather.jl](https://github.com/SpeedyWeather/SpeedyWeather.jl) simulation
and the RainMaker challenge: make it rain in Cape Town, South Africa, in the middle
of the dry season by changing 20 parameters of the model's physics.


Contents

- [Installation](@ref)
- [New to Julia?](@ref)
- [RainGauge](@ref)
- [RainMaker instructions](@ref)
- [Parameters](@ref)
- [Submit to the RainMaker challenge](@ref)
- [RainMaker leaderboard](@ref)
- [List of submissions](@ref)

Older versions of the documentation correspond to previous challenges used
for teaching, may have different rules, but can be looked up as an archive
of submissions to the RainMaker challenge.

- [__RainMaker.jl v0.2.3__: JuliaCon 2025, Pittsburgh PA, USA, 2025](https://speedyweather.github.io/RainMaker.jl/v0.2.3/leaderboard/)
- [__RainMaker.jl v0.2.1__: JuliaEO 2025, Terceira Island, Azores, January 2025](https://speedyweather.github.io/RainMaker.jl/v0.2.1/leaderboard/)
- [__RainMaker.jl v0.1.1__: Intelligent Earth CDT, Oxford, November 2024](https://speedyweather.github.io/RainMaker.jl/v0.1.1/leaderboard/)

## Installation

[RainMaker.jl](https://github.com/SpeedyWeather/RainMaker.jl) is an official
Julia package, so to install the latest version you can simply type

```julia
julia> ] add RainMaker
```

Where `]` opens Julia's package manager [Pkg.jl](https://pkgdocs.julialang.org/v1/)
which changes the prompt to `(@v1.12) pkg>`, exit the package manager with backspace.
Pkg.jl is also a package itself, so you can alternatively do

```julia
using Pkg
Pkg.add("RainMaker")
```

RainMaker.jl depends on (among others)

- [SpeedyWeather.jl](https://github.com/SpeedyWeather/SpeedyWeather.jl)
- [Makie.jl](https://github.com/MakieOrg/Makie.jl) and its backend [CairoMakie](https://docs.makie.org/stable/explanations/backends/cairomakie) for plotting

While they are automatically installed, you will also want to install
SpeedyWeather explicitly via

```julia
julia> ] add SpeedyWeather
```

or, again, `using Pkg; Pkg.add("SpeedyWeather")`. So that 

```julia
using SpeedyWeather
```

also just works as dependencies are otherwise hidden for direct usage.


