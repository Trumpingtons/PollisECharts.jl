"""
    ChartType(name, func, description, built_from)

A chart type of the catalogue: its `name`, the function `func` that draws it, what it shows, and the series of
ECharts it is `built_from`.
"""
struct ChartType
    name::String
    func::Symbol
    description::String
    built_from::String
end

"""The chart types of the catalogue, in the order they were registered."""
const CHART_TYPES = ChartType[
    ChartType("Line", :line, "Lines through points, from vectors or the columns of a table, one for each group", "Line series"),
    ChartType("Scatter", :scatter, "Points, from vectors or the columns of a table, one series for each group", "Scatter series"),
    ChartType("Bar", :bar, "Bars, from vectors or the columns of a table, one series for each group", "Bar series"),
]

"""
    register_chart_type!(t::ChartType)

Adds `t` to the catalogue. A new chart type is a file of `src/catalogue/`, included in `PollisECharts.jl`, that
defines its function, with a docstring, exports it there, and registers it with this function; the tests check that
every function of the catalogue exists and draws a chart.
"""
function register_chart_type!(t::ChartType)
    any(x -> x.func == t.func, CHART_TYPES) && throw(ArgumentError("a chart type $(t.func) is already registered"))
    push!(CHART_TYPES, t)
    return t
end

"""
    catalogue()

The chart types of PollisECharts, as a table (a vector of named tuples): `name`, `function`, `description` and
`built_from`, the series of ECharts each is drawn with. Any other chart of ECharts can be drawn from its option with
[`echart`](@ref).
"""
catalogue() = [(name = t.name, var"function" = t.func, description = t.description, built_from = t.built_from) for t in CHART_TYPES]
