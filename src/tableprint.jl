function _compact_type(::Type{T}) where T
    if Missing <: T
        return string(nonmissingtype(T), "?")
    end
    return string(T)
end

function _table_columns(data)
    if data isa AbstractDict
        return Any[collect(keys(data)), collect(values(data))],
            ["Parameter", "Value"], nothing, :dict
    elseif data isa AbstractMatrix
        columns = Any[view(data, :, column) for column in axes(data, 2)]
        return columns, String[], nothing, :matrix
    else
        table = Tables.columns(data)
        column_names = Tables.columnnames(table)
        columns = Any[Tables.getcolumn(table, name) for name in column_names]
        schema = Tables.schema(table)
        schema_types = schema === nothing ? nothing : collect(schema.types)
        return columns, string.(column_names), schema_types, :table
    end
end

function _table_header_rows(header, names, ncols)
    if header === nothing
        rows = isempty(names) ? Vector{Vector{String}}() : [names]
        explicit = false
    elseif header isa Tuple && all(row -> row isa AbstractArray, header)
        rows = [string.(vec(row)) for row in header]
        explicit = true
    elseif header isa AbstractMatrix
        rows = [string.(vec(header[row, :])) for row in axes(header, 1)]
        explicit = true
    else
        rows = [collect(string.(header))]
        explicit = true
    end
    for row in rows
        length(row) == ncols ||
            throw(ArgumentError("Header length does not match table columns"))
    end
    return rows, explicit
end

function _table_type_rows(
    types, explicit_header, kind, columns, schema_types, type_formatter,
)
    if types === nothing || explicit_header || kind !== :table
        return Vector{Vector{String}}()
    end
    selected = if types === :auto
        schema_types === nothing ? eltype.(columns) : schema_types
    elseif types === :schema
        schema_types === nothing && throw(ArgumentError("Table schema is not available"))
        schema_types
    elseif types === :eltype
        eltype.(columns)
    else
        throw(ArgumentError("Unsupported types mode: $types"))
    end
    return [[string(type_formatter(type)) for type in selected]]
end

function _table_cell(io, value, value_style)
    if value_style === :string
        return string(value)
    elseif value_style === :compact
        context = IOContext(io, :compact => true, :limit => true)
        string_value = sprint(print, value; context = context)
        return sprint(escape_string, string_value, "", sizehint = lastindex(string_value))
    else
        throw(ArgumentError("Unsupported value style: $value_style"))
    end
end

function _table_cells(io, columns, nrows, ncols, formatter, value_style)
    cells = Vector{Vector{String}}(undef, ncols)
    for column in 1:ncols
        cells[column] = Vector{String}(undef, nrows)
        for row in 1:nrows
            value = columns[column][row]
            if formatter !== nothing
                value = formatter(value, row, column)
            end
            cells[column][row] = _table_cell(io, value, value_style)
        end
    end
    return cells
end

function _table_alignments(alignment, kind, columns)
    if alignment === :right || alignment === :left
        return fill(alignment, length(columns))
    elseif alignment !== :auto
        throw(ArgumentError("Unsupported alignment: $alignment"))
    end
    if kind === :dict
        return fill(:right, length(columns))
    end
    return [
        eltype(column) <: Number || all(value -> value isa Number, column) ? :right : :left
        for column in columns
    ]
end

function _table_widths(header_rows, type_rows, cells, ncols)
    widths = zeros(Int, ncols)
    for row in Iterators.flatten((header_rows, type_rows))
        for column in 1:ncols
            widths[column] = max(widths[column], textwidth(row[column]))
        end
    end
    for column in 1:ncols
        for value in cells[column]
            widths[column] = max(widths[column], textwidth(value))
        end
    end
    return widths
end

function _table_rule(io, widths, border)
    border === :none && return nothing
    if border === :compact
        print(io, " ")
        for column in eachindex(widths)
            column > 1 && print(io, " ")
            print(io, "-"^(widths[column] + 2))
        end
        println(io)
    elseif border === :spaced
        for width in widths
            print(io, " ", "-"^(width + 2))
        end
        println(io, " ")
    else
        throw(ArgumentError("Unsupported border style: $border"))
    end
    return nothing
end

