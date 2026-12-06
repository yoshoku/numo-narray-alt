## [[0.12.1](https://github.com/yoshoku/numo-narray-alt/compare/v0.12.0...v0.12.1)] - 2026-12-06

- fixed a SEGV from `Numo::RObject#hton`, which stayed reachable as an alias of the undefined `#swap_byte`
  and swapped the bytes of object references: [#41](https://github.com/yoshoku/numo-narray-alt/pull/41)
- fixed an assertion failure in `#to_a` on debug builds of Ruby, which read an element of an empty array:
  [#42](https://github.com/yoshoku/numo-narray-alt/pull/42)
- fixed a double free from `#free` on arrays backed by a frozen String, such as those made by `from_binary`,
  `store_binary` and `Marshal.load`: [#43](https://github.com/yoshoku/numo-narray-alt/pull/43)
- fixed out-of-bounds reads and wrong values when storing a Ruby Array of NArrays whose rows have an outer
  axis of length 1 or are empty: [#44](https://github.com/yoshoku/numo-narray-alt/pull/44)
- fixed `#median` of float types to drop NaN again, a regression since v0.10.0;
  e.g. `Numo::DFloat[3, Float::NAN, 1, 2].median` returned 2.5: [#45](https://github.com/yoshoku/numo-narray-alt/pull/45)
- fixed out-of-bounds reads and writes when indexing a zero-dimensional array with an index array:
  [#47](https://github.com/yoshoku/numo-narray-alt/pull/47)
- fixed `Numo::Bit#to_binary` returning uninitialized memory or elements of the base array in the bits past
  the end of its last byte, which also reached `#marshal_dump` and `#to_string`:
  [#48](https://github.com/yoshoku/numo-narray-alt/pull/48)
- fixed crashes in `#eye`, `#poly` and `#bincount` with weights when an axis is empty:
  [#49](https://github.com/yoshoku/numo-narray-alt/pull/49)
- fixed out-of-bounds reads in `Numo::Bit#mean`, `#var`, `#stddev` and `#rms` on index views, non-contiguous
  views and arrays with an axis of length 1: [#50](https://github.com/yoshoku/numo-narray-alt/pull/50)
- fixed crashes in integer and `Numo::RObject` `/`, `%`, `<<` and `>>` on empty arrays:
  [#51](https://github.com/yoshoku/numo-narray-alt/pull/51)
  - an empty integer array divided by 0 now returns an empty array instead of raising `ZeroDivisionError`.

Many thanks to [@Watson1978](https://github.com/Watson1978) and [@wtn](https://github.com/wtn) for finding and fixing these issues.

## [[0.12.0](https://github.com/yoshoku/numo-narray-alt/compare/v0.11.2...v0.12.0)] - 2026-10-20

### Breaking changes

- removed binary I/O from `Numo::RObject`, whose binary form is a list of raw object pointers:
  [#30](https://github.com/yoshoku/numo-narray-alt/pull/30)
  - `Numo::RObject.from_string`, `#to_string` and `#store_binary` are now undefined, in addition to the
    already undefined `from_binary` and `to_binary`. Calling them through an `UnboundMethod` of
    `Numo::NArray` raises `TypeError`.
  - storing attacker-chosen bytes created arbitrary object references and crashed the GC, and
    `to_string` exposed heap addresses.
  - `Marshal.dump` of a `Numo::RObject` subclass now serializes elements instead of raw pointers.
- changed integer `**` to raise `Numo::NArray::ValueError` for a negative integer exponent, following NumPy:
  [#34](https://github.com/yoshoku/numo-narray-alt/pull/34)
  - unsigned integer types previously never returned (e.g. `Numo::UInt8[1, 2] ** -2`), and signed types
    returned 0 even for a base of 1 or -1. A float exponent still upcasts to `Numo::DFloat`.

### Fixes

- fixed a use-after-free, a heap buffer overflow and an uninitialized tail in `store_array`, reached by
  `.cast(Array)`, `#store` and `#[]=`: [#19](https://github.com/yoshoku/numo-narray-alt/pull/19)
- fixed out-of-bounds writes in `#bincount` from an overflowing output length and from a conversion
  callback that changes the receiver after it is scanned; it now raises `RangeError` for the maximum
  `size_t` item: [#20](https://github.com/yoshoku/numo-narray-alt/pull/20)
- fixed out-of-bounds access from unchecked `size_t` multiplications in shape setup, the typed allocators,
  `from_binary` and `store_binary`; an overflowing size now raises `RangeError` or `ArgumentError`:
  [#21](https://github.com/yoshoku/numo-narray-alt/pull/21), [#22](https://github.com/yoshoku/numo-narray-alt/pull/22)
- fixed crashes from an unvalidated `Marshal` payload in `#marshal_load`:
  [#23](https://github.com/yoshoku/numo-narray-alt/pull/23)
- fixed an interpreter abort (`[BUG] start_dim (0) out of range`) on views of a zero-dimensional array in
  `#contiguous?`, `#to_binary`, `#marshal_dump` and `#reshape!`: [#24](https://github.com/yoshoku/numo-narray-alt/pull/24)
- fixed out-of-bounds reads from the view offset of `Numo::Bit` in `#to_binary` and of `Numo::RObject`
  in `#marshal_dump`: [#25](https://github.com/yoshoku/numo-narray-alt/pull/25)
- fixed `#reshape!` and `#marshal_load` to validate their arguments before modifying the array:
  [#26](https://github.com/yoshoku/numo-narray-alt/pull/26)
  - a raise no longer leaves the array describing memory it does not own.
  - both methods now raise on a frozen NArray, like other mutating methods.
  - a large reshape argument list is no longer allocated on the machine stack.
- fixed wrong values and out-of-bounds reads when storing a Ruby Array of NArrays:
  [#27](https://github.com/yoshoku/numo-narray-alt/pull/27)
- fixed `Numo::Bit#fill` corrupting bits outside a view that starts past the first word:
  [#28](https://github.com/yoshoku/numo-narray-alt/pull/28)
- fixed a heap buffer overflow and misplaced writes from `#store_binary` on a view:
  [#31](https://github.com/yoshoku/numo-narray-alt/pull/31)
  - the data is now written at the view's offset instead of the start of the base buffer.
  - non-contiguous views and `Numo::Bit` views with a bit offset are now rejected.
  - a frozen String is no longer used zero-copy for a view; the data is always copied.
- fixed `#expand_dims` to raise `Numo::NArray::DimensionError` when the result exceeds the maximum
  number of dimensions, which caused wrong reduction results: [#32](https://github.com/yoshoku/numo-narray-alt/pull/32)
- fixed `Numo::RObject` subclasses storing the source array into every element:
  [#33](https://github.com/yoshoku/numo-narray-alt/pull/33)
- fixed `Numo::Bit#swap_byte`, `#hton`, `#to_network` and `#to_swapped` running past the packed buffer:
  [#35](https://github.com/yoshoku/numo-narray-alt/pull/35)
- fixed out-of-bounds access through a `:new` axis placed before an index-array dimension of a view,
  which also affected broadcasting and `dot`: [#36](https://github.com/yoshoku/numo-narray-alt/pull/36)
- fixed out-of-bounds access in `#flatten` of an empty view: [#37](https://github.com/yoshoku/numo-narray-alt/pull/37)
- fixed a crash when writing to an empty `Numo::Bit` array, e.g. `Numo::Bit.zeros(0, 3)`:
  [#38](https://github.com/yoshoku/numo-narray-alt/pull/38)
- fixed a crash in `Numo::Bit#each_with_index` on a zero-dimensional array:
  [#39](https://github.com/yoshoku/numo-narray-alt/pull/39)
- fixed a crash when indexing a zero-dimensional array with `false`, `:rest` or `:~`; it now returns
  the element, like `a[]`: [#40](https://github.com/yoshoku/numo-narray-alt/pull/40)

Many thanks to [@Watson1978](https://github.com/Watson1978) for finding and fixing almost all of these issues.

## [[0.11.3](https://github.com/yoshoku/numo-narray-alt/compare/v0.11.3...v0.11.4)] - 2026-12-06

This is a maintenance release for the 0.11 series that backports the fixes in
[v0.12.1](https://github.com/yoshoku/numo-narray-alt/compare/v0.12.0...v0.12.1).

## [[0.11.3](https://github.com/yoshoku/numo-narray-alt/compare/v0.11.2...v0.11.3)] - 2026-10-20

This is a maintenance release for the 0.11 series that backports the fixes in
[v0.12.0](https://github.com/yoshoku/numo-narray-alt/compare/v0.11.2...v0.12.0).

## [[0.11.2](https://github.com/yoshoku/numo-narray-alt/compare/v0.11.1...v0.11.2)] - 2026-08-12

- fixed `Numo::NArray.parse` to stop evaluating its input as Ruby code:
  [#16](https://github.com/yoshoku/numo-narray-alt/pull/16)
  - every whitespace-delimited token was passed to `eval`, so parsing text from a file, an upload or
    a request parameter ran arbitrary Ruby in the host process.
  - each token is now parsed as a numeric literal (`Integer()`, `Float()`, then `Complex()` for a
    trailing imaginary unit), plus the `true`, `false` and `nil` literals; anything else raises
    `ArgumentError` naming the offending token.
- fixed `Numo::RObject#format` and `#format_to_a` to build the element string without a fixed stack
  buffer: [#18](https://github.com/yoshoku/numo-narray-alt/pull/18)
  - an element whose `to_s` exceeded 47 bytes overflowed the `char s[48]` buffer with attacker-chosen
    bytes, e.g. `Numo::RObject.cast(['A' * 4096]).format`.
  - an element containing a NUL byte now formats in full instead of being truncated at the NUL.

## [[0.11.1](https://github.com/yoshoku/numo-narray-alt/compare/v0.11.0...v0.11.1)] - 2026-08-10

- fixed `store_binary` to reject a non-String argument, which allowed the narray data pointer to be
  replaced via `RSTRING_PTR` on an arbitrary object: [#14](https://github.com/yoshoku/numo-narray-alt/pull/14)
- fixed `reshape` to reject negative dimension arguments and a zero-size product,
  which caused out-of-bounds access with e.g. `reshape(-2, -3)` and SIGFPE with `reshape(0, nil)`:
  [#15](https://github.com/yoshoku/numo-narray-alt/pull/15)
- fixed bounds checking and argument validation on the indexing path: [#17](https://github.com/yoshoku/numo-narray-alt/pull/17)
  - rejected a non-Integer or zero step in range indexing, which caused SIGFPE with e.g. `arr[(0..9).step(0.5)]`
    and silently truncated a fractional step.
  - checked the type of the array returned by `where` instead of the Bit index itself,
    which called `rb_bug` when a Bit view was passed as an index.
  - bound-checked `q[i].orig_dim` on the data-array indexing path, where an out-of-bounds read was reachable
    by a trailing `:new` axis such as `arr[true, :new]`.

## [[0.11.0](https://github.com/yoshoku/numo-narray-alt/compare/v0.10.5...v0.11.0)] - 2026-07-05

- add SSE2 support for matmul methods in Numo::SFloat and Numo::DFloat.
- add AVX and NEON support for +, -, *, /, matmul, and sqrt methods in Numo::SFloat and Numo::DFloat.
- add --with-no-simd option for disabling SIMD (SSE2, AVX, and NEON) implementations in Numo::SFloat and Numo::DFloat.
- use RB_ALLOCV and RB_ALLOCV_END macros instead of rb_alloc_tmp_buffer and rb_free_tmp_buffer functions.

## [[0.10.9](https://github.com/yoshoku/numo-narray-alt/compare/v0.10.8...v0.10.9)] - 2026-12-06

This is a maintenance release for the 0.10 series that backports the fixes in
[v0.11.4](https://github.com/yoshoku/numo-narray-alt/compare/v0.11.3...v0.11.4).

## [[0.10.8](https://github.com/yoshoku/numo-narray-alt/compare/v0.10.7...v0.10.8)] - 2026-10-20

This is a maintenance release for the 0.10 series that backports the fixes in
[v0.11.3](https://github.com/yoshoku/numo-narray-alt/compare/v0.11.2...v0.11.3).

## [[0.10.7](https://github.com/yoshoku/numo-narray-alt/compare/v0.10.6...v0.10.7)] - 2026-08-12

This is a maintenance release for the 0.10 series that backports the fixes in
[v0.11.2](https://github.com/yoshoku/numo-narray-alt/compare/v0.11.1...v0.11.2).

## [[0.10.6](https://github.com/yoshoku/numo-narray-alt/compare/v0.10.5...v0.10.6)] - 2026-08-11

This is a maintenance release for the 0.10 series that backports the fixes in
[v0.11.1](https://github.com/yoshoku/numo-narray-alt/compare/v0.11.0...v0.11.1).

## [[0.10.5](https://github.com/yoshoku/numo-narray-alt/compare/v0.10.4...v0.10.5)] - 2026-06-10

- fixed double macro argument reference causing double yield in the map methods of SFloat and DFloat: [#11](https://github.com/yoshoku/numo-narray-alt/pull/11)

## [[0.10.4](https://github.com/yoshoku/numo-narray-alt/compare/v0.10.3...v0.10.4)] - 2026-05-05

- removed define macro templates from `Numo::Bit` implementation.
  - `Numo::Bit` shares no commonality with other numeric types such as `Numo::Int32` or `Numo::SFloat`, so using macro templates provided no reusability benefit.

## [[0.10.3](https://github.com/yoshoku/numo-narray-alt/compare/v0.10.2...v0.10.3)] - 2026-02-18

- fixed out-of-bounds access to `na1->stridx` when `q[i].orig_dim` exceeds `na1->base.ndim` in dot operation of view:
  [cd2f136](https://github.com/yoshoku/numo-narray-alt/commit/cd2f136a3d73ef4ba33229c0c416c4d21ad0631d)

## [[0.10.2](https://github.com/yoshoku/numo-narray-alt/compare/v0.10.1...v0.10.2)] - 2026-02-14

- fixed CI workflow to correctly run ruby_memcheck by adding the valgrind option to the test task: [92c586b](https://github.com/yoshoku/numo-narray-alt/commit/92c586b8a8f1c73e9283385bc3676eb2e5a4a3a5)
- fixed memory leak in `na_alloc_shape` by moving shape deallocation before the switch statement to ensure it runs in all cases: [c87ab71](https://github.com/yoshoku/numo-narray-alt/commit/c87ab71afefc4448c639dbe3a0252953d492ee74)

## [[0.10.1](https://github.com/yoshoku/numo-narray-alt/compare/v0.10.0...v0.10.1)] - 2026-02-13

- fixed memory leaks caused by not freeing allocated shape arrays: [#9](https://github.com/yoshoku/numo-narray-alt/issues/9), [c5b768d8](https://github.com/yoshoku/numo-narray-alt/commit/c5b768d8ccec0a39beebf07bb85ae01cf0731c7f), [4018e657](https://github.com/yoshoku/numo-narray-alt/commit/4018e657552d9a209059e06a3e63bddfd4f96939)

## [[0.10.0](https://github.com/yoshoku/numo-narray-alt/compare/v0.9.14...v0.10.0)] - 2026-02-06

- refactored methods to use macro templates: sort, sort_index, median, store, aset, and cast.
- supported compilation with TruffleRuby: [#8](https://github.com/yoshoku/numo-narray-alt/pull/8)

**Breaking Changes**

- bumped minimum required Ruby version to 3.2.
- changed to compute `NARRAY_VERSION_CODE` from major, minor, and patch versions instead of hardcoding.
  - The formula for NARRY_VERSION_CODE is the same as RUBY_API_VERSION_CODE: MAJOR * 10000 + MINOR * 100 + PATCH.
    Note that this differs from the previous NARRAY_VERSION_CODE.

## [[0.9.14](https://github.com/yoshoku/numo-narray-alt/compare/v0.9.13...v0.9.14)] - 2026-01-29

- fixed the `poly` method that intermittently failed due to unsigned integer underflow and uninitialized dim field: [c4755ac](https://github.com/yoshoku/numo-narray-alt/commit/c4755acabc6621f5e3302ebe1f535dceb0496938).
- refactored multiple methods to use macro templates: abs, copysign, signbit, modf, kahan_sum, conj, im, real, imag, arg, set_imag, set_real, each, map, each_with_index, map_with_index, extract, aref, and poly.

## [[0.9.13](https://github.com/yoshoku/numo-narray-alt/compare/v0.9.12...v0.9.13)] - 2026-01-23

- fixed the `rand` method for `Numo::DComplex` to return the complex values when no arguments are given: [78423e5](https://github.com/yoshoku/numo-narray-alt/commit/78423e5e0c300374ea87affa1e5433d821862089)
- refactored multiple methods to use macro templates: pow, minus, reciprocal, sign, square, and rand_norm.

## [[0.9.12](https://github.com/yoshoku/numo-narray-alt/compare/v0.9.11...v0.9.12)] - 2026-01-21

- fixed the `divmod` method for `Numo::RObject` to also return the modulo result: [687b3bf](https://github.com/yoshoku/numo-narray-alt/commit/687b3bf5588c46212b71d75d8a17487b4de7122e)
- refactored multiple methods to use macro templates: isnan, isinf, isposinf, isneginf, isfinite, floor, round,
  ceil, trunc, rint, gt, ge, lt, le, eq, ne, nearly_eq, to_a, coerce_cast, fill, format, format_to_a, inspect,
  add, sub, mul, div, mod, bincount, &, |, ^, ~, <<, >>, and divmod.

## [[0.9.11](https://github.com/yoshoku/numo-narray-alt/compare/v0.9.10...v0.9.11)] - 2026-01-02

- fixed maximum value specification not working in `rand` method of `Numo::RObject`: [ea94492](https://github.com/yoshoku/numo-narray-alt/compare/9e9e4ea...ea94492)
- refactored multiple methods to use macro templates: minimum, maximum, cumsum, cumprod, sum, prod, min, max, ptp, minmax, max_index, min_index, argmax, argmin, mulsum, clip, seq, logseq, eye, and rand.

## [[0.9.10](https://github.com/yoshoku/numo-narray-alt/compare/v0.9.9...v0.9.10)] - 2025-11-18

- fix to use require for compatibility with distributions installing extensions separately: [b6ceeb6](https://github.com/yoshoku/numo-narray-alt/commit/b6ceeb6ccee122c24cebeb2676d4abd742767fdb)
  - Fixed a `LoadError` on Rocky Linux where built native extensions are installed under `/usr/local/lib64/gems/`
    separately from Ruby code under `/usr/local/share/gems/`. Changed to use `require` instead of `require_relative`
    for loading native extensions to support this directory layout.

## [[0.9.9](https://github.com/yoshoku/numo-narray-alt/compare/v0.9.8...v0.9.9)] - 2025-11-18

- change installation path for the native extension file: [a826564](https://github.com/yoshoku/numo-narray-alt/commit/a826564c18341bcc6e89ce6a2753b667929fd90e)
- change to use require_relative: [1f6a4be](https://github.com/yoshoku/numo-narray-alt/commit/1f6a4bed02978921fe4052f5c27bcbf1076358e3)
- add alt.rb for explicit numo-narray-alt loading: [762048a](https://github.com/yoshoku/numo-narray-alt/commit/762048afcecc6511caef049d3f666c96d610bb9a)
  ```ruby
  require 'numo/narray/alt'
  ```
- add post_install_message about conflict with numo-narray: [092e8b8](https://github.com/yoshoku/numo-narray-alt/commit/092e8b89cf2b4e9de38598524104df76febb22f1)
- add constant value and class method to indicate wheter it is numo-narray-alt: [d71f4ff](https://github.com/yoshoku/numo-narray-alt/commit/d71f4ff49820b4ba8d4732f283b842dca9e2016a)
  ```ruby
  > Numo::NArray::ALTERNATIVE
  => true
  > Numo::NArray.alternative?
  => true
  ```

## [[0.9.8](https://github.com/yoshoku/numo-narray-alt/compare/v0.9.7...v0.9.8)] - 2025-11-13

- fix variable typo in `log2` and `log10` methods for complex array classes (`Numo::SComplex`, `Numo::DComplex`)
  causing incorrect calculations: [289b747](https://github.com/yoshoku/numo-narray-alt/commit/289b747f16adb9209835172db8024970326ad52c)
- refactor `Math` module methods for floating-point and complex array classes.

## [[0.9.7](https://github.com/yoshoku/numo-narray-alt/compare/v0.9.6...v0.9.7)] - 2025-11-03

- add `argsort` method.

## [[0.9.6](https://github.com/yoshoku/numo-narray-alt/compare/v0.9.5...v0.9.6)] - 2025-10-16

- add `var`, `stddev`, and `rms` methods to integer-typed narrays.
- refactor `mean` method's native extension code to improve yard documentation comment parsing.
- update API documentation: improve documentation coverage to 96.09% (1135/1186 methods documented).

## [[0.9.5](https://github.com/yoshoku/numo-narray-alt/compare/v0.9.4...v0.9.5)] - 2025-10-09

- implement `cov` method: [8fb42d9](https://github.com/yoshoku/numo-narray-alt/commit/8fb42d967fd6280059cf4093a9abbd9d989bb904)
- add `mean` method to integer-typed narrays: [fc7b6a0](https://github.com/yoshoku/numo-narray-alt/commit/fc7b6a09abe50b363f3da7d3be28bfbc95e2e408)
- minor fix to workflows, configuration files, and documentation.

## [[0.9.4](https://github.com/yoshoku/numo-narray-alt/compare/v0.9.3...v0.9.4)] - 2025-09-18

- fix a potential segmentation fault that could occur when ndim is 0, such as in Numo::SFloat.cast(42): [5820a54](https://github.com/yoshoku/numo-narray-alt/commit/5820a54c8cd6dfcd3bfc1c86051ec85138db27f9)
- fix a potential segmentation fault or warnings when passing a Range object to the [] method on Ruby 2.x: [036fcb5](https://github.com/yoshoku/numo-narray-alt/commit/036fcb5b6d69aa2030a068abcdec9604777ea816)
- migrate test framework from test-unit to minitest to use ruby_memcheck.
- add GitHub Actions workflow for ruby_memcheck.
- add tests for methods defined in lib/numo/narray/extra.rb

## [[0.9.3](https://github.com/yoshoku/numo-narray-alt/compare/95c0525...725e090)] - 2025-09-13

- fork from [Numo::NArray master branch](https://github.com/ruby-numo/numo-narray/tree/95c05257349b954c027c2284834408736244662a).
- move list of develop dependencies to Gemfile.
- decouple code generation with ERB.
- introduce linters such as RuboCop, clang-format, and commitlint.
- simplify the repository file structure for maintainability.
- simplify GitHub workflows to save cost.
- solve some warnings and issues.
- rename default branch name from master to main.
- detach forked repository to avoid operational errors.

**Note**:

The version numbering rule of Numo::NArray Alternative is not compatible with that of original Numo::NArray.
