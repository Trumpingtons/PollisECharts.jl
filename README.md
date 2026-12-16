# PollisECharts.jl

Charts of [Apache ECharts](https://echarts.apache.org) written from Julia, with nothing but JSON.jl and Tables.jl.
A chart is ECharts' option, kept as a `Dict`; a browser draws it. It loads in a fraction of a second.

```julia
using PollisECharts
c = line(1:10, (1:10) .^ 2; name = "Squares")
scatter!(c, 1:10, 10 .* (1:10); name = "Tens")
title!(c, "Two series")
yaxis!(c; type = "log")

line(table, :n, :error; group = :rule)          # one line for each rule
waterfall(["Sales", "Costs", "Tax"], [120, -70, -15]; total = "Profit")
option!(c; dataZoom = [(type = "slider",)])     # any key of ECharts' option
save_html("chart.html", c)
```

| Function | What it does |
|---|---|
| `line`, `scatter`, `bar` (and `!`) | Series from vectors or a table's columns |
| `waterfall` | A running total, step by step, that may cross zero |
| `domain_colouring` | A function of a complex variable, by colour |
| `surface` | A surface in 3D, drawn by ECharts GL |
| `word_cloud` | Words sized by their weights, drawn by echarts-wordcloud |
| `catalogue()` | The chart types, a list that grows |
| `title!`, `xaxis!`, `yaxis!`, `legend!`, `option!` | Any key of the option |
| `html`, `save_html` | The chart as HTML, or a page of its own |

In [Pollis](https://pollis.org), notebooks and the Plots tab draw a chart with Pollis's own copy of ECharts.
Jupyter and Google Colab show its HTML, which loads ECharts 6.0.0 from jsDelivr.

The vignette, `vignette/PollisECharts.tex`, shows the functions with figures.

MIT licence. ECharts (Apache License 2.0), ECharts GL (BSD 3-Clause) and echarts-wordcloud (ISC) are not included.
