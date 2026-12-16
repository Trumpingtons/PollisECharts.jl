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

    @testset "Domain colouring" begin
        # Colours worked by hand: hue, saturation and lightness to red, green and blue
        hex = PollisECharts.hsl_hex
        @test (hex(0, 1, 0.5), hex(1 / 6, 1, 0.5), hex(1 / 3, 1, 0.5), hex(1 / 2, 1, 0.5), hex(2 / 3, 1, 0.5)) ==
              ("#ff0000", "#ffff00", "#00ff00", "#00ffff", "#0000ff")
        @test hex(0.25, 1, 0.5) == "#80ff00"  # 127.5 rounds to 128
        @test hex(0, 0, 0.5) == "#808080"
        # At modulus 1 the lightness is 0.08 + 0.84 atan(1) 2/π = 1/2: the pure hue of the argument
        colour = PollisECharts.domain_colour
        @test (colour(1.0; lines = false), colour(-1.0; lines = false), colour(1.0im; lines = false)) == ("#ff0000", "#00ffff", "#80ff00")
        @test colour(1.0) == "#d10000"  # on a level line, log2 1 = 0: lightness 0.82 / 2 = 0.41, red 2 × 0.41 × 255 = 209.1
        @test colour(0.0) == "#290000"   # lightness 0.08: 0.16 × 255 = 40.8
        @test (colour(complex(Inf, 0)), colour(complex(NaN, 0))) == ("#ffffff", "#808080")
        c = domain_colouring(z -> z; n = 5)
        data = received(c)["option"]["series"][1]["data"]
        @test length(data) == 25
        @test data[1]["value"] == [0, 0, 0] && data[1]["itemStyle"]["color"] == colour(-2 - 2im)
        @test data[25]["value"] == [4, 4, 0] && data[25]["itemStyle"]["color"] == colour(2 + 2im)
        @test received(c)["option"]["xAxis"]["data"] == ["-2.0", "-1.0", "0.0", "1.0", "2.0"]
        @test PollisECharts.label_interval.((5, 161, 201, 101, 13)) == (0, 19, 24, 9, 2)
        @test_throws DimensionMismatch domain_colouring(1:2, 1:3, zeros(ComplexF64, 3, 2))
        @test !haskey(received(c), "gl")
    end

    @testset "Surfaces, drawn by ECharts GL" begin
        g = surface([0, 1, 2], [10, 20], [1 2; 3 4; 5 6])
        series = received(g)["option"]["series"][1]
        # Row by row of y, x increasing along each
        @test series["data"] == [[0, 10, 1], [1, 10, 3], [2, 10, 5], [0, 20, 2], [1, 20, 4], [2, 20, 6]]
        @test series["parametric"] == false && series["type"] == "surface"
        @test received(g)["gl"] == true
        @test (received(g)["option"]["visualMap"]["min"], received(g)["option"]["visualMap"]["max"]) == (1, 6)
        p = surface([1 2; 3 4], [5 6; 7 8], [9 10; 11 12])
        @test received(p)["option"]["series"][1]["data"] == [[1, 5, 9, 0, 0], [3, 7, 11, 1, 0], [2, 6, 10, 0, 1], [4, 8, 12, 1, 1]]
        @test received(p)["option"]["series"][1]["parametric"] == true
        @test_throws DimensionMismatch surface(1:2, 1:2, zeros(3, 2))
        @test_throws DimensionMismatch surface(zeros(2, 2), zeros(2, 2), zeros(2, 3))
        # ECharts GL loaded in HTML only for a chart that needs it, as a series or a component
        @test occursin(PollisECharts.ECHARTS_GL_URL, html(g))
        @test !occursin(PollisECharts.ECHARTS_GL_URL, html(line([1, 2], [3, 4])))
        @test PollisECharts.uses_gl(echart(; grid3D = (;), series = [(type = "scatter3D", data = [[1, 2, 3]])]))
        @test !PollisECharts.uses_gl(echart(; series = (type = "line", data = [1, 2])))
    end

    @testset "Word clouds, drawn by echarts-wordcloud" begin
        w = word_cloud(["eggs", "milk", "bread"], [6, 25, 18])
        r = received(w)
        series = r["option"]["series"][1]
        @test series["type"] == "wordCloud" && series["shape"] == "circle"
        # The heaviest word first, each word with the colours in turn
        @test [(d["name"], d["value"]) for d in series["data"]] == [("milk", 25), ("bread", 18), ("eggs", 6)]
        @test [d["textStyle"]["color"] for d in series["data"]] == PollisECharts.WORD_CLOUD_COLOURS[1:3]
        @test series["sizeRange"] == [12, 56] && series["rotationRange"] == [0, 0]
        @test r["wordcloud"] == true && !haskey(r, "gl") && !haskey(r["option"], "xAxis")
        @test !haskey(received(line([1, 2], [3, 4])), "wordcloud")
        # From a dictionary of counts and from the columns of a table, the same words
        d = received(word_cloud(Dict("eggs" => 6, "milk" => 25, "bread" => 18)))["option"]["series"][1]["data"]
        t = received(word_cloud((item = ["eggs", "milk", "bread"], n = [6, 25, 18]), :item, :n))["option"]["series"][1]["data"]
        @test d == t == series["data"]
        # Colours in turn past the end of the palette, words turned upright, keys of the series
        many = received(word_cloud(string.('a':'k'), 11:-1:1; colours = ["#000", "#fff"], rotate = true, gridSize = 2))
        ms = many["option"]["series"][1]
        @test [x["textStyle"]["color"] for x in ms["data"]][1:3] == ["#000", "#fff", "#000"]
        @test ms["rotationRange"] == [-90, 90] && ms["gridSize"] == 2
        @test_throws DimensionMismatch word_cloud(["a", "b"], [1])
        @test_throws ArgumentError word_cloud(["a", "b"], [1, -1])
        @test_throws ArgumentError word_cloud(["a"], [NaN])
        # echarts-wordcloud loaded in HTML only for a word cloud, after ECharts
        @test occursin(PollisECharts.ECHARTS_WORDCLOUD_URL, html(w))
        @test !occursin(PollisECharts.ECHARTS_WORDCLOUD_URL, html(line([1, 2], [3, 4])))
        @test !occursin(PollisECharts.ECHARTS_GL_URL, html(w))
        # A </script> in a word cannot end the script of the HTML
        @test !occursin("</script><", html(word_cloud(["</script><b>"], [1])))
    end

    @testset "The catalogue" begin
        types = catalogue()
        @test [t.name for t in types] == ["Line", "Scatter", "Bar", "Waterfall", "Domain Colouring", "Surface", "Word Cloud"]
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
