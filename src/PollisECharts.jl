"""
    PollisECharts

Charts of Apache ECharts written from Julia, with nothing but JSON.jl and Tables.jl. A chart is the option of
ECharts, a tree of keys and values, kept as a `Dict`: [`echart`](@ref) starts one, [`line!`](@ref),
[`scatter!`](@ref) and [`bar!`](@ref) add series from vectors or from the columns of a table, [`waterfall`](@ref)
draws a running total step by step, [`domain_colouring`](@ref) a function of a complex variable by colour,
[`surface`](@ref) a surface in three dimensions, [`word_cloud`](@ref) words in sizes that follow their weights,
[`catalogue`](@ref) lists every chart type, and [`title!`](@ref),
[`xaxis!`](@ref), [`yaxis!`](@ref), [`legend!`](@ref) and [`option!`](@ref) set the rest. Any key of ECharts'
option can be given, as it is named there.

A chart is shown as its option, under the type `application/vnd.pollis.echarts+json`, which Pollis draws with its own
copy of ECharts in notebooks and in its Plots tab; and as HTML, which loads ECharts from a public address, for
Jupyter, Google Colab and web pages. Charts in three dimensions are drawn by ECharts GL, and word clouds by
echarts-wordcloud, which Pollis has beside ECharts and the HTML loads when a chart needs them. [`save_html`](@ref) writes a chart as a page of its own.
"""
module PollisECharts

using JSON
using Tables

export EChart, echart, line, line!, scatter, scatter!, bar, bar!, waterfall, domain_colouring, surface, word_cloud, catalogue, title!,
    xaxis!, yaxis!, legend!, option!, html, save_html

"""The type a chart is shown as in Pollis: its option and height as JSON, drawn by Pollis's copy of ECharts."""
const MIME_TYPE = "application/vnd.pollis.echarts+json"

"""The version of ECharts the HTML of a chart loads, the version Pollis draws charts with."""
const ECHARTS_VERSION = "6.0.0"

"""Where the HTML of a chart loads ECharts from, outside Pollis."""
const ECHARTS_URL = "https://cdn.jsdelivr.net/npm/echarts@$(ECHARTS_VERSION)/dist/echarts.min.js"

"""The version of ECharts GL, the extension of ECharts for charts in three dimensions, as Pollis has it."""
const ECHARTS_GL_VERSION = "2.1.0"

"""Where the HTML of a chart in three dimensions loads ECharts GL from, outside Pollis."""
const ECHARTS_GL_URL = "https://cdn.jsdelivr.net/npm/echarts-gl@$(ECHARTS_GL_VERSION)/dist/echarts-gl.min.js"

"""The version of echarts-wordcloud, the extension of ECharts for word clouds, as Pollis has it."""
const ECHARTS_WORDCLOUD_VERSION = "2.1.0"

"""Where the HTML of a word cloud loads echarts-wordcloud from, outside Pollis."""
const ECHARTS_WORDCLOUD_URL = "https://cdn.jsdelivr.net/npm/echarts-wordcloud@$(ECHARTS_WORDCLOUD_VERSION)/dist/echarts-wordcloud.min.js"

"""
    EChart

A chart: `option`, the option of ECharts as a `Dict{String,Any}`, and `height`, its height in pixels. Its width is
that of the place it is drawn in.
"""
mutable struct EChart
    option::Dict{String,Any}
    height::Int
end

# Keys of an option as strings, all the way down: keyword arguments and NamedTuples give symbols
plain(x::AbstractDict) = Dict{String,Any}(string(k) => plain(v) for (k, v) in x)
plain(x::NamedTuple) = Dict{String,Any}(string(k) => plain(v) for (k, v) in pairs(x))
plain(x::Base.Iterators.Pairs) = Dict{String,Any}(string(k) => plain(v) for (k, v) in x)
plain(x::Union{AbstractVector,Tuple}) = Any[plain(v) for v in x]
plain(x::Symbol) = string(x)
plain(x::AbstractFloat) = isfinite(x) ? x : nothing  # JSON has no NaN or Inf: ECharts leaves a gap at null
plain(::Missing) = nothing
plain(x) = x

