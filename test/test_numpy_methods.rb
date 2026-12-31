# frozen_string_literal: true

require 'json'
require 'timeout'
require 'weakref'
require_relative 'test_helper'

class NArrayNumpyMethodsTest < NArrayTestBase
  # Regenerate using python3 test/oracles/generate_numpy.py.
  EXPECTED = JSON.parse(File.read(File.join(__dir__, 'oracles', 'numpy_expected.json')))

  def setup
    @matrix = Numo::Int32.new(2, 3).seq
  end

  def test_squeeze_removes_singleton_axes_and_shares_data
    input = @matrix.reshape(1, 2, 1, 3)
    squeezed = input.squeeze
    assert_result('squeeze_all', squeezed)
    assert_result('squeeze_axes', input.squeeze(axis: [-2]))
    assert_result('squeeze_scalar', Numo::Int32[[[7]]].squeeze)
    assert_result('squeeze_empty', Numo::Int32.new(2, 0, 1).squeeze)

    indexed = @matrix[[1], true].squeeze(0)
    assert_result('squeeze_gather', indexed)
    indexed[0] = 20
    assert_equal(20, @matrix[1, 0])

    squeezed[1, 0] = 10
    assert_equal(10, input[0, 1, 0, 0])
    assert_raises(Numo::NArray::ShapeError) { input.squeeze(axis: 1) }
    assert_raises(ArgumentError) { input.squeeze(axis: [0, -4]) }
  end

  def test_ravel_produces_a_contiguous_vector_in_logical_order
    assert_result('ravel_scalar', Numo::Int32.cast(7).ravel)
    assert_result('ravel_contiguous', @matrix.ravel)
    assert_result('ravel_strided', @matrix[true, [0, 2]].ravel)
    assert_result('ravel_empty', Numo::Int32.new(2, 0).ravel)

    flat = @matrix.transpose.ravel
    assert_result('ravel_transpose', flat)
    assert_predicate(flat, :contiguous?)
    flat[0] = 20
    assert_equal(0, @matrix[0, 0])

    @matrix.ravel[0] = 10
    assert_equal(10, @matrix[0, 0])
  end

  def test_take_gathers_shaped_indices_and_implements_bounds_modes
    assert_result('take_flat', @matrix.take([-1, 1, 1]))
    gathered = @matrix.take([[2, 0], [1, 1]], axis: -1)
    assert_result('take_matrix_indices', gathered)
    gathered[0, 0, 0] = 40
    assert_equal(2, @matrix[0, 2])

    assert_result('take_scalar', @matrix.take(1, axis: 1))
    assert_result('take_scalar_input', Numo::Int32.cast(7).take(0, axis: 0))
    assert_result('take_wrap', @matrix.take([-4, 4], axis: 1, mode: :wrap))
    assert_result('take_clip', @matrix.take([-4, 4], axis: 1, mode: :clip))
    assert_result('take_empty', @matrix.take([], axis: 1))
    assert_result('take_empty_slices', Numo::DFloat.new(2, 0).take([1, 0], axis: 0))
    assert_raises(IndexError) { @matrix.take([3], axis: 1) }
    assert_raises(TypeError) { @matrix.take([1.25]) }
    assert_raises(ArgumentError) { @matrix.take([], mode: :invalid) }
  end

  def test_put_repeats_values_and_updates_the_backing_array_of_a_view
    assert_same(@matrix, @matrix.put([0, -1, 2, 2], [50, 70, 90]))
    assert_result('put_repeated', @matrix)

    base = Numo::Int32.new(2, 3).seq
    base.transpose.put([-5, 2, 20], [80, 90], mode: :clip)
    assert_result('put_transposed', base)

    original = base.dup
    assert_raises(IndexError) { base.put([0, 6], [2, 3]) }
    base.put([1], [])
    assert_equal(original, base)
  end

  def test_compress_selects_true_positions_across_an_axis_or_the_flat_array
    assert_result('compress_axis', @matrix.compress([true, false], axis: 1))
    assert_result('compress_flat', @matrix.compress([false, true, false, true]))
    assert_result('compress_empty', @matrix.compress([false, false], axis: 0))
    assert_raises(IndexError) { @matrix.compress([false, false, true], axis: 0) }
    assert_raises(ArgumentError) { @matrix.compress([[true, false]]) }
  end

  def test_roll_shifts_flat_arrays_axes_and_repeated_axes
    assert_result('roll_flat', @matrix.roll(2))
    assert_result('roll_axis', @matrix.roll(-1, axis: 0))
    assert_result('roll_axes', @matrix.roll([1, -1], axis: [0, 1]))
    assert_result('roll_duplicate_axis', @matrix.roll([1, 1], axis: [1, 1]))
    assert_result('roll_empty', Numo::DFloat.new(2, 0).roll(1, axis: 1))
    assert_raises(ArgumentError) { @matrix.roll([1, 2, 3], axis: [0, 1]) }
  end

  def test_bit_logical_methods_match_elementwise_truth_tables
    a = Numo::Bit[1, 0, 1]
    b = Numo::Bit[0, 0, 1]
    assert_result('logical_and', a.logical_and(b))
    assert_result('logical_or', a.logical_or(b))
    assert_result('logical_not', a.logical_not)
  end

  def test_minimum_and_maximum_expose_both_nan_policies
    a = Numo::DFloat[1, Numo::DFloat::NAN, 3]
    b = Numo::DFloat[Numo::DFloat::NAN, 2, 4]
    assert_result('fmin', Numo::DFloat.minimum(a, b))
    assert_result('fmax', Numo::DFloat.maximum(a, b))
    assert_result('minimum_nan', Numo::DFloat.minimum(a, b, nan: true).isnan)
    assert_result('maximum_nan', Numo::DFloat.maximum(a, b, nan: true).isnan)
  end

  def test_asarray_and_scalar_percentile_match_the_reference_values
    array = Numo::NArray.asarray([[1, 2], [3, 4]])
    assert_result('asarray', array)
    assert_same(array, Numo::NArray.asarray(array))
    assert_result('percentile_axis', @matrix.percentile(25, axis: 1))
    assert_result('percentile_flat', @matrix.percentile(25))
  end

  def test_choose_and_select_broadcast_choices_in_order
    choices = [10, [20, 21, 22], [30, 31, 32]]
    assert_result('choose', Numo::Int32[[2], [0]].choose(choices))
    assert_result('choose_wrap', Numo::Int32[-1, 4, 2].choose([10, 20, 30], mode: :wrap))
    assert_result('choose_empty', Numo::Int32.new(2, 0).choose([10, 20]))
    assert_raises(IndexError) { Numo::Int32[3].choose(choices) }

    conditions = [[[true], [false]], [false, true, false]]
    assert_result('select', Numo::NArray.select(conditions, [[1, 2, 3], 8], default: -1))
    assert_result('select_scalar', Numo::NArray.select([false, true], [1, 8], default: -1))
    assert_raises(Numo::NArray::ShapeError) { Numo::NArray.select([[true, false]], [[1, 2, 3]]) }
  end

  def test_searchsorted_handles_duplicates_nans_and_a_sorter
    values = Numo::DFloat[1, 3, 3, 6, Numo::DFloat::NAN]
    queries = [[0, 3, 8], [1, 6, Numo::DFloat::NAN]]
    assert_result('searchsorted_left', values.searchsorted(queries))
    assert_result('searchsorted_right', values.searchsorted(queries, side: :right))
    assert_result('searchsorted_order', Numo::Int32[5, 1, 4].searchsorted([0, 4, 6], sorter: [1, 2, 0]))
    assert_equal(0, Numo::Int32[].searchsorted(9, sorter: []))
    assert_raises(ArgumentError) { values.searchsorted(1, sorter: [0, 1, 2, 3, 3]) }
  end

  def test_partition_places_the_requested_order_statistics_within_each_slice
    original = Numo::Int32[[5, 1, 3, 2, 4], [7, 3, 6, 9, 1]]
    partitioned = original.partition([1, -2], axis: 1)
    assert_result('partition_pivots', partitioned.take([1, 3], axis: 1))
    assert_result('partition_sorted', partitioned.sort(axis: 1))
    partitioned.to_a.each do |row|
      assert(row[1].between?(row[0], row[2]) && row[2] <= row[3] && row[3] <= row[4])
    end
    assert_equal([[5, 1, 3, 2, 4], [7, 3, 6, 9, 1]], original.to_a)
  end

  def test_unique_and_intersect1d_return_first_indices_and_sorted_values
    values = Numo::Int32[[4, 1, 4], [2, 1, 2]]
    outputs = values.unique(return_index: true, return_inverse: true, return_counts: true)
    %w[unique unique_first unique_inverse unique_counts].zip(outputs).each do |name, actual|
      assert_result(name, actual)
    end
    assert_equal(1, Numo::DFloat[Numo::DFloat::NAN, Numo::DFloat::WITHHELD].unique.size)
    assert_equal(2, Numo::DFloat[Numo::DFloat::NAN, Numo::DFloat::WITHHELD].unique(equal_nan: false).size)

    outputs = Numo::NArray.intersect1d([[4, 1], [2, 1]], [3, 4, 1, 4], return_indices: true)
    %w[intersection intersection_indices_left intersection_indices_right].zip(outputs).each do |name, actual|
      assert_result(name, actual)
    end
  end

  def test_pad_supports_constant_and_index_based_edge_modes
    width = [[1, 1], [2, 1]]
    assert_result('pad_constant', @matrix.pad(width, constant_values: [[10, 20], [30, 40]]))
    %i[edge wrap reflect symmetric].each do |mode|
      assert_result("pad_#{mode}", @matrix.pad(width, mode: mode))
    end
    assert_raises(ArgumentError) { @matrix.pad(-1) }
  end

  def test_interp_matches_numpy_for_shaped_periodic_and_complex_inputs
    expected = Numo::NArray.interp([[-1, 0, 1], [3, 5, 7]], [0, 2, 5], [0, 6, 12], left: -10, right: 20)
    assert_result('interp', expected)
    assert_result('interp_periodic', Numo::NArray.interp([-1, 1, 3, 5], [0, 2], [0, 10], period: 4))
    complex = Numo::NArray.interp([0, 1, 2], [0, 2], [Complex(1, 2), Complex(5, 6)])
    assert_result('interp_complex_real', complex.real)
    assert_result('interp_complex_imag', complex.imag)
    assert_raises(ArgumentError) { Numo::NArray.interp(1, [2, 0], [1, 2]) }
  end

  def test_shuffle_uses_one_permutation_per_axis_and_supports_a_seed
    original = @matrix.to_a
    shuffled = @matrix.shuffle(axis: 1, random: Random.new(12))
    assert_equal(shuffled, @matrix.shuffle(axis: 1, random: Random.new(12)))
    slices = shuffled.to_a.transpose.sort
    assert_equal(EXPECTED.fetch('shuffle_slices').fetch('values'), slices)
    assert_equal(original, @matrix.to_a)
    assert_same(@matrix, @matrix.shuffle!(axis: 1, random: Random.new(12)))
    assert_equal(shuffled, @matrix)
  end

  def test_meshgrid_matches_cartesian_x_y_grids_for_two_and_three_dimensions
    arrays = Numo::NArray.meshgrid([1, 3], [2, 4, 6], [7, 9])
    %w[meshgrid_x meshgrid_y meshgrid_z].zip(arrays).each do |name, actual|
      assert_result(name, actual)
    end
    arrays = Numo::NArray.meshgrid([2, 4, 6])
    %w[meshgrid_square_x meshgrid_square_y].zip(arrays).each do |name, actual|
      assert_result(name, actual)
    end
    assert_equal([[3, 0], [3, 0]], Numo::NArray.meshgrid([], [1, 2, 3]).map(&:shape))
  end

  def test_histcount_matches_bin_edges_the_inclusive_last_bin_and_nonfinite_handling
    values = Numo::DFloat[-1, 0, 0.5, 1, 2, 3, Numo::DFloat::NAN, Numo::DFloat::INF]
    counts, edges = values.histcount([0, 1, 2, 3])
    assert_result('histcount', counts)
    assert_result('histcount_edges', edges)
    counts, edges = values.histcounts(3, range: 0..3)
    assert_result('histcount_range', counts)
    assert_result('histcount_range_edges', edges)
    inf = Numo::DFloat::INF
    assert_result('histcount_infinite', Numo::DFloat[-inf, 0, inf].histcount([-inf, 0, inf]).first)
    assert_raises(ArgumentError) { values.histcount([0, 1, 1]) }
  end

  def test_reciprocal_trigonometric_functions_match_real_and_complex_oracles
    names = %i[csc sec cot csch sech coth acsc asec acot acsch asech acoth]
    names.each do |name|
      expected = EXPECTED.fetch("math_#{name}")
      [Numo::DFloat, Numo::SFloat].each do |dtype|
        precision = dtype == Numo::DFloat ? 1e-12 : 1e-6
        values = Numo::NMath.public_send(name, dtype[-2.0, -0.5, 0.5, 2.0])
        assert_kind_of(dtype, values)
        expected.fetch('real').zip(values.to_a).each do |reference, actual|
          if reference.nil?
            assert_predicate(actual, :nan?, name.to_s)
          else
            assert_in_delta(reference, actual, precision, name.to_s)
          end
        end
      end

      [Numo::DComplex, Numo::SComplex].each do |dtype|
        precision = dtype == Numo::DComplex ? 1e-12 : 1e-6
        values = Numo::NMath.public_send(name, dtype[Complex(1.25, 0.5), Complex(-0.75, 0.8)])
        assert_kind_of(dtype, values)
        expected.fetch('complex').zip(values.to_a).each do |(real, imag), actual|
          assert_in_delta(real, actual.real, precision, name.to_s)
          assert_in_delta(imag, actual.imag, precision, name.to_s)
        end
      end
    end

    assert_in_delta(EXPECTED.fetch('math_csc').fetch('real').last, Numo::NMath.csc(2), 1e-12)
  end

  def test_flatten_dim_preserves_leading_dimensions_and_writes_through
    values = Numo::Int32.new(2, 3, 4).seq
    flattened = values.flatten_dim(-2)
    assert_result('flatten_dim', flattened)
    flattened[1, 4] = 17
    assert_equal(17, values[1, 1, 0])

    empty = values[true, [], true]
    assert_result('flatten_dim_empty', empty.flatten_dim(1))
  end

  def test_like_shaped_arrays_preserve_the_dtype_and_use_the_requested_fill
    values = @matrix.cast_to(Numo::SFloat)
    zeros = values.zeros_like
    ones = Numo::NArray.ones_like(values)
    assert_kind_of(Numo::SFloat, zeros)
    assert_kind_of(Numo::SFloat, ones)
    assert_result('zeros_like', zeros)
    assert_result('ones_like', ones)
  end

  def test_marshal_preserves_a_bit_view_with_an_unaligned_offset
    values = Numo::Bit[1, 0, 1, 1, 0, 1]
    restored = Marshal.load(Marshal.dump(values[1..4]))
    assert_kind_of(Numo::Bit, restored)
    assert_result('marshal_bit_view', restored)
  end

  def test_struct_definitions_have_a_packed_layout_and_can_be_frozen
    record = Numo::Struct.new('OracleRecordLayout') do
      int32 :key
      dfloat :value
    end
    assert_result('struct_record_size', record::ELEMENT_BYTE_SIZE)
    assert_predicate(record::DEFINITIONS, :frozen?)
  end

  def test_struct_allocation_casting_and_marshal_preserve_packed_fields
    record = Numo::Struct.new('OraclePackedRecord') do
      int32 :key
      dfloat :value
    end
    records = record.new(2)
    records.key = [7, 9]
    records.value = [2.5, -1.5]
    assert_equal([[7, 2.5], [9, -1.5]], records.to_a)
    assert_in_delta(1.0, records.value.sum)
    assert_equal([[-1.5, 2.5], [-1.5, 2.5]], records.value[[[1, 0], [1, 0]]].to_a)
    assert_equal(EXPECTED.fetch('binary_packed_records'), records.to_network.to_binary.unpack1('H*'))
    assert_equal(records.to_a, record[[7, 2.5], [9, -1.5]].to_a)
    assert_raises(Numo::NArray::ShapeError) { record.cast([[7, 2.5], [9]]) }

    [records, records.reverse, records.to_network, record.new(2, 0)].each do |source|
      restored = Marshal.load(Marshal.dump(source))
      assert_instance_of(record, restored)
      assert_equal(source.shape, restored.shape)
      assert_equal(source.to_host.to_a, restored.to_a)
      assert_predicate(restored, :host_order?)
    end

    scalar = record.new
    scalar.key = 3
    scalar.value = 0.25
    assert_in_delta(0.25, scalar.field(-1))
    assert_predicate(scalar.view, :contiguous?)
  end

  def test_shaped_flat_indexing_gathers_and_assigns_in_logical_order
    indices = Numo::Int32[[5, -6], [4, 4]]
    assert_result('shaped_index', @matrix[indices])
    @matrix[indices.to_a] = [[50, 60], [70, 80]]
    assert_result('shaped_write', @matrix)
    assert_raises(IndexError) { @matrix[Numo::Int32[[0, 6]]] = 99 }
    assert_result('shaped_write', @matrix)
  end

  def test_multidimensional_sort_indices_and_reduction_axes_agree_with_numpy
    array = Numo::Int32[[6, 2, 9], [1, -4, 3]]
    assert_result('sort_flat_native', array[array.sort_index])
    assert_result('sort_axis_native', array[array.sort_index(axis: 0)])
    transposed = array.transpose
    assert_equal(transposed.sort(axis: 1).to_a, transposed[transposed.sort_index(axis: 1)].to_a)
    view = Numo::Int32.new(2, 3, 4).seq.transpose(1, 0, 2).reverse(1)
    assert_result('reduce_transpose_native', view.sum(axis: [0, 2], keepdims: true))
  end

  def test_binary_storage_converts_endian_order_and_writes_through_views
    wire = [EXPECTED.fetch('binary_big_endian_complex')].pack('H*').freeze
    values = Numo::DComplex.new(2)
    assert_equal(32, values.store_binary("x#{wire}", 1, byte_order: :big))
    assert_equal([Complex(2.5, -3.25), Complex(-1.5, 6)], values.to_a)
    assert_equal(wire, values.to_network.to_binary.b)
    assert_equal(values.to_a, Marshal.load(Marshal.dump(values.to_network)).to_a)

    @matrix.transpose.store_binary([20, 30, 40, 50, 60, 70].pack('l>*').freeze, byte_order: :big)
    assert_equal([[20, 40, 60], [30, 50, 70]], @matrix.to_a)
    assert_raises(ArgumentError) { @matrix.store_binary('short', byte_order: :big) }
    assert_raises(ArgumentError) { @matrix.store_binary(wire, byte_order: :unknown) }
    assert_raises(TypeError) { @matrix.store_binary(Object.new) }
    assert_equal([[20, 40, 60], [30, 50, 70]], @matrix.to_a)

    bits = Numo::Bit[0, 0, 0, 0, 0]
    bits[1..3].store_binary(Numo::Bit[1, 0, 1].to_binary)
    assert_equal([0, 1, 0, 1, 0], bits.to_a)
  end

  def test_floating_floor_keeps_the_floating_dtype_and_ieee_special_values
    values = Numo::DFloat[-1.25, -0.0, 0.75, 2.0].floor
    assert_instance_of(Numo::DFloat, values)
    assert_result('floor_native', values)
    assert_equal(-Float::INFINITY, 1.0 / values[1])
    assert_predicate(Numo::DFloat[Float::NAN].floor[0], :nan?)
    assert_equal(Float::INFINITY, Numo::DFloat[Float::INFINITY].floor[0])
  end

  def test_dtype_math_methods_and_scoped_buffering_handle_indexed_arrays
    values = Numo::DFloat[0, 0.25, -0.5, 1]
    view = values[[3, 1, 2]]
    expected = view.to_a.map { |x| Math.sin(x) }
    assert_equal(expected, Numo::DFloat.sin(view).to_a)
    Numo::NArray.with_buffering do
      assert_equal(expected, Numo::DFloat.sin(view).to_a)
      assert_equal(10, Numo::NArray.with_buffering { Numo::Int32[2, 3, 5].sum })
      assert_equal(expected, Numo::DFloat::Math.sin(view).to_a)
    end
    assert_raises(RuntimeError) { Numo::NArray.with_buffering { raise 'test' } }
    assert_equal(expected, Numo::NMath.sin(view).to_a)
  end

  def test_large_frozen_unary_math_produces_complete_results
    values = Numo::DFloat.new(131_075).fill(0.375).freeze
    actual = Numo::DFloat.sin(values.reverse.freeze)
    assert_equal(values.shape, actual.shape)
    assert_equal([Math.sin(0.375)], actual.to_a.uniq)
  end

  def test_mutable_unary_math_and_writes_through_a_sibling_view_use_one_buffer_lock
    sine_values = [0.375, 0.75].map { |element| Math.sin(element) }
    [Numo::DFloat, Numo::SFloat].each do |dtype|
      values = dtype.new(1_048_577).fill(0.375)
      ready = Queue.new
      reader = Thread.new do
        ready << true
        dtype.sin(values.reverse)
      end
      begin
        Timeout.timeout(10) do
          ready.pop
          values[true].fill(0.75)
          result = reader.value
          expected = dtype == Numo::SFloat ? sine_values.pack('f*').unpack('f*') : sine_values
          assert(expected.any? { |element| result.eq(element).all? })
          assert_predicate(values.eq(0.75), :all?)
        end
      ensure
        reader.kill.join if reader.alive?
      end
    end
  end

  def test_an_exception_during_a_write_callback_releases_the_buffer_reservation
    values = Numo::DFloat[0.25, 0.5]
    assert_raises(ArgumentError) do
      values.inplace.map_with_index do
        assert_raises(RuntimeError) { values.free }
        raise ArgumentError, 'stop operation'
      end
    end
    assert_same(values, values.free)
    assert_equal([2.0, 2.0], values.fill(2).to_a)
  end

  def test_seeded_sfmt_preserves_reference_output
    [1234, (1 << 32) + 1234].each do |seed|
      Numo::NArray.srand(seed)
      assert_result('sfmt_seed_1234', Numo::DFloat.new(3).rand)
    end
  ensure
    Numo::NArray.srand
  end

  def test_the_gc_keeps_objects_written_through_an_older_robject_view_alive
    array = Numo::RObject[nil, nil]
    view = array[1..]
    GC.start
    weak = insert_young_object(view)
    2.times { GC.start(full_mark: false, immediate_sweep: true) }
    assert_predicate(weak, :weakref_alive?)
    assert_same(weak.__getobj__, array[1])
    assert_equal(['second'], Marshal.load(Marshal.dump(Numo::RObject['first', 'second'][1..])).to_a)
  end

  def test_frozen_arrays_reject_in_place_shape_changes_and_indexed_writes
    frozen_error = defined?(FrozenError) ? FrozenError : RuntimeError
    original = @matrix.to_a
    @matrix.freeze
    assert_raises(frozen_error) { @matrix.reshape!(3, 2) }
    assert_raises(RuntimeError) { @matrix.put([0], 99) }
    assert_equal(original, @matrix.to_a)
  end

  private

  def insert_young_object(view)
    value = Object.new
    view[0] = value
    WeakRef.new(value)
  end

  def assert_result(name, actual)
    expected = EXPECTED.fetch(name)
    if actual.is_a?(Numo::NArray)
      assert_equal(expected.fetch('shape'), actual.shape, name)
      if actual.shape.include?(0)
        assert_equal(0, actual.size, name)
      else
        values = actual.ndim.zero? ? actual.extract : actual.to_a
        assert_equal(expected.fetch('values'), values, name)
      end
    else
      assert_empty(expected.fetch('shape'), name)
      assert_equal(expected.fetch('values'), actual, name)
    end
  end
end
