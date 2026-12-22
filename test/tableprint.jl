function render_table(data; kwargs...)
    return sprint(io -> show_table(io, data; kwargs...))
end

table_lines(lines) = join(lines, "\n") * "\n"

@testset "Universal table rendering" begin
    @testset "Tables and compact values" begin
        table = (a = [1, 22], b = ["a", "b"])
        expected = " ------- --------\n" *
            "      a        b\n" *
            "  Int64   String\n" *
            " ------- --------\n" *
            "      1        a\n" *
            "     22        b\n" *
            " ------- --------\n"
        @test render_table(table) == expected
        @test render_table(table; types = :schema) == expected
        @test render_table(table; types = :eltype) == expected
        @test render_table(table; types = nothing) ==
              render_table(table; header = ["a", "b"])

        strings = ["plain", "β", "σ²", "line\nbreak"]
        floats = [0.0, NaN, Inf, -0.07916666666666666]
        ints = [1, -2, 30, 400]
        comments = Union{Missing, String}["x", missing, "γ", "z"]
        compact_table = MetidaBase.metida_table(
            strings, floats, ints, comments; names = (:Name, :β, :N, :Comment),
        )
        compact_expected = table_lines([
            raw" ------------- ------------ ------- ---------",
            raw"         Name            β       N   Comment",
            raw"       String      Float64   Int64   String?",
            raw" ------------- ------------ ------- ---------",
            raw"        plain          0.0       1         x",
            raw"            β          NaN      -2   missing",
            raw"           σ²          Inf      30         γ",
            raw"  line\nbreak   -0.0791667     400         z",
            raw" ------------- ------------ ------- ---------",
        ])
        @test render_table(compact_table; value_style = :compact) == compact_expected

        explicit_expected = table_lines([
            raw" ------------- ------------ ----- ---------",
            raw"         Name            β     N   Comment",
            raw" ------------- ------------ ----- ---------",
            raw"        plain          0.0     1         x",
            raw"            β          NaN    -2   missing",
            raw"           σ²          Inf    30         γ",
            raw"  line\nbreak   -0.0791667   400         z",
            raw" ------------- ------------ ----- ---------",
        ])
        @test render_table(
            compact_table;
            header = ["Name", "β", "N", "Comment"],
            value_style = :compact,
        ) == explicit_expected

        matrix = Any[
            "Random 1" "σ² formulation: 1" :var 0.200097
            "Residual" "σ²" :var NaN
            "Unicode β" "missing" :var missing
        ]
        borderless_expected = table_lines([
            raw"  Random 1    σ² formulation: 1   var   0.200097",
            raw"  Residual    σ²                  var   NaN",
            raw"  Unicode β   missing             var   missing",
        ])
        @test render_table(
            matrix;
            value_style = :compact,
            alignment = :left,
            border = :none,
        ) == borderless_expected
        @test render_table(Any["a" 1]) == " --- ---\n  a   1\n --- ---\n"
    end

    @testset "Spaced output and dictionaries" begin
        table = MetidaBase.metida_table(
            [1, 2, 3], [0.0, 1, 2], [0.0, 10, 5];
            names = (:N, :Time, :Observations),
        )
        expected = " ------- --------- -------------- \n" *
            "      N      Time   Observations\n" *
            "  Int64   Float64        Float64\n" *
            " ------- --------- -------------- \n" *
            "      1       0.0            0.0\n" *
            "      2       1.0           10.0\n" *
            "      3       2.0            5.0\n" *
            " ------- --------- -------------- \n"
        @test render_table(
            table;
            types = :eltype,
            type_formatter = string,
            alignment = :auto,
            border = :spaced,
        ) == expected

        values = MetidaBase.metida_table(
            [1.23456789, 2.0], ["x", "long"]; names = (:Value, :Text),
        )
        values_expected = " --------- -------- \n" *
            "    Value  Text   \n" *
            "  Float64  String \n" *
            " --------- -------- \n" *
            "    1.235  x      \n" *
            "      2.0  long   \n" *
            " --------- -------- \n"
        @test render_table(
            values;
            formatter = (value, row, column) -> value isa Number ?
                round(value; sigdigits = 4) : value,
            types = :eltype,
            type_formatter = string,
            alignment = :auto,
            border = :spaced,
        ) == values_expected

        dict = Dict{Symbol, Any}(:A => 1.25, :LongParameter => missing)
        dict_expected = " --------------- --------- \n" *
            "      Parameter     Value\n" *
            " --------------- --------- \n" *
            "              A      1.25\n" *
            "  LongParameter   missing\n" *
            " --------------- --------- \n"
        @test render_table(dict; alignment = :auto, border = :spaced) == dict_expected

        empty_table = MetidaBase.metida_table(Float64[], Float64[]; names = (:Start, :End))
        empty_expected = " ------------ ---------- \n" *
            "  Strat time   End time\n" *
            " ------------ ---------- \n"
        @test render_table(
            empty_table;
            header = ["Strat time", "End time"],
            alignment = :auto,
            border = :spaced,
            empty_final_rule = false,
        ) == empty_expected

        multirow = MetidaBase.metida_table([1, 2], [10.0, 20.0]; names = (:Time, :AUC))
        header = (["Time" "AUC"], ["" "(cum.)"])
        multirow_expected = table_lines([
            " ------ -------- ",
            "  Time      AUC",
            "         (cum.)",
            " ------ -------- ",
            "     1     10.0",
            "     2     20.0",
            " ------ -------- ",
        ])
        @test render_table(
            multirow;
            header = header,
            formatter = (value, row, column) -> value,
            alignment = :auto,
            border = :spaced,
        ) == multirow_expected
    end

    @testset "Formatting and boundaries" begin
        formatted = render_table(
            (value = [1.23456789],);
            formatter = (value, row, column) -> round(value; sigdigits = 4),
            types = nothing,
        )
        @test formatted == " -------\n  value\n -------\n  1.235\n -------\n"

        left = render_table(
            (number = [1, 22], text = ["x", "long"]);
            alignment = :auto,
            border = :none,
            types = nothing,
        )
        @test left == "  number   text\n       1   x\n      22   long\n"
        @test render_table((number = [1, 22], text = ["x", "long"]);
            alignment = :left, border = :none, types = nothing) ==
              "  number   text\n  1        x\n  22       long\n"

        missing_table = MetidaBase.metida_table(
            Union{Missing, Float64}[1.0, missing]; names = (:value,),
        )
        full_type = "Union{Missing, Float64}"
        full_expected = " " * "-"^(textwidth(full_type) + 2) * "\n" *
            "  " * " "^(textwidth(full_type) - 5) * "value\n" *
            "  " * full_type * "\n" *
            " " * "-"^(textwidth(full_type) + 2) * "\n" *
            "  " * " "^(textwidth(full_type) - 3) * "1.0\n" *
            "  " * " "^(textwidth(full_type) - 7) * "missing\n" *
            " " * "-"^(textwidth(full_type) + 2) * "\n"
        @test render_table(missing_table; types = :eltype, type_formatter = string) ==
              full_expected

        empty = MetidaBase.metida_table(Int[], names = (:a,))
        @test render_table(empty; empty_final_rule = false) ==
              " -------\n      a\n  Int64\n -------\n"
        @test render_table(NamedTuple()) == ""
        @test render_table(Matrix{Any}(undef, 0, 0)) == ""

        values = [1, 2]
        labels = ["a", "b"]
        source = MetidaBase.metida_table(values, labels; names = (:a, :b))
        io = IOBuffer()
        @test show_table(io, source) === nothing
        @test source.table.a === values
        @test source.table.b === labels
        @test values == [1, 2]
        @test labels == ["a", "b"]

        @test_throws ArgumentError render_table((a = [1], b = [1, 2]))
        @test_throws ArgumentError render_table((a = [1],); header = ["a", "b"])
        @test_throws ArgumentError render_table((a = [1],); types = :invalid)
        @test_throws ArgumentError render_table((a = [1],); value_style = :invalid)
        @test_throws ArgumentError render_table((a = [1],); alignment = :invalid)
        @test_throws ArgumentError render_table((a = [1],); border = :invalid)
    end
end
