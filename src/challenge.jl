export PARAMETERS, LOCATION, rainmaker_model, run_challenge

"""
A tunable parameter of the RainMaker challenge with its default value,
the allowed range `[min, max]`, unit, the SpeedyWeather component it belongs to
and a short description. Fields are
$(TYPEDFIELDS)"""
struct Parameter
    "Name of the parameter as used in `parameters = (name = value, ...)`"
    name::Symbol
    "Default value"
    default::Float64
    "Minimum allowed value"
    min::Float64
    "Maximum allowed value"
    max::Float64
    "Unit"
    unit::String
    "SpeedyWeather component the parameter belongs to"
    component::String
    "Short description"
    description::String
end

"""Location of the rain gauge for the RainMaker challenge."""
const LOCATION = (lond = 18.42, latd = -33.92, name = "Cape Town, South Africa")

"""Resolution of the RainMaker challenge, passed on to `SpectralGrid`."""
const RESOLUTION = (truncation = 32, nlayers = 8)

"""Simulation period of the RainMaker challenge, including the spin-up `SKIP_START`."""
const PERIOD = Day(30)

"""Spin-up period at the start of the simulation that is not counted towards precipitation."""
const SKIP_START = Day(5)

"""The tunable parameters of the RainMaker challenge, see [`Parameter`](@ref).
Every other aspect of the model setup is fixed."""
const PARAMETERS = (
    # LARGE-SCALE CONDENSATION
    Parameter(:relative_humidity_threshold, 0.95, 0.7, 1, "1", "Large-scale condensation",
        "Relative humidity above which water vapour condenses into large-scale rain/snow"),
    Parameter(:reevaporation, 30, 0, 100, "1/(kg/kg)",  "Large-scale condensation",
        "Efficiency with which falling large-scale precipitation re-evaporates in dry layers below"),
    Parameter(:condensation_time_scale, 3, 1, 10, "Δt", "Large-scale condensation",
        "Time scale (in time steps) over which supersaturation is removed"),

    # CONVECTION
    Parameter(:convection_time_scale, 4, 1, 24, "hours", "Convection",
        "Relaxation time scale of the Betts-Miller convection towards its reference profile"),
    Parameter(:convection_relative_humidity, 0.7, 0.5, 1, "1", "Convection",
        "Relative humidity of the convective reference profile, higher dries the atmosphere less"),
    Parameter(:surface_entrainment, 0.5, 0, 1, "1", "Convection",
        "Rate at which environmental air is mixed into rising convective parcels near the surface"),
    Parameter(:entrainment_sigma, 0.5, 0, 0.9, "1", "Convection",
        "Vertical σ level (1 = surface, 0 = top) above which there is no entrainment"),

    # BOUNDARY LAYER AND SURFACE FLUXES
    Parameter(:drag_Richardson_cutoff, 10, 1, 100, "1", "Boundary layer drag",
        "Bulk Richardson number above which surface exchange (evaporation, heat, momentum) is minimal"),
    Parameter(:critical_Richardson, 1, 0.1, 5, "1", "Vertical diffusion",
        "Critical bulk Richardson number defining the height of the boundary layer"),
    Parameter(:mixing_length, 150, 10, 500, "m", "Vertical diffusion",
        "Mixing length of turbulent diffusion within the boundary layer"),
    Parameter(:background_diffusivity, 0.1, 0, 10, "m²/s", "Vertical diffusion",
        "Background turbulent diffusivity at the surface"),
    Parameter(:max_diffusivity, 1000, 10, 2000, "m²/s", "Vertical diffusion",
        "Upper limit of the turbulent diffusivity"),

    # OCEAN, LAND AND OROGRAPHY
    Parameter(:mixed_layer_depth, 50, 5, 200, "m", "Ocean",
        "Depth of the slab ocean's mixed layer, shallower warms/cools faster"),
    Parameter(:infiltration_fraction, 0.25, 0, 1, "1", "Land",
        "Fraction of rain on land that infiltrates the soil instead of running off"),
    Parameter(:orography_scale, 1, 0, 2, "1", "Orography",
        "Scaling factor for the height of Earth's mountains"),

    # RADIATION AND PLANET
    Parameter(:co2, 360, 0, 2000, "ppmv", "Greenhouse gases",
        "Atmospheric CO₂ concentration"),
    Parameter(:water_vapor_absorption, 750, 0, 1500, "1", "Longwave radiation",
        "Absorption of longwave radiation by water vapour (greenhouse effect of water vapour)"),
    Parameter(:cloud_albedo, 0.43, 0, 1, "1", "Shortwave radiation",
        "Fraction of sunlight reflected by clouds"),
    Parameter(:solar_constant, 1365, 1300, 1400, "W/m²", "Planet",
        "Incoming solar radiation at the top of the atmosphere"),
    Parameter(:rotation, 7.29e-5, 5e-5, 1e-4, "1/s", "Planet",
        "Angular frequency of Earth's rotation, controls the Coriolis force"),
)

