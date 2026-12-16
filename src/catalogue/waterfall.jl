# Waterfall: a running total, step by step, from stacked bars. A chart type of the catalogue.

"""
    waterfall(labels, changes; start = 0, total = "Total", height = 400, colors...)

A waterfall chart: from `start`, one bar for each change, from the running total before it to the total after it,
over the names `labels`, then a bar of the final total named `total` (`nothing` leaves it out). Increases are
drawn in green and decreases in red, the total in blue; `increase`, `decrease` and `color_total` set other colours.
Totals may cross zero.

```julia
waterfall(["Sales", "Costs", "Tax"], [120, -70, -15]; total = "Profit")
```
"""
function waterfall(labels::AbstractVector, changes::AbstractVector{<:Real}; start::Real = 0,
                   total::Union{Nothing,AbstractString} = "Total", height::Integer = 400,
                   increase::AbstractString = "#2f7d4f", decrease::AbstractString = "#b23b3b",
                   color_total::AbstractString = "#3b78b5")
    length(labels) == length(changes) ||
        throw(DimensionMismatch("$(length(labels)) labels and $(length(changes)) changes"))
    names = string.(labels)
    base, rise, fall = Any[], Any[], Any[]
    running = float(start)
    for change in changes
        after = running + change
        push!(base, plain(min(running, after)))
        # zeros, not ECharts' empty value "-": a bar stacked on an empty value is not drawn
        push!(rise, change >= 0 ? plain(float(change)) : 0.0)
        push!(fall, change < 0 ? plain(-float(change)) : 0.0)
        running = after
    end
    totals = Any[0.0 for _ in names]
    if total !== nothing
        push!(names, total)
        push!(base, 0.0)
        push!(rise, 0.0)
        push!(fall, 0.0)
        push!(totals, plain(running))
    end
    # Stacked bars, every sign stacked on the one below (stackStrategy "all"), the base drawn transparent
    stacked(name, data, color) = Dict{String,Any}("type" => "bar", "name" => name, "stack" => "waterfall",
        "stackStrategy" => "all", "data" => data, "itemStyle" => Dict{String,Any}("color" => color))
    series = Any[
        merge(stacked("Base", base, "transparent"), Dict{String,Any}("silent" => true,
            "tooltip" => Dict{String,Any}("show" => false), "emphasis" => Dict{String,Any}("disabled" => true))),
        stacked("Increase", rise, increase),
        stacked("Decrease", fall, decrease),
    ]
    total === nothing || push!(series, stacked(total, totals, color_total))
    return EChart(Dict{String,Any}(
        "xAxis" => Dict{String,Any}("type" => "category", "data" => names),
        "yAxis" => Dict{String,Any}("type" => "value"),
        "tooltip" => Dict{String,Any}("trigger" => "item"),
        "series" => series,
    ), height)
end

register_chart_type!(ChartType("Waterfall", :waterfall,
    "How a total is built up step by step: each bar from the running total before a change to the total after it, " *
    "increases and decreases in their colours, and the total reached", "Stacked bars on a transparent base"))
