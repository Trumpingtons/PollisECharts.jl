# Domain colouring: a function of a complex variable drawn by colour. A chart type of the catalogue.

"""The colour `#rrggbb` of hue `h` (0 to 1, from red through yellow, green, cyan, blue and magenta), saturation `s` and lightness `l`."""
function hsl_hex(h::Real, s::Real, l::Real)
    c = (1 - abs(2l - 1)) * s
    hp = 6 * mod(h, 1)
    x = c * (1 - abs(mod(hp, 2) - 1))
    r, g, b = hp < 1 ? (c, x, 0.0) : hp < 2 ? (x, c, 0.0) : hp < 3 ? (0.0, c, x) :
              hp < 4 ? (0.0, x, c) : hp < 5 ? (x, 0.0, c) : (c, 0.0, x)
    m = l - c / 2
    byte(v) = string(clamp(round(Int, 255 * (v + m)), 0, 255); base = 16, pad = 2)
    return "#" * byte(r) * byte(g) * byte(b)
end

"""
The colour of the value `w` of a function: its argument as the hue, red for the positive reals, then yellow, green,
cyan for the negative reals, blue and magenta; its modulus as the lightness, dark near a zero and light near a pole.
With `lines`, the lightness also steps down where the modulus passes a power of 2, which draws its level lines.
"""
function domain_colour(w::Number; lines::Bool = true)
    isfinite(w) || return isnan(w) ? "#808080" : "#ffffff"
    m = abs(w)
    l = 0.08 + 0.84 * (2 / π) * atan(m)
    if lines && m > 0
        l *= 0.82 + 0.18 * mod(log2(m), 1)
    end
    return hsl_hex(angle(w) / (2π), 1.0, l)
end

"""
The cells between two labels of an axis of `n` cells, less one: the labels at 9, 11, 5, 6 or 7 equally spaced cells
from the first to the last where `n - 1` allows, so that evenly spaced values show as round numbers; else about 9.
"""
function label_interval(n::Integer)
    n <= 10 && return 0
    for gaps in (8, 10, 4, 5, 6)
        (n - 1) % gaps == 0 && return (n - 1) ÷ gaps - 1
    end
    return cld(n, 9) - 1
end

"""
    domain_colouring(f; x = (-2, 2), y = (-2, 2), n = 161, lines = true, height = 480)
    domain_colouring(xs, ys, w; lines = true, height = 480)

A function of a complex variable drawn by colour, over the square of the plane `x` by `y` cut into `n` by `n` cells:
the argument of `f(z)` as the hue (red where it is a positive real, cyan where a negative one), its modulus as the
lightness (dark at a zero, light at a pole), and with `lines` the curves where the modulus is a power of 2. Around a
zero the colours turn once in the order red, yellow, green, cyan, blue, magenta for each order of the zero, and the
other way round a pole. With `w`, the values of a function at the points `xs[i] + ys[j]im`, `w[i, j]`, already
computed.

```julia
domain_colouring(z -> (z - 1) / (z^2 + 1))
```
"""
function domain_colouring(f; x = (-2, 2), y = (-2, 2), n::Integer = 161, lines::Bool = true, height::Integer = 480)
    xs = range(float(x[1]), float(x[2]); length = n)
    ys = range(float(y[1]), float(y[2]); length = n)
    w = [f(complex(a, b)) for a in xs, b in ys]
    return domain_colouring(xs, ys, w; lines, height)
end

function domain_colouring(xs::AbstractVector{<:Real}, ys::AbstractVector{<:Real}, w::AbstractMatrix{<:Number};
                          lines::Bool = true, height::Integer = 480)
    size(w) == (length(xs), length(ys)) ||
        throw(DimensionMismatch("w is $(size(w)), for $(length(xs)) values of x and $(length(ys)) of y"))
    label(v) = string(round(v; sigdigits = 3))
    data = Any[Dict{String,Any}("value" => Any[i - 1, j - 1, 0], "itemStyle" => Dict{String,Any}("color" => domain_colour(w[i, j]; lines)))
               for j in eachindex(ys) for i in eachindex(xs)]
    axis(name, values) = Dict{String,Any}("type" => "category", "name" => name, "data" => label.(collect(values)),
        "splitArea" => Dict{String,Any}("show" => false), "axisTick" => Dict{String,Any}("show" => false),
        "axisLabel" => Dict{String,Any}("interval" => label_interval(length(values))))
    return EChart(Dict{String,Any}(
        # A square: the plot as wide as it is high, in the middle
        "grid" => Dict{String,Any}("top" => 40, "bottom" => 50, "left" => "center", "width" => height - 90),
        "xAxis" => axis("Re z", xs),
        "yAxis" => axis("Im z", ys),
        "series" => Any[Dict{String,Any}("type" => "heatmap", "data" => data, "progressive" => 0,
            "emphasis" => Dict{String,Any}("disabled" => true))],
        "animation" => false,
    ), height)
end

register_chart_type!(ChartType("Domain Colouring", :domain_colouring,
    "A function of a complex variable by colour: its argument as the hue, its modulus as the lightness, with the " *
    "level lines of the modulus; zeros and poles as the points the colours turn around",
    "Heatmap series, a colour for each cell"))
