# Numo::NArray Alternative

[![Gem Version](https://badge.fury.io/rb/numo-narray-alt.svg)](https://badge.fury.io/rb/numo-narray-alt)
[![Build Status](https://github.com/yoshoku/numo-narray-alt/actions/workflows/build.yml/badge.svg)](https://github.com/yoshoku/numo-narray-alt/actions/workflows/build.yml)
[![BSD 3-Clause License](https://img.shields.io/badge/License-BSD%203--Clause-orange.svg)](https://github.com/yoshoku/numo-narray-alt/blob/main/LICENSE)
[![Documentation](https://img.shields.io/badge/api-reference-blue.svg)](https://gemdocs.org/gems/numo-narray-alt/)

Numo::NArray Alternative (numo-narray-alt) is a project forked from
[Numo::NArray](https://github.com/ruby-numo/numo-narray).
The project aims to support the latest Ruby features, release bug fixes as quickly as possible,
and adopt modern development practices.
In addition, module names, class names, and method names remain unchanged for compatibility,
making it a drop-in replacement.
The project owner is also the developer of [Rumale](https://github.com/yoshoku/rumale),
a machine learning library, and may add new features to numo-narray-alt to support the needs of Rumale.

The project owner has the utmost respect for Numo::NArray and its creator,
Prof. [Masahiro Tanaka](https://github.com/masa16).
This project is in no way intended to adversely affect the development of the original Numo::NArray.

## Installation

```shell
$ gem install numo-narray-alt
```

### Build options

Building the native extension requires a C++23 compiler.

By default, the floating-point classes (`Numo::SFloat` / `Numo::DFloat`) use SIMD instructions
(SSE2 / AVX / NEON) when the target CPU supports them. To build without SIMD, pass `--with-no-simd`:

```shell
$ gem install numo-narray-alt -- --with-no-simd
```

## Usage

The usage is exactly the same as Numo::NArray.

```ruby
irb(main):001> require 'numo/narray'
=> true
irb(main):002> x = Numo::DFloat[[1, 2, 3], [4, 5, 6]]
=>
Numo::DFloat#shape=[2,3]
...
irb(main):003> x.dot(x.transpose)
=>
Numo::DFloat#shape=[2,2]
[[14, 32],
 [32, 77]]
irb(main):004>
```

If you want to explicitly load numo-narray-alt, write the require method as follows:

```ruby
irb(main):001> require 'numo/narray/alt'
=> true
```

### Special values in `Numo::DFloat`

The real and complex floating-point dtypes also expose `NAN`, `INF` for
positive infinity, and `EPS` as an alias for machine `EPSILON`.

`Numo::DFloat` provides Ruby `Float` constants for signed infinities and
quiet NaNs with distinct IEEE 754 binary64 payloads. You can use them when
constructing an array or assigning an entry.

| Meaning | `Numo::DFloat` constant | Binary64 encoding |
| --- | --- | --- |
| Positive infinity | `POSITIVE_INFINITY` | `0x7ff0000000000000` |
| Negative infinity | `NEGATIVE_INFINITY` | `0xfff0000000000000` |
| Generic NaN | `NAN` | `0x7ff8000000000000` |
| Not available | `NOT_AVAILABLE` | `0x7ff8000000000001` |
| Not applicable | `NOT_APPLICABLE` | `0x7ff8000000000002` |
| Not initialized | `NOT_INITIALIZED` | `0x7ff8000000000003` |
| Not reported | `NOT_REPORTED` | `0x7ff8000000000004` |
| Invalid measurement | `INVALID_MEASUREMENT` | `0x7ff8000000000005` |
| Withheld | `WITHHELD` | `0x7ff8000000000006` |

```ruby
data = Numo::DFloat[12.5, Numo::DFloat::NOT_AVAILABLE]
data[0] = Numo::DFloat::WITHHELD
data.to_binary.unpack("Q*").map { |bits| "0x%016x" % bits }
# => ["0x7ff8000000000006", "0x7ff8000000000001"]
```

All seven NaN values satisfy `nan?` when read as scalars. Use the binary64
encoding to distinguish them. Arithmetic and conversion to other formats can
change or discard NaN payloads.

The [RDoc guide](doc/dfloat_special_values.rdoc) covers binary round trips and
reason-specific selection. Try the examples from the project root after compiling
the extension.

```tcsh
bundle exec ruby -Ilib examples/dfloat_special_values.rb
bundle exec ruby -Ilib examples/dfloat_selection.rb
```

The [missing-value plan](doc/dfloat_missing_values_plan.rdoc) describes proposed
selection, interpolation, and window reduction behavior.

### Array operations

`squeeze`, `ravel`, and `flatten_dim` reshape axes. `take`, `put`,
`compress`, and `roll` operate in logical index order by default.
`choose` and `Numo::NArray.select` broadcast their choices.

`searchsorted`, `partition`, `unique`, and `intersect1d` provide ordered
search, partial sorting, and set operations. `pad` supports constant, edge,
wrap, reflect, and symmetric modes. `interp` performs linear interpolation
between sample coordinates and supports periodic coordinates.

`Numo::NArray.meshgrid` creates Cartesian grids. `histcount` returns bin counts
and edges. `Numo::NMath` provides reciprocal trigonometric and hyperbolic
functions along with their inverses for real and complex inputs.

### Packed records and binary data

```ruby
record = Numo::Struct.new("Reading") do
  int32 :sensor
  dfloat :value
end
readings = record[[1, 2.5], [2, 3.75]]
readings.value[0] = 4.25
restored = Marshal.load(Marshal.dump(readings))
```

Struct fields share the packed record buffer. Named record classes support
Marshal round trips. Binary imports copy into aligned array storage.
`store_binary` copies bytes into the receiver or view
and accepts `byte_order: :native`, `:little`, or `:big`. The optional second
argument is the source byte offset. Complex byte order applies to the real
and imaginary components individually.

```ruby
values = Numo::DFloat.new(2)
values.store_binary([1.5, 2.5].pack("G*"), byte_order: :big)
```

A multidimensional integer index selects flat positions with the shape of
the index. This supports `array[array.sort_index(axis: 0)]` and assignment
through the same index. Floating `floor` keeps the array's dtype and follows
the usual floating-point rules for signed zero, infinity, and NaN.

Floating and complex dtypes expose their math functions directly, including
`Numo::DFloat.sin(values)`. Large out-of-place unary math operations on
`DFloat` and `SFloat` can release Ruby's global VM lock during computation.
On mutable arrays, the operation locks the backing buffer against writes,
including writes through other views. Other buffers can be used concurrently.
An interrupted operation releases its buffer lock and leaves the input intact.

## Documentation

- [API Documentation on Gemdocs](https://gemdocs.org/gems/numo-narray-alt/)
- [Major Changes Since Fork](https://github.com/yoshoku/numo-narray-alt/wiki/Major-Changes-Since-Fork)

Since it is compatible with Numo::NArray, the following Numo::NArray documentation is also useful.

- [Comparison with Numpy](https://github.com/ruby-numo/numo-narray/wiki/Comparison-with-Numpy)
- [Numo vs numpy](https://github.com/ruby-numo/numo-narray/wiki/Numo-vs-numpy)
- [100 narray exercises](https://github.com/ruby-numo/numo-narray/wiki/100-narray-exercises)

## Related Projects

Numo::NArray Alternative is used in the following projects:

- [numo-linalg-alt](https://github.com/yoshoku/numo-linalg-alt): Linear algebra library with BLAS/LAPACK.
- [numo-optimize](https://github.com/yoshoku/numo-optimize): Optimization library for minimizing objective functions.
- [numo-random](https://github.com/yoshoku/numo-random): Random number generation library with several distributions.
- [numo-pocketfft](https://github.com/yoshoku/numo-pocketfft): Fourier transform library with pocketfft.
- [numo-libsvm](https://github.com/yoshoku/numo-libsvm): LIBSVM bindings library for numo-narray-alt.
- [numo-liblinear](https://github.com/yoshoku/numo-liblinear): LIBLINEAR bindings library for numo-narray-alt.
- [numo-linalg-randsvd](https://github.com/yoshoku/numo-linalg-randsvd): Randomized SVD library for numo-linalg-alt.
- [rumale](https://github.com/yoshoku/rumale): Machine learning library.

For a full list of gems using numo-narray-alt, see
[reverse dependencies on RubyGems.org](https://rubygems.org/gems/numo-narray-alt/reverse_dependencies).

## Development

preparation:

```shell
$ git clone https://github.com/yoshoku/numo-narray-alt
$ cd numo-narray-alt
$ bundle install
```

build and test:

```
$ bundle exec rake compile
$ bundle exec rake test
```

linter:

```shell
$ bundle exec rubocop
$ clang-format --dry-run --Werror --style=file ext/**/*.h ext/**/*.cpp
```

This project follows [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/).
Please run `npm install` to set up husky and commitlint for commit message validation:

```shell
$ npm install
```

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/yoshoku/numo-narray-alt.
This project is intended to be a safe, welcoming space for collaboration,
and contributors are expected to adhere to
the [code of conduct](https://github.com/yoshoku/numo-narray-alt/blob/main/CODE_OF_CONDUCT.md).

## License

This project was originally forked from [Numo::NArray](https://github.com/ruby-numo/numo-narray).
It continues to be licensed under the [BSD-3-Clause License](https://github.com/yoshoku/numo-narray-alt/blob/main/LICENSE).