# Merges b into a: dictionaries key by key, all else replaced
function merge_into!(a::Dict{String,Any}, b::Dict{String,Any})
    for (k, v) in b
        if haskey(a, k) && a[k] isa Dict{String,Any} && v isa Dict{String,Any}
            merge_into!(a[k], v)
        else
            a[k] = v
        end
    end
    return a
end

"""
    echart(; height = 400, option...)
    echart(option; height = 400)

A chart with no series yet, on two axes of numbers, with a tooltip for each point. Keywords, or a `Dict` or
NamedTuple `option`, are keys of ECharts' option, merged into these defaults:

```julia
c = echart(title = (text = "Errors",), xAxis = (type = "log", name = "n"))
```
"""
function echart(; height::Integer = 400, option...)
    base = Dict{String,Any}(
        "xAxis" => Dict{String,Any}("type" => "value"),
        "yAxis" => Dict{String,Any}("type" => "value"),
        "tooltip" => Dict{String,Any}("trigger" => "item"),
        "series" => Any[],
    )
    return EChart(merge_into!(base, plain(option)), height)
end
echart(option::Union{AbstractDict,NamedTuple}; height::Integer = 400) = EChart(plain(option), height)

# The data of a series: [x, y] pairs of numbers, or the values alone on a category axis
pairs_of(x, y) = length(x) == length(y) ? Any[Any[plain(a), plain(b)] for (a, b) in zip(x, y)] :
    throw(DimensionMismatch("x has $(length(x)) values and y $(length(y))"))

function add_series!(c::EChart, kind::String, x, y; name = nothing, series...)
    s = Dict{String,Any}("type" => kind, "data" => pairs_of(x, y))
    name === nothing || (s["name"] = string(name))
    merge_into!(s, plain(series))
    push!(get!(c.option, "series", Any[]), s)
    if name !== nothing
        get!(c.option, "legend", Dict{String,Any}())
    end
    return c
end

# The series of a table: the columns x and y, one series for each value of the column group
function add_table_series!(c::EChart, kind::String, table, x::Symbol, y::Symbol; group = nothing, name = nothing, series...)
    columns = Tables.columns(table)
    xs, ys = Tables.getcolumn(columns, x), Tables.getcolumn(columns, y)
    if group === nothing
        return add_series!(c, kind, xs, ys; name = something(name, string(y)), series...)
    end
    groups = Tables.getcolumn(columns, group)
    for g in unique(groups)
        keep = findall(isequal(g), groups)
        add_series!(c, kind, xs[keep], ys[keep]; name = string(g), series...)
    end
    return c
end

for (kind, f, f!) in (("line", :line, :line!), ("scatter", :scatter, :scatter!), ("bar", :bar, :bar!))
    @eval begin
        $f!(c::EChart, x::AbstractVector, y::AbstractVector; kw...) = add_series!(c, $kind, x, y; kw...)
        $f!(c::EChart, table, x::Symbol, y::Symbol; kw...) = add_table_series!(c, $kind, table, x, y; kw...)
        $f(x::AbstractVector, y::AbstractVector; height::Integer = 400, kw...) = $f!(echart(; height), x, y; kw...)
        $f(table, x::Symbol, y::Symbol; height::Integer = 400, kw...) = $f!(echart(; height), table, x, y; kw...)
    end
end

"""
    line!(c::EChart, x, y; name = nothing, series...)
    line!(c::EChart, table, x::Symbol, y::Symbol; group = nothing, series...)

Adds a line through the points `(x[i], y[i])` to `c`, named `name` in the legend; or the columns `x` and `y` of a
table, one line for each value of the column `group`. Other keywords are keys of ECharts' line series, such as
`step = "end"`, `areaStyle = (opacity = 0.3,)` or `showSymbol = false`. `NaN`, `Inf` and `missing` leave gaps.
"""
line!

"""
    line(x, y; height = 400, series...)
    line(table, x::Symbol, y::Symbol; group = nothing, height = 400, series...)

A new chart with a line, as [`line!`](@ref) adds one.
"""
line

"""
    scatter!(c::EChart, x, y; name = nothing, series...)
    scatter!(c::EChart, table, x::Symbol, y::Symbol; group = nothing, series...)

Adds the points `(x[i], y[i])` to `c`, as [`line!`](@ref) adds a line; keywords are keys of ECharts' scatter
series, such as `symbolSize = 2` or `large = true` for many points.
"""
scatter!