function _table_row(io, values, widths, alignments, border)
    if border === :spaced
        for column in eachindex(values)
            value = values[column]
            padding = " "^(widths[column] - textwidth(value))
            print(io, " ")
            if alignments[column] === :right
                print(io, " ", padding, value)
            else
                print(io, value, padding, " ")
            end
            column < length(values) && print(io, " ")
        end
        println(io)
        return nothing
    end
    print(io, "  ")
    for column in eachindex(values)
        column > 1 && print(io, "   ")
        value = values[column]
        padding = " "^(widths[column] - textwidth(value))
        if alignments[column] === :right
            print(io, padding, value)
        else
            print(io, value)
            column < length(values) && print(io, padding)
        end
    end
    println(io)
    return nothing
end

function _table_rows(io, rows, widths, alignments, border)
    for row in rows
        _table_row(io, row, widths, alignments, border)
    end
    return nothing
end

function _validate_table_options(types, value_style, alignment, border)
    types === nothing || types in (:auto, :schema, :eltype) ||
        throw(ArgumentError("Unsupported types mode: $types"))
    value_style in (:string, :compact) ||
        throw(ArgumentError("Unsupported value style: $value_style"))
    alignment in (:right, :left, :auto) ||
        throw(ArgumentError("Unsupported alignment: $alignment"))
    border in (:compact, :spaced, :none) ||
        throw(ArgumentError("Unsupported border style: $border"))
    return nothing
end

"""
    show_table(io::IO, data; kwargs...)

Print a table without changing its source data and return `nothing`.

`data` can be a Tables.jl-compatible table, an `AbstractDict`, or an
`AbstractMatrix`. Dictionary keys and values form the `Parameter` and `Value`
columns. Matrix columns are printed without automatic headings.

# Keywords

- `header = nothing`: automatic column names, one header row, or a tuple of
  arrays for a multi-row header.
- `formatter = nothing`: a function `(value, row, column)` applied before cell
  string conversion.
- `types = :auto`: type row mode (`:auto`, `:schema`, `:eltype`, or `nothing`).
  Automatic types use the table schema when available and fall back to column
  element types. Explicit headers suppress the type row.
- `type_formatter = MetidaBase._compact_type`: type-to-string conversion.
  Use `string` for full type names.
- `value_style = :string`: `:string` or `:compact`. Compact values use a
  compact, limited IO context and escape line breaks.
- `alignment = :right`: `:right`, `:left`, or `:auto`. Automatic alignment
  right-aligns numeric columns and dictionaries and left-aligns other columns.
- `border = :compact`: `:compact`, `:spaced`, or `:none`.
- `empty_final_rule = true`: print a second rule after the heading of an empty
  table when a border is enabled.

# Example

```julia
table = MetidaBase.metida_table([1, 2], ["a", "b"]; names = (:id, :name))
show_table(stdout, table)
```
"""
function show_table(
    io::IO,
    data;
    header = nothing,
    formatter = nothing,
    types = :auto,
    type_formatter = _compact_type,
    value_style = :string,
    alignment = :right,
    border = :compact,
    empty_final_rule = true,
)
    _validate_table_options(types, value_style, alignment, border)
    columns, names, schema_types, kind = _table_columns(data)
    ncols = length(columns)
    ncols == 0 && return nothing
    nrows = kind === :matrix ? size(data, 1) : length(first(columns))
    all(length(column) == nrows for column in columns) ||
        throw(ArgumentError("Unequal column lengths"))
    header_rows, explicit_header = _table_header_rows(header, names, ncols)
    type_rows = _table_type_rows(
        types, explicit_header, kind, columns, schema_types, type_formatter,
    )
    cells = _table_cells(io, columns, nrows, ncols, formatter, value_style)
    alignments = _table_alignments(alignment, kind, columns)
    widths = _table_widths(header_rows, type_rows, cells, ncols)
    has_heading = !isempty(header_rows) || !isempty(type_rows)

    _table_rule(io, widths, border)
    _table_rows(io, header_rows, widths, alignments, border)
    _table_rows(io, type_rows, widths, alignments, border)
    has_heading && _table_rule(io, widths, border)
    if nrows == 0
        empty_final_rule && _table_rule(io, widths, border)
        return nothing
    end
    for row in 1:nrows
        values = [cells[column][row] for column in 1:ncols]
        _table_row(io, values, widths, alignments, border)
    end
    _table_rule(io, widths, border)
    return nothing
end
