# RainMaker instructions

## The challenge: make it rain in Cape Town

In early 2018 Cape Town, South Africa, came close to "Day Zero", the day
the city's taps would have been turned off after three years of drought.
Cape Town has a Mediterranean climate: most of its rain falls in the
austral winter (June to August) from cold fronts sweeping in from the
Southern Ocean, while the summer is dry and windy.

The RainMaker challenge starts a [SpeedyWeather.jl](https://github.com/SpeedyWeather/SpeedyWeather.jl)
simulation on 1 January, in the middle of the dry season, and measures
the precipitation (rain and snow) that falls in Cape Town (33.92˚S, 18.42˚E)
over 30 days, of which the first 5 days are discarded as spin-up.
Your task is to make it rain as much as possible in Cape Town
by changing up to 20 parameters of the model's physics, see [Parameters](@ref).
Everything else (resolution, location, start date, period) is fixed.

## Try it out

A submission is a `NamedTuple` of parameters, e.g.

```julia
using SpeedyWeather, RainMaker

parameters = (relative_humidity_threshold = 0.9, convection_time_scale = 2)
rain_gauge = run_challenge(parameters)

RainMaker.skip!(rain_gauge, RainMaker.SKIP_START)   # discard spin-up as in the challenge
maximum_precipitation(rain_gauge)                   # total precipitation [mm]
RainMaker.plot(rain_gauge, skip = RainMaker.SKIP_START)
```

To look at the model in more detail, e.g. to plot precipitation globally,
create the model and rain gauge yourself with [`rainmaker_model`](@ref)

```julia
model, rain_gauge = rainmaker_model(parameters)
simulation = initialize!(model)
run!(simulation, period = Day(30))
```

and follow [Visualising accumulated rainfall globally](@ref).

## How the parameters affect precipitation

Precipitation in SpeedyWeather is produced by two parameterizations:
the *large-scale condensation* (rain from fronts and large-scale ascent)
and *convection* (showers and thunderstorms). Both need moisture,
which is evaporated from the ocean and land surface and transported
by the atmospheric circulation, which in turn is driven by radiation.
So you can make it rain more by making these schemes rain more easily,
by supplying more moisture, or by steering the weather towards Cape Town.
Whether a change actually increases rainfall in Cape Town, or just
somewhere else, is for you to find out!

### Large-scale condensation

- `relative_humidity_threshold`: water vapour condenses once the relative humidity
  exceeds this threshold. A lower threshold rains earlier, but also dries the atmosphere sooner.
- `reevaporation`: precipitation falling through dry air below re-evaporates,
  the more so the higher this value. Less re-evaporation means more rain reaches the ground.
- `condensation_time_scale`: how quickly supersaturation is removed, in multiples
  of the time step. Larger is less immediate.

### Convection

The Betts-Miller convection scheme relaxes temperature and humidity of
unstable columns towards a moist-adiabatic reference profile, precipitating
the excess moisture.

- `convection_time_scale`: relaxation time in hours, shorter makes convection act faster.
- `convection_relative_humidity`: relative humidity of the reference profile.
  Lower values remove more moisture per convective event.
- `surface_entrainment`, `entrainment_sigma`: mixing of dry environmental air into rising
  parcels, which makes convection less likely to be triggered. The entrainment rate is
  `surface_entrainment` at the surface and decreases linearly to zero at `entrainment_sigma`.

### Boundary layer and surface fluxes

Evaporation from the surface and its mixing into the atmosphere
supplies the moisture that later rains out.

- `drag_Richardson_cutoff`: surface exchange of heat, moisture and momentum is reduced
  in stable conditions, down to a minimum at this bulk Richardson number.
- `critical_Richardson`: defines the boundary layer height, higher values give a deeper boundary layer.
- `mixing_length`, `background_diffusivity`, `max_diffusivity`: control the strength of
  vertical turbulent mixing of temperature, humidity and momentum.

### Ocean, land and orography

- `mixed_layer_depth`: the slab ocean warms and cools faster with a shallower mixed layer,
  and warmer oceans evaporate more.
- `infiltration_fraction`: the fraction of rain on land that infiltrates the soil, wetter soils evaporate more.
- `orography_scale`: scales the height of all mountains, including the Cape Fold Mountains
  and the Drakensberg (as far as they are resolved).

### Radiation and planet

- `co2`: more CO₂ warms the atmosphere, and a warmer atmosphere can hold more water vapour.
- `water_vapor_absorption`: the strength of the water vapour greenhouse effect.
- `cloud_albedo`: how much sunlight clouds reflect.
- `solar_constant`: incoming sunlight.
- `rotation`: the rotation rate of the Earth, which sets the Coriolis force and with
  it the latitude of the storm tracks.

## Questions to explore

- Is the extra precipitation large-scale or convective? Rain or snow?
- Does a parameter change rainfall in Cape Town only or everywhere? Plot it globally.
- Which parameters only have an effect in combination with others?
- How sensitive is the result to tiny changes in the parameters (butterfly effect)?

## Functions and types

```@docs
RainMaker.Parameter
RainMaker.PARAMETERS
RainMaker.LOCATION
RainMaker.RESOLUTION
RainMaker.PERIOD
RainMaker.SKIP_START
RainMaker.rainmaker_model
RainMaker.run_challenge
RainMaker.all_parameters
RainMaker.get_parameter
```