"""
    scatter(x, y; height = 400, series...)
    scatter(table, x::Symbol, y::Symbol; group = nothing, height = 400, series...)

A new chart with points, as [`scatter!`](@ref) adds them.
"""
scatter

"""
    bar!(c::EChart, x, y; name = nothing, series...)
    bar!(c::EChart, table, x::Symbol, y::Symbol; group = nothing, series...)

Adds bars of heights `y` at `x` to `c`, as [`line!`](@ref) adds a line; keywords are keys of ECharts' bar series,
such as `barWidth = "60%"`. For bars over names, make the x axis one of categories: `xaxis!(c; type = "category")`.
"""
bar!

"""
    bar(x, y; height = 400, series...)
    bar(table, x::Symbol, y::Symbol; group = nothing, height = 400, series...)

A new chart with bars, as [`bar!`](@ref) adds them.
"""
bar

"""
    title!(c::EChart, text; title...)

Sets the title of `c`; other keywords are keys of ECharts' title, such as `subtext` or `left = "center"`.
"""
title!(c::EChart, text; title...) = option!(c; title = merge((text = string(text),), values(title)))

"""
    xaxis!(c::EChart; axis...)

Sets keys of the x axis of `c`: `type` ("value", "log", "category" or "time"), `name`, `min`, `max` and any other
key of ECharts' xAxis.
"""
xaxis!(c::EChart; axis...) = option!(c; xAxis = values(axis))

"""
    yaxis!(c::EChart; axis...)

Sets keys of the y axis of `c`, as [`xaxis!`](@ref) does for the x axis.
"""
yaxis!(c::EChart; axis...) = option!(c; yAxis = values(axis))

"""
    legend!(c::EChart; legend...)

Shows the legend of `c`, with keys of ECharts' legend, such as `left = "right"` or `orient = "vertical"`. A chart
has a legend once a series has a name.
"""
legend!(c::EChart; legend...) = option!(c; legend = values(legend))

"""
    option!(c::EChart; option...)
    option!(c::EChart, option)

Merges keys into the option of `c`, dictionaries key by key, all else replaced: any key of ECharts' option, such as
`grid`, `dataZoom` or `color`.
"""
option!(c::EChart; option...) = (merge_into!(c.option, plain(option)); c)
option!(c::EChart, option::Union{AbstractDict,NamedTuple}) = (merge_into!(c.option, plain(option)); c)

# The catalogue of chart types: each type beyond the series of ECharts in a file of its own in catalogue/, which
# registers it with register_chart_type!
include("catalogue.jl")
include("catalogue/waterfall.jl")
include("catalogue/domain_colouring.jl")
include("catalogue/surface.jl")
include("catalogue/word_cloud.jl")

"""The series of ECharts GL, and the components that hold them."""
const GL_SERIES = ("surface", "scatter3D", "bar3D", "line3D", "lines3D", "polygons3D", "map3D", "scatterGL", "graphGL", "flowGL", "linesGL")
const GL_COMPONENTS = ("grid3D", "globe", "geo3D", "mapbox3D")

"""Whether the chart `c` needs ECharts GL: a series or a component of it in its option."""
function uses_gl(c::EChart)
    any(k -> haskey(c.option, k), GL_COMPONENTS) && return true
    series = get(c.option, "series", Any[])
    return any(s -> s isa AbstractDict && get(s, "type", "") in GL_SERIES, series isa AbstractVector ? series : Any[series])
end

"""Whether the chart `c` needs echarts-wordcloud: a word cloud series in its option."""
function uses_wordcloud(c::EChart)
    series = get(c.option, "series", Any[])
    return any(s -> s isa AbstractDict && get(s, "type", "") == "wordCloud", series isa AbstractVector ? series : Any[series])
end

"""What a chart is drawn from: its option, its height, and whether it needs ECharts GL or echarts-wordcloud."""
function spec(c::EChart)
    d = Dict{String,Any}("option" => c.option, "height" => c.height)
    uses_gl(c) && (d["gl"] = true)
    uses_wordcloud(c) && (d["wordcloud"] = true)
    return d
end

