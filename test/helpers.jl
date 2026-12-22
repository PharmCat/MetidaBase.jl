struct ExampleIDStruct <: MetidaBase.AbstractSubject
    id::Dict
end

struct ExampleResultStruct{T} <: MetidaBase.AbstractSubjectResult{T}
    data::T
    result::Dict
end

struct ExampleResultData <: MetidaBase.AbstractResultData
    result::Dict
end

function example_ids()
    data = [
        ExampleIDStruct(Dict(:a => 2, :b => 3)),
        ExampleIDStruct(Dict(:a => 1, :b => 1)),
        ExampleIDStruct(Dict(:a => 3, :b => 2)),
    ]
    return MetidaBase.DataSet(data)
end

function example_results()
    ids = example_ids()
    data = [
        ExampleResultStruct(item, Dict(:r1 => i, :r2 => 10i))
        for (i, item) in enumerate(ids)
    ]
    return MetidaBase.DataSet(data)
end

render(value) = sprint(show, value)
