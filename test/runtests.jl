using PollisECharts
using JSON
using Test

# The option of a chart as Pollis receives it, read back from its JSON
received(c) = JSON.parse(repr(MIME(PollisECharts.MIME_TYPE), c))

@testset "PollisECharts" begin
    @testset "A chart and its series" begin
        c = line([1, 2, 3], [1.0, 4.0, 9.0]; name = "Squares", showSymbol = false)
        scatter!(c, [1, 2], [2.0, 3.0]; symbolSize = 4)
        r = received(c)
        @test r["height"] == 400
        @test r["option"]["xAxis"] == Dict("type" => "value")
        @test [s["type"] for s in r["option"]["series"]] == ["line", "scatter"]
        @test r["option"]["series"][1] == Dict("type" => "line", "name" => "Squares", "showSymbol" => false,
            "data" => [[1, 1.0], [2, 4.0], [3, 9.0]])
        @test r["option"]["series"][2]["symbolSize"] == 4
        @test haskey(r["option"], "legend")
        @test_throws DimensionMismatch line([1, 2], [1.0])
    end

    @testset "Gaps for NaN, Inf and missing" begin
        r = received(line([1, 2, 3, 4], [1.0, NaN, Inf, missing]))
        @test r["option"]["series"][1]["data"] == [[1, 1.0], [2, nothing], [3, nothing], [4, nothing]]
    end

    @testset "Options merged key by key" begin
        c = echart(height = 300, title = (text = "A",), xAxis = (name = "x",))
        xaxis!(c; type = "log")
        yaxis!(c; type = "log", name = "error")
        title!(c, "Errors"; left = "center")
        legend!(c; left = "right")
        option!(c; grid = (left = 60,))
        option!(c, Dict(:tooltip => Dict(:trigger => "axis")))
        r = received(c)
        @test r["height"] == 300
        @test r["option"]["xAxis"] == Dict("type" => "log", "name" => "x")
        @test r["option"]["yAxis"] == Dict("type" => "log", "name" => "error")
        @test r["option"]["title"] == Dict("text" => "Errors", "left" => "center")
        @test r["option"]["legend"] == Dict("left" => "right")
        @test r["option"]["grid"] == Dict("left" => 60)
        @test r["option"]["tooltip"] == Dict("trigger" => "axis")
        raw = received(echart(Dict("series" => [Dict("type" => "pie", "data" => [1, 2])]); height = 200))
        @test raw == Dict("height" => 200, "option" => Dict("series" => [Dict("type" => "pie", "data" => [1, 2])]))
    end

    @testset "Series from a table" begin
        table = (n = [1, 2, 1, 2], error = [0.5, 0.25, 0.1, 0.01], rule = ["Left", "Left", "Midpoint", "Midpoint"])
        r = received(line(table, :n, :error; group = :rule))
        @test [s["name"] for s in r["option"]["series"]] == ["Left", "Midpoint"]
        @test r["option"]["series"][2]["data"] == [[1, 0.1], [2, 0.01]]
        rows = [(x = 1, y = 2.0), (x = 2, y = 3.0)]
        r = received(bar(rows, :x, :y))
        @test r["option"]["series"][1] == Dict("type" => "bar", "name" => "y", "data" => [[1, 2.0], [2, 3.0]])
    end

    @testset "Waterfall" begin
        r = received(waterfall(["Sales", "Costs", "Tax"], [120, -70, -15]; total = "Profit"))
        o = r["option"]
        @test o["xAxis"]["data"] == ["Sales", "Costs", "Tax", "Profit"]
        @test [s["name"] for s in o["series"]] == ["Base", "Increase", "Decrease", "Profit"]
        @test o["series"][1]["data"] == [0.0, 50.0, 35.0, 0.0]
        @test o["series"][2]["data"] == [120.0, 0.0, 0.0, 0.0]
        @test o["series"][3]["data"] == [0.0, 70.0, 15.0, 0.0]
        @test o["series"][4]["data"] == [0.0, 0.0, 0.0, 35.0]
        @test all(s["stackStrategy"] == "all" for s in o["series"])
        # A total that crosses zero: each bar from the total before it to the total after it
        crossing = received(waterfall(["a", "b"], [-10, 25]; start = 5, total = nothing))["option"]
        @test crossing["series"][1]["data"] == [-5.0, -5.0]
        @test crossing["series"][2]["data"] == [0.0, 25.0]
        @test crossing["series"][3]["data"] == [10.0, 0.0]
        @test length(crossing["series"]) == 3
        @test_throws DimensionMismatch waterfall(["a"], [1, 2])
    end

    @testset "The catalogue" begin
        types = catalogue()
        @test [t.name for t in types] == ["Line", "Scatter", "Bar", "Waterfall"]
        @test all(t -> isdefined(PollisECharts, t.function), types)
        @test all(t -> !isempty(t.description) && !isempty(t.built_from), types)
        @test_throws ArgumentError PollisECharts.register_chart_type!(PollisECharts.ChartType("Again", :waterfall, "d", "b"))
    end

    @testset "HTML outside Pollis" begin
        c = scatter([1], [2]; name = "</script><b>")
        h = html(c)
        @test occursin(PollisECharts.ECHARTS_URL, h)
        @test occursin("height:400px", h)
        @test !occursin("</script><b>", h)
        @test occursin("<\\/script><b>", h)
        @test repr(MIME"text/html"(), c) isa String
        @test showable(MIME(PollisECharts.MIME_TYPE), c)
        path = save_html(tempname() * ".html", c; title = "A <chart>")
        @test occursin("<title>A &lt;chart></title>", read(path, String))
        @test repr(MIME"text/plain"(), c) == "EChart, 400 pixels high, 1 series: scatter"
    end
end
