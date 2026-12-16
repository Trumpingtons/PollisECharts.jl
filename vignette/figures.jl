# The figures of the vignette: each chart written as a page by save_html, then photographed in a browser at a
# viewport of 900 x 432 (figure1.png to figure3.png, figure6.png) or 900 x 500 (figure4.png, figure5.png). Run from this
# folder, in an environment with PollisECharts and PollisDatasets: julia --project=ENV figures.jl
using PollisECharts, PollisDatasets

# Figure 1: the errors of three Riemann sums of exp over [0, 1], from a table, one line for each rule
riemann_sum(f, n; θ = 0.0) = sum(f((k - 1 + θ) / n) for k in 1:n) / n
rules = ("Left" => n -> riemann_sum(exp, n), "Midpoint" => n -> riemann_sum(exp, n; θ = 0.5),
    "Trapezoid" => n -> (riemann_sum(exp, n) + riemann_sum(exp, n; θ = 1.0)) / 2)
table = (n = Int[], error = Float64[], rule = String[])
for (rule, s) in rules, k in 3:16
    push!(table.n, 2^k); push!(table.error, abs(s(2^k) - (exp(1) - 1))); push!(table.rule, rule)
end
c1 = line(table, :n, :error; group = :rule)
title!(c1, "Errors of the sums of exp over [0, 1]")
xaxis!(c1; type = "log", name = "n")
yaxis!(c1; type = "log", name = "|error|")
save_html("figure1.html", c1)

# Figure 2: a waterfall, from revenue to profit
c2 = waterfall(["Revenue", "Materials", "Wages", "Energy", "Grants", "Tax"], [120, -45, -38, -12, 9, -8]; total = "Profit")
title!(c2, "From revenue to profit")
save_html("figure2.html", c2)

# Figure 3: Riemann's function of 1854, 4,001 points, with ECharts' zoom below the x axis
bracket(x) = (r = x - round(x); abs(abs(r) - 0.5) < 1e-12 ? 0.0 : r)
riemann_f(x; N = 2_000) = sum(bracket(m * x) / m^2 for m in 1:N)
xs = range(0, 1, length = 4_001)
c3 = scatter(xs, riemann_f.(xs); symbolSize = 1.5, large = true)
title!(c3, "Riemann's function, 2,000 terms")
xaxis!(c3; name = "x", min = 0, max = 1)
yaxis!(c3; name = "f(x)")
option!(c3; dataZoom = [(type = "slider",), (type = "inside",)], grid = (bottom = 80,))
save_html("figure3.html", c3)

# Figure 4: (z - 1)/(z^2 + 1) by domain colouring: a zero at 1, poles at i and -i (photographed at 900 x 500)
c4 = domain_colouring(z -> (z - 1) / (z^2 + 1))
title!(c4, "(z - 1)/(z^2 + 1)")
save_html("figure4.html", c4)

# Figure 5: the two sheets of the square root, a surface given by parameters (photographed at 900 x 500)
r = range(0.02, 2; length = 30)
θ = range(0, 4π; length = 161)
c5 = surface([r * cos(t) for r in r, t in θ], [r * sin(t) for r in r, t in θ], [sqrt(r) * sin(t / 2) for r in r, t in θ];
    names = ("Re z", "Im z", "Im √z"))
title!(c5, "The two sheets of √z")
save_html("figure5.html", c5)

# Figure 6: the 169 products of the Grocery Store Baskets, each by the number of baskets it is in
counts = Dict{String,Int}()
for item in dataset("groceries").item
    counts[item] = get(counts, item, 0) + 1
end
c6 = word_cloud(counts; sizes = (10, 64))
title!(c6, "169 products of 9,835 baskets, by how often they were bought")
save_html("figure6.html", c6)
