@testset "MetidaTable" begin
    @testset "Construction and Tables.jl" begin
        table = MetidaBase.metida_table([1, 2, 3], ["a", "b", "c"])
        @test Tables.istable(table)
        @test Tables.columnaccess(table)
        @test Tables.rowaccess(table)
        @test names(table) == [:x1, :x2]
        @test length(table) == 3
        @test size(table, 1) == 3
        @test size(table, 2) == 2
        @test_throws ErrorException size(table, 3)
        @test Tables.columns(table) === table
        @test Tables.rows(table) === table
        @test Tables.columnnames(table) == [:x1, :x2]
        @test Tables.getcolumn(table, 1) === table[:, 1]
        @test Tables.getcolumn(table, :x2) === table[:, :x2]
        @test Tables.schema(table) == Tables.Schema([:x1, :x2], [Int, String])

        selected = table[:, [2, 1]]
        @test names(selected) == [:x2, :x1]
        @test selected[:, 1] === table[:, 2]
        @test names(table[:, [:x2]]) == [:x2]
        @test table[2, :x1] == 2
        @test table[2, 2] == "b"

        row = table[2, :]
        @test Tables.getcolumn(row, 1) == 2
        @test Tables.getcolumn(row, :x2) == "b"
        @test Tables.columnnames(row) == [:x1, :x2]
        @test render(row) == "Row: (x1 = 2, x2 = b)"
        @test [(row[:x1], row[:x2]) for row in table] == [(1, "a"), (2, "b"), (3, "c")]

        named = MetidaBase.metida_table((b = [1, 2], a = ["x", "y"]))
        @test names(named) == [:b, :a]
        @test_throws ErrorException MetidaBase.metida_table([1], [1, 2])
        @test_throws ErrorException MetidaBase.metida_table([1], names = (:a, :b))
    end

    @testset "Mutation" begin
        table = MetidaBase.metida_table([1, 2], ["a", "b"], names = (:a, :b))
        table[1, :a] = 10
        @test table[1, :a] == 10
        @test pushfirst!(table, [0, " "]) === table
        @test table[1, :a] == 0
        @test pushfirst!(table, (b = "d", a = 4)) === table
        @test table[1, :a] == 4
        @test table[:, :b] == ["d", " ", "a", "b"]
        @test_throws ErrorException pushfirst!(table, [1])
        @test_throws ErrorException pushfirst!(table, (a = 1, c = 2))

        other = MetidaBase.metida_table([5], ["e"], names = (:a, :b))
        old_length = length(table)
        @test append!(table, other) === table
        @test length(table) == old_length + 1
        @test table[length(table), :b] == "e"
        reversed = MetidaBase.metida_table(["f"], [6], names = (:b, :a))
        append!(table, reversed)
        @test table[length(table), :a] == 6
        wrong = MetidaBase.metida_table([1], ["x"], names = (:a, :c))
        @test_throws ErrorException append!(table, wrong)
    end

    @testset "Compact show" begin
        cases = [
            (
                MetidaBase.metida_table([1, 22], ["a", "b"], names = (:a, :b)),
                " ------- --------\n" *
                "      a        b\n" *
                "  Int64   String\n" *
                " ------- --------\n" *
                "      1        a\n" *
                "     22        b\n" *
                " ------- --------\n",
            ),
            (
                MetidaBase.metida_table([1, -22], names = (:single,)),
                " --------\n" *
                "  single\n" *
                "   Int64\n" *
                " --------\n" *
                "       1\n" *
                "     -22\n" *
                " --------\n",
            ),
            (
                MetidaBase.metida_table([1, 2], [missing, NaN], names = (:id, :value)),
                " ------- ----------\n" *
                "     id      value\n" *
                "  Int64   Float64?\n" *
                " ------- ----------\n" *
                "      1    missing\n" *
                "      2        NaN\n" *
                " ------- ----------\n",
            ),
            (
                MetidaBase.metida_table(["", "я"], [-1, 20], names = (:ключ, :число)),
                " -------- -------\n" *
                "    ключ   число\n" *
                "  String   Int64\n" *
                " -------- -------\n" *
                "              -1\n" *
                "       я      20\n" *
                " -------- -------\n",
            ),
        ]
        for (table, expected) in cases
            output = IOBuffer()
            @test Base.show(output, table) === nothing
            @test String(take!(output)) == expected
            @test render(table) == expected
        end

        empty_rows = MetidaBase.metida_table(Int[], names = (:a,))
        @test render(empty_rows) ==
              " -------\n      a\n  Int64\n -------\n -------\n"
        @test_throws ArgumentError length(MetidaBase.metida_table(NamedTuple()))
    end

    @testset "External tables and CSV" begin
        table = MetidaBase.metida_table([1, 2], ["a", "b"], names = (:a, :b))
        typed = Table(table)
        frame = DataFrame(table)
        @test Tables.columntable(typed) == (a = [1, 2], b = ["a", "b"])
        @test names(frame) == ["a", "b"]
        @test frame.a == [1, 2]
        @test frame.b == ["a", "b"]

        output = IOBuffer()
        CSV.write(output, table)
        seekstart(output)
        csv_frame = CSV.read(output, DataFrame)
        @test csv_frame == frame
    end

    @testset "Index dictionaries" begin
        table = MetidaBase.metida_table([1, 2, 1], ["a", "b", "a"], names = (:a, :b))
        indices = MetidaBase.indsdict!(Dict(), table)
        @test indices[(1, "a")] == [1, 3]
        @test indices[(2, "b")] == [2]
        @test MetidaBase.indsdict!(Dict(), table[:, 1]) == Dict(1 => [1, 3], 2 => [2])
        @test isempty(MetidaBase.indsdict!(Dict(), Int[]))
        MetidaBase.indsdict!(indices, table)
        @test indices[(1, "a")] == [1, 3, 1, 3]
    end
end
