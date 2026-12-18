using RainMaker
using SpeedyWeather
using Test

@testset "RainMaker.jl" begin

    @testset "RainGauge in a PrimitiveWetModel" begin
        spectral_grid = SpectralGrid(truncation=32, nlayers=5)
        rain_gauge = RainGauge(spectral_grid, lond=-1.25, latd=51.75)

        model = PrimitiveWetModel(spectral_grid)
        add!(model, rain_gauge)

        simulation = initialize!(model)
        model.feedback.verbose = false
        run!(simulation, period=Day(2))

        # one measurement per time step
        @test rain_gauge.measurement_counter > 0

        # rain and snow are separate and non-negative (accumulated)
        i = rain_gauge.measurement_counter
        @test all(rain_gauge.accumulated_rain_large_scale[1:i] .>= 0)
        @test all(rain_gauge.accumulated_rain_convection[1:i] .>= 0)
        @test all(rain_gauge.accumulated_snow_large_scale[1:i] .>= 0)
        @test all(rain_gauge.accumulated_snow_convection[1:i] .>= 0)

        # total precipitation includes both snow types
        @test maximum_precipitation(rain_gauge) ==
            maximum(rain_gauge.accumulated_rain_large_scale) +
            maximum(rain_gauge.accumulated_rain_convection) +
            maximum(rain_gauge.accumulated_snow_large_scale) +
            maximum(rain_gauge.accumulated_snow_convection)

        # gauge accumulates the same as SpeedyWeather's own accumulation in vars.output
        # (never reset without output), interpolated onto the gauge location
        for (vector, name) in (
                (rain_gauge.accumulated_rain_large_scale, :rain_large_scale),
                (rain_gauge.accumulated_rain_convection, :rain_convection),
                (rain_gauge.accumulated_snow_large_scale, :snow_large_scale),
                (rain_gauge.accumulated_snow_convection, :snow_convection),
            )
            accumulated = zeros(spectral_grid.NF, 1)
            RingGrids.interpolate!(accumulated, simulation.variables.output[name], rain_gauge.interpolator)
            @test vector[i] ≈ 1000 * accumulated[1] rtol = 1e-3 atol = 1e-4
        end
        @test maximum_precipitation(rain_gauge) > 0

        # clock information picked up from the simulation
        @test rain_gauge.Δt == Second(model.time_stepping.Δt_millisec)

        # printing doesn't error
        @test (show(devnull, rain_gauge); true)
    end

    @testset "reset! and skip!" begin
        spectral_grid = SpectralGrid(truncation=32, nlayers=5)
        rain_gauge = RainGauge(spectral_grid)

        rain_gauge.measurement_counter = 10
        rain_gauge.accumulated_rain_large_scale[1:10] .= 1:10
        rain_gauge.accumulated_rain_convection[1:10] .= 1:10
        rain_gauge.accumulated_snow_large_scale[1:10] .= 1:10
        rain_gauge.accumulated_snow_convection[1:10] .= 1:10

        gauge2 = skip(rain_gauge, 5*rain_gauge.Δt)
        @test gauge2.accumulated_rain_large_scale[5] == 0
        @test gauge2.accumulated_snow_large_scale[5] == 0
        @test gauge2.accumulated_snow_convection[5] == 0
        @test gauge2.accumulated_rain_convection[10] == 5

        # original untouched by non-mutating skip
        @test rain_gauge.accumulated_snow_large_scale[5] == 5

        RainMaker.reset!(rain_gauge)
        @test rain_gauge.measurement_counter == 0
        @test all(rain_gauge.accumulated_rain_large_scale .== 0)
        @test all(rain_gauge.accumulated_rain_convection .== 0)
        @test all(rain_gauge.accumulated_snow_large_scale .== 0)
        @test all(rain_gauge.accumulated_snow_convection .== 0)
    end

    @testset "Missing precipitation types measured as zero" begin
        # a dry model defines none of the four precipitation variables, the gauge
        # should record zeros throughout rather than error
        spectral_grid = SpectralGrid(truncation=32, nlayers=5)
        rain_gauge = RainGauge(spectral_grid)

        model = PrimitiveDryModel(spectral_grid)
        add!(model, rain_gauge)

        simulation = initialize!(model)
        model.feedback.verbose = false
        run!(simulation, period=Day(1))

        @test rain_gauge.measurement_counter > 0
        @test maximum_precipitation(rain_gauge) == 0
    end
    @testset "Location format" begin
        @test RainMaker.format_location(18.42, -33.92) == "33.92˚S, 18.42˚E"
        @test RainMaker.format_location(358.75, 51.75) == "51.75˚N, 1.25˚W"
        @test RainMaker.format_location(-80, 40.45) == "40.45˚N, 80.00˚W"
    end

    @testset "RainMaker challenge parameters" begin
        # defaults filled in, provided values kept
        p = RainMaker.all_parameters((co2 = 500,))
        @test length(p) == length(PARAMETERS) == 20
        @test p.co2 == 500
        @test p.relative_humidity_threshold == 0.95

        # unknown and out-of-range parameters are rejected
        @test_throws ArgumentError RainMaker.all_parameters((foo = 1,))
        @test_throws ArgumentError RainMaker.all_parameters((co2 = 1e5,))

        # defaults within their ranges
        @test all(p -> p.min <= p.default <= p.max, PARAMETERS)

        # parameters end up in the model
        model, rain_gauge = rainmaker_model((rotation = 6e-5, convection_time_scale = 2, cloud_albedo = 0.3))
        @test model.planet.rotation ≈ 6e-5
        @test model.convection.time_scale == Second(7200)
        @test model.radiation.shortwave.clouds.cloud_albedo ≈ 0.3
        @test rain_gauge.latd ≈ LOCATION.latd

        # short run
        rain_gauge = run_challenge((relative_humidity_threshold = 0.9,), period = Day(1))
        @test rain_gauge.measurement_counter > 0
    end
end
