@testset "Filtering iterators" begin
    values = [1, 2, -6, missing, NaN, 0]
    nan_free = MetidaBase.skipnanormissing(values)
    @test collect(nan_free) == [1.0, 2.0, -6.0, 0.0]
    @test collect(eachindex(nan_free)) == [1, 2, 3, 6]
    @test collect(keys(nan_free)) == [1, 2, 3, 6]
    @test length(nan_free) == 4
    @test eltype(nan_free) == Float64
    @test nan_free[1] == 1
    @test_throws ErrorException nan_free[4]
    @test_throws ErrorException nan_free[5]

    positive = MetidaBase.skipnonpositive(values)
    @test collect(positive) == [1, 2]
    @test collect(eachindex(positive)) == [1, 2]
    @test collect(keys(positive)) == [1, 2]
    @test length(positive) == 2
    @test eltype(positive) == Float64
    @test positive[2] == 2
    for index in 3:6
        @test_throws ErrorException positive[index]
    end

    @test isempty(collect(MetidaBase.skipnanormissing([missing, NaN])))
    @test isempty(collect(MetidaBase.skipnonpositive([-1, 0, NaN, missing])))
    @test isempty(collect(MetidaBase.skipnanormissing(Float64[])))
    @test isempty(collect(MetidaBase.skipnonpositive(Int[])))
    @test collect(MetidaBase.skipnanormissing([1.0, Inf, -Inf])) == [1.0, Inf, -Inf]
    @test collect(MetidaBase.skipnonpositive([Inf, -Inf, -0.0, 0.0])) == [Inf]

    @test !MetidaBase.isnanormissing(1)
    @test !MetidaBase.isnanormissing(1.0)
    @test MetidaBase.isnanormissing(NaN)
    @test MetidaBase.isnanormissing(missing)
    @test !MetidaBase.ispositive(missing)
    @test !MetidaBase.ispositive(nothing)
    @test !MetidaBase.ispositive(0)
    @test !MetidaBase.ispositive(-0.0)
    @test !MetidaBase.ispositive(NaN)
    @test MetidaBase.ispositive(Inf)
end
