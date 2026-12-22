using MetidaBase
using Test, Tables, TypedTables, DataFrames, CSV

@testset "MetidaBase.jl" begin
    include("helpers.jl")
    include("metida_table.jl")
    include("tableprint.jl")
    include("dataset.jl")
    include("iterators.jl")
    include("utils.jl")
end
