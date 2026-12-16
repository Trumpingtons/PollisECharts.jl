# Word Cloud: words drawn in sizes that follow their weights, by the word cloud series of echarts-wordcloud. A chart
# type of the catalogue.

"""The colours of the words of a word cloud, in turn from the heaviest word: those of ECharts' own palette."""
const WORD_CLOUD_COLOURS = Any["#5470c6", "#91cc75", "#fac858", "#ee6666", "#73c0de", "#3ba272", "#fc8452", "#9a60b4", "#ea7ccc"]

"""
    word_cloud(words, weights; height = 400, shape = "circle", sizes = (12, 56), rotate = false,
               colours = WORD_CLOUD_COLOURS, series...)
    word_cloud(counts::AbstractDict; ...)
    word_cloud(table, word::Symbol, weight::Symbol; ...)

A word cloud: each word of `words` drawn in a size that grows with its weight, from `sizes[1]` to `sizes[2]` pixels,
the heaviest in the middle, below room for a title, its weight shown when the mouse is over it; drawn by echarts-wordcloud, which Pollis has
and the HTML of a chart loads beside ECharts. The words may come as a dictionary of words and weights, such as
counts, or as two columns of a table. `shape` is that of the cloud: "circle", "cardioid", "diamond", "triangle",
"triangle-forward", "pentagon" or "star"; `rotate = true` turns some words upright; the words take the `colours` in
turn, from the heaviest. Other keywords are keys of ECharts' word cloud series, such as `gridSize`, the room
between words in pixels.

```julia
word_cloud(["milk", "bread", "eggs"], [25, 18, 6])
word_cloud(Dict("milk" => 25, "bread" => 18, "eggs" => 6); shape = "diamond")
```
"""
function word_cloud(words::AbstractVector, weights::AbstractVector{<:Real}; height::Integer = 400,
                    shape::AbstractString = "circle", sizes = (12, 56), rotate::Bool = false,
                    colours = WORD_CLOUD_COLOURS, series...)
    length(words) == length(weights) ||
        throw(DimensionMismatch("$(length(words)) words and $(length(weights)) weights"))
    all(w -> isfinite(w) && w >= 0, weights) || throw(ArgumentError("the weights of a word cloud are finite and not negative"))
    # From the heaviest word, which is drawn first, in the middle
    order = sortperm(collect(weights); rev = true)
    data = Any[Dict{String,Any}("name" => string(words[i]), "value" => weights[i],
                                "textStyle" => Dict{String,Any}("color" => colours[mod1(k, length(colours))]))
               for (k, i) in enumerate(order)]
    s = Dict{String,Any}("type" => "wordCloud", "shape" => shape, "data" => data,
        "sizeRange" => Any[sizes[1], sizes[2]], "rotationRange" => rotate ? Any[-90, 90] : Any[0, 0],
        "rotationStep" => 90, "gridSize" => 6, "left" => "center", "width" => "100%", "top" => "10%", "height" => "88%",
        "drawOutOfBound" => false, "shrinkToFit" => true)
    merge_into!(s, plain(series))
    return EChart(Dict{String,Any}("tooltip" => Dict{String,Any}("show" => true), "series" => Any[s]), height)
end

word_cloud(counts::AbstractDict; kw...) = word_cloud(collect(keys(counts)), collect(values(counts)); kw...)

function word_cloud(table, word::Symbol, weight::Symbol; kw...)
    columns = Tables.columns(table)
    return word_cloud(collect(Tables.getcolumn(columns, word)), collect(Tables.getcolumn(columns, weight)); kw...)
end

register_chart_type!(ChartType("Word Cloud", :word_cloud,
    "Words in sizes that follow their weights, such as counts, the heaviest in the middle, from vectors, a " *
    "dictionary or the columns of a table",
    "Word cloud series of echarts-wordcloud"))
