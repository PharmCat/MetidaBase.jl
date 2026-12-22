# Changelog

## 0.16.0

### Added

- Public `show_table` renders Tables.jl-compatible sources, dictionaries, and matrices.
- Header, type, value, alignment, border, formatter, and empty-table policies support downstream table formats without duplicating the rendering engine.

### Changed

- Compact `show(MetidaTable)` delegates to `show_table` while preserving its text format.
- Table printing is precompiled through local in-memory workloads.

### Removed

- `PrettyTables` is no longer a runtime dependency.