# The JSON of a chart, safe inside a <script>: a "</" in a string must not end it
json_of(c::EChart) = replace(JSON.json(spec(c)), "</" => "<\\/")

Base.show(io::IO, ::MIME{Symbol(MIME_TYPE)}, c::EChart) = print(io, JSON.json(spec(c)))

const COUNTER = Ref(0)

# The labels of a log axis that sets none: values from 0.001 to 99,999 as numbers, others as powers of ten (1e-8), as
# Pollis's renderer draws them
const LOG_LABELS = """
      var logLabels = function (option) {
        ["xAxis", "yAxis"].forEach(function (key) {
          [].concat(option[key] || []).forEach(function (axis) {
            if (axis.type !== "log") { return; }
            axis.axisLabel = axis.axisLabel || {};
            if (axis.axisLabel.formatter) { return; }
            axis.axisLabel.formatter = function (v) {
              return (Math.abs(v) >= 1e-3 && Math.abs(v) < 1e5) || v === 0 ? v.toLocaleString("en") : v.toExponential(0).replace("+", "");
            };
          });
        });
      };"""

"""
    html(c::EChart)

The HTML of `c`: a `<div>` and a script that draws the chart in it with ECharts, loaded once from jsDelivr, and
ECharts GL too for a chart in three dimensions, and echarts-wordcloud for a word cloud. It is the chart as Jupyter, Google Colab and web pages show it.
"""
function html(c::EChart)
    id = "pollis-echart-$(time_ns())-$(COUNTER[] += 1)"
    return """
    <div id="$id" style="width:100%;height:$(c.height)px"></div>
    <script>
    (function () {
      var spec = $(json_of(c));
      $LOG_LABELS
      var draw = function () {
        var el = document.getElementById("$id");
        var chart = echarts.init(el);
        logLabels(spec.option);
        chart.setOption(spec.option);
        new ResizeObserver(function () { chart.resize(); }).observe(el);
      };
      // A script loaded once for every chart of the page, the charts that ask for it while it loads drawn when it is
      var load = function (url, mark, then) {
        var s = document.querySelector("script[" + mark + "]");
        if (s && s.hasAttribute("data-loaded")) { then(); return; }
        if (!s) {
          s = document.createElement("script");
          s.src = url;
          s.setAttribute(mark, "");
          s.addEventListener("load", function () { s.setAttribute("data-loaded", ""); });
          document.head.appendChild(s);
        }
        s.addEventListener("load", then);
      };
      var withWordCloud = function () {$(uses_wordcloud(c) ? """
        load("$ECHARTS_WORDCLOUD_URL", "data-pollis-echarts-wordcloud", draw);""" : " draw();")
      };
      var withGl = function () {$(uses_gl(c) ? """
        if (window.echarts.graphicGL) { withWordCloud(); return; }
        load("$ECHARTS_GL_URL", "data-pollis-echarts-gl", withWordCloud);""" : " withWordCloud();")
      };
      if (window.echarts) { withGl(); return; }
      load("$ECHARTS_URL", "data-pollis-echarts", withGl);
    })();
    </script>
    """
end

Base.show(io::IO, ::MIME"text/html", c::EChart) = print(io, html(c))

function Base.show(io::IO, ::MIME"text/plain", c::EChart)
    kinds = [get(s, "type", "?") for s in get(c.option, "series", Any[]) if s isa AbstractDict]
    print(io, "EChart, ", c.height, " pixels high, ", length(kinds), " series", isempty(kinds) ? "" : ": " * join(kinds, ", "))
end

"""
    save_html(path, c::EChart; title = "Chart")

Writes `c` as a web page of its own to `path`, which loads ECharts, ECharts GL for a chart in three dimensions and
echarts-wordcloud for a word cloud, from jsDelivr when it is opened, and returns `path`.
"""
function save_html(path::AbstractString, c::EChart; title::AbstractString = "Chart")
    page = """
    <!DOCTYPE html>
    <html lang="en">
    <head><meta charset="utf-8"><title>$(replace(title, "<" => "&lt;"))</title>
    <style>body { margin: 16px; font-family: sans-serif; }</style></head>
    <body>
    $(html(c))
    </body>
    </html>
    """
    write(path, page)
    return path
end

end
