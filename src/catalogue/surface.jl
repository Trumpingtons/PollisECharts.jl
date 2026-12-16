# Surface: a surface in three dimensions, drawn by ECharts GL. A chart type of the catalogue.

"""The colours of a surface, from its lowest to its highest points."""
const SURFACE_COLOURS = Any["#313695", "#4575b4", "#74add1", "#abd9e9", "#ffffbf", "#fdae61", "#f46d43", "#d73027", "#a50026"]

function surface_chart(data, zs, parametric::Bool, height::Integer, wireframe::Bool, names)
    finite = filter(isfinite, zs)
    lo, hi = isempty(finite) ? (0.0, 1.0) : extrema(finite)
    axis(name) = Dict{String,Any}("type" => "value", "name" => name)
    return EChart(Dict{String,Any}(
        "grid3D" => Dict{String,Any}("viewControl" => Dict{String,Any}("projection" => "perspective")),
        "xAxis3D" => axis(names[1]), "yAxis3D" => axis(names[2]), "zAxis3D" => axis(names[3]),
        "visualMap" => Dict{String,Any}("show" => false, "dimension" => 2, "min" => lo, "max" => hi == lo ? lo + 1 : hi,
            "inRange" => Dict{String,Any}("color" => SURFACE_COLOURS)),
        "series" => Any[Dict{String,Any}("type" => "surface", "parametric" => parametric, "data" => data,
            "shading" => "color", "wireframe" => Dict{String,Any}("show" => wireframe))],
    ), height)
end

"""
    surface(xs, ys, z; height = 480, wireframe = true, names = ("x", "y", "z"))
    surface(X, Y, Z; height = 480, wireframe = true, names = ("x", "y", "z"))

A surface in three dimensions, coloured by its height, which the reader turns with the mouse; drawn by ECharts GL,
which Pollis has and the HTML of a chart loads beside ECharts. With vectors `xs` and `ys`, the graph of a function:
`z[i, j]` is its height over `(xs[i], ys[j])`. With three matrices, a surface given by parameters: the point
`(X[i, j], Y[i, j], Z[i, j])` for the parameters `i` and `j`, which may pass over the same point of the plane more
than once, as the sheets of a Riemann surface do.

```julia
r, t = range(0, 2; length = 30), range(0, 4π; length = 120)
surface([r * cos(t) for r in r, t in t], [r * sin(t) for r in r, t in t], [sqrt(r) * sin(t / 2) for r in r, t in t])
```
"""
function surface(xs::AbstractVector{<:Real}, ys::AbstractVector{<:Real}, z::AbstractMatrix{<:Real};
                 height::Integer = 480, wireframe::Bool = true, names = ("x", "y", "z"))
    size(z) == (length(xs), length(ys)) ||
        throw(DimensionMismatch("z is $(size(z)), for $(length(xs)) values of x and $(length(ys)) of y"))
    # Row by row of y, x increasing along each, as ECharts GL reads a grid
    data = Any[Any[plain(float(xs[i])), plain(float(ys[j])), plain(float(z[i, j]))] for j in eachindex(ys) for i in eachindex(xs)]
    return surface_chart(data, vec(float.(z)), false, height, wireframe, names)
end

function surface(X::AbstractMatrix{<:Real}, Y::AbstractMatrix{<:Real}, Z::AbstractMatrix{<:Real};
                 height::Integer = 480, wireframe::Bool = true, names = ("x", "y", "z"))
    size(X) == size(Y) == size(Z) || throw(DimensionMismatch("X, Y and Z are $(size(X)), $(size(Y)) and $(size(Z))"))
    # Each point with its parameters u and v, u increasing along each row of v
    data = Any[Any[plain(float(X[i, j])), plain(float(Y[i, j])), plain(float(Z[i, j])), i - 1, j - 1]
               for j in axes(X, 2) for i in axes(X, 1)]
    return surface_chart(data, vec(float.(Z)), true, height, wireframe, names)
end

register_chart_type!(ChartType("Surface", :surface,
    "A surface in three dimensions coloured by its height, turned with the mouse: the graph of a function of two " *
    "variables, or a surface given by two parameters, such as the sheets of a Riemann surface",
    "Surface series of ECharts GL"))