"""$(TYPEDSIGNATURES)
Look up the `Parameter` called `name` in [`PARAMETERS`](@ref)."""
function get_parameter(name::Symbol)
    i = findfirst(p -> p.name == name, PARAMETERS)
    isnothing(i) && throw(ArgumentError("Unknown parameter :$name, choose from $(join(map(p -> p.name, PARAMETERS), ", "))"))
    return PARAMETERS[i]
end

"""$(TYPEDSIGNATURES)
Check that all `parameters` are known and within their allowed range, then
return a `NamedTuple` of *all* parameters with defaults for those not provided."""
function all_parameters(parameters::NamedTuple = (;))
    for (name, value) in pairs(parameters)
        p = get_parameter(name)
        value isa Real || throw(ArgumentError("Parameter :$name must be a number, got $value"))
        p.min <= value <= p.max || throw(ArgumentError("Parameter :$name = $value outside of allowed range [$(p.min), $(p.max)]"))
    end
    names = map(p -> p.name, PARAMETERS)
    values = map(p -> Float64(get(parameters, p.name, p.default)), PARAMETERS)
    return NamedTuple{names}(values)
end

"""$(TYPEDSIGNATURES)
Create a `PrimitiveWetModel` for the RainMaker challenge with `parameters`
(a `NamedTuple`, defaults are used for those not provided, see [`PARAMETERS`](@ref))
and a [`RainGauge`](@ref) at [`LOCATION`](@ref). Returns `(model, rain_gauge)`."""
function rainmaker_model(
    parameters::NamedTuple = (;);
    spectral_grid::SpectralGrid = SpectralGrid(; RESOLUTION...),
)
    p = all_parameters(parameters)
    SG = spectral_grid

    large_scale_condensation = ImplicitCondensation(SG;
        relative_humidity_threshold = p.relative_humidity_threshold,
        reevaporation = p.reevaporation,
        time_scale = p.condensation_time_scale)

    entrainment = LinearEntrainment(SG;
        surface_entrainment = p.surface_entrainment,
        σ_entrainment = p.entrainment_sigma)

    convection = BettsMillerConvection(SG;
        time_scale = Second(round(Int, 3600 * p.convection_time_scale)),
        relative_humidity = p.convection_relative_humidity,
        entrainment)

    boundary_layer = BoundaryLayer(SG; drag = BulkRichardsonDrag(SG; Richardson_cutoff = p.drag_Richardson_cutoff))

    vertical_diffusion = BulkRichardsonDiffusion(SG;
        critical_Richardson = p.critical_Richardson,
        mixing_length = p.mixing_length,
        background_diffusivity = p.background_diffusivity,
        max_diffusivity = p.max_diffusivity)

    ocean = SlabOcean(SG; mixed_layer_depth = p.mixed_layer_depth)
    land = LandModel(SG; soil_moisture = LandBucketMoisture(SG; infiltration_fraction = p.infiltration_fraction))
    orography = EarthOrography(SG; scale = p.orography_scale)

    greenhouse_gases = (; co2 = CO2(SG, p.co2))
    radiation = Radiation(SG;
        longwave = OneBandLongwave(SG;
            transmissivity = ByrneOGormanLongwaveTransmissivity(SG; water_vapor_absorption = p.water_vapor_absorption)),
        shortwave = TwoBandShortwave(SG; clouds = DiagnosticClouds(SG; cloud_albedo = p.cloud_albedo)))
    planet = Earth(SG; solar_constant = p.solar_constant, rotation = p.rotation)

    model = PrimitiveWetModel(SG;
        large_scale_condensation, convection, boundary_layer, vertical_diffusion,
        ocean, land, orography, greenhouse_gases, radiation, planet)

    rain_gauge = RainGauge(SG; lond = LOCATION.lond, latd = LOCATION.latd)
    add!(model, rain_gauge)
    return model, rain_gauge
end

"""$(TYPEDSIGNATURES)
Run the RainMaker challenge with `parameters` (a `NamedTuple`, see [`PARAMETERS`](@ref))
for [`PERIOD`](@ref) and return the [`RainGauge`](@ref) that measured precipitation
at [`LOCATION`](@ref)."""
function run_challenge(parameters::NamedTuple = (;); period::Period = PERIOD, kwargs...)
    model, rain_gauge = rainmaker_model(parameters; kwargs...)
    simulation = initialize!(model)
    run!(simulation; period)
    return rain_gauge
end
