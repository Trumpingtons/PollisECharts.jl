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
| `line`, `scatter`, `bar` (and `!`) | Series from vectors or from the columns of a table |
| `waterfall` | A running total, step by step, that may cross zero |
| `catalogue()` | The chart types, a list that grows |
| `title!`, `xaxis!`, `yaxis!`, `legend!`, `option!` | Any key of the option |
| `html`, `save_html` | The chart as HTML, or a page of its own |

In [Pollis](https://pollis.org), notebooks and the Plots tab draw a chart with Pollis's own copy of ECharts, from
the type `application/vnd.pollis.echarts+json`. Jupyter and Google Colab show its HTML, which loads ECharts 6.0.0
from jsDelivr.

The vignette, `vignette/PollisECharts.tex`, shows the functions with figures and compares loading times.

MIT licence. ECharts is under the Apache License 2.0 and is not included.
