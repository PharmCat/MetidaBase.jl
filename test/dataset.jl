@testset "DataSet" begin
    @testset "Construction and access" begin
        data = example_ids()
        @test length(data) == 3
        @test MetidaBase.getdata(data) === data.ds
        @test first(data) === data[1]
        @test collect(data) == collect(data.ds)
        @test !Tables.istable(data)
        @test !Tables.rowaccess(data)
        @test MetidaBase.idkeys(data) == Set([:a, :b])
        @test MetidaBase.getid(data[1]) === data[1].id
        @test MetidaBase.getid(data[1], :a) == 2
        @test MetidaBase.getid(data, 1, :a) == 2
        @test MetidaBase.getid(data, :, :a) == [2, 1, 3]
        @test MetidaBase.getid_safe(data[1], :missing) === missing
        @test_throws KeyError MetidaBase.getid_unsafe(data[1], :missing)
        @test_throws BoundsError data[4]

        heterogeneous = MetidaBase.DataSet([
            ExampleIDStruct(Dict(:a => 1)),
            ExampleIDStruct(Dict(:b => 2)),
        ])
        @test MetidaBase.idkeys(heterogeneous) == Set([:a, :b])
        @test isequal(MetidaBase.getid(heterogeneous, :, :a), [1, missing])
        @test MetidaBase.uniqueidlist(heterogeneous, :a) == [Dict(:a => 1)]
        @test MetidaBase.uniqueidlist(heterogeneous, [:b]) == [Dict(:b => 2)]
        @test MetidaBase.uniqueidlist(heterogeneous, nothing) === nothing
        @test_throws BoundsError MetidaBase.idkeys(MetidaBase.DataSet(ExampleIDStruct[]))
    end

    @testset "Results" begin
        data = example_results()
        @test MetidaBase.getid(data[1]) === data[1].data.id
        @test MetidaBase.getid_safe(data[1], :a) == 2
        @test MetidaBase.getid_safe(data[1], :wrong) === missing
        @test MetidaBase.getid(data, :, :a) == [2, 1, 3]
        @test data[1, :r1] == 1
        @test data[:, :r1] == [1, 2, 3]
        @test MetidaBase.getresultindex_safe(data[1], :r1) == 1
        @test MetidaBase.getresultindex_safe(data[1], "r1") == 1
        @test MetidaBase.getresultindex_safe(data[1], repeat("untrusted-", 1000)) === missing
        @test MetidaBase.getresultindex_unsafe(data[1], :r1) == 1
        @test MetidaBase.getresultindex_unsafe(data[1], "r1") == 1
        @test MetidaBase.getresultindex_safe(data[1], :wrong) === missing
        @test_throws KeyError MetidaBase.getresultindex_unsafe(data[1], :wrong)
        @test_throws KeyError MetidaBase.getresultindex_unsafe(data[1], "wrong")

        result_data = MetidaBase.DataSet([
            ExampleResultData(Dict(:p1 => 3, :p2 => :param, :p3 => true)),
        ])
        @test haskey(result_data[1], :p1)
        @test !haskey(result_data[1], :wrong)
        @test result_data[1][:p1] == 3
        @test MetidaBase.getresultindex_safe(result_data[1], :wrong) === missing

        mixed = MetidaBase.DataSet([
            ExampleResultStruct(ExampleIDStruct(Dict(:a => 1)), Dict(:r => 1)),
            ExampleResultStruct(ExampleIDStruct(Dict(:a => 2)), Dict{Symbol, Any}()),
        ])
        @test isequal(mixed[:, :r], [1, missing])
        @test isequal(mixed[2, :r], missing)
    end

    @testset "Mutation and metadata" begin
        data = example_ids()
        item = ExampleIDStruct(Dict(:a => 4, :b => 4))
        @test push!(data, item) === data.ds
        @test data[length(data)] === item
        @test MetidaBase.getid(data[length(data)]) === item.id
        other = example_ids()
        append!(data, other)
        @test length(data) == 7
        append!(data, [item])
        @test length(data) == 8

        selected = data[1:2]
        @test selected isa MetidaBase.DataSet
        @test selected[1] === data[1]
        @test isempty(selected.metadata)

        data = MetidaBase.DataSet(example_ids().ds, Dict(:name => "source"))
        @test data.metadata == Dict(:name => "source")
        @test isempty(map(identity, data).metadata)
        @test isempty(filter(x -> true, data).metadata)
        @test isempty(MetidaBase.subset(data, 1:2).metadata)
        @test data.metadata == Dict(:name => "source")
    end

    @testset "Sorting and search" begin
        data = example_ids()
        @test sort!(data, :a) === data
        @test MetidaBase.getid(data, :, :a) == [1, 2, 3]
        sort!(data, [:b, :a]; rev = true)
        @test MetidaBase.getid(data, :, :b) == [3, 2, 1]

        data = example_ids()
        condition = Dict(:a => 2)
        @test findfirst(data, condition) == 1
        @test findlast(data, condition) == 1
        @test findall(data, condition) == [1]
        @test findnext(data, condition, 1) == 1
        @test findprev(data, condition, 3) == 1
        @test findfirst(data, Dict(:a => 10)) === nothing
        @test findlast(data, Dict(:a => 10)) === nothing
        @test isempty(findall(data, Dict(:a => 10)))
        @test findnext(data, condition, 2) === nothing
        @test findprev(data, condition, 1) == 1
        @test findfirst(data, Dict()) == 1

        @test MetidaBase.findfirstel(data, condition) === data[1]
        @test MetidaBase.findlastel(data, condition) === data[1]
        @test MetidaBase.findnextel(data, condition, 1) === data[1]
        @test MetidaBase.findprevel(data, condition, 3) === data[1]
        @test MetidaBase.findfirstel(data, Dict(:a => 10)) === nothing
        @test MetidaBase.findlastel(data, Dict(:a => 10)) === nothing
        @test MetidaBase.findnextel(data, condition, 2) === nothing
        @test MetidaBase.findprevel(data, condition, 1) === data[1]
        @test MetidaBase.findnextel(data, Dict(:a => 10), 1) === nothing
        @test MetidaBase.findprevel(data, Dict(:a => 10), 3) === nothing
        @test length(MetidaBase.findallel(data, condition)) == 1
        @test isempty(MetidaBase.findallel(data, Dict(:a => 10)))
    end

    @testset "Filter and subset" begin
        data = example_ids()
        @test MetidaBase.getid(MetidaBase.subset(data, Dict(:a => 2)), :, :a) == [2]
        @test isempty(MetidaBase.subset(data, Dict(:a => 10)))
        @test length(MetidaBase.subset(data, Dict())) == 3
        results = example_results()
        @test MetidaBase.getid(MetidaBase.subset(results, Dict(:a => 2)), :, :a) == [2]
        @test isempty(MetidaBase.subset(results, Dict(:a => 10)))

        @test MetidaBase.getid(filter(:a => x -> x == 2, data), :, :a) == [2]
        @test MetidaBase.getid(filter(Dict(:a => x -> x > 1, :b => x -> x < 3), data), :, :a) == [3]
        @test length(data) == 3
        filtered = deepcopy(data)
        @test filter!(:a => x -> x == 2, filtered) === filtered
        @test length(filtered) == 1
        filtered = deepcopy(data)
        filter!(Dict(:a => x -> x > 1, :b => x -> x < 3), filtered)
        @test MetidaBase.getid(filtered, :, :a) == [3]
        @test isempty(filter(x -> false, data))
        @test isempty(filter!(x -> false, deepcopy(data)))
    end

    @testset "Result tables" begin
        data = example_results()
        table = MetidaBase.metida_table(data; results = :r1, ids = :a)
        @test Set(names(table)) == Set([:a, :r1])
        @test Tables.columntable(table).r1 == [1, 2, 3]
        ordered = MetidaBase.metida_table(data; results = [:r2, :r1], ids = [:a, :b], order = [:r2, :r1])
        @test names(ordered) == [:a, :b, :r2, :r1]
        @test_throws ErrorException MetidaBase.metida_table(data; ids = :wrong)
        @test_throws BoundsError MetidaBase.metida_table(
            MetidaBase.DataSet(ExampleResultStruct{ExampleIDStruct}[]),
        )

        typed = Table(data; results = :r1, ids = [:a, :b])
        frame = DataFrame(data; results = :r1, ids = [:a, :b])
        @test Set(Tables.columnnames(typed)) == Set([:a, :b, :r1])
        @test Set(names(frame)) == Set(["a", "b", "r1"])
        @test frame.r1 == [1, 2, 3]
    end
end
