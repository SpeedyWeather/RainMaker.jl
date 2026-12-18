using SpeedyWeather
using RainMaker
using Documenter
using Printf
using Dates

DocMeta.setdocmeta!(RainMaker, :DocTestSetup, :(using RainMaker); recursive=true)

using CairoMakie

# PARAMETERS TABLE
@info "Building parameters.md"
fmt(x::Real) = x == round(x) && abs(x) < 1e6 ? string(round(Int, x)) : string(x)
open(joinpath(@__DIR__, "src/parameters.md"), "w") do mdfile
    print(mdfile, read(joinpath(@__DIR__, "headers/parameters_header.md"), String))
    for p in RainMaker.PARAMETERS
        println(mdfile, "| `$(p.name)` | $(fmt(p.default)) | $(fmt(p.min)) – $(fmt(p.max)) | $(p.unit) | $(p.component) | $(p.description) |")
    end
end

# READ ALL SUBMISSIONS
submissions = sort(filter(x -> endswith(x, ".jl"), readdir(joinpath(@__DIR__, "../submissions"))))
const SKIP_START = RainMaker.SKIP_START

# RUN SUBMISSIONS
function run_submission(name::String, path::String)
    # evaluate submission in its own module to read author, description, parameters
    submission = Module()
    Base.include(submission, path)
    # invokelatest as the submission's globals are defined in a newer world age
    author, description, parameters = map(n -> Base.invokelatest(getglobal, submission, n), (:author, :description, :parameters))
    parameters isa NamedTuple || error("Submission $name: parameters has to be a NamedTuple, e.g. (a = 1, b = 2)")
    RainMaker.all_parameters(parameters)    # check names and ranges before running

    rain_gauge = run_challenge(parameters)
    RainMaker.skip!(rain_gauge, SKIP_START)  # discard spin-up

    save(joinpath(@__DIR__, "src", "submission_$name.png"), RainMaker.plot(rain_gauge, skip = SKIP_START))

    conv = maximum(rain_gauge.accumulated_rain_convection) + maximum(rain_gauge.accumulated_snow_convection)
    snow = maximum(rain_gauge.accumulated_snow_large_scale) + maximum(rain_gauge.accumulated_snow_convection)
    total_precip = maximum_precipitation(rain_gauge)
    share(x) = total_precip > 0 ? x / total_precip : 0.0

    return Dict(
        "author" => author,
        "description" => description,
        "parameters" => parameters,
        "total precipitation" => total_precip,
        "convection share" => share(conv),
        "snow share" => share(snow),
        "rank" => 0,
    )
end

all_submissions = Dict{String, Dict}()
for submission in submissions
    @info "Running submission $submission"
    name = String(split(submission, ".jl")[1])
    all_submissions[name] = run_submission(name, joinpath(@__DIR__, "..", "submissions", submission))
end

# rank by total precipitation
ranked_names = sort(collect(keys(all_submissions)), by = n -> all_submissions[n]["total precipitation"], rev = true)
for (i, name) in enumerate(ranked_names)
    all_submissions[name]["rank"] = i
end
nsubmissions = length(ranked_names)

changed(parameters) = isempty(parameters) ? "none" : join(["`$k = $(v)`" for (k, v) in pairs(parameters)], ", ")

# GENERATE SUBMISSIONS LIST
@info "Building submissions.md"
open(joinpath(@__DIR__, "src/submissions.md"), "w") do mdfile
    println(mdfile, read(joinpath(@__DIR__, "headers/submissions_header.md"), String))
    for name in ranked_names
        dict = all_submissions[name]
        println(mdfile, "## $(dict["author"]): $(dict["description"])\n")
        println(mdfile, "path: `/submissions/$name.jl`, rank: $(dict["rank"]). of $nsubmissions submissions, ",
            @sprintf("total precipitation: %.3f mm\n", dict["total precipitation"]))
        println(mdfile, "```julia")
        println(mdfile, read(joinpath(@__DIR__, "..", "submissions", "$name.jl"), String))
        println(mdfile, "```")
        println(mdfile, "![submission: $name](submission_$name.png)\n")
    end
end

# GENERATE LEADERBOARD
@info "Building leaderboard.md"
open(joinpath(@__DIR__, "src/leaderboard.md"), "w") do mdfile
    print(mdfile, read(joinpath(@__DIR__, "headers/leaderboard_header.md"), String))
    for name in ranked_names
        d = all_submissions[name]
        total_precip = @sprintf("%.3f", d["total precipitation"])
        convection_share = @sprintf("%.1f", 100 * d["convection share"])
        snow_share = @sprintf("%.1f", 100 * d["snow share"])
        println(mdfile, "| $(d["rank"]) | $(d["author"]) | $(d["description"]) | $total_precip | $convection_share | $snow_share | $(changed(d["parameters"])) |")
    end
end

makedocs(;
    modules=[RainMaker],
    authors="Milan Klöwer <milankloewer@gmx.de> and contributors",
    sitename="RainMaker.jl",
    format=Documenter.HTML(;
        canonical="https://speedyweather.github.io/RainMaker.jl",
        edit_link="main",
        assets=String[],
    ),
    pages=[
        "Home" => "index.md",
        "New to Julia?" => "new_to_julia.md",
        "RainGauge" => "rain_gauge.md",
        "RainMaker challenge" => [
            "Instructions" => "instructions.md",
            "Parameters" => "parameters.md",
            "Submit" => "submit.md",
            "Leaderboard" => "leaderboard.md",
            "List of submissions" => "submissions.md",
        ],
    ],
)

deploydocs(
    repo="github.com/SpeedyWeather/RainMaker.jl",
    devbranch="main",
    push_preview = true,
    versions = ["stable" => "v^", "v#.#.#", "dev" => "dev"],
)
