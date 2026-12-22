@testset "Utilities" begin
    @test MetidaBase.parse_gkw("s") == [:s]
    @test MetidaBase.parse_gkw(:s) == [:s]
    @test MetidaBase.parse_gkw([:s]) == [:s]
    @test MetidaBase.parse_gkw(["s"]) == [:s]
    @test MetidaBase.parse_gkw(Union{AbstractString, Symbol}[:a, "b"]) == [:a, :b]
    @test MetidaBase.parse_gkw(Any[:a, "b"]) == [:a, :b]
    @test isempty(MetidaBase.parse_gkw(String[]))
    @test_throws ArgumentError MetidaBase.parse_gkw([1, 2])
    @test_throws ArgumentError MetidaBase.parse_gkw(1)
    @test_throws ArgumentError MetidaBase.parse_gkw(Any[:a, 1])

    @test Set(MetidaBase.nonunique([1, 2, 3, 3, 4, 5, 6, 6])) == Set([3, 6])
    @test isempty(MetidaBase.nonunique(Int[]))
    @test isempty(MetidaBase.nonunique([1, 2, 3]))
    @test MetidaBase.nonunique([1, 1, 1]) == [1]
    @test isequal(MetidaBase.nonunique(Union{Missing, Int}[missing, 1, missing]), [missing])
    @test isequal(MetidaBase.nonunique([NaN, 1.0, NaN]), [NaN])

    @test MetidaBase.sortbyvec!(collect(1:8), [2, 5, 3, 1, 8, 4, 6, 7]) ==
          [2, 5, 3, 1, 8, 4, 6, 7]
    @test MetidaBase.sortbyvec!(collect(1:8), [2, 5, 3, 8, 4, 6, 7]) ==
          [2, 5, 3, 8, 4, 6, 7, 1]
    @test isempty(MetidaBase.sortbyvec!(Int[], Int[]))

    @test MetidaBase.sdfromcv(0.4) ≈ 0.38525317015992666
    @test MetidaBase.varfromcv(0.4) ≈ 0.1484200051182734
    @test MetidaBase.cvfromvar(0.4) ≈ 0.7013021443295824
    @test MetidaBase.cvfromsd(0.4) ≈ 0.41654636115540644
    for cv in (0.0, 0.1, 0.4, 2.0)
        @test MetidaBase.cvfromvar(MetidaBase.varfromcv(cv)) ≈ cv
        @test MetidaBase.cvfromsd(MetidaBase.sdfromcv(cv)) ≈ cv
    end
    @test MetidaBase.varfromcv(0) == 0
    @test MetidaBase.sdfromcv(0) == 0
end
