# frozen_string_literal: true

require_relative 'test_helper'

class NArrayTest < NArrayTestBase
  class BitSubclass < Numo::Bit; end
  class RObjectSubclass < Numo::RObject; end

  def test_inheritance_relationship
    TYPES.each do |dtype|
      assert_operator(dtype, :<, Numo::NArray)
    end
  end

  def test_altertive
    assert(Numo::NArray::ALTERNATIVE)
    assert_predicate(Numo::NArray, :alternative?)
  end

  def test_empty_narray # rubocop:disable Minitest/MultipleAssertions
    TYPES.each do |dtype|
      a = dtype[]
      assert_raises(Numo::NArray::ShapeError) { a[true] }
      assert_raises(Numo::NArray::ShapeError) { a[1..] }
      assert_empty(a)
      assert_equal(1, a.ndim)
      assert_equal([0], a.shape)
      refute_predicate(a, :inplace?)
      assert_predicate(a, :row_major?)
      refute_predicate(a, :column_major?)
      assert_predicate(a, :host_order?)
      refute_predicate(a, :byte_swapped?)
      assert_empty(a.to_a)
      assert_kind_of(Array, a.to_a)
      assert_equal(a, a.dup)
      assert_equal(a, a.clone)
      refute_same(a.dup, a)
      refute_same(a.clone, a)
      TYPES.each do |other_dtype|
        next if dtype == other_dtype

        assert_equal(other_dtype[], dtype[])
      end
    end
  end

  def test_1d_narray # rubocop:disable Metrics/AbcSize, Metrics/MethodLength, Metrics/PerceivedComplexity, Minitest/MultipleAssertions
    TYPES.each do |dtype|
      [[proc { |tp, a| tp[*a] }, ''],
       [proc { |tp, a| tp[*a][true] }, '[true]'],
       [proc { |tp, a| tp[*a] }, '[0..-1]']].each do |init, _ref|
        # test "#{dtype},[1,2,3,5,7,11]#{ref}" do
        src = [1, 2, 3, 5, 7, 11]
        a = init.call(dtype, src)

        assert_kind_of(dtype, a)
        assert_equal(6, a.size)
        assert_equal(1, a.ndim)
        assert_equal([6], a.shape)
        refute_predicate(a, :inplace?)
        assert_predicate(a, :row_major?)
        refute_predicate(a, :column_major?)
        assert_predicate(a, :host_order?)
        refute_predicate(a, :byte_swapped?)
        assert_equal(dtype[1, 2, 3, 5, 7, 11], a)
        assert_equal([1, 2, 3, 5, 7, 11], a.to_a)
        assert_kind_of(Array, a.to_a)
        assert_equal(a, a.dup)
        assert_equal(a, a.clone)
        refute_same(a.dup, a)
        refute_same(a.clone, a)

        assert_nil(a.coerce_cast(Numo::Bit))
        assert_kind_of(dtype, a)

        assert_equal(Numo::Bit[1, 0, 1, 0, 1, 0], a.eq([1, 1, 3, 3, 7, 7]))
        assert_equal(dtype[5, 7], a[3..4])
        assert_equal(11, a[5])
        assert_equal(11, a[-1])

        assert_equal(dtype[5, 7], a.at([3, 4]))
        assert_equal(dtype[5, 7], a.view.at([3, 4]))
        assert_equal(dtype[5, 7], a[2..].at([1, 2]))
        assert_equal(dtype[5, 7], a.at(Numo::Int32.cast([3, 4])))
        assert_equal(dtype[5, 7], a.view.at(Numo::Int32.cast([3, 4])))
        assert_equal(dtype[5, 7], a.at(3..4))
        assert_equal(dtype[5, 7], a.view.at(3..4))
        assert_equal(dtype[11], a.at([5]))
        assert_equal(dtype[11], a.view.at([5]))
        assert_equal(dtype[11], a.at([-1]))
        assert_equal(dtype[11], a.view.at([-1]))

        assert_equal(dtype[1, 2, 3, 5, 7, 11], a[(0..-1).each])
        assert_equal(dtype[1, 2, 3, 5, 7], a[(0...-1).each])

        if Enumerator.const_defined?(:ArithmeticSequence)
          assert_equal(dtype[1, 2, 3, 5, 7, 11], a[0.step(-1)])
          assert_equal(dtype[1, 2, 3, 5, 7], a[0.step(4)])
          assert_equal(dtype[2, 3, 5, 7, 11], a[-5.step(-1)])
          assert_equal(dtype[1, 3, 7], a[0.step(-1, 2)])
          assert_equal(dtype[1, 3, 7], a[0.step(4, 2)])
          assert_equal(dtype[2, 5, 11], a[-5.step(-1, 2)])

          assert_equal(dtype[1, 2, 3, 5, 7, 11], a[0.step])
          assert_equal(dtype[2, 3, 5, 7, 11], a[-5.step])
          assert_equal(dtype[1, 3, 7], a[(0..).step(2)])
          assert_equal(dtype[1, 3, 7], a[(0..).step(2)])
          assert_equal(dtype[1, 3, 7], a[(0...).step(2)])
          assert_equal(dtype[2, 5, 11], a[(-5..).step(2)])
          assert_equal(dtype[2, 5, 11], a[(-5...).step(2)])
          assert_equal(dtype[1, 3, 7], a[(0..) % 2])
          assert_equal(dtype[1, 3, 7], a[(0...) % 2])
          assert_equal(dtype[2, 5, 11], a[(-5..) % 2])
          assert_equal(dtype[2, 5, 11], a[(-5...) % 2])
        end

        assert_equal(dtype[1, 3, 7], a[(0..-1).step(2)])
        assert_equal(dtype[1, 3, 7], a[(0...-1).step(2)])
        assert_equal(dtype[1, 3, 7], a[(0..4).step(2)])
        assert_equal(dtype[1, 3], a[(0...4).step(2)])
        assert_equal(dtype[2, 5, 11], a[(-5..-1).step(2)])
        assert_equal(dtype[2, 5], a[(-5...-1).step(2)])
        assert_equal(dtype[1, 3, 7], a[(0..-1) % 2])
        assert_equal(dtype[1, 3, 7], a[(0...-1) % 2])
        assert_equal(dtype[1, 3, 7], a[(0..4) % 2])
        assert_equal(dtype[1, 3], a[(0...4) % 2])
        assert_equal(dtype[2, 5, 11], a[(-5..-1) % 2])
        assert_equal(dtype[2, 5], a[(-5...-1) % 2])
        assert_equal(dtype[7, 5, 1, 2, 11, 3], a[[4, 3, 0, 1, 5, 2]]) #  Numo::NArray::CastError: cannot convert to NArray
        assert_equal(dtype[11, 7, 5, 3, 2, 1], a.reverse)
        assert_equal(29, a.sum)
        assert_in_delta(4.833333, a.mean, 1e-6)
        assert_in_delta(13.766666, a.var, 1e-5)
        assert_in_delta(3.710345, a.stddev, 1e-6)
        assert_in_delta(5.901977, a.rms, 1e-6)
        assert_equal(dtype[12, 12, 12, 12, 12, 12], a.dup.fill(12))
        if [Numo::DComplex, Numo::SComplex].include?(dtype)
          formatted_a = a.format
          assert_kind_of(Numo::RObject, formatted_a)
          assert_equal(Numo::RObject['1+0i', '2+0i', '3+0i', '5+0i', '7+0i', '11+0i'], formatted_a)
          formatted_a = a.format_to_a
          assert_kind_of(Array, formatted_a)
          assert_equal(['1+0i', '2+0i', '3+0i', '5+0i', '7+0i', '11+0i'], formatted_a)
          assert_match(/#{a.class}(\(view\))?#shape=\[6\]\n\[1\+0i, 2\+0i, 3\+0i, 5\+0i, 7\+0i, 11\+0i\]/, a.inspect)
        else
          formatted_a = a.format('%.1f')
          assert_kind_of(Numo::RObject, formatted_a)
          assert_equal(Numo::RObject['1.0', '2.0', '3.0', '5.0', '7.0', '11.0'], formatted_a)
          formatted_a = a.format_to_a('%.1f')
          assert_kind_of(Array, formatted_a)
          assert_equal(['1.0', '2.0', '3.0', '5.0', '7.0', '11.0'], formatted_a)
          assert_match(/#{a.class}(\(view\))?#shape=\[6\]\n\[1, 2, 3, 5, 7, 11\]/, a.inspect)
        end
        assert_equal(dtype[2, 3, 4, 6, 8, 12], a + 1)
        assert_equal(dtype[0, 1, 2, 4, 6, 10], a - 1)
        assert_equal(dtype[3, 6, 9, 15, 21, 33], a * 3)
        assert_equal(dtype[2, 4, 6, 10, 14, 22], a / 0.5)
        unless FLOAT_TYPES.include?(dtype)
          assert_raises(ZeroDivisionError) { a / 0 }
          assert_raises(ZeroDivisionError) { a / [0] }
          assert_raises(ZeroDivisionError) { a / [1, 1, 1, 1, 1, 0] }
        end
        assert_equal(dtype[1, 2, 0, 2, 1, 2], a % 3) unless [Numo::DComplex, Numo::SComplex].include?(dtype)
        unless FLOAT_TYPES.include?(dtype)
          assert_raises(ZeroDivisionError) { a % 0 }
          assert_raises(ZeroDivisionError) { a % [0] } # rubocop:disable Style/FormatString
          assert_raises(ZeroDivisionError) { a % [1, 1, 1, 1, 1, 0] } # rubocop:disable Style/FormatString
        end
        unless [Numo::DComplex, Numo::SComplex].include?(dtype)
          actual = a.divmod(2)
          assert_kind_of(Array, actual)
          assert_equal(2, actual.size)
          if FLOAT_TYPES.include?(dtype)
            assert_equal(dtype[0.5, 1, 1.5, 2.5, 3.5, 5.5], actual[0])
            assert_equal(dtype[1, 0, 1, 1, 1, 1], actual[1])
          else
            assert_equal(dtype[0, 1, 1, 2, 3, 5], actual[0])
            assert_equal(dtype[1, 0, 1, 1, 1, 1], actual[1])
            assert_raises(ZeroDivisionError) { a.divmod(0) }
          end
          actual = a.divmod([2])
          assert_kind_of(Array, actual)
          assert_equal(2, actual.size)
          if FLOAT_TYPES.include?(dtype)
            assert_equal(dtype[0.5, 1, 1.5, 2.5, 3.5, 5.5], actual[0])
            assert_equal(dtype[1, 0, 1, 1, 1, 1], actual[1])
          else
            assert_equal(dtype[0, 1, 1, 2, 3, 5], actual[0])
            assert_equal(dtype[1, 0, 1, 1, 1, 1], actual[1])
            assert_raises(ZeroDivisionError) { a.divmod([0]) }
          end
        end
        assert_equal(dtype[-1, -2, -3, -5, -7, -11], -a)
        assert_equal(dtype[-1, -2, -3, -5, -7, -11], a.-@)
        assert_equal(dtype[1, 4, 9, 25, 49, 121], a**2)
        assert_equal(dtype[1, 4, 9, 25, 49, 121], a.square)
        assert_equal(Numo::SFloat[1, 2, 3, 5, 7, 11], a.swap_byte.swap_byte) if dtype != Numo::RObject

        assert_predicate(a, :contiguous?)
        assert_predicate(a.transpose, :contiguous?)

        if [Numo::DComplex, Numo::SComplex].include?(dtype)
          b = dtype[1 + 2i, 3 + 4i, 5 + 6i, 7 + 8i, 9 + 10i, 11 + 12i]
          actual = b.real
          if dtype == Numo::DComplex
            assert_kind_of(Numo::DFloat, actual)
            assert_equal(Numo::DFloat[1, 3, 5, 7, 9, 11], actual)
            actual = b.imag
            assert_kind_of(Numo::DFloat, actual)
            assert_equal(Numo::DFloat[2, 4, 6, 8, 10, 12], actual)
            actual = b.angle
            assert_kind_of(Numo::DFloat, actual)
            Numo::NMath.atan(b.imag / b.real).each_with_index do |expected, i|
              assert_in_delta(expected, actual[i], 1e-8)
            end
          else
            assert_kind_of(Numo::SFloat, actual)
            assert_equal(Numo::SFloat[1, 3, 5, 7, 9, 11], actual)
            actual = b.imag
            assert_kind_of(Numo::SFloat, actual)
            assert_equal(Numo::SFloat[2, 4, 6, 8, 10, 12], actual)
            actual = b.angle
            assert_kind_of(Numo::SFloat, actual)
            Numo::NMath.atan(b.imag / b.real).each_with_index do |expected, i|
              assert_in_delta(expected, actual[i], 1e-6)
            end
          end
          actual = b.conj
          assert_kind_of(dtype, actual)
          assert_equal(dtype[1 - 2i, 3 - 4i, 5 - 6i, 7 - 8i, 9 - 10i, 11 - 12i], actual)
          assert_equal(b, actual.conj)
          actual = b.im
          assert_kind_of(dtype, actual)
          assert_equal(dtype[-2 + 1i, -4 + 3i, -6 + 5i, -8 + 7i, -10 + 9i, -12 + 11i], actual)
          b.imag = 0.5
          assert_equal(dtype[1 + 0.5i, 3 + 0.5i, 5 + 0.5i, 7 + 0.5i, 9 + 0.5i, 11 + 0.5i], b)
          b.imag = [10, 40, 60, 80, 100, 120]
          assert_equal(dtype[1 + 10i, 3 + 40i, 5 + 60i, 7 + 80i, 9 + 100i, 11 + 120i], b)
          b.real = 0.5
          assert_equal(dtype[0.5 + 10i, 0.5 + 40i, 0.5 + 60i, 0.5 + 80i, 0.5 + 100i, 0.5 + 120i], b)
          b.real = [9, 8, 7, 6, 5, 4]
          assert_equal(dtype[9 + 10i, 8 + 40i, 7 + 60i, 6 + 80i, 5 + 100i, 4 + 120i], b)
        else
          assert_equal(dtype[2, 2, 3, 5, 7, 7], a.clip(2, 7))
          assert_equal(1, a.min)
          assert_equal(11, a.max)
          assert_equal(0, a.min_index)
          assert_equal(5, a.max_index)
          assert_equal(0, a.argmin)
          assert_equal(5, a.argmax)
          assert_equal([1, 11], a.minmax)
          assert_equal(Numo::Bit[0, 0, 1, 1, 1, 1], a >= 3)
          assert_equal(Numo::Bit[0, 0, 0, 1, 1, 1], a > 3)
          assert_equal(Numo::Bit[1, 1, 1, 0, 0, 0], a <= 3)
          assert_equal(Numo::Bit[1, 1, 0, 0, 0, 0], a < 3)
          assert_equal(Numo::Bit[0, 0, 1, 0, 0, 0], a.eq(3))
          if dtype != Numo::RObject
            assert_equal(Numo::SFloat.asarray(src), a.sort)
            assert_equal(Numo::Int32[0, 1, 2, 3, 4, 5], a.sort_index)
            assert_equal(4, a.median)
          end
          assert_equal(dtype[11, 10, 9, 7, 7, 11], dtype.maximum(a, 12 - a))
          assert_equal(dtype[1, 2, 3, 5, 5, 1], dtype.minimum(a, 12 - a))
          assert_equal(dtype[5, 5, 5, 5, 7, 11], dtype.maximum(a, 5))
          assert_equal(dtype[1, 2, 3, 5, 5, 5], dtype.minimum(a, 5))
          assert_equal(dtype[1, 3, 6, 11, 18, 29], a.cumsum)
          assert_equal(dtype[1, 2, 6, 30], a[0...4].cumprod)
          assert_equal(39, a[0...4].mulsum(a[0...4]))
          assert_equal(32, a[0...4].mulsum(dtype[5, 4, 3, 2]))
        end
      end
    end
  end

  def test_store # rubocop:disable Metrics/AbcSize, Metrics/CyclomaticComplexity, Metrics/MethodLength, Metrics/PerceivedComplexity, Minitest/MultipleAssertions
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      a = dtype.zeros(3)
      a.store(1 + 2i)
      assert_equal(dtype[1 + 2i, 1 + 2i, 1 + 2i], a)
      a.store([3 - 4i, 5 + 6i, -7 + 8i])
      assert_equal(dtype[3 - 4i, 5 + 6i, -7 + 8i], a)
      a.store([3 + 4i])
      assert_equal(dtype[3 + 4i, 0 + 0i, 0 + 0i], a)
      a.store([3 + 4i, 5 + 6i, 7 + 8i, 9 + 10i])
      assert_equal(dtype[3 + 4i, 5 + 6i, 7 + 8i], a)
      [Numo::DComplex, Numo::SComplex, Numo::RObject].each do |stype|
        a.store(stype[1 + 2i])
        assert_equal(dtype[1 + 2i, 1 + 2i, 1 + 2i], a)
        a.store(stype[3 - 4i, 5 + 6i, -7 + 8i])
        assert_equal(dtype[3 - 4i, 5 + 6i, -7 + 8i], a)
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1 + 2i, 3 + 4i]) }
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1 + 2i, 3 + 4i, 5 + 6i, 7 + 8i]) }
      end
      [Numo::DFloat, Numo::SFloat].each do |stype|
        a.store(stype[1.2])
        a.each { |v| assert_in_delta(1.2 + 0i, v, 1e-5) }
        a.store(stype[1.2, -3.4, 5.6])
        [1.2, -3.4, 5.6].each_with_index do |v, i| # rubocop:disable Performance/CollectionLiteralInLoop
          assert_in_delta(v + 0i, a[i], 1e-5)
        end
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1.2, -3.4]) }
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1.2, -3.4, 5.6, 7.8]) }
      end
      INTEGER_TYPES.each do |stype|
        a.store(stype[5])
        a.each { |v| assert_in_delta(5 + 0i, v, 1e-5) }
        a.store(stype[1, -2, 3])
        [1, -2, 3].each_with_index do |v, i| # rubocop:disable Performance/CollectionLiteralInLoop
          assert_in_delta(v + 0i, a[i], 1e-5)
        end
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1, -2]) }
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1, -2, 3, 4]) }
      end
      UNSIGNED_INTEGER_TYPES.each do |stype|
        a.store(stype[5])
        a.each { |v| assert_in_delta(5 + 0i, v, 1e-5) }
        a.store(stype[1, 2, 3])
        [1, 2, 3].each_with_index do |v, i| # rubocop:disable Performance/CollectionLiteralInLoop
          assert_in_delta(v + 0i, a[i], 1e-5)
        end
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1, 2]) }
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1, 2, 3, 4]) }
      end
    end
    [Numo::DFloat, Numo::SFloat].each do |dtype|
      a = dtype.zeros(3)
      a.store(1.2)
      assert_equal(dtype[1.2, 1.2, 1.2], a)
      a.store([3.4, 5.6, -7.8])
      assert_equal(dtype[3.4, 5.6, -7.8], a)
      a.store([3.4])
      assert_equal(dtype[3.4, 0, 0], a)
      a.store([3.4, 5.6, 7.8, 9.1])
      assert_equal(dtype[3.4, 5.6, 7.8], a)
      [Numo::DComplex, Numo::SComplex].each do |stype|
        assert_raises(Numo::NArray::CastError) { a.store(stype[1 + 2i]) }
        assert_raises(Numo::NArray::CastError) { a.store(stype[3 - 4i, 5 + 6i, -7 + 8i]) }
        assert_raises(Numo::NArray::CastError) { a.store(stype[1 + 2i, 3 + 4i]) }
        assert_raises(Numo::NArray::CastError) { a.store(stype[1 + 2i, 3 + 4i, 5 + 6i, 7 + 8i]) }
      end
      [Numo::DFloat, Numo::SFloat, Numo::RObject].each do |stype|
        a.store(stype[1.2])
        a.each { |v| assert_in_delta(1.2, v, 1e-5) }
        a.store(stype[1.2, -3.4, 5.6])
        [1.2, -3.4, 5.6].each_with_index do |v, i| # rubocop:disable Performance/CollectionLiteralInLoop
          assert_in_delta(v, a[i], 1e-5)
        end
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1.2, -3.4]) }
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1.2, -3.4, 5.6, 7.8]) }
      end
      INTEGER_TYPES.each do |stype|
        a.store(stype[5])
        a.each { |v| assert_in_delta(5, v, 1e-5) }
        a.store(stype[1, -2, 3])
        [1, -2, 3].each_with_index do |v, i| # rubocop:disable Performance/CollectionLiteralInLoop
          assert_in_delta(v, a[i], 1e-5)
        end
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1, -2]) }
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1, -2, 3, 4]) }
      end
      UNSIGNED_INTEGER_TYPES.each do |stype|
        a.store(stype[5])
        a.each { |v| assert_in_delta(5, v, 1e-5) }
        a.store(stype[1, 2, 3])
        [1, 2, 3].each_with_index do |v, i| # rubocop:disable Performance/CollectionLiteralInLoop
          assert_in_delta(v, a[i], 1e-5)
        end
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1, 2]) }
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1, 2, 3, 4]) }
      end
    end
    INTEGER_TYPES.each do |dtype|
      a = dtype.zeros(3)
      a.store(1)
      assert_equal(dtype[1, 1, 1], a)
      a.store([3, 5, -7])
      assert_equal(dtype[3, 5, -7], a)
      a.store([3])
      assert_equal(dtype[3, 0, 0], a)
      a.store([3, 5, 7, 9])
      assert_equal(dtype[3, 5, 7], a)
      [Numo::DComplex, Numo::SComplex].each do |stype|
        assert_raises(Numo::NArray::CastError) { a.store(stype[1 + 2i]) }
        assert_raises(Numo::NArray::CastError) { a.store(stype[3 - 4i, 5 + 6i, -7 + 8i]) }
        assert_raises(Numo::NArray::CastError) { a.store(stype[1 + 2i, 3 + 4i]) }
        assert_raises(Numo::NArray::CastError) { a.store(stype[1 + 2i, 3 + 4i, 5 + 6i, 7 + 8i]) }
      end
      [Numo::DFloat, Numo::SFloat, Numo::RObject].each do |stype|
        a.store(stype[1.2])
        assert_equal(dtype[1, 1, 1], a)
        a.store(stype[1.2, -3.4, 5.6])
        assert_equal(dtype[1, -3, 5], a)
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1.2, -3.4]) }
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1.2, -3.4, 5.6, 7.8]) }
      end
      INTEGER_TYPES.each do |stype|
        a.store(stype[5])
        assert_equal(dtype[5, 5, 5], a)
        a.store(stype[1, -2, 3])
        assert_equal(dtype[1, -2, 3], a)
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1, -2]) }
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1, -2, 3, 4]) }
      end
      UNSIGNED_INTEGER_TYPES.each do |stype|
        a.store(stype[5])
        assert_equal(dtype[5, 5, 5], a)
        a.store(stype[1, 2, 3])
        assert_equal(dtype[1, 2, 3], a)
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1, 2]) }
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1, 2, 3, 4]) }
      end
    end
    UNSIGNED_INTEGER_TYPES.each do |dtype|
      a = dtype.zeros(3)
      a.store(1)
      assert_equal(dtype[1, 1, 1], a)
      a.store([3, 5, 7])
      assert_equal(dtype[3, 5, 7], a)
      a.store([3])
      assert_equal(dtype[3, 0, 0], a)
      a.store([3, 5, 7, 9])
      assert_equal(dtype[3, 5, 7], a)
      [Numo::DComplex, Numo::SComplex].each do |stype|
        assert_raises(Numo::NArray::CastError) { a.store(stype[1 + 2i]) }
        assert_raises(Numo::NArray::CastError) { a.store(stype[3 - 4i, 5 + 6i, -7 + 8i]) }
        assert_raises(Numo::NArray::CastError) { a.store(stype[1 + 2i, 3 + 4i]) }
        assert_raises(Numo::NArray::CastError) { a.store(stype[1 + 2i, 3 + 4i, 5 + 6i, 7 + 8i]) }
      end
      [Numo::DFloat, Numo::SFloat, Numo::RObject].each do |stype|
        a.store(stype[1.2])
        assert_equal(dtype[1, 1, 1], a)
        a.store(stype[1.2, 3.4, 5.6])
        assert_equal(dtype[1, 3, 5], a)
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1.2, 3.4]) }
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1.2, 3.4, 5.6, 7.8]) }
      end
      INTEGER_TYPES.each do |stype|
        a.store(stype[5])
        assert_equal(dtype[5, 5, 5], a)
        a.store(stype[1, 2, 3])
        assert_equal(dtype[1, 2, 3], a)
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1, 2]) }
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1, 2, 3, 4]) }
      end
      UNSIGNED_INTEGER_TYPES.each do |stype|
        a.store(stype[5])
        assert_equal(dtype[5, 5, 5], a)
        a.store(stype[1, 2, 3])
        assert_equal(dtype[1, 2, 3], a)
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1, 2]) }
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1, 2, 3, 4]) }
      end
    end
    [Numo::RObject].each do |dtype|
      a = dtype.zeros(3)
      a.store('Ruby')
      assert_equal(dtype['Ruby', 'Ruby', 'Ruby'], a)
      a.store(1 + 2i)
      assert_equal(dtype[1 + 2i, 1 + 2i, 1 + 2i], a)
      a.store([3 - 4i, 5 + 6i, -7 + 8i])
      assert_equal(dtype[3 - 4i, 5 + 6i, -7 + 8i], a)
      a.store([3 + 4i])
      assert_equal(dtype[3 + 4i, 0 + 0i, 0 + 0i], a)
      a.store([3 + 4i, 5 + 6i, 7 + 8i, 9 + 10i])
      assert_equal(dtype[3 + 4i, 5 + 6i, 7 + 8i], a)
      [Numo::DComplex, Numo::SComplex].each do |stype|
        a.store(stype[1 + 2i])
        assert_equal(dtype[stype[1 + 2i], stype[1 + 2i], stype[1 + 2i]].flatten, a)
        a.store(stype[3 - 4i, 5 + 6i, -7 + 8i])
        assert_equal(stype[3 - 4i, 5 + 6i, -7 + 8i], a[0])
        assert_equal(stype[3 - 4i, 5 + 6i, -7 + 8i], a[1])
        assert_equal(stype[3 - 4i, 5 + 6i, -7 + 8i], a[2])
        a.store(stype[1 + 2i, 3 + 4i])
        assert_equal(stype[1 + 2i, 3 + 4i], a[0])
        assert_equal(stype[1 + 2i, 3 + 4i], a[1])
        assert_equal(stype[1 + 2i, 3 + 4i], a[2])
        a.store(stype[1 + 2i, 3 + 4i, 5 + 6i, 7 + 8i])
        assert_equal(stype[1 + 2i, 3 + 4i, 5 + 6i, 7 + 8i], a[0])
        assert_equal(stype[1 + 2i, 3 + 4i, 5 + 6i, 7 + 8i], a[1])
        assert_equal(stype[1 + 2i, 3 + 4i, 5 + 6i, 7 + 8i], a[2])
      end
      [Numo::DFloat, Numo::SFloat, Numo::RObject].each do |stype|
        a.store(stype[1.2])
        a.each { |v| assert_in_delta(1.2 + 0i, v, 1e-5) }
        a.store(stype[1.2, -3.4, 5.6])
        [1.2, -3.4, 5.6].each_with_index do |v, i| # rubocop:disable Performance/CollectionLiteralInLoop
          assert_in_delta(v + 0i, a[i], 1e-5)
        end
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1.2, -3.4]) }
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1.2, -3.4, 5.6, 7.8]) }
      end
      INTEGER_TYPES.each do |stype|
        a.store(stype[5])
        a.each { |v| assert_in_delta(5 + 0i, v, 1e-5) }
        a.store(stype[1, -2, 3])
        [1, -2, 3].each_with_index do |v, i| # rubocop:disable Performance/CollectionLiteralInLoop
          assert_in_delta(v + 0i, a[i], 1e-5)
        end
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1, -2]) }
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1, -2, 3, 4]) }
      end
      UNSIGNED_INTEGER_TYPES.each do |stype|
        a.store(stype[5])
        a.each { |v| assert_in_delta(5 + 0i, v, 1e-5) }
        a.store(stype[1, 2, 3])
        [1, 2, 3].each_with_index do |v, i| # rubocop:disable Performance/CollectionLiteralInLoop
          assert_in_delta(v + 0i, a[i], 1e-5)
        end
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1, 2]) }
        assert_raises(Numo::NArray::ShapeError) { a.store(stype[1, 2, 3, 4]) }
      end
    end
  end

  def test_store_of_a_view_that_overlaps_the_destination
    stores = [
      [->(a) { a[1.., true] }, ->(a) { a[0..-2, true] }],
      [->(a) { a[0..-2, true] }, ->(a) { a[1.., true] }],
      [->(a) { a[true, 1..] }, ->(a) { a[true, 0..-2] }],
      [->(a) { a[0, 1..2] }, ->(a) { a[0, 0..1] }],
      [->(a) { a[0, 0..-2].reverse }, ->(a) { a[0, 1..].reverse }],
      [->(a) { a[0, 0..2].reverse }, ->(a) { a[0, 1..3] }],
      [lambda(&:itself), lambda(&:reverse)],
      [lambda(&:itself), lambda(&:transpose)],
      [->(a) { a.transpose[1..2, 0..1] }, ->(a) { a.transpose[0..1, 1..2] }],
      [lambda(&:itself), ->(a) { a[true, 2] }],
      [->(a) { a[[0, 1], true] }, ->(a) { a[[1, 0], true] }]
    ]
    (TYPES + [Numo::RObject, Numo::Bit]).each do |dtype|
      stores.each do |dst, src|
        a = dtype.cast([[1, 0, 1, 1], [1, 1, 0, 0], [0, 1, 1, 1], [0, 0, 1, 0]])
        b = a.dup
        dst[a].store(src[a])
        dst[b].store(src[b].dup)

        assert_equal(b.to_a, a.to_a)
      end
    end
  end

  def test_store_of_a_column_to_the_next_column
    a = Numo::Int32.new(3, 3).seq
    a[true, 1] = a[true, 0]

    assert_equal([[0, 0, 2], [3, 3, 5], [6, 6, 8]], a.to_a)
  end

  def test_store_of_an_inplace_view_that_overlaps_the_destination
    a = Numo::Int32.new(5).seq
    a[1..].store(a[0..-2].inplace)

    assert_equal([0, 0, 1, 2, 3], a.to_a)
  end

  def test_store_of_a_view_that_overlaps_a_row_picked_by_an_index
    a = Numo::Int32.new(4, 4).seq
    a[[1], 1..3] = a[1..1, 0..2]

    assert_equal([4, 4, 5, 6], a[1, true].to_a)
  end

  def test_store_of_an_array_of_rows_that_overlap_the_destination
    dtypes = TYPES + [Numo::RObject, Numo::Bit]
    (dtypes + dtypes.map { |dtype| Class.new(dtype) }).each do |dtype|
      a = dtype.new(2, 3).store([[1, 0, 0], [0, 1, 1]])
      rows = [a[1, true], a[0, true]]
      a.store(rows)

      assert_equal([[0, 1, 1], [1, 0, 0]], a.to_a)
      assert_equal([[1, 0, 0], [0, 1, 1]], rows.map(&:to_a))

      b = dtype.new(2, 2, 2).store([[[1, 0], [0, 1]], [[1, 1], [0, 0]]])
      b.store([[b[1, 1, true], b[1, 0, true]], b[0, true, true]])

      assert_equal([[[0, 0], [1, 1]], [[1, 0], [0, 1]]], b.to_a)
    end
  end

  def test_store_keeps_a_view_that_is_an_element_of_a_robject
    a = Numo::RObject[[1, 2], [3, 4]]
    view = a[0, 0..0]
    a.store([[view, 5], [6, 7]])

    assert_same(view, a[0, 0])
  end

  def test_store_of_a_view_of_an_unallocated_array
    a = Numo::RObject.new(3)

    assert_equal([nil, nil, nil], a.store(a.reverse).to_a)
  end

  def test_store_raises_for_the_destination_before_a_view_that_no_longer_fits
    a = Numo::Int32.new(5).seq
    view = a[1..4]
    a.send(:initialize_copy, Numo::Int32[1, 2])

    assert_raises(Numo::NArray::ShapeError) { a.store(view) }
    a.freeze
    error = assert_raises(RuntimeError) { a.store(view) }
    assert_equal('cannot write to frozen NArray.', error.message)
  end

  def test_store_does_not_read_rows_past_the_destination
    a = Numo::Int32.new(4, 2).seq
    row = a[1..3, true]
    a.send(:initialize_copy, Numo::Int32[[1, 2], [3, 4]])

    assert_equal([[10, 20], [30, 40]], a.store([[10, 20], [30, 40], row]).to_a)
  end

  def test_store_keeps_the_offset_of_each_sub_narray
    TYPES.each do |dtype|
      src = dtype.new(2, 8).seq
      rows = [src[1, true], src[0, true]]
      want = [rows[0].to_a, rows[1].to_a]
      assert_equal(want, dtype.zeros(2, 8).store(rows).to_a)
      assert_equal(want, dtype.cast(rows).to_a)
      assert_equal(want, dtype[*rows].to_a)
    end

    bits = Numo::Int32.new(2, 8).seq.gt(3)
    brows = [bits[1, true], bits[0, true]]
    assert_equal([brows[0].to_a, brows[1].to_a], Numo::Bit.cast(brows).to_a)
  end

  def test_store_does_not_reuse_the_index_of_a_previous_sub_narray
    src = Numo::Int32.new(1000).seq
    rows = [src[[999, 998, 997, 996, 995, 994, 993, 992]], Numo::Int32.new(8).seq]
    assert_equal([rows[0].to_a, rows[1].to_a], Numo::Int32.zeros(2, 8).store(rows).to_a)

    bits = Numo::Int32.new(2, 8).seq.gt(3)
    brows = [bits[0, [7, 6, 5, 4, 3, 2, 1, 0]], bits[1, true]]
    assert_equal([brows[0].to_a, brows[1].to_a], Numo::Bit.new(2, 8).store(brows).to_a)
  end

  def test_store_of_a_sub_narray_shorter_than_the_row
    want = [[1, 2, 3, 0, 0, 0, 0, 0], [4, 5, 6, 0, 0, 0, 0, 0]]
    a = Numo::Int32.new(2, 8).fill(9)
    a.store([Numo::Int32[1, 2, 3], Numo::Int32[4, 5, 6]])
    assert_equal(want, a.to_a)
    assert_equal(want, Numo::Int32.new(2, 8).fill(9).store([[1, 2, 3], [4, 5, 6]]).to_a)

    src = Numo::Int32.new(4, 300).seq.gt(100)
    rows = [src[0, 0...64], src[1, [3, 1, 2, 0]], src[2, true]]
    b = Numo::Bit.new(3, 300).fill(1)
    b.store(rows)
    assert_equal(rows[0].to_a + ([0] * 236), b[0, true].to_a)
    assert_equal(rows[1].to_a + ([0] * 296), b[1, true].to_a)
    assert_equal(rows[2].to_a, b[2, true].to_a)
  end

  def test_store_does_not_reuse_the_outer_index_of_a_previous_sub_narray
    zero_rows = [[0] * 8] * 2
    TYPES.each do |dtype|
      src = dtype.new(3, 8).seq
      rows = [src[[2, 0, 1], true], dtype.new(1, 8).seq(100)]
      d = dtype.new(2, 3, 8).fill(9).store(rows)
      assert_equal(rows[0].to_a, d[0, true, true].to_a)
      assert_equal(rows[1].to_a + zero_rows, d[1, true, true].to_a)
    end

    bits = Numo::Int32.new(3, 8).seq.gt(10)
    brows = [bits[[2, 0, 1], true], Numo::Int32.new(1, 8).seq.gt(3)]
    b = Numo::Bit.new(2, 3, 8).fill(1).store(brows)
    assert_equal(brows[0].to_a, b[0, true, true].to_a)
    assert_equal(brows[1].to_a + zero_rows, b[1, true, true].to_a)
  end

  def test_store_of_a_sub_narray_shorter_in_an_outer_axis
    src = Numo::Int32.new(3, 4, 8).seq
    [[0...2, true, true], [true, 0...2, true], [true, true, 0...5], [[0, 1], true, true]].each do |sel|
      row = src[*sel]
      want = Numo::Int32.zeros(3, 4, 8)
      want[*row.shape.map { |n| 0...n }] = row
      d = Numo::Int32.new(2, 3, 4, 8).fill(9).store([src, row])
      assert_equal(src.to_a, d[0, true, true, true].to_a)
      assert_equal(want.to_a, d[1, true, true, true].to_a)
    end
  end

  def test_store_of_an_empty_sub_narray
    TYPES.each do |dtype|
      d = dtype.new(2, 3).fill(9).store([dtype[1, 2, 3], dtype.new(0)])
      assert_equal([[1, 2, 3], [0, 0, 0]], d.to_a)
      d = dtype.new(2, 2, 3).fill(9).store([dtype.new(2, 3).seq, dtype.new(2, 0)])
      assert_equal([[[0, 1, 2], [3, 4, 5]], [[0, 0, 0], [0, 0, 0]]], d.to_a)
      d = dtype.new(2, 2, 3).fill(9).store([dtype.new(2, 3).seq, dtype.new(0, 3)])
      assert_equal([[[0, 1, 2], [3, 4, 5]], [[0, 0, 0], [0, 0, 0]]], d.to_a)
    end

    b = Numo::Bit.new(2, 3).fill(1).store([Numo::Bit[1, 0, 1], Numo::Bit.new(0)])
    assert_equal([[1, 0, 1], [0, 0, 0]], b.to_a)
  end

  def test_cast
    a = 10
    TYPES.each do |stype|
      b = stype.cast(a)
      assert_kind_of(stype, b)
      assert_equal(10, b)
    end
    a = [1, 2, 3]
    TYPES.each do |stype|
      b = stype.cast(a)
      assert_kind_of(stype, b)
      assert_equal(stype[1, 2, 3], b)
    end
    types_wo_complex_robj = [Numo::DFloat, Numo::SFloat] + INTEGER_TYPES + UNSIGNED_INTEGER_TYPES
    types_wo_complex_robj.each do |dtype|
      a = dtype[1, 2, 3, 5, 7, 11]
      TYPES.each do |stype|
        b = stype.cast(a)
        assert_kind_of(stype, b)
        assert_equal(stype[1, 2, 3, 5, 7, 11], b)
      end
    end
    complex_types = [Numo::DComplex, Numo::SComplex]
    complex_types.each do |dtype|
      a = dtype[1 + 2i, 3 + 4i, 5 + 6i]
      TYPES.each do |stype|
        if types_wo_complex_robj.include?(stype)
          assert_raises(Numo::NArray::CastError) { stype.cast(a) }
        elsif complex_types.include?(stype)
          b = stype.cast(a)
          assert_kind_of(stype, b)
          assert_equal(stype[1 + 2i, 3 + 4i, 5 + 6i], b)
        else
          b = stype.cast(a)
          assert_kind_of(Numo::RObject, b)
          b.each do |v|
            assert_kind_of(dtype, v)
            assert_equal(dtype[1 + 2i, 3 + 4i, 5 + 6i], v)
          end
        end
      end
    end
    a = Numo::RObject[1, 2, 3]
    TYPES.each do |stype|
      b = stype.cast(a)
      assert_kind_of(stype, b)
      assert_equal(stype[1, 2, 3], b)
    end
  end

  def test_aset
    types_wo_complex = [Numo::RObject, Numo::DFloat, Numo::SFloat] + INTEGER_TYPES + UNSIGNED_INTEGER_TYPES
    types_wo_complex.each do |dtype|
      types_wo_complex.each do |stype|
        a = dtype.zeros(6)
        a[0] = 10
        a[[1, 2]] = [20, 30]
        a[3..5] = stype[40, 50, 60]
        assert_equal(dtype[10, 20, 30, 40, 50, 60], a)
      end
    end
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      TYPES.each do |stype|
        a = dtype.zeros(6)
        a[0] = 10
        a[[1, 2]] = [20, 30]
        a[3..5] = stype[40, 50, 60]
        assert_equal(dtype[10, 20, 30, 40, 50, 60], a)
      end
    end
  end

  def test_extract
    TYPES.each do |dtype|
      a = dtype.cast(10.0)
      actual = a.extract
      assert_equal(10, actual)
      assert_kind_of(Complex, actual) if [Numo::DComplex, Numo::SComplex].include?(dtype)
      assert_kind_of(Float, actual) if [Numo::DFloat, Numo::SFloat, Numo::RObject].include?(dtype)
      assert_kind_of(Integer, actual) if INTEGER_TYPES.include?(dtype)
      assert_kind_of(Integer, actual) if UNSIGNED_INTEGER_TYPES.include?(dtype)
    end
  end

  def test_each
    TYPES.each do |dtype|
      a = dtype[1, 2, 3, 5, 7, 11]
      actual = []
      a.each { |e| actual << e } # rubocop:disable Style/MapIntoArray
      assert_equal([1, 2, 3, 5, 7, 11], actual)
      actual = []
      a[[0, 3, 5]].each { |e| actual << e } # rubocop:disable Style/MapIntoArray
      assert_equal([1, 5, 11], actual)
    end
  end

  def test_map
    TYPES.each do |dtype|
      a = dtype[1, 2, 3, 5, 7, 11]
      calls = 0
      actual = a.map do |e|
        calls += 1
        e * 2
      end
      assert_kind_of(dtype, actual)
      assert_equal(dtype[2, 4, 6, 10, 14, 22], actual)
      assert_equal(6, calls)
      calls = 0
      actual = a[[0, 3, 5]].map do |e|
        calls += 1
        e + 1
      end
      assert_kind_of(dtype, actual)
      assert_equal(dtype[2, 6, 12], actual)
      assert_equal(3, calls)
    end
  end

  def test_each_with_index
    TYPES.each do |dtype|
      a = dtype[1, 2, 3, 5, 7, 11]
      actual = []
      a.each_with_index { |e, i| actual << [i, e] }
      assert_equal([[0, 1], [1, 2], [2, 3], [3, 5], [4, 7], [5, 11]], actual)
      actual = []
      a[[0, 3, 5]].each_with_index { |e, i| actual << [i, e] }
      assert_equal([[0, 1], [1, 5], [2, 11]], actual)
      actual = []
      dtype.cast(1).each_with_index { |e, i| actual << [i, e] }
      assert_equal([[0, 1]], actual)
    end
  end

  def test_map_with_index
    TYPES.each do |dtype|
      a = dtype[1, 2, 3, 5, 7, 11]
      calls = 0
      actual = a.map_with_index do |e, i|
        calls += 1
        e + i
      end
      assert_kind_of(dtype, actual)
      assert_equal(dtype[1, 3, 5, 8, 11, 16], actual)
      assert_equal(6, calls)
      calls = 0
      actual = a[[0, 3, 5]].map_with_index do |e, i|
        calls += 1
        e * i
      end
      assert_kind_of(dtype, actual)
      assert_equal(dtype[0, 5, 22], actual)
      assert_equal(3, calls)
      actual = []
      dtype.cast(1).map_with_index do |e, i|
        actual << [i, e]
        e
      end
      assert_equal([[0, 1]], actual)
    end
  end

  def test_abs
    [Numo::DFloat, Numo::SFloat, Numo::RObject].each do |dtype|
      actual = dtype[3.5, -2.1, 0.0, -0.7, -0.9].abs
      assert_kind_of(dtype, actual)
      assert_equal(dtype[3.5, 2.1, 0.0, 0.7, 0.9], actual)
    end
    INTEGER_TYPES.each do |dtype|
      actual = dtype[3, -2, 0, -7, -9].abs
      assert_kind_of(dtype, actual)
      assert_equal(dtype[3, 2, 0, 7, 9], actual)
    end
    UNSIGNED_INTEGER_TYPES.each do |dtype|
      actual = dtype[3, 0, 0, 7, 9].abs
      assert_kind_of(dtype, actual)
      assert_equal(dtype[3, 0, 0, 7, 9], actual)
    end
    actual = Numo::DComplex[3 + 4i, -8 - 6i, 0 + 0i, 0 - 4i, -5 + 12i].abs
    assert_kind_of(Numo::DFloat, actual)
    assert_equal(Numo::DFloat[5, 10, 0, 4, 13], actual)
    actual = Numo::SComplex[3 + 4i, -8 - 6i, 0 + 0i, 0 - 4i, -5 + 12i].abs
    assert_kind_of(Numo::SFloat, actual)
    assert_equal(Numo::SFloat[5, 10, 0, 4, 13], actual)
  end

  def test_reciprocal
    FLOAT_TYPES.each do |dtype|
      assert_equal(dtype[0.5, 0.25, 0.125, 0.1], dtype[2, 4, 8, 10].reciprocal)
    end
    INTEGER_TYPES.each do |dtype|
      assert_equal(dtype[1, -1, 0, 0], dtype[1, -1, 2, -2].reciprocal)
      assert_raises(ZeroDivisionError) { dtype[1, 0].reciprocal }
    end
    UNSIGNED_INTEGER_TYPES.each do |dtype|
      assert_equal(dtype[1, 0, 0], dtype[1, 2, 4].reciprocal)
      assert_raises(ZeroDivisionError) { dtype[1, 0].reciprocal }
    end
    Float.class_eval %{
      def reciprocal
        1.fdiv(self)
      end
    }, __FILE__, __LINE__ - 4
    assert_equal(Numo::RObject[0.5, 0.25, 0.125, 0.1], Numo::RObject[2.0, 4.0, 8.0, 10.0].reciprocal)
  end

  def test_sign
    [Numo::DFloat, Numo::SFloat, Numo::RObject].each do |dtype|
      assert_equal(dtype[1, -1, 0, 1, -1], dtype[3.5, -2.1, 0.0, 0.7, -0.9].sign)
    end
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      assert_equal(dtype[1 + 1i, -1 - 1i, 0 + 0i, 0 - 1i, -1 + 0i],
                   dtype[3 + 2i, -2 - 3i, 0 + 0i, 0 - 4i, -5 + 0i].sign)
    end
    INTEGER_TYPES.each do |dtype|
      assert_equal(dtype[1, -1, 0, 1, -1], dtype[3, -2, 0, 7, -9].sign)
    end
    UNSIGNED_INTEGER_TYPES.each do |dtype|
      assert_equal(dtype[1, 0, 0, 1, 0], dtype[3, 0, 0, 7, 0].sign)
    end
  end

  def test_array_indexing
    TYPES.each do |dtype|
      assert_equal(dtype[1, 2, 3, 4], dtype[1..4])
      assert_equal(dtype[-4, -3, -2, -1], dtype[-4..-1]) # rubocop:disable Style/SlicingWithRange

      if Enumerator.const_defined?(:ArithmeticSequence)
        assert_equal(dtype[1, 2, 3, 4], dtype[1.step(4)])
        assert_equal(dtype[-4, -3, -2, -1], dtype[-4.step(-1)])
        assert_equal(dtype[1, 3], dtype[1.step(4, 2)])
        assert_equal(dtype[-4, -2], dtype[-4.step(-1, 2)])
        assert_equal(dtype[-4, -2], dtype[(-4..-1).step(2)])
      end

      assert_equal(dtype[1, 3], dtype[(1..4) % 2])
      assert_equal(dtype[-4, -2], dtype[(-4..-1) % 2])
    end
  end

  def test_indexing_rejects_non_integer_step
    a = Numo::DFloat.new(10).seq
    assert_raises(ArgumentError) { a[(0..9).step(0.5)] }
    assert_raises(ArgumentError) { a[(0..9).step(1.5)] }
    assert_raises(ArgumentError) { a[(0..9) % 0.5] }
    assert_raises(ArgumentError) { a.at((0..9).step(0.5)) }
  end

  def test_new_axis_on_data_array
    a = Numo::DFloat.new(4).seq
    assert_equal([4, 1], a[true, :new].shape)
    assert_equal([[0.0], [1.0], [2.0], [3.0]], a[true, :new].to_a)
    assert_equal([1, 4], a[:new, true].shape)
    assert_equal([[0.0, 1.0, 2.0, 3.0]], a[:new, true].to_a)

    b = Numo::DFloat.new(2, 3).seq
    assert_equal([2, 3, 1], b[true, true, :new].shape)
    assert_equal(b.to_a.map(&:zip), b[true, true, :new].to_a)
  end

  def test_new_axis_on_view
    a = Numo::DFloat.new(6).seq[0..3]
    assert_equal([4, 1], a[true, :new].shape)
    assert_equal([[0.0], [1.0], [2.0], [3.0]], a[true, :new].to_a)
  end

  def test_new_axis_in_front_of_an_index_backed_dimension
    b = Numo::Int32.new(12, 3).seq
    v = b[[3, 2, 1, 0], true]
    assert_equal([[9, 10, 11], [6, 7, 8], [3, 4, 5], [0, 1, 2]], v.to_a)

    assert_equal([1, 4, 3], v[:new, true, true].shape)
    assert_equal([v.to_a], v[:new, true, true].to_a)
    assert_equal([v.to_a], v[:new, false].to_a)
    assert_equal([[v.to_a]], v[:new, :new, true, true].to_a)
    assert_equal([[9, 10, 11]], v[:new, 0, true].to_a)
    assert_equal([[10, 7, 4, 1]], v[:new, true, 1].to_a)
    assert_equal([[[6, 7, 8], [3, 4, 5]]], v[:new, 1..2, true].to_a)

    w = b[0..3, [2, 0]]
    assert_equal(w.to_a.zip, w[true, :new, true].to_a)

    x = b[[2, 0], [1, 2]]
    assert_equal([x.to_a], x[:new, true, true].to_a)

    u = Numo::Int32.new(16, 3).seq[7.step(0, -1).to_a, true]
    assert_equal([u.to_a], u[:new, true, true].to_a)
  end

  def test_broadcast_through_a_new_axis_in_front_of_an_index_backed_dimension
    x = Numo::DFloat.new(8, 2).seq
    c = x[[3, 1], true]
    assert_equal(x[true, :new, true] - c.dup[:new, true, true], x[true, :new, true] - c[:new, true, true])

    a = Numo::Int32.new(4, 8).seq
    u = Numo::Int32.new(16, 3).seq[7.step(0, -1).to_a, true]
    assert_equal(a.dot(u.dup), a.dot(u))
  end

  def test_store_through_a_new_axis_in_front_of_an_index_backed_dimension
    y = Numo::Int32.new(8, 3).seq
    y[[3, 2, 1, 0], true][:new, true, true] = Numo::Int32.new(1, 4, 3).seq(100)
    assert_equal([[109, 110, 111], [106, 107, 108], [103, 104, 105], [100, 101, 102]], y[0..3, true].to_a)
    assert_equal([[12, 13, 14], [15, 16, 17], [18, 19, 20], [21, 22, 23]], y[4..7, true].to_a)
  end

  def test_new_axis_keeps_a_view_contiguous
    b = Numo::Int32.new(4, 3).seq
    assert_predicate(b[:new, 0, true], :contiguous?)
    assert_predicate(b[:new, :new, true, true], :contiguous?)
    assert_predicate(b[true, :new, :new, true], :contiguous?)
    assert_predicate(b[1..2, true][:new, true, true], :contiguous?)
  end

  def test_rest_index_on_a_zero_dimensional_array
    [Numo::DFloat, Numo::Int32, Numo::RObject, Numo::Bit].each do |dtype|
      [dtype.cast(1), dtype[0, 0, 1][2, false]].each do |a|
        assert_equal(1, a[false])
        assert_equal(1, a[:rest])
        assert_equal(1, a[:~])
      end
    end
  end

  def test_rest_index_assignment_on_a_zero_dimensional_array
    c = Numo::DFloat.cast(5.0)
    c[false] = 7
    assert_equal(Numo::DFloat.cast(7.0), c)

    [Numo::DFloat, Numo::RObject, Numo::Bit].each do |dtype|
      b = dtype.zeros(3)
      b[1, false][false] = 1
      assert_equal(dtype[0, 1, 0], b)
    end
  end

  def test_aset_with_an_index_array_of_two_dimensions
    index = Numo::Int32[[0, 1], [3, 4]]
    (TYPES + [Numo::RObject, Numo::Bit]).each do |dtype|
      [index, index.to_a, [index[0, true], index[1, true]]].each do |idx|
        a = dtype.zeros(6)
        a[idx] = 1

        assert_equal([1, 1, 0, 1, 1, 0], a.to_a)

        a[idx] = [[1, 0], [0, 1]]

        assert_equal([1, 0, 0, 0, 1, 0], a.to_a)
      end
    end
  end

  def test_aset_with_an_index_array_of_three_dimensions
    index = Numo::Int32.new(2, 2, 2).seq
    [index, index.to_a].each do |idx|
      a = Numo::Int32.zeros(9)
      a[idx] = Numo::Int32[[1], [2]]

      assert_equal([1, 1, 2, 2, 1, 1, 2, 2, 0], a.to_a)
    end
  end

  def test_aset_with_an_index_array_that_repeats_a_position_keeps_the_last_value
    a = Numo::Int32.zeros(3)
    a[Numo::Int32[[0, 0], [1, 1]]] = [[1, 2], [3, 4]]

    assert_equal([2, 4, 0], a.to_a)
  end

  def test_aset_with_an_index_array_repeats_the_value_in_the_shape_of_the_index
    index = Numo::Int32[[0, 1], [3, 4]]
    a = Numo::Int32.zeros(2, 3)
    a[index] = Numo::Int32[7, 8]

    assert_equal([[7, 8, 0], [7, 8, 0]], a.to_a)

    a[index] = Numo::Int32[[5], [6]]

    assert_equal([[5, 5, 0], [6, 6, 0]], a.to_a)
    assert_raises(Numo::NArray::ShapeError) { a[index] = Numo::Int32[1, 2, 3] }
  end

  def test_aset_with_an_index_array_of_rows_in_different_shapes
    [
      [[1, 2], [3]], [[], [1, 2]], [[1, 2], 3], [[1, 2], [3, []]], [[1..2], [3]], [[(1..3).step(2)], [3]],
      [[1, 2], Numo::Int32[3]], [Numo::Int32[[1, 2]], Numo::Int32[[3]]],
      [[[0, 1], [2, 3]], [[1, 2]]], [[[0, 1], [2, 3]], [[1, 2], [3]]]
    ].each do |index|
      a = Numo::Int32[10, 11, 12, 13]

      assert_raises(Numo::NArray::ShapeError, index.inspect) { a[index] = 7 }
      assert_equal([10, 11, 12, 13], a.to_a, index.inspect)
    end

    a = Numo::Int32[10, 11, 12, 13]
    error = assert_raises(Numo::NArray::ShapeError) { a[[[1, 2], [3]]] = 7 }

    assert_equal('rows of index array have different lengths (1 and 2)', error.message)

    error = assert_raises(Numo::NArray::ShapeError) { a[[[1, 2], 3]] = 7 }

    assert_equal('elements of index array have different numbers of dimensions', error.message)

    a[[[1..2], [(1..3).step(2)], Numo::Int32[3, 1]]] = 7

    assert_equal([10, 7, 7, 7], a.to_a)
  end

  def test_aset_of_an_empty_array_with_an_index_array_of_two_dimensions
    [Numo::Int32, Numo::DFloat, Numo::RObject, Numo::Bit].each do |dtype|
      a = dtype[1, 1, 1, 1]
      # With any index, an empty value stores nothing if its shape broadcasts.
      a[[0]] = dtype.new(0)
      a[Numo::Int32[[0], [3]]] = dtype.new(0)
      a[Numo::Int32[[0, 1], [2, 3]]] = dtype.new(0, 1, 1)

      assert_equal([1, 1, 1, 1], a.to_a, dtype)
      assert_raises(Numo::NArray::ShapeError) { a[Numo::Int32[[0, 1], [2, 3]]] = dtype.new(0) }
    end
  end

  def test_aset_with_an_index_array_of_two_dimensions_for_one_axis
    a = Numo::Int32.zeros(3, 3)

    assert_raises(IndexError) { a[Numo::Int32[[0, 1], [1, 2]], 0] = 9 }
    assert_equal([0] * 9, a.flatten.to_a)
  end

  def test_aset_with_a_mask_of_two_dimensions
    a = Numo::Int32[[1, 2], [3, 4]]
    a[Numo::Bit[[1, 0], [0, 1]]] = 7

    assert_equal([[7, 2], [3, 7]], a.to_a)
  end

  def test_aset_with_an_index_array_of_two_dimensions_on_a_view
    a = Numo::Int32.zeros(2, 4)
    a[true, [3, 1]][Numo::Int32[[0], [-1]]] = [[1], [2]]

    assert_equal([[0, 0, 0, 1], [0, 2, 0, 0]], a.to_a)
  end

  def test_aset_with_an_index_array_of_two_dimensions_that_fails_writes_nothing
    a = Numo::Int32.zeros(4)

    assert_raises(IndexError) { a[Numo::Int32[[0, 1], [2, 4]]] = 1 }
    assert_equal([0, 0, 0, 0], a.to_a)

    a[Numo::Int32.new(0, 2)] = 1

    assert_equal([0, 0, 0, 0], a.to_a)
  end

  def test_index_array_on_a_zero_dimensional_array
    [Numo::DFloat, Numo::Int32, Numo::RObject, Numo::Bit].each do |dtype|
      [dtype.cast(1), dtype[0, 0, 1][2, false]].each do |a|
        assert_equal(dtype[1, 1, 1], a[Numo::Int32[0, 0, -1]])
        assert_equal(dtype[1, 1, 1], a.view[Numo::Int32[0, 0, -1]])
        assert_equal(dtype[1, 1, 1], a[[0, 0, -1]])
        assert_equal(dtype[1, 1, 1], a.slice(Numo::Int32[0, 0, -1]))
        assert_raises(IndexError) { a[Numo::Int32[1]] }
      end
    end
  end

  def test_index_array_assignment_on_a_zero_dimensional_array
    indices = [Numo::Int32[0, 0, 0], [0, 0, 0]]
    [Numo::DFloat, Numo::Int32, Numo::RObject, Numo::Bit].each do |dtype|
      indices.each do |index|
        b = dtype.zeros(3)
        b[1, false][index] = 1
        assert_equal(dtype[0, 1, 0], b)
      end
    end
  end

  def test_nearly_eq # rubocop:disable Metrics/AbcSize
    a = Numo::SFloat[1.0, 1.0, 1.0, 1.0]
    b = Numo::SFloat[1.0 + 1e-7, 1.0 - 1e-7, 1.0 + 1e-6, 1.0 - 1e-6]
    actual = a.nearly_eq(b)
    assert_kind_of(Numo::Bit, actual)
    assert_equal(Numo::Bit[1, 1, 0, 0], actual)
    a = Numo::DFloat[1.0, 1.0, 1.0, 1.0]
    b = Numo::DFloat[1.0 + 1e-16, 1.0 - 1e-16, 1.0 + 1e-15, 1.0 - 1e-15]
    actual = a.nearly_eq(b)
    assert_kind_of(Numo::Bit, actual)
    assert_equal(Numo::Bit[1, 1, 0, 0], actual)
    a = Numo::RObject[1.0, 1.0, 1.0, 1.0]
    b = Numo::RObject[1.0 + 1e-16, 1.0 - 1e-16, 1.0 + 1e-15, 1.0 - 1e-15]
    actual = a.nearly_eq(b)
    assert_kind_of(Numo::Bit, actual)
    assert_equal(Numo::Bit[1, 1, 0, 0], actual)
    a = Numo::SComplex[1.0 + 1.0i, 1.0 + 1.0i, 1.0 + 1.0i, 1.0 + 1.0i]
    b = Numo::SComplex[1.0 + 1.0i + (1e-7 + 1e-7i), 1.0 + 1.0i - (1e-7 + 1e-7i),
                       1.0 + 1.0i + (1e-6 + 1e-6i), 1.0 + 1.0i - (1e-6 + 1e-6i)]
    actual = a.nearly_eq(b)
    assert_kind_of(Numo::Bit, actual)
    assert_equal(Numo::Bit[1, 1, 0, 0], actual)
    a = Numo::DComplex[1.0 + 1.0i, 1.0 + 1.0i, 1.0 + 1.0i, 1.0 + 1.0i]
    b = Numo::DComplex[1.0 + 1.0i + (1e-16 + 1e-16i), 1.0 + 1.0i - (1e-16 + 1e-16i),
                       1.0 + 1.0i + (1e-15 + 1e-15i), 1.0 + 1.0i - (1e-15 + 1e-15i)]
    actual = a.nearly_eq(b)
    assert_kind_of(Numo::Bit, actual)
    assert_equal(Numo::Bit[1, 1, 0, 0], actual)
  end

  def test_floor
    [Numo::DFloat, Numo::SFloat, Numo::RObject].each do |dtype|
      actual = dtype[1.5, -2.3, 3.0, -4.7, 5.9].floor
      assert_equal(dtype[1.0, -3.0, 3.0, -5.0, 5.0], actual)
    end
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      actual = dtype[1.5 + 2.3i, -2.3 - 3.7i, 3.0 + 4.0i].floor
      assert_equal(dtype[1.0 + 2.0i, -3.0 - 4.0i, 3.0 + 4.0i], actual)
    end
  end

  def test_bit_operations # rubocop:disable Metrics/AbcSize, Minitest/MultipleAssertions
    INTEGER_TYPES.each do |dtype|
      x = dtype.new(5).seq
      y = dtype[0, 1, 2, 0, 1]
      assert_equal(dtype[0, 1, 2, 0, 0], x & y)
      assert_equal(dtype[0, 1, 2, 3, 5], x | y)
      assert_equal(dtype[0, 0, 0, 3, 5], x ^ y)
      y = Numo::UInt32[0, 1, 2, 0, 1]
      assert_equal(dtype[0, 1, 2, 0, 0], x & y)
      assert_equal(dtype[0, 1, 2, 3, 5], x | y)
      assert_equal(dtype[0, 0, 0, 3, 5], x ^ y)
      assert_equal(-1 - x, ~x)
      assert_equal(dtype[0, 2, 4, 6, 8], x << 1)
      assert_equal(dtype[0, 2, 4, 6, 8], (x << 2) >> 1)
    end
    UNSIGNED_INTEGER_TYPES.each do |dtype|
      x = dtype.new(5).seq
      y = dtype[0, 1, 2, 0, 1]
      assert_equal(dtype[0, 1, 2, 0, 0], x & y)
      assert_equal(dtype[0, 1, 2, 3, 5], x | y)
      assert_equal(dtype[0, 0, 0, 3, 5], x ^ y)
      y = Numo::Int32[0, 1, 2, 0, 1]
      assert_equal(dtype[0, 1, 2, 0, 0], x & y)
      assert_equal(dtype[0, 1, 2, 3, 5], x | y)
      assert_equal(dtype[0, 0, 0, 3, 5], x ^ y)
      assert_equal(dtype::MAX - x, ~x)
      assert_equal(dtype[0, 2, 4, 6, 8], x << 1)
      assert_equal(dtype[0, 2, 4, 6, 8], (x << 2) >> 1)
    end
    Integer.class_eval %{
      def bit_and(other)
        self & other
      end

      def bit_or(other)
        self | other
      end

      def bit_xor(other)
        self ^ other
      end

      def bit_not
        ~self
      end
    }, __FILE__, __LINE__ - 16
    x = Numo::RObject[0, 1, 2]
    assert_equal(Numo::RObject[0, 0, 2], x & 2)
    assert_equal(Numo::RObject[2, 3, 2], x | 2)
    assert_equal(Numo::RObject[2, 3, 0], x ^ 2)
    assert_equal(Numo::RObject[-1, -2, -3], ~x)
    assert_equal(Numo::RObject[0, 2, 4], x << 1)
    assert_equal(Numo::RObject[0, 2, 4], (x << 2) >> 1)
  end

  def test_round
    [Numo::DFloat, Numo::SFloat, Numo::RObject].each do |dtype|
      actual = dtype[1.5, -2.3, 3.0, -4.7, 5.9].round
      assert_equal(dtype[2.0, -2.0, 3.0, -5.0, 6.0], actual)
    end
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      actual = dtype[1.5 + 2.3i, -2.3 - 3.7i, 3.0 + 4.0i].round
      assert_equal(dtype[2.0 + 2.0i, -2.0 - 4.0i, 3.0 + 4.0i], actual)
    end
  end

  def test_ceil
    [Numo::DFloat, Numo::SFloat, Numo::RObject].each do |dtype|
      actual = dtype[1.5, -2.3, 3.0, -4.7, 5.9].ceil
      assert_equal(dtype[2.0, -2.0, 3.0, -4.0, 6.0], actual)
    end
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      actual = dtype[1.5 + 2.3i, -2.3 - 3.7i, 3.0 + 4.0i].ceil
      assert_equal(dtype[2.0 + 3.0i, -2.0 - 3.0i, 3.0 + 4.0i], actual)
    end
  end

  def test_trunc
    [Numo::DFloat, Numo::SFloat, Numo::RObject].each do |dtype|
      actual = dtype[1.5, -2.3, 3.0, -4.7, 5.9].trunc
      assert_equal(dtype[1.0, -2.0, 3.0, -4.0, 5.0], actual)
    end
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      actual = dtype[1.5 + 2.3i, -2.3 - 3.7i, 3.0 + 4.0i].trunc
      assert_equal(dtype[1.0 + 2.0i, -2.0 - 3.0i, 3.0 + 4.0i], actual)
    end
  end

  def test_rint
    [Numo::DFloat, Numo::SFloat].each do |dtype|
      actual = dtype[1.5, -2.5, 3.0, -4.5, 5.9].rint
      assert_equal(dtype[2.0, -2.0, 3.0, -4.0, 6.0], actual)
    end
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      actual = dtype[1.5 + 2.5i, -2.5 - 3.5i, 3.0 + 4.0i].rint
      assert_equal(dtype[2.0 + 2.0i, -2.0 - 4.0i, 3.0 + 4.0i], actual)
    end
  end

  def test_copysign
    [Numo::DFloat, Numo::SFloat].each do |dtype|
      actual = dtype[1, -2, 3, -4, 5].copysign(dtype[-1, 1, -1, 1, 0])
      assert_kind_of(dtype, actual)
      assert_equal(dtype[-1, 2, -3, 4, 5], actual)
    end
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      actual = dtype[1 + 2i, -2 - 3i, 3 + 4i].copysign(dtype[-1 + 1i, 1 - 1i, -1 + 0i])
      assert_kind_of(dtype, actual)
      assert_equal(dtype[-1 + 2i, 2 - 3i, -3 + 4i], actual)
    end
  end

  def test_signbit
    [Numo::DFloat, Numo::SFloat].each do |dtype|
      actual = dtype[1.0, -2.0, 0.0, -0.0, 3.5].signbit
      assert_kind_of(Numo::Bit, actual)
      assert_equal(Numo::Bit[0, 1, 0, 1, 0], actual)
    end
  end

  def test_modf
    # rubocop:disable-next Performance/CollectionLiteralInLoop
    [Numo::DFloat, Numo::SFloat].each do |dtype|
      actual = dtype[1.5, -2.1, 3.0, -4.7, 5.9].modf
      assert_kind_of(Array, actual)
      assert_equal(2, actual.size)
      assert_kind_of(dtype, actual[0])
      [0.5, -0.1, 0, -0.7, 0.9].each_with_index do |expected, i|
        assert_in_delta(expected, actual[0][i], 1e-6)
      end
      assert_kind_of(dtype, actual[1])
      assert_equal(dtype[1, -2, 3, -4, 5], actual[1])
    end
  end

  def test_kahan_sum
    a = Numo::DFloat.new(1_000_000).fill(1e-6)
    assert_in_delta(1, a.kahan_sum, 1e-10)
    a = Numo::DComplex.new(1_000_000).fill(1e-6 + 1e-6i)
    assert_in_delta(1 + 1i, a.kahan_sum, 1e-10)
  end

  def test_seq
    TYPES.each do |dtype|
      assert_equal(dtype[0, 1, 2, 3, 4], dtype.new(5).seq)
      assert_equal(dtype[2, 3, 4, 5, 6], dtype.new(5).seq(2))
      assert_equal(dtype[5, 8, 11, 14, 17], dtype.new(5).seq(5, 3))
    end
    [Numo::DFloat, Numo::SFloat, Numo::RObject].each do |dtype|
      assert_equal(dtype[1, 10, 100, 1000], dtype.new(4).logseq(0, 1))
      assert_equal(dtype[16, 8, 4, 2, 1], dtype.new(5).logseq(4, -1, 2))
    end
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      actual = dtype.new(3).logseq(2, 1, 1 + 2i)
      assert_equal(3, actual.size)
      [-3 + 4i, -11 - 2i, -7 - 24i].each_with_index do |expected, i|
        assert_in_delta(expected, actual[i], 1e-5)
      end
    end
  end

  def test_rand # rubocop:disable Metrics/AbcSize, Metrics/CyclomaticComplexity, Metrics/MethodLength, Minitest/MultipleAssertions, Metrics/PerceivedComplexity
    INTEGER_TYPES.each do |dtype|
      Numo::NArray.srand(1_234_567_890)
      if dtype.byte_size < 8
        assert_equal(dtype[3, 4, 1, 4, 0, -2, -2, 2, -2, -3], dtype.new(10).rand(-3, 5))
        assert_equal(dtype[[6, 5, 8, 2, 4], [1, 0, 4, 9, 2]], dtype.new(2, 5).rand(10))
      else
        assert_equal(dtype[3, 1, 4, -2, 2, -2, -3, 2, 1, -1], dtype.new(10).rand(-3, 5))
        assert_equal(dtype[[3, 6, 1, 5, 7], [9, 9, 6, 4, 0]], dtype.new(2, 5).rand(10))
      end
    end
    UNSIGNED_INTEGER_TYPES.each do |dtype|
      Numo::NArray.srand(1_234_567_890)
      if dtype.byte_size < 8
        assert_equal(dtype[6, 7, 4, 7, 3, 1, 1, 5, 1, 0], dtype.new(10).rand(10))
        assert_equal(dtype[[6, 5, 8, 2, 4], [1, 0, 4, 9, 2]], dtype.new(2, 5).rand(10))
      else
        assert_equal(dtype[6, 4, 7, 1, 5, 1, 0, 5, 8, 4], dtype.new(10).rand(10))
        assert_equal(dtype[[2, 3, 6, 1, 5], [7, 9, 9, 6, 4]], dtype.new(2, 5).rand(10))
      end
    end
    # rubocop:disable Performance/CollectionLiteralInLoop
    [Numo::DFloat, Numo::SFloat, Numo::RObject].each do |dtype|
      Numo::NArray.srand(1_234_567_890)
      actual1d = dtype.new(5).rand(-1, 1)
      actual2d = dtype.new(2, 3).rand(-1, 1)
      assert_equal(2, actual2d.ndim)
      assert_equal(2, actual2d.shape[0])
      assert_equal(3, actual2d.shape[1])
      if dtype == Numo::SFloat
        [-0.128008, -0.0780624, -0.470543, 0.808037, -0.00503415].each_with_index do |expected, i|
          assert_in_delta(expected, actual1d[i], 1e-6)
        end
        [0.279245, 0.838221, -0.621664].each_with_index do |expected, i|
          assert_in_delta(expected, actual2d[0, i], 1e-6)
        end
        [-0.860478, 0.933182, 0.592224].each_with_index do |expected, i|
          assert_in_delta(expected, actual2d[1, i], 1e-6)
        end
      elsif dtype == Numo::DFloat
        [-0.0780623, 0.808037, 0.279245, -0.621664, 0.933182].each_with_index do |expected, i|
          assert_in_delta(expected, actual1d[i], 1e-6)
        end
        [-0.87189, 0.359531, 0.258884].each_with_index do |expected, i|
          assert_in_delta(expected, actual2d[0, i], 1e-6)
        end
        [-0.248656, 0.766334, -0.625959].each_with_index do |expected, i|
          assert_in_delta(expected, actual2d[1, i], 1e-6)
        end
      elsif dtype == Numo::RObject
        [-0.078062, 0.808036, 0.279245, -0.621664, 0.933181].each_with_index do |expected, i|
          assert_in_delta(expected, actual1d[i], 1e-6)
        end
        [-0.871889, 0.359530, 0.258884].each_with_index do |expected, i|
          assert_in_delta(expected, actual2d[0, i], 1e-6)
        end
        [-0.248655, 0.766333, -0.625958].each_with_index do |expected, i|
          assert_in_delta(expected, actual2d[1, i], 1e-6)
        end
      end
    end
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      Numo::NArray.srand(1_234_567_890)
      actual1d = dtype.new(5).rand(2 + 3i)
      actual2d = dtype.new(2, 3).rand(-2 - 3i, 1 + 2i)
      assert_equal(2, actual2d.ndim)
      assert_equal(2, actual2d.shape[0])
      assert_equal(3, actual2d.shape[1])
      if dtype == Numo::SComplex
        [0.871991 + 1.382906i, 0.529456 + 2.712055i, 0.994965 + 1.918868i, 1.838220 + 0.567503i,
         0.139521 + 2.899772i].each_with_index do |expected, i|
          assert_in_delta(expected.real, actual1d[i].real, 1e-6)
          assert_in_delta(expected.imag, actual1d[i].imag, 1e-6)
        end
        [0.388335 - 2.679724i, -1.060235 + 0.398827i, -1.702621 + 0.147211i].each_with_index do |expected, i|
          assert_in_delta(expected.real, actual2d[0, i].real, 1e-6)
          assert_in_delta(expected.imag, actual2d[0, i].imag, 1e-6)
        end
        [-1.871673 - 1.121639i, -0.888626 + 1.415834i, -0.451813 - 2.064896i].each_with_index do |expected, i|
          assert_in_delta(expected.real, actual2d[1, i].real, 1e-6)
          assert_in_delta(expected.imag, actual2d[1, i].imag, 1e-6)
        end
      elsif dtype == Numo::DComplex
        [0.921937 + 2.712055i, 1.279245 + 0.567503i, 1.933181 + 0.192165i, 1.359530 + 1.888326i,
         0.751344 + 2.649500i].each_with_index do |expected, i|
          assert_in_delta(expected.real, actual1d[i].real, 1e-6)
          assert_in_delta(expected.imag, actual1d[i].imag, 1e-6)
        end
        [-1.438938 - 1.474032i, -1.687581 + 0.280124i, -1.992894 - 0.0294957i].each_with_index do |expected, i|
          assert_in_delta(expected.real, actual2d[0, i].real, 1e-6)
          assert_in_delta(expected.imag, actual2d[0, i].imag, 1e-6)
        end
        [0.795879 - 1.566802i, 0.835083 - 1.379133i, 0.245460 + 1.054923i].each_with_index do |expected, i|
          assert_in_delta(expected.real, actual2d[1, i].real, 1e-6)
          assert_in_delta(expected.imag, actual2d[1, i].imag, 1e-6)
        end
      end
      actual = Numo::SComplex.new(5).rand
      assert(actual.real.to_a.any? { |v| v != 0.0 })
      assert(actual.imag.to_a.any? { |v| v != 0.0 })
      actual = Numo::DComplex.new(5).rand
      assert(actual.real.to_a.any? { |v| v != 0.0 })
      assert(actual.imag.to_a.any? { |v| v != 0.0 })
    end
    # rubocop:enable Performance/CollectionLiteralInLoop
  end

  def test_rand_norm
    [Numo::DFloat, Numo::SFloat].each do |dtype|
      Numo::NArray.srand(1_234_567)
      actual = dtype.new(100_000).rand_norm
      assert_in_delta(0.0, actual.mean, 0.01)
      assert_in_delta(1.0, actual.var, 0.01)
    end
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      Numo::NArray.srand(1_234_567)
      actual = dtype.new(100_000).rand_norm
      assert_in_delta(0.0, actual.mean.real, 0.01)
      assert_in_delta(0.0, actual.mean.imag, 0.01)
      assert_in_delta(1.0, actual.real.var, 0.01)
      assert_in_delta(1.0, actual.imag.var, 0.01)
    end
  end

  def test_poly
    TYPES.each do |dtype|
      a = dtype[1, 2, 3]
      # 0th degree: f(x) = 10
      actual = a.poly(10)
      assert_kind_of(dtype, actual)
      assert_equal(dtype[10, 10, 10], actual)
      # 1st degree: f(x) = 3x + 2
      actual = a.poly(2, 3)
      assert_kind_of(dtype, actual)
      assert_equal(dtype[5, 8, 11], actual)
      # 2nd degree: f(x) = x^2 + 1
      actual = a.poly(1, 0, 1)
      assert_kind_of(dtype, actual)
      assert_equal(dtype[2, 5, 10], actual)
      # 3rd degree: f(x) = x^3
      actual = a.poly(0, 0, 0, 1)
      assert_kind_of(dtype, actual)
      assert_equal(dtype[1, 8, 27], actual)
      # 2nd degree: f(x) = 2x^2 + 3x + 4
      # f(1) = 2 + 3 + 4 = 9
      # f(2) = 8 + 6 + 4 = 18
      # f(3) = 18 + 9 + 4 = 31
      actual = a.poly(4, 3, 2)
      assert_kind_of(dtype, actual)
      assert_equal(dtype[9, 18, 31], actual)
    end
  end

  def test_poly_with_an_empty_operand
    TYPES.each do |dtype|
      assert_equal([0], dtype[].poly(1, 2).shape)
      assert_equal(0, dtype.new(0, 2).poly(1, 2).size)
      assert_equal(0, dtype.new(2, 1).seq.poly(dtype.new(0)).size)
    end
  end

  def test_isnan
    [Numo::DFloat, Numo::SFloat, Numo::RObject].each do |dtype|
      actual = dtype[1.0, Float::NAN, 2.0, Float::NAN, 3.0].isnan
      assert_kind_of(Numo::Bit, actual)
      assert_equal(Numo::Bit[0, 1, 0, 1, 0], actual)
    end
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      actual = dtype[1.0 + 2.0i, Float::NAN - 2.0i, 4.0 + (Float::NAN * 1i), Float::NAN + (Float::NAN * 1i), 3.0 + 2.0i].isnan
      assert_kind_of(Numo::Bit, actual)
      assert_equal(Numo::Bit[0, 1, 1, 1, 0], actual)
    end
  end

  def test_isinf
    [Numo::DFloat, Numo::SFloat, Numo::RObject].each do |dtype|
      actual = dtype[1.0, Float::INFINITY, -Float::INFINITY, 2.0, Float::NAN].isinf
      assert_kind_of(Numo::Bit, actual)
      assert_equal(Numo::Bit[0, 1, 1, 0, 0], actual)
    end
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      actual = dtype[1.0 + 2.0i, Float::INFINITY - 2.0i, 4.0 - (Float::INFINITY * 1i), Float::NAN + (Float::NAN * 1i),
                     3.0 + 2.0i].isinf
      assert_kind_of(Numo::Bit, actual)
      assert_equal(Numo::Bit[0, 1, 1, 0, 0], actual)
    end
  end

  def test_isposinf
    [Numo::DFloat, Numo::SFloat, Numo::RObject].each do |dtype|
      actual = dtype[1.0, Float::INFINITY, -Float::INFINITY, 2.0, Float::NAN].isposinf
      assert_kind_of(Numo::Bit, actual)
      assert_equal(Numo::Bit[0, 1, 0, 0, 0], actual)
    end
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      actual = dtype[1.0 + 2.0i, Float::INFINITY - 2.0i, 4.0 - (Float::INFINITY * 1i), Float::NAN + (Float::NAN * 1i),
                     3.0 + 2.0i].isposinf
      assert_kind_of(Numo::Bit, actual)
      assert_equal(Numo::Bit[0, 1, 0, 0, 0], actual)
    end
  end

  def test_isneginf
    [Numo::DFloat, Numo::SFloat, Numo::RObject].each do |dtype|
      actual = dtype[1.0, Float::INFINITY, -Float::INFINITY, 2.0, Float::NAN].isneginf
      assert_kind_of(Numo::Bit, actual)
      assert_equal(Numo::Bit[0, 0, 1, 0, 0], actual)
    end
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      actual = dtype[1.0 + 2.0i, Float::INFINITY - 2.0i, 4.0 - (Float::INFINITY * 1i), Float::NAN + (Float::NAN * 1i),
                     3.0 + 2.0i].isneginf
      assert_kind_of(Numo::Bit, actual)
      assert_equal(Numo::Bit[0, 0, 1, 0, 0], actual)
    end
  end

  def test_isfinite
    [Numo::DFloat, Numo::SFloat, Numo::RObject].each do |dtype|
      actual = dtype[1.0, Float::INFINITY, -Float::INFINITY, 2.0, Float::NAN].isfinite
      assert_kind_of(Numo::Bit, actual)
      assert_equal(Numo::Bit[1, 0, 0, 1, 0], actual)
    end
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      actual = dtype[1.0 + 2.0i, Float::INFINITY - 2.0i, 4.0 - (Float::INFINITY * 1i), Float::NAN + (Float::NAN * 1i),
                     3.0 + 2.0i].isfinite
      assert_kind_of(Numo::Bit, actual)
      assert_equal(Numo::Bit[1, 0, 0, 0, 1], actual)
    end
  end

  def test_bincount
    [*INTEGER_TYPES, *UNSIGNED_INTEGER_TYPES].each do |dtype|
      actual = dtype[0, 1, 1, 3, 2, 1, 7].bincount
      assert_kind_of(Numo::UInt32, actual)
      assert_equal(Numo::UInt32[1, 3, 1, 1, 0, 0, 0, 1], actual)
      x = dtype[0, 1, 1, 3, 2, 1, 7, 23]
      assert_equal(x.max + 1, x.bincount.size)
      w = Numo::DFloat[0.3, 0.5, 0.2, 0.7, 1.0, -0.6]
      x = dtype[0, 1, 1, 2, 2, 2]
      actual = x.bincount(w)
      assert_kind_of(Numo::DFloat, actual)
      assert_equal(Numo::DFloat[0.3, 0.7, 1.1], actual)
      w = Numo::SFloat[0.3, 0.5, 0.2, 0.7, 1.0, -0.6]
      actual = x.bincount(w)
      assert_kind_of(Numo::SFloat, actual)
      assert_equal(Numo::SFloat[0.3, 0.7, 1.1], actual)
    end
  end

  def test_bincount_with_weights_of_an_empty_outer_axis
    (INTEGER_TYPES + UNSIGNED_INTEGER_TYPES).each do |dtype|
      x = dtype[0, 1, 2]

      [Numo::DFloat, Numo::SFloat].each do |wtype|
        actual = x.bincount(wtype.new(0, 3))

        assert_kind_of(wtype, actual)
        assert_equal([0, 3], actual.shape)
        assert_raises(Numo::NArray::ShapeError) { x.bincount(wtype.new(0, 5)) }
      end
    end
  end

  def test_bincount_with_weights_repeats_a_one_row_view_on_either_side
    items = Numo::Int32[[2, 2, 2], [0, 2, 1], [1, 1, 1]]
    one_row_views = [->(a) { a[1..1, true] }, ->(a) { a[1, true][:new, true] }, ->(a) { a[[1], true] }]
    [Numo::SFloat, Numo::DFloat].each do |dtype|
      weights = dtype[[100, 200, 300], [1, 2, 4], [500, 600, 700]]
      one_row_views.each do |one_row|
        assert_equal([[0, 0, 7], [1, 4, 2], [0, 7, 0]], items.bincount(one_row.call(weights)).to_a)
        assert_equal([[100, 300, 200], [1, 4, 2], [500, 700, 600]], one_row.call(items).bincount(weights).to_a)
      end
    end
  end

  def test_bincount_with_weights_repeats_a_one_row_view_over_two_axes
    items = Numo::Int32[[[2, 2, 2], [0, 2, 1]], [[1, 1, 1], [0, 1, 2]]]
    weights = Numo::DFloat[[[100, 200, 300], [400, 500, 600]], [[1, 2, 4], [8, 16, 32]]]

    assert_equal([[[0, 0, 7], [8, 32, 16]], [[0, 7, 0], [8, 16, 32]]],
                 items.bincount(weights[1..1, true, true]).to_a)
    assert_equal([[[0, 600, 0], [400, 500, 600]], [[0, 7, 0], [8, 16, 32]]],
                 items[1..1, true, true].bincount(weights).to_a)
  end

  def test_bincount_rejects_an_item_that_overflows_the_output_length
    assert_raises(RangeError) { Numo::UInt64[(2**64) - 1].bincount }
    assert_raises(RangeError) { Numo::UInt64[(2**64) - 1, (2**62) + 1000].bincount(minlength: 8) }
  end

  def test_bincount_scans_after_converting_its_arguments
    setter = Class.new do
      def initialize(array, value)
        @array = array
        @value = value
      end

      def to_int
        @array[0] = @value
        3
      end

      def to_f
        @array[0] = @value
        1.0
      end
    end

    a = Numo::Int32[0, 1, 2]
    actual = a.bincount(minlength: setter.new(a, 100_000))
    assert_equal(100_001, actual.size)
    assert_equal([1, 1, 1, 3], [actual[100_000], actual[1], actual[2], actual.sum])

    a = Numo::Int32[0, 1, 2]
    actual = a.bincount([setter.new(a, 100_000), 2.0, 3.0])
    assert_equal(100_001, actual.size)
    assert_equal([1.0, 2.0, 3.0], [actual[100_000], actual[1], actual[2]])

    a = Numo::Int32[0, 1, 2]
    assert_raises(ArgumentError) { a.bincount(minlength: setter.new(a, -1)) }
  end

  def test_2d_narray # rubocop:disable Metrics/AbcSize, Metrics/MethodLength, Metrics/PerceivedComplexity, Minitest/MultipleAssertions
    TYPES.each do |dtype|
      [[proc { |tp, src| tp[*src] }, ''],
       [proc { |tp, src| tp[*src][true, true] }, '[true,true]'],
       [proc { |tp, src| tp[*src][0..-1, 0..-1] }, '[0..-1,0..-1]']].each do |init, _ref|
        src = [[1, 2, 3], [5, 7, 11]]
        a = init.call(dtype, src)

        assert_kind_of(dtype, a)
        assert_equal(6, a.size)
        assert_equal(2, a.ndim)
        assert_equal([2, 3], a.shape)
        refute_predicate(a, :inplace?)
        assert_predicate(a, :row_major?)
        refute_predicate(a, :column_major?)
        assert_predicate(a, :host_order?)
        refute_predicate(a, :byte_swapped?)
        assert_equal(dtype.asarray(src), a)
        assert_equal(src, a.to_a)
        assert_kind_of(Array, a.to_a)

        assert_equal(Numo::Bit[[1, 0, 1], [0, 1, 0]], a.eq([[1, 1, 3], [3, 7, 7]]))
        assert_equal(Numo::Bit[[0, 1, 0], [1, 0, 1]], a.ne([[1, 1, 3], [3, 7, 7]]))
        assert_equal(11, a[5])
        assert_equal(11, a[-1])
        assert_equal(src[1][0], a[1, 0])
        assert_equal(src[1][1], a[1, 1])
        assert_equal(src[1][2], a[1, 2])
        assert_equal(dtype[5, 7], a[3..4])
        assert_equal(dtype[2, 3], a[0, 1..2])

        assert_equal(dtype[2, 11], a.at([0, 1], [1, 2]))
        assert_equal(dtype[2, 11], a.view.at([0, 1], [1, 2]))
        assert_equal(dtype[1, 11], a.at([0, 1], (0..2) % 2))
        assert_equal(dtype[1, 11], a.view.at([0, 1], (0..2) % 2))
        assert_equal(dtype[1, 11], a.at((0..1) % 1, [0, 2]))
        assert_equal(dtype[1, 11], a.view.at((0..1) % 1, [0, 2]))
        assert_equal(dtype[2, 11], a.at(Numo::Int32.cast([0, 1]), Numo::Int32.cast([1, 2])))
        assert_equal(dtype[2, 11], a.view.at(Numo::Int32.cast([0, 1]), Numo::Int32.cast([1, 2])))
        assert_equal(dtype[1, 11], a[[0, 1], [0, 2]].at([0, 1], [0, 1]))
        assert_equal(dtype[1, 11], a[[0, 1], (0..2) % 2].at([0, 1], [0, 1]))
        assert_equal(dtype[1, 11], a[(0..1) % 1, [0, 2]].at([0, 1], [0, 1]))
        assert_equal(dtype[1, 11], a[(0..1) % 1, (0..2) % 2].at([0, 1], [0, 1]))

        assert_equal(dtype.asarray(src[0]), a[0, :*])
        assert_equal(dtype.asarray(src[1]), a[1, :*])
        assert_equal(dtype[src[0][1], src[1][1]], a[:*, 1])
        assert_equal(dtype[[3, 1, 2], [11, 5, 7]], a[true, [2, 0, 1]])
        assert_equal(dtype[[1, 2], [3, 5], [7, 11]], a.reshape(3, 2))
        assert_equal(dtype[[1, 2], [3, 5], [7, 11]], a.reshape(3, nil))
        assert_equal(dtype[[1, 2], [3, 5], [7, 11]], a.reshape(nil, 2))
        assert_equal(dtype[[1, 5], [2, 7], [3, 11]], a.transpose)
        assert_equal(dtype[[1, 5], [2, 7], [3, 11]], a.transpose(1, 0))
        assert_equal(dtype[[11, 7, 5], [3, 2, 1]], a.reverse)
        assert_equal(dtype[[11, 7, 5], [3, 2, 1]], a.reverse(0, 1))
        assert_equal(dtype[[11, 7, 5], [3, 2, 1]], a.reverse(1, 0))
        assert_equal(dtype[[5, 7, 11], [1, 2, 3]], a.reverse(0))
        assert_equal(dtype[[3, 2, 1], [11, 7, 5]], a.reverse(1))

        assert_equal(29, a.sum)
        a_sum_axis0 = a.sum(axis: 0)
        a_sum_axis1 = a.sum(axis: 1)
        if INTEGER_TYPES.include?(dtype)
          assert_equal(Numo::Int64[6, 9, 14], a_sum_axis0)
          assert_kind_of(Numo::Int64, a_sum_axis0)
          assert_equal(Numo::Int64[6, 23], a_sum_axis1)
          assert_kind_of(Numo::Int64, a_sum_axis1)
        elsif UNSIGNED_INTEGER_TYPES.include?(dtype)
          assert_equal(Numo::UInt64[6, 9, 14], a_sum_axis0)
          assert_kind_of(Numo::UInt64, a_sum_axis0)
          assert_equal(Numo::UInt64[6, 23], a_sum_axis1)
          assert_kind_of(Numo::UInt64, a_sum_axis1)
        else
          assert_equal(dtype[6, 9, 14], a_sum_axis0)
          assert_kind_of(dtype, a_sum_axis0)
          assert_equal(dtype[6, 23], a_sum_axis1)
          assert_kind_of(dtype, a_sum_axis1)
        end

        assert_equal(2310, a.prod)
        a_prod_axis0 = a.prod(axis: 0)
        a_prod_axis1 = a.prod(axis: 1)
        if INTEGER_TYPES.include?(dtype)
          assert_equal(Numo::Int64[5, 14, 33], a_prod_axis0)
          assert_kind_of(Numo::Int64, a_prod_axis0)
          assert_equal(Numo::Int64[6, 385], a_prod_axis1)
          assert_kind_of(Numo::Int64, a_prod_axis1)
        elsif UNSIGNED_INTEGER_TYPES.include?(dtype)
          assert_equal(Numo::UInt64[5, 14, 33], a_prod_axis0)
          assert_kind_of(Numo::UInt64, a_prod_axis0)
          assert_equal(Numo::UInt64[6, 385], a_prod_axis1)
          assert_kind_of(Numo::UInt64, a_prod_axis1)
        else
          assert_equal(dtype[5, 14, 33], a_prod_axis0)
          assert_kind_of(dtype, a_prod_axis0)
          assert_equal(dtype[6, 385], a_prod_axis1)
          assert_kind_of(dtype, a_prod_axis1)
        end

        assert_in_delta(4.833333, a.mean, 1e-6)
        if FLOAT_TYPES.include?(dtype)
          assert_equal(dtype[3, 4.5, 7], a.mean(0))
          assert_equal(dtype[2, 23.0 / 3], a.mean(1))
        else
          assert_equal(Numo::DFloat[3, 4.5, 7], a.mean(0))
          assert_equal(Numo::DFloat[2, 23.0 / 3], a.mean(1))
        end

        assert_equal(dtype[[1, 3, 6], [11, 18, 29]], a.cumsum)
        assert_equal(dtype[[1, 2, 3], [6, 9, 14]], a.cumsum(0))
        assert_equal(dtype[[1, 3, 6], [5, 12, 23]], a.cumsum(1))
        sub_a = a[true, 0...2]
        assert_equal(dtype[[1, 2], [10, 70]], sub_a.cumprod)
        assert_equal(dtype[[1, 2], [5, 14]], sub_a.cumprod(0))
        assert_equal(dtype[[1, 2], [5, 35]], sub_a.cumprod(1))
        assert_equal(79, sub_a.mulsum(sub_a))
        assert_equal(dtype[26, 53], sub_a.mulsum(sub_a, 0))
        assert_equal(dtype[5, 74], sub_a.mulsum(sub_a, 1))
        b = dtype[[3, 1, 2], [2, 1, 0]]
        assert_equal(28, a.mulsum(b))
        assert_equal(dtype[13, 9, 6], a.mulsum(b, 0))
        assert_equal(dtype[11, 17], a.mulsum(b, 1))

        assert_predicate(a, :contiguous?)
        assert_predicate(a.reshape(3, 2), :contiguous?)
        refute_predicate(a[true, 1..2], :contiguous?)
        refute_predicate(a.transpose, :contiguous?)
        refute_predicate(a, :fortran_contiguous?)
        assert_predicate(a.transpose, :fortran_contiguous?)
        refute_predicate(a.transpose.transpose, :fortran_contiguous?)
        refute_predicate(a.reshape(3, 2), :fortran_contiguous?)
        assert_predicate(a.reshape(3, 2).transpose, :fortran_contiguous?)
        refute_predicate(a[true, 1..2], :fortran_contiguous?)
        refute_predicate(a[true, 1..2].transpose, :fortran_contiguous?)

        if [Numo::DComplex, Numo::SComplex].include?(dtype)
          assert_equal(Numo::SFloat.asarray(src), a.real)
          assert_equal(Numo::SFloat[[0, 0, 0], [0, 0, 0]], a.imag)
          assert_equal(Numo::SFloat.asarray(src), a.conj)
          assert_equal(Numo::SFloat[[0, 0, 0], [0, 0, 0]], a.angle)
        else
          assert_equal(dtype[[2, 2, 3], [5, 7, 7]], a.clip(2, 7))
          assert_equal(1, a.min)
          assert_equal(dtype[1, 5], a.min(axis: 1))
          assert_equal(dtype[1, 2, 3], a.min(axis: 0))
          assert_equal(11, a.max)
          assert_equal(dtype[3, 11], a.max(axis: 1))
          assert_equal(dtype[5, 7, 11], a.max(axis: 0))
          assert_equal(10, a.ptp)
          assert_equal(dtype[2, 6], a.ptp(axis: 1))
          assert_equal(dtype[4, 5, 8], a.ptp(axis: 0))
          assert_equal(0, a.min_index)
          assert_equal(dtype[0, 3], a.min_index(axis: 1))
          assert_equal(dtype[0, 1, 2], a.min_index(axis: 0))
          assert_equal(5, a.max_index)
          assert_equal(dtype[2, 5], a.max_index(axis: 1))
          assert_equal(dtype[3, 4, 5], a.max_index(axis: 0))
          assert_equal(0, a.argmin)
          assert_equal(Numo::Int32[0, 0], a.argmin(axis: 1))
          assert_equal(Numo::Int32[0, 0, 0], a.argmin(axis: 0))
          assert_equal(5, a.argmax)
          assert_equal(Numo::Int32[2, 2], a.argmax(axis: 1))
          assert_equal(Numo::Int32[1, 1, 1], a.argmax(axis: 0))
          assert_equal([1, 11], a.minmax)
          assert_equal(dtype[[1, 5], [3, 11]], a.minmax(axis: 1))
          assert_equal(dtype[[1, 2, 3], [5, 7, 11]], a.minmax(axis: 0))
          assert_equal(Numo::Bit[[0, 0, 1], [1, 1, 1]], a >= 3)
          assert_equal(Numo::Bit[[0, 0, 0], [1, 1, 1]], a > 3)
          assert_equal(Numo::Bit[[1, 1, 1], [0, 0, 0]], a <= 3)
          assert_equal(Numo::Bit[[1, 1, 0], [0, 0, 0]], a < 3)
          assert_equal(Numo::Bit[[0, 0, 1], [0, 0, 0]], a.eq(3))
          assert_equal(Numo::Bit[[1, 1, 0], [1, 1, 1]], a.ne(3))
          assert_equal(dtype[1, 2, 5, 7, 11], a[a.ne(3)])
          assert_equal(dtype[[1, 2, 3]], a[a[true, 2] < 5, true])
          assert_equal(dtype[[2, 3], [7, 11]], a[true, a[1, true] > 5])
          assert_equal(dtype[[1, 3], [5, 11]], a[:*, (a[0, :*] % 2).eq(1)])
          if dtype != Numo::RObject
            assert_equal(Numo::SFloat.asarray(src), a.sort)
            assert_equal(Numo::SFloat[[0, 1, 2], [3, 4, 5]], a.sort_index)
          end
        end
        assert_equal(dtype[[12, 12, 12], [12, 12, 12]], a.dup.fill(12))
        if [Numo::DComplex, Numo::SComplex].include?(dtype)
          formatted_a = a.format
          assert_kind_of(Numo::RObject, formatted_a)
          assert_equal(Numo::RObject[['1+0i', '2+0i', '3+0i'],
                                     ['5+0i', '7+0i', '11+0i']], formatted_a)
          formatted_a = a.format_to_a
          assert_kind_of(Array, formatted_a)
          assert_equal([['1+0i', '2+0i', '3+0i'], ['5+0i', '7+0i', '11+0i']], formatted_a)
          assert_match(/#{a.class}(\(view\))?#shape=\[2,3\]\n\[\[1\+0i, 2\+0i, 3\+0i\], \n \[5\+0i, 7\+0i, 11\+0i\]\]/,
                       a.inspect)
        else
          formatted_a = a.format('%.1f')
          assert_kind_of(Numo::RObject, formatted_a)
          assert_equal(Numo::RObject[['1.0', '2.0', '3.0'], ['5.0', '7.0', '11.0']], formatted_a)
          formatted_a = a.format_to_a('%.1f')
          assert_kind_of(Array, formatted_a)
          assert_equal([['1.0', '2.0', '3.0'], ['5.0', '7.0', '11.0']], formatted_a)
          assert_match(/#{a.class}(\(view\))?#shape=\[2,3\]\n\[\[1, 2, 3\], \n \[5, 7, 11\]\]/, a.inspect)
        end
        assert_equal(dtype[[2, 3, 4], [6, 8, 12]], a + 1)
        assert_equal(dtype[[2, 4, 6], [6, 9, 14]], a + [1, 2, 3])
        assert_equal(dtype[[0, 1, 2], [4, 6, 10]], a - 1)
        assert_equal(dtype[[0, 0, 0], [4, 5, 8]], a - [1, 2, 3])
        assert_equal(dtype[[3, 6, 9], [15, 21, 33]], a * 3)
        assert_equal(dtype[[1, 4, 9], [5, 14, 33]], a * [1, 2, 3])
        assert_equal(dtype[[2, 4, 6], [10, 14, 22]], a / 0.5)
        unless FLOAT_TYPES.include?(dtype)
          assert_raises(ZeroDivisionError) { a / 0 }
          assert_raises(ZeroDivisionError) { a / [0] }
          assert_raises(ZeroDivisionError) { a / dtype[[1, 1, 1], [1, 1, 0]] }
        end
        unless [Numo::DComplex, Numo::SComplex].include?(dtype)
          assert_equal(dtype[[1, 2, 0], [2, 1, 2]], a % 3)
          assert_equal(dtype[[1, 0, 3], [2, 1, 1]], a % [3, 2, 5]) # rubocop:disable Style/FormatString
        end
        unless FLOAT_TYPES.include?(dtype)
          assert_raises(ZeroDivisionError) { a % 0 }
          assert_raises(ZeroDivisionError) { a % [0] } # rubocop:disable Style/FormatString
          assert_raises(ZeroDivisionError) { a % dtype[[1, 1, 1], [1, 1, 0]] }
        end
        assert_equal(dtype[[-1, -2, -3], [-5, -7, -11]], -a)
        assert_equal(dtype[[1, 4, 9], [25, 49, 121]], a**2)
        assert_equal(dtype[[1, 4, 9], [25, 49, 121]], a.square)
      end
    end
  end

  def test_pow_with_a_negative_integer_exponent_raises
    (INTEGER_TYPES + UNSIGNED_INTEGER_TYPES).each do |dtype|
      a = dtype[1, 2, 3, 4]

      assert_equal(dtype[1, 1, 1, 1], a**0)
      assert_raises(Numo::NArray::ValueError) { a**-1 }
      assert_raises(Numo::NArray::ValueError) { a**-2 }
      assert_raises(Numo::NArray::ValueError) { a**Numo::Int32[2, -1, 2, 2] }
    end
  end

  def test_pow_with_a_negative_float_exponent_returns_dfloat
    (INTEGER_TYPES + UNSIGNED_INTEGER_TYPES).each do |dtype|
      b = dtype[1, 2, 3, 4]**-0.5

      assert_kind_of(Numo::DFloat, b)
      assert_equal(Numo::DFloat[1, 2, 3, 4]**-0.5, b)
    end
  end

  def test_robject_pow_hands_an_integer_exponent_to_each_element_as_an_integer
    a = Numo::RObject[2, 3]

    assert_equal([8, 27], (a**3).to_a)
    assert_equal([256, 6561], (a**8).to_a)
    assert_equal([1024, 59_049], (a**10).to_a)
    assert_equal([1, 1], (a**0).to_a)
    assert_equal([2**64, 3**64], (a**64).to_a)
    assert_equal([Rational(1, 4), Rational(1, 9)], (a**-2).to_a)
    assert_equal([8, 81], (a**Numo::Int32[3, 4]).to_a)
    assert_equal([8, 27], (a**Numo::Int32.cast(3)).to_a)
    assert_equal([1], (Numo::RObject[1]**(2**31)).to_a)
    assert_equal([4, 8], (2**a).to_a)

    [a**3, a**-2, a**Numo::Int32[3, 4]].each { |b| assert_kind_of(Numo::RObject, b) }
    assert_equal([Integer, Integer], (a**3).to_a.map(&:class))
    assert_equal([Rational, Rational], (a**-2).to_a.map(&:class))
    assert_equal([Integer, Integer], (a**Numo::Int32[3, 4]).to_a.map(&:class))
  end

  def test_eye
    TYPES.each do |dtype|
      assert_equal(dtype[[1, 0, 0], [0, 1, 0], [0, 0, 1]], dtype.new(3, 3).eye)
      assert_equal(dtype[[1, 0], [0, 1], [0, 0]], dtype.new(3, 2).eye)
      assert_equal(dtype[[1, 0, 0], [0, 1, 0]], dtype.new(2, 3).eye)
      assert_equal(dtype[[2, 0, 0], [0, 2, 0], [0, 0, 2]], dtype.new(3, 3).eye(2))
      assert_equal(dtype[[0, 1, 0], [0, 0, 1], [0, 0, 0]], dtype.new(3, 3).eye(1, 1))
      assert_equal(dtype[[0, 0, 1], [0, 0, 0], [0, 0, 0]], dtype.new(3, 3).eye(1, 2))
      assert_equal(dtype[[0, 0, 0], [1, 0, 0], [0, 1, 0]], dtype.new(3, 3).eye(1, -1))
      assert_equal(dtype[[0, 0, 0], [0, 0, 0], [1, 0, 0]], dtype.new(3, 3).eye(1, -2))
    end
  end

  def test_eye_on_an_array_with_an_empty_axis
    shapes = [[0, 2, 2], [2, 0, 3, 3]]
    TYPES.each do |dtype|
      shapes.each do |shape|
        a = dtype.new(*shape)

        assert_same(a, a.eye)
        assert_equal(shape, a.shape)
      end

      a = dtype.new(2, 3, 3).seq
      b = a.copy
      a[1...1, true, true].eye
      a[[], true, true].eye
      a[true, [], true].eye
      a[0, [], true].eye

      assert_equal(b, a)
      err = assert_raises(RuntimeError) { dtype.new(0, 2, 2).freeze.eye }
      assert_match(/frozen/, err.message)
    end
  end

  def test_3d_narray # rubocop:disable Metrics/AbcSize, Minitest/MultipleAssertions
    TYPES.each do |dtype|
      a = dtype[[[1, 2], [3, 4]], [[5, 6], [7, 8]]]

      assert_equal(4, a[0, 1, 1])
      assert_equal(a, a[:rest])
      assert_equal(dtype[[1, 2], [3, 4]], a[0, :rest])
      assert_equal(dtype[[1, 2], [3, 4]], a[0, false])
      assert_equal(dtype[3, 4], a[0, 1, :rest])
      assert_equal(dtype[3, 4], a[0, 1, false])
      assert_equal(dtype[[1, 3], [5, 7]], a[:rest, 0])
      assert_equal(dtype[2, 6], a[:rest, 0, 1])
      assert_equal(dtype[5, 7], a[1, :rest, 0])
      assert_equal(7, a[1, 1, :rest, 0])
      assert_raises(IndexError) { a[1, 1, 1, 1, :rest] }
      assert_raises(IndexError) { a[1, 1, 1, :rest, 1] }
      assert_raises(IndexError) { a[:rest, 1, :rest, 0] }

      assert_equal(dtype[3, 6], a.at([0, 1], [1, 0], [0, 1]))
      assert_equal(dtype[3, 6], a.view.at([0, 1], [1, 0], [0, 1]))

      assert_equal(dtype[[[1, 5], [3, 7]], [[2, 6], [4, 8]]], a.transpose)
      assert_equal(dtype[[[1, 5], [3, 7]], [[2, 6], [4, 8]]], a.transpose(2, 1, 0))
      assert_equal(dtype[[[1, 3], [2, 4]], [[5, 7], [6, 8]]], a.transpose(0, 2, 1))

      assert_equal(dtype[[[8, 7], [6, 5]], [[4, 3], [2, 1]]], a.reverse)
      assert_equal(dtype[[[8, 7], [6, 5]], [[4, 3], [2, 1]]], a.reverse(0, 1, 2))
      assert_equal(dtype[[[8, 7], [6, 5]], [[4, 3], [2, 1]]], a.reverse(-3, -2, -1))
      assert_equal(dtype[[[8, 7], [6, 5]], [[4, 3], [2, 1]]], a.reverse(0..2))
      assert_equal(dtype[[[8, 7], [6, 5]], [[4, 3], [2, 1]]], a.reverse(-3..-1))
      assert_equal(dtype[[[8, 7], [6, 5]], [[4, 3], [2, 1]]], a.reverse(0...3))
      assert_equal(dtype[[[5, 6], [7, 8]], [[1, 2], [3, 4]]], a.reverse(0))
      assert_equal(dtype[[[3, 4], [1, 2]], [[7, 8], [5, 6]]], a.reverse(1))
      assert_equal(dtype[[[2, 1], [4, 3]], [[6, 5], [8, 7]]], a.reverse(2))
      assert_equal(dtype[[[7, 8], [5, 6]], [[3, 4], [1, 2]]], a.reverse(0, 1))
      assert_equal(dtype[[[7, 8], [5, 6]], [[3, 4], [1, 2]]], a.reverse(0..1))
      assert_equal(dtype[[[7, 8], [5, 6]], [[3, 4], [1, 2]]], a.reverse(0...2))
      assert_equal(dtype[[[6, 5], [8, 7]], [[2, 1], [4, 3]]], a.reverse(0, 2))
      assert_equal(dtype[[[6, 5], [8, 7]], [[2, 1], [4, 3]]], a.reverse((0..2) % 2))
      assert_equal(dtype[[[6, 5], [8, 7]], [[2, 1], [4, 3]]], a.reverse((0..2).step(2)))

      assert_predicate(a, :contiguous?)
      refute_predicate(a.transpose, :contiguous?)
      refute_predicate(a, :fortran_contiguous?)
      assert_predicate(a.transpose, :fortran_contiguous?)
      refute_predicate(a.transpose.transpose, :fortran_contiguous?)
      refute_predicate(a.transpose(0, 2, 1), :fortran_contiguous?)
      refute_predicate(a.reshape(2, 4), :fortran_contiguous?)
      assert_predicate(a.reshape(2, 4).transpose, :fortran_contiguous?)
    end
  end

  def test_simd # rubocop:disable Metrics/AbcSize, Metrics/MethodLength, Minitest/MultipleAssertions
    TYPES.each do |dtype|
      # test 'no simd add' do
      a = dtype[4..6]
      b = dtype[1..3]
      assert_equal(dtype[5, 7, 9], a + b)
      assert_equal(dtype[5, 7, 9], a.inplace + b)
      # test 'no simd sub' do
      a = dtype[4..6]
      b = dtype[1..3]
      assert_equal(dtype[3, 3, 3], a - b)
      assert_equal(dtype[3, 3, 3], a.inplace - b)
      # test 'no simd mul' do
      a = dtype[4..6]
      b = dtype[1..3]
      assert_equal(dtype[4, 10, 18], a * b)
      assert_equal(dtype[4, 10, 18], a.inplace * b)
      # test 'no simd div' do
      a = dtype[4..6]
      b = dtype[1..3]
      assert_equal(dtype[4, 2.5, 2], a / b)
      assert_equal(dtype[4, 2.5, 2], a.inplace / b)
      if dtype != Numo::RObject
        # test 'no simd sqrt' do
        a = dtype[4, 9, 16]
        assert_equal(Numo::SFloat[2, 3, 4], Numo::NMath.sqrt(a))
        assert_equal(Numo::SFloat[2, 3, 4], Numo::NMath.sqrt(a.inplace))
      end
      # test 'no simd mulsum' do
      a = dtype[4..6]
      b = dtype[1..3]
      assert_equal(32, a.mulsum(b))
      assert_equal(32, a.inplace.mulsum(b))

      # test 'simd add' do
      a = dtype[11..19]
      b = dtype.ones(9)
      assert_equal(dtype[12, 13, 14, 15, 16, 17, 18, 19, 20], a + b)
      assert_equal(dtype[12, 13, 14, 15, 16, 17, 18, 19, 20], a.inplace + b)
      # test 'simd sub' do
      a = dtype[11..19]
      b = dtype.ones(9)
      assert_equal(dtype[10, 11, 12, 13, 14, 15, 16, 17, 18], a - b)
      assert_equal(dtype[10, 11, 12, 13, 14, 15, 16, 17, 18], a.inplace - b)
      # test 'simd mul' do
      a = dtype[11..19]
      b = dtype.ones(9) * 2
      assert_equal(dtype[22, 24, 26, 28, 30, 32, 34, 36, 38], a * b)
      assert_equal(dtype[22, 24, 26, 28, 30, 32, 34, 36, 38], a.inplace * b)
      # test 'simd div' do
      a = dtype[11..19]
      b = dtype.ones(9) * 2
      assert_equal(dtype[5.5, 6, 6.5, 7, 7.5, 8, 8.5, 9, 9.5], a / b)
      assert_equal(dtype[5.5, 6, 6.5, 7, 7.5, 8, 8.5, 9, 9.5], a.inplace / b)
      if dtype != Numo::RObject
        # test 'simd sqrt' do
        a = dtype[4, 9, 16, 25, 36, 49, 64, 81, 100]
        assert_equal(Numo::SFloat[2, 3, 4, 5, 6, 7, 8, 9, 10], Numo::NMath.sqrt(a))
        assert_equal(Numo::SFloat[2, 3, 4, 5, 6, 7, 8, 9, 10], Numo::NMath.sqrt(a.inplace))
      end
      # test 'simd mulsum' do
      a = dtype[1..18].reshape(2, 9)
      b = dtype.ones(9)
      assert_equal(dtype[45, 126], a.mulsum(b, axis: 1))
      assert_equal(dtype[45, 126], a.inplace.mulsum(b, axis: 1))

      # test 'simd broadcast scalar add' do
      a = dtype[1..9]
      assert_equal(dtype[2, 3, 4, 5, 6, 7, 8, 9, 10], a + 1)
      assert_equal(dtype[2, 3, 4, 5, 6, 7, 8, 9, 10], a.inplace + 1)

      # test 'simd broadcast not scalar add' do
      a = dtype[10..19].reshape(2, 5)
      b = dtype[10..14]
      assert_equal(dtype[[20, 22, 24, 26, 28], [25, 27, 29, 31, 33]], a + b)
      assert_equal(dtype[[20, 22, 24, 26, 28], [25, 27, 29, 31, 33]], a.inplace + b)

      # test 'simd view add' do
      a = dtype[10..19][1..9]
      b = dtype[10..19][1..9]
      assert_equal(dtype[22, 24, 26, 28, 30, 32, 34, 36, 38], a + b)
      assert_equal(dtype[22, 24, 26, 28, 30, 32, 34, 36, 38], a.inplace + b)

      next unless dtype != Numo::RObject

      # test 'simd view sqrt' do
      a = dtype[1, 4, 9, 16, 25, 36, 49, 64, 81, 100]
      assert_equal(Numo::SFloat[2, 3, 4, 5, 6, 7, 8, 9, 10], Numo::NMath.sqrt(a[1..9]))
      assert_equal(Numo::SFloat[2, 3, 4, 5, 6, 7, 8, 9, 10], Numo::NMath.sqrt(a[1..9].inplace))
    end
  end

  def test_advanced_indexing # rubocop:disable Metrics/AbcSize, Minitest/MultipleAssertions
    TYPES.each do |dtype|
      # test "#{dtype},advanced indexing" do
      a = dtype[[1, 2, 3], [4, 5, 6]]
      assert_equal(dtype[[1, 2], [4, 5]], a[[0, 1], [0, 1]].dup)
      assert_equal(12, a[[0, 1], [0, 1]].sum)
      assert_equal(dtype[1, 5], a[[0, 1], [0, 1]].diagonal)

      diag = a.dup[[0, 1], [0, 1]].diagonal
      diag.inplace - 1
      assert_equal(dtype[0, 4], diag)
      assert_equal(dtype[1, 5], a.at([0, 1], [0, 1]).dup)

      at = a.dup
      at.at([0, 1], [0, 1]).inplace - 1
      assert_equal(dtype[[0, 2, 3], [4, 4, 6]], at)

      next unless dtype != Numo::RObject

      # sub_test_case "#{dtype}.from_binary" do
      # test 'frozen string' do
      shape = [2, 5]
      a = dtype.new(*shape).rand(0, 10)
      original_data = a.to_binary
      data = original_data.dup.freeze
      restored_a = dtype.from_binary(data, shape)
      assert_equal(a, restored_a)

      restored_a[0, 0] += 1
      refute_equal(restored_a, a)
      assert_equal(original_data, data)

      # test 'not frozen string' do
      shape = [2, 5]
      a = dtype.new(*shape).rand(0, 10)
      original_data = a.to_binary
      data = original_data.dup
      restored_a = dtype.from_binary(data, shape)
      assert_equal(a, restored_a)

      restored_a[0, 0] += 1
      refute_equal(restored_a, a)
      assert_equal(original_data, data)

      # sub_test_case "#{dtype}#store_binary" do
      # test 'frozen string' do
      shape = [2, 5]
      a = dtype.new(*shape).rand(0, 10)
      original_data = a.to_binary
      data = original_data.dup.freeze
      restored_a = dtype.new(*shape)
      restored_a.store_binary(data)
      assert_equal(a, restored_a)

      restored_a[0, 0] += 1
      refute_equal(restored_a, a)
      assert_equal(original_data, data)

      # test 'not frozen string' do
      shape = [2, 5]
      a = dtype.new(*shape).rand(0, 10)
      original_data = a.to_binary
      data = original_data.dup
      restored_a = dtype.new(*shape)
      restored_a.store_binary(data)
      assert_equal(a, restored_a)

      restored_a[0, 0] += 1
      refute_equal(restored_a, a)
      assert_equal(original_data, data)
    end
  end

  def test_cast_any_object_that_responds_to_to_ary
    obj = Struct.new(:to_a).new([1, 2, 3]) # rubocop:disable Lint/StructNewOverride
    assert_equal(Numo::Int32[1, 2, 3], Numo::NArray.cast(obj))
  end

  def test_zero_dimensional_binary_string
    assert_equal(0x17, Numo::UInt8.from_binary("\x17", []))
  end

  def test_robject_sum
    assert_equal(6, Numo::RObject.cast([1.0, 2.0, 3.0]).sum)
  end

  def test_robject_format_long_element
    ['A' * 47, 'A' * 48, 'A' * 4096].each do |src|
      a = Numo::RObject[src]

      formatted = a.format
      assert_kind_of(Numo::RObject, formatted)
      assert_equal(src, formatted[0])

      formatted = a.format_to_a
      assert_kind_of(Array, formatted)
      assert_equal([src], formatted)
    end
  end

  def test_store_array_grown_by_conversion
    grower = Class.new do
      def initialize(ary) = @ary = ary

      def to_int
        200.times { @ary << 0 }
        1
      end
    end
    ary = Array.new(8) { |i| i + 100 }
    ary[0] = grower.new(ary)

    assert_equal([1, 101, 102, 103, 104, 105, 106, 107], Numo::Int32.cast(ary).to_a)
  end

  def test_store_array_emptied_by_conversion
    emptier = Class.new do
      def initialize(ary) = @ary = ary

      def to_f
        @ary.replace([])
        9.0
      end
    end
    ary = Array.new(8) { |i| i + 100.0 }
    ary[0] = emptier.new(ary)

    assert_equal([9.0, 0, 0, 0, 0, 0, 0, 0], Numo::DFloat.ones(8).store(ary).to_a)
  end

  def test_store_array_shifted_by_conversion
    shifter = Class.new do
      def initialize(ary) = @ary = ary

      def to_int
        4.times { @ary.shift }
        1
      end
    end
    ary = Array.new(8) { |i| i + 100 }
    ary[0] = shifter.new(ary)

    assert_equal([1, 105, 106, 107, 0, 0, 0, 0], Numo::Int64.ones(8).store(ary).to_a)

    ary = Array.new(8) { |i| i + 100 }
    ary[0] = shifter.new(ary)
    a = Numo::Int64.zeros(16)
    a[[0, 2, 4, 6, 8, 10, 12, 14]] = ary

    assert_equal([1, 0, 105, 0, 106, 0, 107, 0, 0, 0, 0, 0, 0, 0, 0, 0], a.to_a)
  end

  def test_store_array_fills_every_slot_after_a_range
    assert_equal([9.0, 0.0, 1.0, 5.0], Numo::DFloat.cast([9, (0...2), 5]).to_a)
    assert_equal([0, 1, 2, 5], Numo::Int64.cast([(0...3), 5]).to_a)
    assert_equal([1.0, 2.0, 5.0, 7.0], Numo::DFloat.cast([1.step(2, 1), 5, 7]).to_a)
    assert_equal([0.0, 1.0, 5.0, 0.0], Numo::DFloat.ones(4).store([(0...2), 5]).to_a)
    assert_equal([1.0, 4.0, 0.0, 0.0], Numo::DFloat.ones(4).store([1, [2, 3], 4]).to_a)
  end

  def test_dfloat_cast_robject
    assert_equal(Numo::DFloat[1, Float::NAN, 3].format_to_a,
                 Numo::DFloat.cast(Numo::RObject[1, nil, 3]).format_to_a)
  end

  def test_sort
    rng = Random.new(42)
    arr = Array.new(100) { rng.rand(-1.0...1.0) }
    [Numo::DFloat, Numo::SFloat].each do |dtype|
      a = dtype.asarray(arr)
      sorted = a.sort
      assert_equal(a.to_a.sort, sorted.to_a)
    end

    arr = Array.new(100) { rng.rand(-100...100) }
    INTEGER_TYPES.each do |dtype|
      a = dtype.asarray(arr)
      sorted = a.sort
      assert_equal(a.to_a.sort, sorted.to_a)
    end

    arr = Array.new(100) { rng.rand(0...100) }
    UNSIGNED_INTEGER_TYPES.each do |dtype|
      a = dtype.asarray(arr)
      sorted = a.sort
      assert_equal(a.to_a.sort, sorted.to_a)
    end
  end

  def test_sort_index
    rng = Random.new(42)
    arr = Array.new(100) { rng.rand(-1.0...1.0) }
    [Numo::DFloat, Numo::SFloat].each do |dtype|
      a = dtype.asarray(arr)
      idx = a.sort_index
      assert_equal(a.to_a.sort, a[idx].to_a)
    end

    arr = Array.new(100) { rng.rand(-100...100) }
    INTEGER_TYPES.each do |dtype|
      a = dtype.asarray(arr)
      idx = a.sort_index
      assert_equal(a.to_a.sort, a[idx].to_a)
    end

    arr = Array.new(100) { rng.rand(0...100) }
    UNSIGNED_INTEGER_TYPES.each do |dtype|
      a = dtype.asarray(arr)
      idx = a.sort_index
      assert_equal(a.to_a.sort, a[idx].to_a)
    end
  end

  def test_sort_places_nan_last
    nan = Float::NAN
    rng = Random.new(42)
    lengths = [5, 8, 50]
    [Numo::DFloat, Numo::SFloat].each do |dtype|
      lengths.each do |len|
        20.times do
          numbers = Array.new(len - 2) { rng.rand(-100..100) }
          a = dtype[*(numbers + [nan, nan]).shuffle(random: rng)]

          assert_nan_last(numbers.sort, a.sort)
          assert_nan_last(numbers.sort, a.sort(nan: true))
          [a.sort_index, a.sort_index(nan: true)].each do |idx|
            assert_nan_last(numbers.sort, a[idx])
            assert_equal((0...len).to_a, idx.to_a.sort)
          end
        end
      end

      a = dtype[[3, nan, 1], [nan, 2, nan]]
      sorted = a.sort(axis: 1, nan: true)
      assert_nan_last([1, 3], sorted[0, true])
      assert_nan_last([2], sorted[1, true])
      idx = a.sort_index(axis: 1, nan: true)
      assert_equal([2, 0, 1], idx[0, true].to_a)
      assert_equal(4, idx[1, 0])
      assert_equal([3, 5], idx[1, 1..].to_a.sort)

      sorted = dtype[[nan, 6], [3, nan], [1, 5]].sort(axis: 0, nan: true)
      assert_nan_last([1, 3], sorted[true, 0])
      assert_nan_last([5, 6], sorted[true, 1])
    end
  end

  def assert_nan_last(numbers, actual)
    assert_equal(numbers, actual[0...numbers.size].to_a)
    assert_predicate(actual[numbers.size..].isnan, :all?)
  end
  private :assert_nan_last

  def test_median
    rng = Random.new(42)
    arr = Array.new(101) { rng.rand(-1.0..1.0) }
    [Numo::DFloat, Numo::SFloat].each do |dtype|
      a = dtype.asarray(arr)
      assert_in_delta(a.to_a.sort[50], a.median, 1e-6)
    end

    arr = Array.new(101) { rng.rand(-100..100) }
    INTEGER_TYPES.each do |dtype|
      a = dtype.asarray(arr)
      assert_equal(a.to_a.sort[50], a.median)
    end

    arr = Array.new(101) { rng.rand(0..100) }
    UNSIGNED_INTEGER_TYPES.each do |dtype|
      a = dtype.asarray(arr)
      assert_equal(a.to_a.sort[50], a.median)
    end
  end

  def test_median_ignores_nan
    nan = Float::NAN
    [Numo::DFloat, Numo::SFloat].each do |dtype|
      assert_in_delta(2.0, dtype[3, nan, 1, 2].median)
      assert_in_delta(3.0, dtype[nan, 5, 1].median)
      assert_in_delta(1.0, dtype[nan, 1].median)
      assert_predicate(dtype[nan, nan].median, :nan?)

      m = dtype[[nan, 1, 2], [4, nan, nan], [3, 1, 2]].median(axis: 1)
      assert_equal([1.5, 4.0, 2.0], m.to_a)
    end
  end

  def test_median_propagates_nan
    nan = Float::NAN
    [Numo::DFloat, Numo::SFloat].each do |dtype|
      (1..12).each do |len|
        len.times do |pos|
          arr = (1..len).to_a.reverse
          arr[pos] = nan

          assert_predicate(dtype[*arr].median(nan: true), :nan?, "#{dtype} len=#{len} pos=#{pos}")
        end
      end

      assert_in_delta(3.0, dtype[5, 1, 3].median(nan: true))
      assert_in_delta(2.5, dtype[4, 1, 3, 2].median(nan: true))

      a = dtype[[nan, 1, 2], [4, 6, 5], [3, 1, nan]]
      m = a.median(axis: 1, nan: true)
      assert_equal([true, false, true], m.to_a.map(&:nan?))
      assert_in_delta(5.0, m[1])
      m = a.median(axis: 0, nan: true)
      assert_equal([true, false, true], m.to_a.map(&:nan?))
      assert_in_delta(1.0, m[1])
    end
  end

  def test_comparison_gt
    a = Numo::DFloat[1, 2, 3, 4, 5]
    result = a.gt(3)
    assert_kind_of(Numo::Bit, result)
    assert_equal(Numo::Bit[0, 0, 0, 1, 1], result)

    result = a.gt(Numo::DFloat[3, 3, 3, 3, 3])
    assert_kind_of(Numo::Bit, result)
    assert_equal(Numo::Bit[0, 0, 0, 1, 1], result)

    a = Numo::Int32[-2, -1, 0, 1, 2]
    assert_equal(Numo::Bit[0, 0, 0, 1, 1], a.gt(0))
    assert_equal(Numo::Bit[0, 0, 1, 1, 1], a.gt(-1))

    a = Numo::UInt8[0, 1, 2, 3, 4]
    assert_equal(Numo::Bit[0, 0, 0, 1, 1], a.gt(2))
  end

  def test_comparison_ge
    a = Numo::DFloat[1, 2, 3, 4, 5]
    result = a.ge(3)
    assert_kind_of(Numo::Bit, result)
    assert_equal(Numo::Bit[0, 0, 1, 1, 1], result)

    result = a.ge(Numo::DFloat[3, 3, 3, 3, 3])
    assert_kind_of(Numo::Bit, result)
    assert_equal(Numo::Bit[0, 0, 1, 1, 1], result)

    a = Numo::Int32[-2, -1, 0, 1, 2]
    assert_equal(Numo::Bit[0, 0, 1, 1, 1], a.ge(0))
    assert_equal(Numo::Bit[0, 1, 1, 1, 1], a.ge(-1))

    a = Numo::UInt8[0, 1, 2, 3, 4]
    assert_equal(Numo::Bit[0, 0, 1, 1, 1], a.ge(2))
  end

  def test_comparison_lt
    a = Numo::DFloat[1, 2, 3, 4, 5]
    result = a.lt(3)
    assert_kind_of(Numo::Bit, result)
    assert_equal(Numo::Bit[1, 1, 0, 0, 0], result)

    result = a.lt(Numo::DFloat[3, 3, 3, 3, 3])
    assert_kind_of(Numo::Bit, result)
    assert_equal(Numo::Bit[1, 1, 0, 0, 0], result)

    a = Numo::Int32[-2, -1, 0, 1, 2]
    assert_equal(Numo::Bit[1, 1, 0, 0, 0], a.lt(0))
    assert_equal(Numo::Bit[1, 0, 0, 0, 0], a.lt(-1))

    a = Numo::UInt8[0, 1, 2, 3, 4]
    assert_equal(Numo::Bit[1, 1, 0, 0, 0], a.lt(2))
  end

  def test_comparison_le
    a = Numo::DFloat[1, 2, 3, 4, 5]
    result = a.le(3)
    assert_kind_of(Numo::Bit, result)
    assert_equal(Numo::Bit[1, 1, 1, 0, 0], result)

    result = a.le(Numo::DFloat[3, 3, 3, 3, 3])
    assert_kind_of(Numo::Bit, result)
    assert_equal(Numo::Bit[1, 1, 1, 0, 0], result)

    a = Numo::Int32[-2, -1, 0, 1, 2]
    assert_equal(Numo::Bit[1, 1, 1, 0, 0], a.le(0))
    assert_equal(Numo::Bit[1, 1, 0, 0, 0], a.le(-1))

    a = Numo::UInt8[0, 1, 2, 3, 4]
    assert_equal(Numo::Bit[1, 1, 1, 0, 0], a.le(2))
  end

  def test_empty?
    TYPES.each do |dtype|
      assert_predicate(dtype[], :empty?)
      refute_predicate(dtype[1, 2, 3], :empty?)
    end
  end

  def test_contiguous
    TYPES.each do |dtype|
      a = dtype[1, 2, 3, 4, 5]
      assert_predicate(a, :contiguous?)
      assert_predicate(a, :row_major?)
      refute_predicate(a, :column_major?)
    end
  end

  def test_fortran_contiguous
    TYPES.each do |dtype|
      a = dtype[1, 2, 3, 4, 5]
      refute_predicate(a, :fortran_contiguous?)
    end
  end

  def test_inplace
    a = Numo::DFloat[1, 2, 3]
    refute_predicate(a, :inplace?)
    view = a.inplace
    assert_kind_of(Numo::DFloat, view)
    assert_equal(a, view)
  end

  def test_inplace_on_an_index_view_of_a_robject_keeps_its_results_through_the_gc
    ints = Array.new(6) { |i| (2**70) + i }
    a = Numo::RObject.new(6).store(ints)
    view = a[[5, 3, 1, 0, 2, 4]]
    begin
      GC.stress = true
      view.inplace + 1
    ensure
      GC.stress = false
    end
    assert_equal(ints.map { |x| x + 1 }, a.to_a)
  end

  def test_inplace_on_an_index_view_of_a_robject_keeps_the_elements_it_reads_through_the_gc
    a = Numo::RObject.new(6).store(Array.new(6) { |i| (2**70) + i })
    clearer = Object.new
    clearer.define_singleton_method(:+) do |_|
      a.fill(nil)
      0
    end
    a[5] = clearer
    view = a[[5, 3, 1, 0, 2, 4]]
    begin
      GC.stress = true
      view.inplace + 1
    ensure
      GC.stress = false
    end
    assert_equal(Array.new(5) { |i| (2**70) + i + 1 } + [0], a.to_a)
  end

  def test_a_work_buffer_of_a_robject_that_is_too_large_raises
    lengths = [2, 3, 3, 5, 5, 7, 11, 13, 31, 41, 61, 151, 331, 1321]
    assert_equal((2**61) - 2, lengths.inject(:*))
    view = Numo::RObject.new(*[1] * lengths.size).fill(0)[*lengths.map { |n| Array.new(n, 0) }]
    assert_raises(NoMemoryError) { view.argmax }
  end

  def test_a_loop_raises_when_malloc_fails_for_its_buffer
    # RUBY_DEBUG makes Ruby abort there instead of raising.
    skip('Ruby aborts when malloc fails') if RbConfig::CONFIG['cppflags'].to_s.include?('RUBY_DEBUG')

    repeat = ->(dtype, sizes) { dtype.new(1, 1, 1, 1).fill(0)[*sizes.map { |n| Numo::Int32.zeros(n) }] }
    sizes = [4096] * 4
    [Numo::DFloat, Numo::Int8, Numo::RObject].each do |dtype|
      assert_raises(NoMemoryError, dtype.to_s) { repeat[dtype, sizes].argmax }
    end

    # 2**64 - 1 bits, which wraps when it is rounded up to whole words.
    assert_raises(NoMemoryError) { repeat[Numo::Bit, [6_700_417, 65_537, 164_737, 255]].mean }
  end

  def test_a_loop_refuses_more_elements_than_it_can_count
    repeat = ->(dtype, sizes) { dtype.new(1, 1, 1, 1).fill(0)[*sizes.map { |n| Numo::Int32.zeros(n) }] }

    # 2**61 elements of 8 bytes, which is 0 bytes once it wraps.
    sizes = [32_768, 32_768, 32_768, 65_536]
    assert_raises(ArgumentError) { repeat[Numo::DFloat, sizes].argmax }
    assert_raises(NoMemoryError) { repeat[Numo::RObject, sizes].argmax }

    # 2**64 + 65_536 elements.
    sizes = [65_536, 65_537, 193, 22_253_377]
    assert_raises(RangeError) { repeat[Numo::DFloat, sizes] }
    assert_raises(RangeError) { repeat[Numo::DFloat, sizes.map { 1 }][*sizes.map { |n| Numo::Int32.zeros(n) }] }
    a = Numo::DFloat.zeros(1, 1, 1, 1, 1)
    assert_equal(0, a[*sizes.map { |n| Numo::Int32.zeros(n) }, []].size)

    # 2**32 elements each, and 2**64 together.
    a = repeat[Numo::DFloat, [65_536, 65_536, 1, 1]]
    b = repeat[Numo::DFloat, [1, 1, 65_536, 65_536]]
    assert_raises(RangeError) { a.mulsum(b) }

    # Without any row, no buffer is needed.
    a = Numo::DFloat.new(0, 2**31, 2**31).transpose(0, 2, 1)
    assert_equal([0, 2**31, 2**31], a.eye.shape)
  end

  def test_inplace_with_an_operand_that_overlaps_the_result
    pairs = [
      [lambda(&:inplace), lambda(&:reverse)],
      [lambda(&:inplace), ->(a) { a.reverse.inplace }],
      [lambda(&:itself), ->(a) { a.transpose.inplace }],
      [->(a) { a[1.., true].inplace }, ->(a) { a[0..-2, true] }],
      [->(a) { a[0..-2, true].inplace }, ->(a) { a[1.., true] }],
      [lambda(&:inplace), ->(a) { a[0..0, true] }],
      [->(a) { a[0..0, true].inplace }, ->(a) { a.reverse.inplace }],
      [->(a) { a[[2, 0], true].inplace }, ->(a) { a[[0, 1], true] }]
    ]
    [Numo::Int32, Numo::DFloat, Numo::DComplex, Numo::RObject].each do |dtype|
      pairs.each do |left, right|
        a = dtype.new(3, 3).seq(1)
        # These operands are copies, so they share no data.
        expected = left[a.dup].dup - right[a.dup].dup

        assert_equal(expected.to_a, (left[a] - right[a]).to_a)
      end
    end
  end

  def test_inplace_writes_the_result_to_the_array_that_overlaps_the_operand
    a = Numo::Int32.new(6).seq
    result = a[1..].inplace + a[0..-2]

    assert_equal([[1, 3, 5, 7, 9], [0, 1, 3, 5, 7, 9]], [result.to_a, a.to_a])

    b = Numo::Bit[1, 0, 0, 1, 0]
    result = b.inplace ^ b.reverse

    assert_equal([[1, 1, 0, 1, 1]] * 2, [result.to_a, b.to_a])
  end

  def test_inplace_writes_the_result_to_the_second_operand
    a = Numo::Int32[[1, 2], [3, 4]]
    result = a.reverse + a.inplace

    assert_equal([[[5, 5], [5, 5]]] * 2, [result.to_a, a.to_a])

    b = Numo::Int32[[1, 2], [3, 4]]
    result = b[0, true].inplace + b.inplace

    assert_equal([[[2, 4], [4, 6]]] * 2, [result.to_a, b.to_a])

    c = Numo::Int32[[1, 2], [3, 4]]
    result = c[0..0, true].inplace + c.inplace

    assert_equal([[[2, 4], [4, 6]]] * 2, [result.to_a, c.to_a])
  end

  def test_inplace_writes_the_result_to_the_operand_of_its_type
    a = Class.new(Numo::Int32).new(4).fill(0)
    b = Numo::Int32[1, 2, 3, 4, 5]
    result = a.inplace.clip(b[0..-2], b[1..].inplace)

    assert_equal([[1, 2, 3, 4], [1, 1, 2, 3, 4], [0, 0, 0, 0]], [result.to_a, b.to_a, a.to_a])
  end

  def test_inplace_division_by_an_element_of_the_array_itself
    a = Numo::Int32[6, 13, 20]
    result = a.inplace % a[0...1]

    assert_equal([[0, 1, 2], [0, 1, 2]], [result.to_a, a.to_a])

    b = Numo::Int32[6, 13, 20]
    quotient, remainder = b.inplace.divmod(b[0...1])

    assert_equal([[1, 2, 3], [0, 1, 2]], [quotient.to_a, remainder.to_a])
  end

  def test_inplace_clip_by_views_of_the_array_itself
    a = Numo::Int32[2, 5, 3, 9]
    a[1..].inplace.clip(Numo::Int32.zeros(3), a[0..-2])

    assert_equal([2, 2, 3, 3], a.to_a)

    b = Numo::Int32[2, 5, 3, 9]
    b[1..].inplace.clip(b[0..-2], b[0..-2])

    assert_equal([2, 2, 5, 3], b.to_a)
  end

  def test_inplace_atan2_with_a_view_of_the_array_itself
    a = Numo::DFloat[1, 2, 3, 4]
    expected = Numo::NMath.atan2(Numo::DFloat[1, 2, 3, 4], Numo::DFloat[4, 3, 2, 1])
    result = Numo::NMath.atan2(a.inplace, a.reverse)

    assert_equal([expected.to_a] * 2, [result.to_a, a.to_a])

    b = Numo::Int32[1, 2, 3, 4]
    result = Numo::NMath.atan2(b.inplace, b.reverse)

    assert_equal([expected.to_a, [1, 2, 3, 4]], [result.to_a, b.to_a])
  end

  def test_inplace_bang
    a = Numo::DFloat[1, 2, 3]
    refute_predicate(a, :inplace?)
    a.inplace!
    assert_predicate(a, :inplace?)
    a.out_of_place!
    refute_predicate(a, :inplace?)
  end

  def test_byte_size
    assert_equal(24, Numo::DFloat[1, 2, 3].byte_size)
    assert_equal(12, Numo::SFloat[1, 2, 3].byte_size)
    assert_equal(12, Numo::Int32[1, 2, 3].byte_size)
    assert_equal(6, Numo::Int16[1, 2, 3].byte_size)
    assert_equal(3, Numo::Int8[1, 2, 3].byte_size)
  end

  def test_upcast
    assert_equal(Numo::DFloat, Numo::DFloat.upcast(Numo::SFloat))
    assert_equal(Numo::DComplex, Numo::DComplex.upcast(Numo::DFloat))
    assert_equal(Numo::DFloat, Numo::DFloat.upcast(Numo::Int32))
    assert_equal(Numo::SFloat, Numo::SFloat.upcast(Numo::Int16))
  end

  def test_equality
    TYPES.each do |dtype|
      a = dtype[1, 2, 3]
      b = dtype[1, 2, 3]
      c = dtype[1, 2, 4]
      assert_equal(a, b)
      refute_equal(a, c)
    end
  end

  def test_marshal_dump_load
    TYPES.each do |dtype|
      original = dtype[1, 2, 3, 4, 5]
      dump_data = original.marshal_dump
      restored = dtype.new(0)
      restored.marshal_load(dump_data)
      assert_equal(original, restored)
    end
  end

  def test_marshal_dump_of_a_robject_view_with_an_offset
    a = Numo::RObject.cast(%i[a b c d e f g h])

    (0..5).each do |i|
      v = a[i..(i + 2)]
      assert_equal([1, [3], 0, v.to_a], v.marshal_dump)
      assert_equal(v.to_a, Marshal.load(Marshal.dump(v)).to_a)
    end
  end

  def test_to_binary_of_a_bit_view_with_an_offset
    bits = Array.new(200) { |i| (i * 7 % 5).zero? ? 1 : 0 }

    a = Numo::Bit.cast(bits)

    [0, 1, 3, 8, 11, 16, 63, 64, 65, 100].each do |i|
      v = a[i..(i + 20)]
      assert_equal(bits[i, 21], v.to_a)
      assert_equal(v.to_a, Marshal.load(Marshal.dump(v)).to_a)
      assert_equal(v.to_a.join, v.to_binary.unpack1('b*')[0, 21])
    end
  end

  def test_to_binary_clears_the_bits_past_the_end_of_a_bit_array
    assert_equal([255, 15], Numo::Bit.new(12).fill(1).to_binary.bytes)
    assert_equal([13], Numo::Bit.cast([1, 0, 1, 1, 0]).to_binary.bytes)
    assert_equal([255, 15], Numo::Bit.from_binary("\xFF\xFF".b, [12]).to_binary.bytes)
    assert_equal([31], BitSubclass.new(5).fill(1).to_binary.bytes)

    a = Numo::Bit.new(24).fill(1)
    assert_equal([15], a[0..3].to_binary.bytes)
    assert_equal([15], a[4..7].to_binary.bytes)
    assert_equal([255, 15], a[0..11].to_binary.bytes)
    assert_equal([255], a[0..7].to_binary.bytes)
    assert_equal([255, 255, 255], a.to_binary.bytes)
    assert_equal([1, [4], 0, "\x0F"], a[0..3].marshal_dump)
  end

  def test_to_binary_of_a_bit_subclass_view_with_an_offset
    bits = Array.new(32) { |i| (i % 3).zero? ? 1 : 0 }
    a = BitSubclass.new(32).store(Numo::Bit.cast(bits))

    assert_equal(bits, a.to_a)
    assert_equal(bits.join, a.to_binary.unpack1('b*'))
    assert_equal(bits[8, 8], a[8..15].to_a)
    assert_raises(Numo::NArray::CastError) { a[8..15].to_binary }
  end

  def test_marshal_of_an_robject_subclass_does_not_expose_raw_values
    a = RObjectSubclass.new(2).allocate.store([+'hello', +'world'])
    dumped = a.marshal_dump

    assert_equal([1, [2], 0, %w[hello world]], dumped)
    assert_equal(%w[hello world], Marshal.load(Marshal.dump(a)).to_a)
  end

  def test_robject_rejects_binary_io
    a = Numo::RObject[1, 2, 3]
    bytes = "\x00" * 24

    assert_raises(NoMethodError) { a.store_binary(bytes) }
    assert_raises(NoMethodError) { a.to_binary }
    assert_raises(NoMethodError) { a.to_string }
    assert_raises(NoMethodError) { RObjectSubclass.new(3).allocate.store_binary(bytes) }
    assert_raises(NoMethodError) { Numo::RObject.from_binary(bytes) }
    assert_raises(NoMethodError) { Numo::RObject.from_string(bytes) }
    assert_raises(NoMethodError) { RObjectSubclass.from_binary(bytes) }

    assert_raises(TypeError) { Numo::NArray.instance_method(:store_binary).bind_call(a, bytes) }
    assert_raises(TypeError) { Numo::NArray.instance_method(:to_binary).bind_call(a) }
    assert_raises(TypeError) do
      Numo::NArray.singleton_class.instance_method(:from_binary).bind_call(RObjectSubclass, bytes)
    end
  end

  def test_robject_rejects_byte_swap
    a = Numo::RObject[1, 2, 3]
    b = RObjectSubclass.new(3).allocate

    assert_raises(NoMethodError) { a.swap_byte }
    assert_raises(NoMethodError) { a.hton }
    assert_raises(NoMethodError) { b.hton }

    assert_raises(TypeError) { Numo::NArray.instance_method(:swap_byte).bind_call(a) }
    assert_raises(TypeError) { Numo::NArray.instance_method(:hton).bind_call(a) }
    assert_raises(TypeError) { Numo::NArray.instance_method(:swap_byte).bind_call(b) }
  end

  def test_marshal_load_rejects_a_non_array_shape
    [42, 'AAAAAAAAAAAAAAAA', nil, {}, 1.5, :abc, true, Object.new].each do |bad|
      assert_raises(ArgumentError) { Numo::DFloat.allocate.marshal_load([1, bad, 0, +'']) }
      assert_raises(ArgumentError) { Numo::RObject.allocate.marshal_load([1, bad, 0, []]) }
    end
  end

  def test_marshal_load_rejects_non_string_content
    [[1, 2], {}, Object.new, 12_345, nil, :abc].each do |bad|
      assert_raises(TypeError) { Numo::DFloat.allocate.marshal_load([1, [2], 0, bad]) }
    end
  end

  def test_marshal_load_rejects_a_malformed_stream
    body = Marshal.dump([1, 42, 0, '']).byteslice(2..)
    name = 'Numo::DFloat'
    stream = "\x04\x08U:#{(name.bytesize + 5).chr}#{name}#{body}".b
    assert_raises(ArgumentError) { Marshal.load(stream) } # rubocop:disable Security/MarshalLoad

    a = Numo::DFloat[1.5, 2.5]
    assert_equal(a, Marshal.load(Marshal.dump(a)))
  end

  def test_store_binary_to_a_view_uses_the_view_offset
    a = Numo::DFloat.new(2, 3).seq
    a[1, true].store_binary([9.0, 8.0, 7.0].pack('d3'))

    assert_equal([[0.0, 1.0, 2.0], [9.0, 8.0, 7.0]], a.to_a)

    b = Numo::DFloat.new(4).seq
    b[1..2].store_binary([9.0, 8.0].pack('d2').freeze)

    assert_equal([0.0, 9.0, 8.0, 3.0], b.to_a)
    assert_equal(32, b.byte_size)
    assert_equal(32, b.to_binary.bytesize)

    c = Numo::Bit.new(64).fill(0)

    assert_equal(4, c[0...32].store_binary("\xFF".b * 4))
    assert_equal(32, c.count_true)
    assert_equal(32, c[0...32].count_true)
  end

  def test_store_binary_rejects_a_view_it_cannot_place
    a = Numo::DFloat.new(1).seq

    assert_raises(StandardError) { a[[0] * 100_000].store_binary("\xAA".b * (100_000 * 8)) }
    assert_raises(StandardError) { Numo::DFloat.new(4).seq.reverse.store_binary(([1.0] * 4).pack('d4')) }
    assert_raises(StandardError) { Numo::DFloat.new(4).seq[[0, 2]].store_binary(([1.0] * 2).pack('d2')) }
    assert_raises(StandardError) { Numo::Bit.new(64).fill(0)[8...40].store_binary("\xFF".b * 4) }
  end

  def test_store_binary_to_binary
    (TYPES - [Numo::RObject]).each do |dtype|
      a = dtype[1, 2, 3, 4, 5]
      binary = a.to_binary
      assert_kind_of(String, binary)
      b = dtype.from_binary(binary, a.shape)
      assert_equal(a, b)
    end
  end

  def test_store_binary_rejects_non_string
    a = Numo::DFloat.new(2)
    [nil, 123, 1.5, :sym, {}, [0x7fffffff, 0x1234].freeze].each do |bad|
      assert_raises(TypeError) { a.store_binary(bad) }
    end
  end

  def test_store_binary_accepts_string
    a = Numo::DFloat.new(2)
    assert_equal(16, a.store_binary([1.5, 2.5].pack('d2')))
    assert_equal(Numo::DFloat[1.5, 2.5], a)

    b = Numo::DFloat.new(1)
    b.store_binary([9.0, 4.25].pack('d2'), 8)
    assert_equal(Numo::DFloat[4.25], b)
  end

  def test_from_binary_rejects_a_size_whose_byte_count_overflows
    assert_raises(ArgumentError) { Numo::DFloat.from_binary(+'12345678', 2**61) }
    assert_raises(ArgumentError) { Numo::DFloat.from_binary('12345678', [2**61]) }
    assert_raises(ArgumentError) { Numo::DFloat.from_binary('12345678', [2**60, 4]) }
    assert_raises(ArgumentError) { Numo::Int16.from_binary('12345678', [(2**63) + 1]) }
  end

  def test_store_binary_rejects_a_size_whose_byte_count_overflows
    assert_raises(ArgumentError) { Numo::DFloat.new(2**61).store_binary(('A' * 4096).freeze) }
    assert_raises(ArgumentError) { Numo::DComplex.new(2**60).store_binary(('A' * 4096).freeze) }
  end

  def test_free_keeps_a_buffer_it_does_not_own
    script = <<~RUBY
      require "numo/narray"
      data = [1.0, 2.0, 3.0, 4.0].pack("d*") * 512
      src = ([1.0, 2.0, 3.0, 4.0].pack("d*") * 512).freeze
      dump = Marshal.dump(Numo::DFloat.from_binary(src))
      20.times do
        Numo::DFloat.from_binary(src).free
        b = Numo::DFloat.new(2048)
        b.store_binary(src)
        b.free
        Marshal.load(dump).free
      end
      GC.start
      200.times { +"Y" * 16384 }
      GC.start
      a = Numo::DFloat.from_binary(src)
      a.free
      a.seq
      print [src == data, a[2047]].inspect
    RUBY
    includes = $LOAD_PATH.map { |p| "-I#{p}" }
    r, w = IO.pipe
    pid = Process.spawn(RbConfig.ruby, *includes, '-e', script, out: w, err: File::NULL)
    w.close
    reader = Thread.new { r.read }
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + 60
    until Process.waitpid(pid, Process::WNOHANG)
      if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
        Process.kill('KILL', pid)
        Process.waitpid(pid)
        reader.kill
        flunk('free of an array on a frozen String did not finish in 60 seconds')
      end
      sleep 0.05
    end
    assert_predicate(Process.last_status, :success?)
    assert_equal('[true, 2047.0]', reader.value)
  end

  def test_diagonal
    a = Numo::DFloat[[1, 2, 3], [4, 5, 6], [7, 8, 9]]
    assert_equal(Numo::DFloat[1, 5, 9], a.diagonal)
    a = Numo::Int32[[1, 2, 3, 4], [5, 6, 7, 8]]
    assert_equal(Numo::Int32[1, 6], a.diagonal)
  end

  def test_linspace
    a = Numo::DFloat.linspace(0, 1, 5)
    assert_equal(5, a.size)
    assert_in_delta(0.0, a[0], 1e-10)
    assert_in_delta(1.0, a[-1], 1e-10)
    assert_in_delta(0.25, a[1], 1e-10)
  end

  def test_logspace
    a = Numo::DFloat.logspace(0, 3, 4)
    assert_equal(4, a.size)
    assert_in_delta(1.0, a[0], 1e-10)
    assert_in_delta(1000.0, a[-1], 1e-10)
    assert_in_delta(10.0, a[1], 1e-10)
  end

  def test_linspace_and_logspace_of_one_point
    TYPES.each do |dtype|
      assert_equal([3], dtype.linspace(3, 5, 1).to_a, dtype)
      assert_empty(dtype.linspace(3, 5, 0).to_a, dtype)
    end
    assert_equal([1000], Numo::DFloat.logspace(3, 5, 1).to_a)
    assert_equal([8], Numo::SFloat.logspace(3, 5, 1, 2).to_a)
    assert_raises(RangeError) { Numo::DFloat.linspace(3, 5i, 1) }
  end

  def test_linspace_and_logspace_end_on_the_end_value
    ends = [[0, 1], [0, 100], [100, 3]]
    TYPES.product([2, 3, 12, 50, 98, 99, 162]) do |dtype, n|
      ends.each do |x1, x2|
        a = dtype.linspace(x1, x2, n)
        assert_equal([n, x1, x2], [a.size, a[0], a[-1]], "#{dtype}.linspace(#{x1}, #{x2}, #{n})")
      end
    end
    assert_equal(1, Numo::DFloat.linspace(0, 1, 50)[-1])
    assert_equal(10, Numo::DFloat.logspace(0, 1)[-1])
    assert_equal(2, Numo::SFloat.logspace(0, 1, 50, 2)[-1])
    assert_equal([0, 0.5, 1], Numo::DFloat.linspace(0, 1, 3.7).to_a)
    assert_equal(Numo::SFloat[3e38][0], Numo::SFloat.linspace(-3e38, 3e38, 2)[-1])
    assert_in_delta(1e308, Numo::DFloat.linspace(-1e308, 1e308, 2)[-1])
    assert_equal(Float::INFINITY, Numo::RObject.linspace(0, Float::INFINITY, 3)[-1])
  end

  def test_linspace_and_logspace_between_one_element_arrays
    assert_equal([-100, 0, 100], Numo::DFloat.linspace(Numo::Int8[-100], Numo::Int8[100], 3).to_a)
    first = Numo::DFloat[2].inplace
    last = Numo::DFloat[6].inplace
    assert_equal([2, 4, 6], Numo::DFloat.linspace(first, last, 3).to_a)
    assert_equal([4, 16, 64], Numo::DFloat.logspace(first, last, 3, 2).to_a)
    assert_equal([[2], [4], [6]], Numo::RObject.linspace(first, last, 3).to_a.map(&:to_a))
    assert_equal([[4], [16], [64]], Numo::RObject.logspace(first, last, 3, first).to_a.map(&:to_a))
    assert_equal([[2], [6]], [first.to_a, last.to_a])
    assert_raises(TypeError) { Numo::DFloat.linspace(Numo::DFloat[1, 2], Numo::DFloat[3, 4], 3) }
  end

  def test_linspace_of_robject_keeps_the_class_of_its_points
    [[0, 1, Float], [0, (2**53) + 1, Float], [Float::NAN, 1, Float], [Numo::DFloat[1], Numo::DFloat[3], Numo::DFloat],
     [Numo::DFloat[1, 2], 3, Numo::DFloat]].each do |x1, x2, klass|
      assert_equal([klass] * 3, Numo::RObject.linspace(x1, x2, 3).to_a.map(&:class))
    end
    assert_equal(Numo::DFloat[Float::INFINITY], Numo::RObject.linspace(0, Numo::DFloat[Float::INFINITY], 3)[-1])
    assert_equal(2, Numo::RObject.logspace(0, 1, 50, 2)[-1])
    assert_equal([1, Float::INFINITY, Float::INFINITY], Numo::RObject.logspace(0, (2**53) + 1, 3, 2).to_a)
    assert_equal(Time.at(1), Numo::RObject.linspace(Time.at(0), Time.at(1), 50)[-1])
  end

  def test_range_that_excludes_its_only_value
    [0...0, 0.0...0.0, (0...0).step(2), (0...0).step(-1), 1...1, 1e-320...1e-320].each do |range|
      assert_empty(Numo::Int32[range].to_a, range)
      assert_empty(Numo::DFloat[range].to_a, range)
      assert_empty(Numo::Bit[range].to_a, range)
      assert_equal([3, 4], Numo::Int32[3, range, 4].to_a, range)
    end
    assert_raises(ArgumentError) { Numo::Int32[(0...0).step(Float::NAN)] }
    assert_equal([0], Numo::Int32[0..0].to_a)
    assert_equal([0], Numo::Int32[0...1].to_a)
  end

  def test_empty_row_in_an_array_keeps_its_place
    [*TYPES, Numo::Bit].each do |dtype|
      {
        [[], [1]] => [[0], [1]],
        [[1], []] => [[1], [0]],
        [[1, 1], [], [1]] => [[1, 1], [0, 0], [1, 0]],
        [[], 1, [1]] => [[0], [1], [1]],
        [[0...0], [1, 1]] => [[0, 0], [1, 1]],
        [1...1, [1]] => [[0], [1]],
        [[1, [], 1], [[1]]] => [[[1], [0], [1]], [[1], [0], [0]]],
        [[], dtype[1, 1]] => [[0, 0], [1, 1]],
        [[], dtype[[1], [1]]] => [[[0], [0]], [[1], [1]]],
        [[[], []], [[1]]] => [[[0], [0]], [[1], [0]]],
        [[[[[[], [1]]]]]] => [[[[[[0], [1]]]]]]
      }.each do |rows, expected|
        a = dtype.cast(rows)
        assert_equal(expected, a.to_a, "#{dtype}: #{rows}")
        assert_equal(a.shape, Numo::NArray.array_shape(rows), "#{dtype}: #{rows}")
      end
    end
  end

  def test_empty_array_among_the_elements_of_a_row_takes_no_place
    [Numo::DFloat, Numo::RObject, Numo::Bit].each do |dtype|
      assert_equal([1, 1], dtype.cast([1, [], 1]).to_a, dtype)
      assert_equal([1, 1], dtype.cast([[], 1, 1]).to_a, dtype)
      assert_equal([[1, 1], [1, 0]], dtype.cast([[1, [], 1], [1]]).to_a, dtype)
    end
  end

  def test_array_whose_rows_are_all_empty_has_no_rows
    [[[], []], [[0...0]], [[[]], [[]]]].each do |rows|
      [Numo::DFloat, Numo::RObject, Numo::Bit].each do |dtype|
        assert_equal([0], dtype.cast(rows).shape, "#{dtype}: #{rows}")
      end
    end
  end

  def test_reshape_bang
    a = Numo::DFloat[1, 2, 3, 4, 5, 6]
    a.reshape!(2, 3)
    assert_equal([2, 3], a.shape)
    assert_equal(6, a.size)
    assert_equal(Numo::DFloat[[1, 2, 3], [4, 5, 6]], a)
  end

  def test_reshape_bang_of_a_view
    [[24], [6, 4], [2, 3, 4]].each do |shape|
      a = Numo::Int32.new(3, 4, 6).seq
      view = a[1, true, true]
      assert_same(view, view.reshape!(*shape))
      assert_equal(shape, view.shape)
      assert_equal((24...48).to_a, view.to_a.flatten)
      view.store(0)
      assert_equal([*0...24, *Array.new(24, 0), *48...72], a.to_a.flatten)
    end
  end

  def test_reshape_bang_that_raises_keeps_the_shape_of_a_view
    # This view has no data, so reshape! cannot get the size of its elements.
    member = Numo::Struct.new { int8 :byte }::DEFINITIONS[0][1]
    assert_raises(TypeError) { member.reshape!(1, 1, 1) }
    assert_empty(member.shape)
  end

  def test_changing_the_shape_of_a_robject_keeps_its_elements_through_the_gc
    rows = -> { Array.new(4) { |i| "element #{i}" * 5 }.each_slice(2).to_a }
    # tril!(1) and triu!(-1) have no element to clear in a 2x2 array.
    changes = [[:reshape!, 4, 1], [:initialize, 2, 2], [:tril!, 1], [:triu!, -1]]
    arrays = Array.new(changes.size) { Numo::RObject.new(2, 2).store(rows.call) }
    begin
      GC.stress = true
      arrays.zip(changes) { |a, change| a.send(*change) }
    ensure
      GC.stress = false
    end
    assert_equal([rows.call.flatten] * 4, arrays.map { |a| a.to_a.flatten })
  end

  def test_reshape_rejects_negative_size
    a = Numo::DFloat.new(6).seq
    assert_raises(ArgumentError) { a.reshape(-2, -3) }
    assert_raises(ArgumentError) { a.reshape(2, -3) }
    assert_raises(ArgumentError) { a.reshape(-6) }
    assert_raises(ArgumentError) { Numo::DFloat.new(1).seq.reshape(-1, -1) }
    assert_raises(ArgumentError) { Numo::DFloat.new(6).seq.reshape!(-2, -3) }
  end

  def test_reshape_rejects_zero_total_with_unfixed_dimension
    assert_raises(ArgumentError) { Numo::Int32[1, 2, 3].reshape(0, nil) }
    assert_raises(ArgumentError) { Numo::DFloat.new(6).seq.reshape(0, true) }
  end

  def test_reshape_rejects_overflowing_total
    assert_raises(ArgumentError) { Numo::DFloat.new(6).seq.reshape(2**30, 2**30, 16, nil) }
  end

  def test_reshape_bang_leaves_the_array_untouched_when_it_raises
    max_dimension = ([0].pack('J').bytesize * 8) - 2
    ones = [1] * (max_dimension + 1)
    padded = [2, 3] + ones.first(max_dimension - 1)

    [Numo::DFloat.new(1).seq, Numo::DFloat.new(3).seq[1..1]].each do |a|
      assert_raises(Numo::NArray::DimensionError) { a.reshape!(*ones) }
      assert_equal([1], a.shape)
      assert_equal([a[0]], a.to_a)
    end

    [Numo::DFloat.new(6).seq, Numo::DFloat.new(6).seq[0..5]].each do |a|
      assert_raises(Numo::NArray::DimensionError) { a.reshape!(*padded) }
      assert_equal([6], a.shape)
      assert_equal([0.0, 1.0, 2.0, 3.0, 4.0, 5.0], a.to_a)
    end

    fits = [1] * max_dimension
    assert_equal(fits, Numo::DFloat.new(1).seq.reshape!(*fits).shape)
  end

  def test_reshape_bang_with_a_large_argument_list
    a = Numo::DFloat.new(1).seq

    assert_raises(Numo::NArray::DimensionError) { a.reshape!(*([1] * 1_000)) }
    assert_equal([1], a.shape)
    assert_equal([0.0], a.to_a)
  end

  def test_setup_shape_leaves_the_array_untouched_when_the_element_count_overflows
    a = Numo::DFloat.new(2).seq

    assert_raises(RangeError) { a.marshal_load([1, [2**40, 2**40, 8], 0, +'']) }
    assert_equal([2], a.shape)
    assert_equal(2, a.size)
    assert_equal([0.0, 1.0], a.to_a)
  end

  def test_reshape_bang_rejects_a_frozen_narray
    views = [Numo::DFloat.new(2, 3).seq.freeze, Numo::DFloat.new(6).seq.reshape(2, 3)[0..1, 0..2].freeze]

    views.each do |a|
      err = assert_raises(RuntimeError) { a.reshape!(6) }
      assert_match(/frozen/, err.message)
      assert_equal([2, 3], a.shape)
      assert_equal([[0.0, 1.0, 2.0], [3.0, 4.0, 5.0]], a.to_a)
    end
  end

  def test_marshal_load_rejects_a_frozen_narray
    a = Numo::DFloat.new(2).seq.freeze
    data = Numo::DFloat.new(4, 5).seq.marshal_dump

    err = assert_raises(RuntimeError) { a.marshal_load(data) }
    assert_match(/frozen/, err.message)
    assert_equal([2], a.shape)
    assert_equal(2, a.size)
    assert_equal([0.0, 1.0], a.to_a)
  end

  def test_initialize_rejects_a_frozen_narray
    a = Numo::DFloat.new(2).seq.freeze
    err = assert_raises(RuntimeError) { a.send(:initialize, [16]) }
    assert_match(/frozen/, err.message)
    err = assert_raises(RuntimeError) { a.send(:initialize, [-1]) }
    assert_match(/frozen/, err.message)
    assert_equal([2], a.shape)
    assert_equal([0.0, 1.0], a.to_a)
  end

  def test_initialize_rejects_an_narray_frozen_while_reading_its_shape
    size_that_freezes = lambda do |target|
      size = Object.new
      size.define_singleton_method(:to_int) do
        target.freeze
        16
      end
      size
    end

    b = Numo::DFloat.new(2).seq
    err = assert_raises(RuntimeError) { b.send(:initialize, [size_that_freezes.call(b)]) }
    assert_match(/frozen/, err.message)
    assert_equal([2], b.shape)
    assert_equal([0.0, 1.0], b.to_a)

    c = Numo::DFloat.new(2).seq
    err = assert_raises(RuntimeError) { c.marshal_load([1, [size_that_freezes.call(c)], 0, "\0" * 128]) }
    assert_match(/frozen/, err.message)
    assert_equal([2], c.shape)
    assert_equal([0.0, 1.0], c.to_a)
  end

  def test_initialize_copy_rejects_a_frozen_narray
    [*TYPES, Numo::Bit].each do |dtype|
      a = dtype.new(2).fill(1).freeze
      err = assert_raises(RuntimeError) { a.send(:initialize_copy, dtype.new(16).fill(0)) }
      assert_match(/frozen/, err.message)
      err = assert_raises(RuntimeError) { a.send(:initialize_copy, a) }
      assert_match(/frozen/, err.message)
      assert_equal([2], a.shape)
      assert_equal(dtype.new(2).fill(1), a)
    end
  end

  def test_clone_and_dup_of_a_frozen_narray
    a = Numo::DFloat.new(2).seq.freeze
    c = a.clone
    assert_predicate(c, :frozen?)
    assert_equal([0.0, 1.0], c.to_a)
    d = a.dup
    refute_predicate(d, :frozen?)
    assert_equal([0.0, 1.0], d.to_a)
  end

  def test_initialize_copy_onto_itself_leaves_the_narray_unchanged
    [*TYPES, Numo::Bit].each do |dtype|
      a = dtype.new(2, 3).fill(1)
      assert_same(a, a.send(:initialize_copy, a))
      assert_equal([2, 3], a.shape)
      assert_equal(dtype.new(2, 3).fill(1), a)
    end
  end

  def test_initialize_copy_rejects_a_view
    [*TYPES, Numo::Bit].each do |dtype|
      base = dtype.new(4).fill(1)
      v = base[0..1]
      err = assert_raises(ArgumentError) { v.send(:initialize_copy, dtype.new(3).fill(0)) }
      assert_match(/view/, err.message)
      err = assert_raises(ArgumentError) { v.send(:initialize_copy, v) }
      assert_match(/view/, err.message)
      assert_equal([2], v.shape)
      assert_equal(dtype.new(4).fill(1), base)
    end
  end

  def test_a_view_whose_base_took_a_smaller_shape_is_refused
    views = {
      range: ->(a) { a[0..1023] },
      index: ->(a) { a[Numo::Int32.cast((0...1024).to_a)] },
      step: ->(a) { a[(0...1024).step(1)] },
      stride: ->(a) { a[(0..1023).step(2)] },
      reversed: ->(a) { a[1023.step(0, -1)] }
    }
    views.each do |kind, make_view|
      a = Numo::DFloat.new(1024).seq
      v = make_view.call(a)
      a.marshal_load([1, [2], 0, "\x00" * 16])
      assert_raises(RuntimeError, kind.to_s) { v.sum }
      assert_raises(RuntimeError, kind.to_s) { v[100] = 7.0 }
    end

    b = Numo::DFloat.new(1024)
    w = b[0..1023]
    b.send(:initialize, [2])
    b.seq
    assert_raises(RuntimeError) { w.sum }
    assert_equal([0.0, 1.0], b.to_a)
  end

  def test_a_view_is_refused_on_every_type_whose_base_shrank
    [*TYPES, Numo::Bit].each do |dtype|
      a = dtype.new(1024)
      a.store(1)
      v = a[0..1023]
      a.send(:initialize, [2])
      a.store(0)
      assert_raises(RuntimeError, dtype.to_s) { dtype == Numo::Bit ? v.count_true : v.sum }
    end
  end

  def test_an_empty_view_is_left_alone_when_its_base_shrinks
    [->(a) { a[[]] }, ->(a) { a[Numo::Int32.cast([])] }].each do |make_view|
      a = Numo::DFloat.new(8).seq
      v = make_view.call(a)
      a.send(:initialize, [2])
      a.seq
      assert_empty(v.to_a)
    end
  end

  def test_a_base_that_grew_after_shrinking_is_still_watched
    a = Numo::DFloat.new(1024).seq
    v = a[0..1023]
    a.marshal_load([1, [2], 0, "\x00" * 16])
    a.marshal_load([1, [512], 0, "\x00" * 4096])
    assert_raises(RuntimeError) { v.sum }

    b = Numo::DFloat.new(1024).seq
    w = b[0..1023]
    b.marshal_load([1, [2], 0, "\x00" * 16])
    b.marshal_load([1, [4096], 0, "\x00" * 32_768])
    assert_in_delta(0.0, w.sum)
  end

  def test_a_view_still_works_while_its_base_is_big_enough
    a = Numo::DFloat.new(8).seq
    v = a[0..1]
    r = a[1.step(0, -1)]
    a.marshal_load([1, [2], 0, [5.0, 6.0].pack('d*')])
    assert_equal([5.0, 6.0], v.to_a)
    assert_equal([6.0, 5.0], r.to_a)
    assert_equal([5.0, 6.0], a[0..1].to_a)

    b = Numo::DFloat.new(8).seq
    w = b[0..7]
    b.marshal_load([1, [16], 0, (0...16).map(&:to_f).pack('d*')])
    assert_equal((0...8).map(&:to_f), w.to_a)
    w[0] = 9.0
    assert_in_delta(9.0, b[0])
  end

  def test_a_view_with_indices_before_its_offset_is_refused
    views = {
      flatten: ->(a) { a.reverse(0).flatten },
      flat_index: ->(a) { a.reverse(0)[0..1999] }
    }
    views.each do |kind, make_view|
      a = Numo::DFloat.new(2, 1000).seq
      v = make_view.call(a)
      a.marshal_load([1, [1000], 0, "\x00" * 8000])
      assert_raises(RuntimeError, kind.to_s) { v.sum }
      assert_raises(RuntimeError, kind.to_s) { v[999] = 7.0 }
    end

    d = Numo::DFloat.new(4, 100).seq
    diagonal = d[3.step(0, -1), [99, 0, 1, 2]].diagonal
    d.marshal_load([1, [300], 0, "\x00" * 2400])
    assert_raises(RuntimeError) { diagonal.to_a }

    b = Numo::Bit.new(2, 16).fill(1)
    w = b.reverse(0).flatten
    b.marshal_load([1, [16], 0, "\x00\x00"])
    assert_raises(RuntimeError) { w.count_true }

    c = Numo::DFloat.new(2, 10).seq
    x = c.reverse(0).flatten[10..13]
    c.marshal_load([1, [4], 0, [5.0, 6.0, 7.0, 8.0].pack('d*')])
    assert_equal([5.0, 6.0, 7.0, 8.0], x.to_a)
  end

  def test_a_view_one_element_past_its_shrunk_base_is_refused
    a = Numo::DFloat.new(8).seq
    v = a[0..2]
    a.marshal_load([1, [2], 0, "\x00" * 16])
    assert_raises(RuntimeError) { v.sum }

    b = Numo::Bit.new(20).fill(1)
    w = b[3..10]
    b.marshal_load([1, [10], 0, "\xff\x03".b])
    assert_raises(RuntimeError) { w.count_true }

    c = Numo::Bit.new(20).fill(1)
    x = c[3..10]
    c.marshal_load([1, [11], 0, "\xff\x07".b])
    assert_equal(8, x.count_true)
  end

  def test_an_empty_view_with_an_offset_is_left_alone_when_its_base_shrinks
    a = Numo::DFloat.new(8).seq
    v = a[5..7][[]]
    a.marshal_load([1, [2], 0, "\x00" * 16])
    assert_empty(v.to_a)

    b = Numo::DFloat.new(8).seq
    w = b[[]]
    b.marshal_load([1, [0], 0, ''])
    assert_empty(w.to_a)
  end

  def test_an_index_view_is_measured_by_its_largest_index
    a = Numo::DFloat.new(1024).seq
    v = a[Numo::Int32[1023, 0]]
    a.marshal_load([1, [2], 0, "\x00" * 16])
    assert_raises(RuntimeError) { v.to_a }
  end

  def test_a_view_that_reaches_before_its_base_or_too_far_is_refused
    views = {
      before_the_base: [Numo::DFloat.new(2, (1 << 60) - 1), ->(b) { b[0..1, 0..1].flatten[2..2] }],
      wrapped_stride: [Numo::Int8.new(2, 1 << 62), ->(b) { b[0..1, 0..0] }],
      overflowing_step: [Numo::Int32.new((2**31) + 1, 2**31), ->(b) { b[true, 0..0] }]
    }
    views.each do |kind, (base, make_view)|
      v = make_view.call(base)
      base.marshal_load([1, [1], 0, "\x00" * base.class::ELEMENT_BYTE_SIZE])
      assert_raises(RuntimeError, kind.to_s) { v.to_a }
    end

    c = Numo::DFloat.new(2, (1 << 61) - 1)
    w = c[1, [1, 2]]
    c.send(:initialize_copy, Numo::DFloat[10.0, 20.0])
    assert_raises(RuntimeError) { w.to_a }
    assert_raises(RuntimeError) { w.fill(99.0) }
    assert_equal([10.0, 20.0], c.to_a)
  end

  def test_a_flattened_reversed_view_reads_a_base_shrunk_to_what_it_reaches
    b = Numo::DFloat.new(3, 4).seq
    w = b[0..1, true].reverse(0).flatten
    b.marshal_load([1, [8], 0, (1..8).map(&:to_f).pack('d*')])
    assert_equal([5.0, 6.0, 7.0, 8.0, 1.0, 2.0, 3.0, 4.0], w.to_a)

    c = Numo::DFloat.new(2, 10).seq
    x = c.reverse(0).flatten[10..13]
    c.marshal_load([1, [3], 0, "\x00" * 24])
    assert_raises(RuntimeError) { x.to_a }
  end

  def test_a_refused_write_does_not_copy_the_shrunk_base
    a = Numo::DFloat.from_binary(("\x00" * 80).b.freeze)
    v = a[0..9]
    a.send(:initialize, [2])
    allocated = false
    a.define_singleton_method(:allocate) do
      allocated = true
      super()
    end
    assert_raises(RuntimeError) { v[0] = 7.0 }
    refute(allocated)
    assert_equal([0.0, 0.0], a.to_a)
  end

  def test_initialize_rejects_a_view
    a = Numo::DFloat.new(4).seq
    v = a[0..1]
    err = assert_raises(ArgumentError) { v.send(:initialize, [8]) }
    assert_match(/view/, err.message)
    err = assert_raises(ArgumentError) { v.marshal_load([1, [8], 0, "\x00" * 64]) }
    assert_match(/view/, err.message)
    assert_equal([2], v.shape)
    assert_equal([0.0, 1.0], v.to_a)
  end

  def test_initialize_lets_go_of_data_too_small_for_a_larger_shape
    ones = [1] * 4096
    [*TYPES, Numo::Bit].each do |dtype|
      a = dtype.new(4).fill(1)
      a.send(:initialize, [4096])
      assert_raises(RuntimeError, dtype.to_s) { a.to_a }
      assert_equal(ones, a.fill(1).to_a, dtype.to_s)
    end

    bytes = [0.0, 1.0].pack('d*').freeze
    b = Numo::DFloat.new(2)
    b.store_binary(bytes)
    b.send(:initialize, [4096])
    assert_raises(RuntimeError) { b.to_a }
    assert_equal(4096, b.seq.to_a.size)
    assert_equal([0.0, 1.0], bytes.unpack('d*'))
  end

  def test_marshal_load_takes_data_for_a_larger_robject
    a = Numo::RObject.new(2).store([+'a', +'b'])
    a.marshal_load([1, [4096], 0, Array.new(4096) { +'z' }])
    GC.start
    assert_equal([4096], a.shape)
    assert_equal(['z'] * 4096, a.to_a)
  end

  def test_initialize_keeps_data_that_still_fits
    a = Numo::DFloat.new(8).seq
    a.send(:initialize, [2, 4])
    assert_equal([[0.0, 1.0, 2.0, 3.0], [4.0, 5.0, 6.0, 7.0]], a.to_a)
    a.send(:initialize, [4])
    assert_equal([0.0, 1.0, 2.0, 3.0], a.to_a)
  end

  def test_a_view_of_a_base_that_grew_reads_its_new_data
    a = Numo::DFloat.new(8).seq
    v = a[2..5]
    a.send(:initialize, [16])
    assert_raises(RuntimeError) { v.to_a }
    a.seq
    assert_equal([2.0, 3.0, 4.0, 5.0], v.to_a)
  end

  def test_initialize_lets_go_of_the_data_held_after_reading_the_shape
    a = Numo::DFloat.new(8).seq
    size = Object.new
    size.define_singleton_method(:to_int) do
      a.send(:initialize, [4096])
      a.seq
      16
    end
    a.send(:initialize, [size])
    assert_equal([16], a.shape)
    assert_equal((0...16).map(&:to_f), a.to_a)
  end

  def test_an_array_a_loop_is_walking_keeps_its_data
    a = Numo::DFloat.new(8).seq
    [a, a[2..5]].each do |walked|
      walked.each do
        a.free
        err = assert_raises(RuntimeError) { a.send(:initialize, [4096]) }
        assert_match(/in use by an operation/, err.message)
        err = assert_raises(RuntimeError) { a.marshal_load([1, [8], 0, "\0" * 64]) }
        assert_match(/in use by an operation/, err.message)
      end
    end
    assert_equal([8], a.shape)
    assert_equal((0...8).map(&:to_f), a.to_a)
  end

  def test_initialize_refuses_a_loop_started_while_reading_the_shape
    a = Numo::DFloat.new(8).seq
    fiber = Fiber.new { a.each { Fiber.yield } }
    size = Object.new
    size.define_singleton_method(:to_int) do
      fiber.resume
      4096
    end
    assert_raises(RuntimeError) { a.send(:initialize, [size]) }
    fiber.resume while fiber.alive?
    assert_equal((0...8).map(&:to_f), a.to_a)
  end

  def test_initialize_refuses_a_held_array_before_reading_the_shape
    a = Numo::DFloat.new(4).seq
    read = false
    size = Object.new
    size.define_singleton_method(:to_int) do
      read = true
      4
    end
    a.each_with_index do |_, i|
      assert_raises(RuntimeError) { a.send(:initialize, [size]) } if i.zero?
    end
    refute(read)
  end

  def test_an_element_cannot_free_the_robject_array_its_operation_walks
    a = Numo::RObject.new(4).store([1, 2, 3, 4])
    frees = Object.new
    frees.define_singleton_method(:+) do |_|
      a.free
      1
    end
    a[0] = frees
    assert_equal([1, 3, 4, 5], (a + 1).to_a)
    assert_equal(frees, a[0])
    assert_equal([2, 3, 4], a[1..3].to_a)
  end

  def test_the_hold_on_an_array_lasts_as_long_as_its_loops
    a = Numo::DFloat.new(4).seq
    a.each do |x|
      a.each { nil }
      assert_raises(RuntimeError) { a.send(:initialize, [4]) } if x.zero?
    end
    assert_raises(IndexError) { a.each { |x| raise IndexError if x == 1 } }
    fiber = Fiber.new { a.each { Fiber.yield } }
    fiber.resume
    assert_raises(RuntimeError) { a.send(:initialize, [4]) }
    a.free
    assert_equal([0.0, 1.0, 2.0, 3.0], a.to_a)
    fiber.resume while fiber.alive?
    a.send(:initialize, [4])
    a.free
    assert_raises(RuntimeError) { a.to_a }
  end

  def test_a_loop_keeps_the_string_an_array_shares_when_a_write_copies_it
    script = <<~RUBY
      require "numo/narray"
      def make(source)
        string = [1.0, 2.0].pack("d*").freeze
        source[:string] = string
        Numo::DFloat.from_binary(string)
      end
      source = ObjectSpace::WeakMap.new
      a = make(source)
      alive = []
      a.each_with_index do |_, i|
        next unless i.zero?
        a[0] = 9
        GC.start
        alive << source.key?(:string)
      end
      print [alive, a.to_a].inspect
    RUBY
    assert_equal('[[true], [9.0, 2.0]]', run_ruby_in_child(script))
  end

  def test_writes_and_a_larger_shape_let_go_of_the_string_an_array_shared
    values = [1.0, 2.0]
    %i[fill inplace_add grow].each do |write|
      string = values.pack('d*')
      string.instance_variable_set(:@unshareable, Thread.current)
      a = Numo::DFloat.from_binary(string.freeze)
      case write
      when :fill then a.fill(0)
      when :inplace_add then a.inplace + 1
      when :grow then a.send(:initialize, [4096])
      end
      assert_predicate(Ractor.make_shareable(a), :frozen?, write.to_s)
    end
  end

  # The GC finds objects through stale stack slots, which the rest of a test run
  # leaves behind, so what it collects is checked in a fresh process.
  def run_ruby_in_child(script)
    includes = $LOAD_PATH.map { |p| "-I#{p}" }
    out_r, out_w = IO.pipe
    err_r, err_w = IO.pipe
    pid = Process.spawn(RbConfig.ruby, *includes, '-e', script, out: out_w, err: err_w)
    out_w.close
    err_w.close
    readers = [out_r, err_r].map { |r| Thread.new { r.read } }
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + 60
    until Process.waitpid(pid, Process::WNOHANG)
      if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
        Process.kill('KILL', pid)
        Process.waitpid(pid)
        readers.each(&:kill)
        flunk('the child did not finish in 60 seconds')
      end
      sleep 0.05
    end
    output, errors = readers.map(&:value)
    assert_predicate(Process.last_status, :success?, errors)
    output
  end

  def test_an_operation_gives_back_its_holds_before_extracting_its_results
    a = Numo::Int64[2**62, (2**62) + 5]
    GC.stress = true
    results = Array.new(3) { a.minmax }
    GC.stress = false
    assert_equal([[2**62, (2**62) + 5]] * 3, results)
  ensure
    GC.stress = false
  end

  def test_a_store_lets_go_of_each_row_once_it_is_read
    row = Numo::DFloat[1, 2]
    dst = Numo::DFloat.new(2, 2)
    frees = Class.new(Numeric) do
      define_method(:to_f) do
        row.free
        3.0
      end
    end
    dst.store([row, [frees.new, 4.0]])
    assert_equal([[1.0, 2.0], [3.0, 4.0]], dst.to_a)
    assert_raises(RuntimeError) { row.to_a }
  end

  def test_store_binary_copies_a_frozen_string_into_an_array_a_loop_is_walking
    a = Numo::DFloat.new(4).seq
    bytes = [10.0, 20.0, 30.0, 40.0].pack('d*').freeze
    seen = []
    a.each do |x|
      seen << x
      a.store_binary(bytes) if x.zero?
    end
    assert_equal([0.0, 20.0, 30.0, 40.0], seen)
    a[0] = 1
    assert_equal([1.0, 20.0, 30.0, 40.0], a.to_a)
    assert_equal([10.0, 20.0, 30.0, 40.0], bytes.unpack('d*'))
  end

  def test_reshape_unfixed_dimension
    a = Numo::DFloat.new(6).seq
    assert_equal([2, 3], a.reshape(2, nil).shape)
    assert_equal([2, 3], a.reshape(nil, 3).shape)
    assert_raises(ArgumentError) { a.reshape(4, nil) }
    assert_raises(ArgumentError) { a.reshape(nil, nil) }
  end

  def test_operation_error_dtype_mismatch
    a = Numo::DFloat[1, 2, 3]
    b = Numo::Int32[4, 5, 6]
    result = a + b
    assert_kind_of(Numo::DFloat, result)
    assert_equal(Numo::DFloat[5, 7, 9], result)
  end

  def test_store_of_an_robject_subclass_is_element_wise
    subclass = Class.new(Numo::RObject)
    a = subclass.new(6).allocate.store([1, 2, 3, 4, 5, 6])

    assert_equal([1, 2, 3, 4, 5, 6], a.dup.to_a)
    assert_equal(subclass, a.dup.class)
    assert_equal([[1, 2, 3], [4, 5, 6]], a.reshape(2, 3).to_a)
    assert_equal([[1, 4], [2, 5], [3, 6]], a.reshape(2, 3).transpose.to_a)
    assert_equal([2, 3, 4, 5, 6, 7], (a + 1).to_a)
    assert_equal(21, a.sum)
    assert_equal([0, 0, 1, 0, 0, 0], a.eq(3).to_a)
    assert_equal([1, 2, 3, 4, 5, 6], Numo::RObject.cast(a).to_a)

    assert_equal([0.0, 1.0, 2.0], Numo::RObject.new(3).store(Numo::DFloat[0, 1, 2]).to_a)
    assert_equal(%w[x x x], Numo::RObject.new(3).store(+'x').to_a)
    assert_equal([1, 2, 3], Numo::RObject.new(3).store([1, 2, 3]).to_a)
  end

  def test_shape_error_on_binary_operations
    a = Numo::DFloat[1, 2, 3]
    b = Numo::DFloat[1, 2]
    assert_raises(Numo::NArray::ShapeError) { a + b }
    assert_raises(Numo::NArray::ShapeError) { a - b }
    assert_raises(Numo::NArray::ShapeError) { a * b }
    assert_raises(Numo::NArray::ShapeError) { a / b }
  end

  def test_shape_error_on_comparison
    a = Numo::DFloat[1, 2, 3]
    b = Numo::DFloat[1, 2]
    assert_raises(Numo::NArray::ShapeError) { a.eq(b) }
    assert_raises(Numo::NArray::ShapeError) { a.ne(b) }
    assert_raises(Numo::NArray::ShapeError) { a.gt(b) }
    assert_raises(Numo::NArray::ShapeError) { a.ge(b) }
    assert_raises(Numo::NArray::ShapeError) { a.lt(b) }
    assert_raises(Numo::NArray::ShapeError) { a.le(b) }
  end

  def test_shape_error_on_2d_binary_operations
    a = Numo::DFloat[[1, 2], [3, 4]]
    b = Numo::DFloat[[1, 2, 3], [4, 5, 6]]
    assert_raises(Numo::NArray::ShapeError) { a + b }
    assert_raises(Numo::NArray::ShapeError) { a * b }
  end

  def test_zero_division_error_in_operations
    INTEGER_TYPES.each do |dtype|
      a = dtype[1, 2, 3]
      assert_raises(ZeroDivisionError) { a / dtype[0, 1, 1] }
      assert_raises(ZeroDivisionError) { a % dtype[1, 0, 1] }
    end
    UNSIGNED_INTEGER_TYPES.each do |dtype|
      a = dtype[1, 2, 3]
      assert_raises(ZeroDivisionError) { a / dtype[0, 1, 1] }
      assert_raises(ZeroDivisionError) { a % dtype[1, 0, 1] }
    end
  end

  def test_zero_division_error_on_unaligned_arrays
    ops = %i[/ %]
    [*INTEGER_TYPES, *UNSIGNED_INTEGER_TYPES].each do |dtype|
      # An array shares a frozen String, so an offset of 1 leaves its data unaligned,
      # except for the 8 bit types.
      unaligned = lambda do |*values|
        a = dtype.new(values.size)
        a.store_binary("\0#{dtype[*values].to_binary}".freeze, 1)
        a
      end
      ops.each do |op|
        assert_raises(ZeroDivisionError) { unaligned[1, 6, 7].public_send(op, 0) }
        assert_raises(ZeroDivisionError) { unaligned[1, 6, 7].public_send(op, dtype[1, 0, 2]) }
        assert_raises(ZeroDivisionError) { dtype[1, 6, 7].public_send(op, unaligned[1, 0, 2]) }
        assert_equal(0, unaligned[1, 6, 7][1...1].public_send(op, 0).size)
      end
      assert_raises(ZeroDivisionError) { unaligned[1, 6, 7].divmod(0) }
      assert_equal([[0, 3, 3], [1, 0, 1]], unaligned[1, 6, 7].divmod(2).map(&:to_a))
      assert_equal([0, 3, 3], (unaligned[1, 6, 7] / 2).to_a)
      assert_equal([1, 0, 1], (unaligned[1, 6, 7] % 2).to_a)
      assert_equal([1, 3, 2], (dtype[1, 6, 7] / unaligned[1, 2, 3]).to_a)
      assert_equal([0, 0, 1], (dtype[1, 6, 7] % unaligned[1, 2, 3]).to_a)
    end
  end

  def test_division_and_shift_of_empty_arrays
    ops = %i[/ % << >>]
    [*INTEGER_TYPES, *UNSIGNED_INTEGER_TYPES, Numo::RObject].each do |dtype|
      ops.each do |op|
        assert_equal(0, dtype[].public_send(op, dtype[]).size)
        assert_equal(0, dtype.new(2, 0).public_send(op, dtype.new(2, 0)).size)
        assert_equal(0, dtype.new(3).seq(1).public_send(op, dtype.new(0, 1)).size)
        assert_equal(0, dtype[].inplace.public_send(op, dtype[]).size)
      end
      assert_equal(0, (dtype[] / 0).size)
      assert_equal(0, (dtype[] % 0).size)
      assert_raises(ZeroDivisionError) { dtype[7] / 0 }
      assert_raises(ZeroDivisionError) { dtype[7] % 0 }
      assert_raises(ZeroDivisionError) { dtype[7, 8, 9] / 0 }
      assert_raises(ZeroDivisionError) { dtype[7, 8, 9] % 0 }
    end
    assert_equal(0, (Numo::RObject[] / false).size)
    assert_equal(0, (Numo::RObject[] % false).size)
  end

  def test_division_of_the_minimum_integer_by_minus_one
    INTEGER_TYPES.each do |dtype|
      min = dtype::MIN
      a = dtype[min, 6]
      assert_equal(dtype[min, -6], a / -1)
      assert_equal(dtype[0, 0], a % -1)
      assert_equal([dtype[min, -6], dtype[0, 0]], a.divmod(-1))
      assert_equal(dtype[min, 3], a / dtype[-1, 2])
      assert_equal(dtype[0, 0], a % dtype[-1, 2])
      assert_equal(dtype[[min, min], [-6, -6]], dtype[[min, 6], [min, 6]].transpose / -1)
      assert_equal(dtype[min / 2, 3], a / 2)
      assert_equal(dtype[-2, 0], a % 3)
      assert_equal([dtype[-(min.abs / 3), 2], dtype[-2, 0]], a.divmod(3))
      assert_equal(dtype[min, -6], a.inplace / -1)
      assert_equal(dtype[min, -6], a)
    end
  end

  def test_robject_divmod_checks_what_divmod_returns
    with_divmod = lambda do |result|
      o = Object.new
      o.define_singleton_method(:divmod) { |_| result }
      o
    end
    [12_345, 'ab', nil, [], [1]].each do |result|
      e = assert_raises(TypeError) { Numo::RObject[with_divmod.call(result)].divmod(3) }
      assert_equal('divmod must return an Array of quotient and remainder', e.message)
    end
    good = with_divmod.call([7, 8])
    assert_raises(TypeError) { Numo::RObject[good, with_divmod.call([1]), good].divmod(3) }
    expected = [Numo::RObject[7], Numo::RObject[8]]
    assert_equal(expected, Numo::RObject[good].divmod(3))
    assert_equal(expected, Numo::RObject[with_divmod.call([7, 8, 9])].divmod(3))
    assert_equal(expected, Numo::RObject[with_divmod.call([7, 8].freeze)].divmod(3))
    assert_equal(expected, Numo::RObject[with_divmod.call(Class.new(Array)[7, 8])].divmod(3))
    pair = Object.new
    pair.define_singleton_method(:to_ary) { [7, 8] }
    assert_equal(expected, Numo::RObject[with_divmod.call(pair)].divmod(3))
  end

  def test_cast_error_on_invalid_conversion
    a = Numo::DFloat[1.5, 2.5, 3.5]
    assert_raises(Numo::NArray::CastError) { a.store(Numo::DComplex[1 + 2i, 3 + 4i, 5 + 6i]) }
  end

  def test_empty_array_operations
    TYPES.each do |dtype|
      a = dtype[]
      b = dtype[]
      assert_equal(dtype[], a + b)
      assert_equal(dtype[], a - b)
      assert_equal(dtype[], a * b)
    end
  end

  def test_empty_array_aggregation
    (TYPES - [Numo::SComplex, Numo::DComplex, Numo::RObject]).each do |dtype|
      a = dtype[]
      assert_raises(Numo::NArray::ShapeError) { a.sum }
      assert_raises(Numo::NArray::ShapeError) { a.prod }
      assert_raises(Numo::NArray::ShapeError) { a.min }
      assert_raises(Numo::NArray::ShapeError) { a.max }
      assert_raises(Numo::NArray::ShapeError) { a.mean }
    end
  end

  def test_flatten_of_an_empty_view
    a = Numo::Int64.new(4, 3).seq
    rows = a[true, 0].gt(100).where

    assert_equal([0], a[rows, true].flatten.shape)
    assert_equal([0], a[true, rows].flatten.shape)
    assert_equal([0], a[2..1, :reverse].flatten.shape)
    assert_equal([0], a[2...2, (0..2).step(2)].flatten.shape)
    assert_equal([0], a[rows, true].flatten.flatten.shape)
    assert_equal([0], a.gt(4)[[], true].flatten.shape)
    assert_equal([0], Numo::RObject.cast(a)[[], true].flatten.shape)
    assert_equal(Numo::Int64[9, 10, 11, 3, 4, 5], a[[3, 1], true].flatten)

    b = Numo::Int64.new(2, 4096).seq

    assert_equal([0], b[[], true].flatten.shape)
    assert_equal([0], b[1..0, :reverse].flatten.shape)
  end

  def test_argument_error_for_invalid_shape
    assert_raises(ArgumentError) { Numo::DFloat.new(1, 2, -3) }
  end

  def test_expand_dims_rejects_exceeding_the_maximum_dimension
    a = Numo::DFloat.new(*([1] * 62)).seq

    assert_equal(62, a.ndim)
    assert_raises(Numo::NArray::DimensionError) { a.expand_dims(0) }
    assert_raises(Numo::NArray::DimensionError) { a.expand_dims(-1) }
    assert_equal(62, a.ndim)

    b = Numo::DFloat.new(*([1] * 61)).seq

    assert_equal(62, b.expand_dims(0).ndim)
  end

  def test_new_rejects_shape_whose_element_count_overflows
    assert_raises(RangeError) { Numo::Int8.new((2**62) + 1, 4) }
    assert_raises(RangeError) { Numo::DFloat.new(2**32, 2**32) }
    assert_raises(RangeError) { Numo::Bit.new((2**62) + 1, 4) }
    assert_raises(RangeError) { Numo::DFloat.zeros(2**40, 2**40, 2**40) }

    assert_equal(0, Numo::DFloat.new(0, 2**62).size)
    assert_equal([3, 4], Numo::DFloat.zeros(3, 4).shape)
  end

  def test_allocate_rejects_a_size_whose_byte_count_overflows
    assert_raises(ArgumentError) { Numo::DFloat.new((2**61) + 4).allocate }
    assert_raises(ArgumentError) { Numo::DComplex.new((2**60) + 4).allocate }
    assert_raises(ArgumentError) { Numo::RObject.new((2**61) + 4).allocate }
    assert_raises(ArgumentError) { Numo::Int32.new((2**62) + 4).seq }
  end

  def test_zero_dimensional_view_is_contiguous
    a = Numo::DFloat.cast(3.5)
    bin = [3.5].pack('d')

    assert_predicate(a.view, :contiguous?)
    assert_equal(bin, a.view.to_binary)
    assert_equal(bin, a.transpose.to_binary)
    assert_equal(bin, a.flatten.to_binary)
    assert_equal([1, [], 0, bin], a.view.marshal_dump)
    assert_equal(a, Marshal.load(Marshal.dump(a.view)))

    assert_equal([1, [], 0, [:sym]], Numo::RObject.cast(:sym).view.marshal_dump)
  end

  def test_reshape_bang_on_a_zero_dimensional_view
    a = Numo::DFloat.cast(3.5)

    assert_equal([3.5], a.view.reshape!(1).to_a)
    assert_equal([[3.5]], a.view.reshape!(1, 1).to_a)
  end

  def test_complex_conj
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      a = dtype[1 + 2i, 3 - 4i, 0 + 0i, -5 + 6i]
      conj_a = a.conj
      assert_kind_of(dtype, conj_a)
      assert_equal(dtype[1 - 2i, 3 + 4i, 0 - 0i, -5 - 6i], conj_a)
      assert_equal(a, a.conj.conj)
    end
  end

  def test_complex_real
    a = Numo::DComplex[1 + 2i, 3 - 4i, 0 + 0i, -5 + 6i]
    real_a = a.real
    assert_kind_of(Numo::DFloat, real_a)
    assert_equal(Numo::DFloat[1, 3, 0, -5], real_a)

    a = Numo::SComplex[1 + 2i, 3 - 4i, 0 + 0i, -5 + 6i]
    real_a = a.real
    assert_kind_of(Numo::SFloat, real_a)
    assert_equal(Numo::SFloat[1, 3, 0, -5], real_a)
  end

  def test_complex_imag
    a = Numo::DComplex[1 + 2i, 3 - 4i, 0 + 0i, -5 + 6i]
    imag_a = a.imag
    assert_kind_of(Numo::DFloat, imag_a)
    assert_equal(Numo::DFloat[2, -4, 0, 6], imag_a)

    a = Numo::SComplex[1 + 2i, 3 - 4i, 0 + 0i, -5 + 6i]
    imag_a = a.imag
    assert_kind_of(Numo::SFloat, imag_a)
    assert_equal(Numo::SFloat[2, -4, 0, 6], imag_a)
  end

  def test_complex_real_setter
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      a = dtype[1 + 2i, 3 + 4i]
      a.real = 10
      assert_equal(dtype[10 + 2i, 10 + 4i], a)

      a = dtype[1 + 2i, 3 + 4i]
      a.real = [10, 20]
      assert_equal(dtype[10 + 2i, 20 + 4i], a)
    end
  end

  def test_complex_imag_setter
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      a = dtype[1 + 2i, 3 + 4i]
      a.imag = 10
      assert_equal(dtype[1 + 10i, 3 + 10i], a)

      a = dtype[1 + 2i, 3 + 4i]
      a.imag = [10, 20]
      assert_equal(dtype[1 + 10i, 3 + 20i], a)
    end
  end

  def test_complex_im
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      a = dtype[1 + 2i, 3 - 4i]
      result = a.im
      assert_kind_of(dtype, result)
      assert_equal(dtype[-2 + 1i, 4 + 3i], result)
    end
  end

  def test_complex_angle
    a = Numo::DComplex[1 + 0i, 0 + 1i, -1 + 0i, 0 - 1i]
    angle = a.angle
    assert_kind_of(Numo::DFloat, angle)
    assert_in_delta(0.0, angle[0], 1e-10)
    assert_in_delta(Math::PI / 2, angle[1], 1e-10)
    assert_in_delta(Math::PI, angle[2], 1e-10)
    assert_in_delta(-Math::PI / 2, angle[3], 1e-10)

    a = Numo::SComplex[1 + 0i, 0 + 1i, -1 + 0i, 0 - 1i]
    angle = a.angle
    assert_kind_of(Numo::SFloat, angle)
    assert_in_delta(0.0, angle[0], 1e-6)
    assert_in_delta(Math::PI / 2, angle[1], 1e-6)
  end

  def test_complex_conj_of_purely_real
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      a = dtype[1 + 0i, 2 + 0i, 3 + 0i]
      assert_equal(a, a.conj)
    end
  end

  def test_complex_conj_of_purely_imaginary
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      a = dtype[0 + 1i, 0 + 2i, 0 + 3i]
      conj_a = a.conj
      assert_equal(dtype[0 - 1i, 0 - 2i, 0 - 3i], conj_a)
      assert_equal(-a, conj_a)
    end
  end

  def test_complex_conj_preserves_operations
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      a = dtype[1 + 2i, 3 + 4i]
      b = dtype[5 + 6i, 7 + 8i]
      assert_equal((a + b).conj, a.conj + b.conj)
      assert_equal((a * b).conj, a.conj * b.conj)
    end
  end

  def test_complex_2d_real_imag
    a = Numo::DComplex[[1 + 2i, 3 + 4i], [5 + 6i, 7 + 8i]]
    assert_equal(Numo::DFloat[[1, 3], [5, 7]], a.real)
    assert_equal(Numo::DFloat[[2, 4], [6, 8]], a.imag)
    assert_equal(Numo::DComplex[[1 - 2i, 3 - 4i], [5 - 6i, 7 - 8i]], a.conj)
  end

  def test_complex_real_imag_of_zero
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      a = dtype[0 + 0i, 0 + 0i]
      assert_equal(0, a.real.sum)
      assert_equal(0, a.imag.sum)
    end
  end

  def test_complex_abs_angle_roundtrip
    [Numo::DComplex, Numo::SComplex].each do |dtype|
      a = dtype[1 + 2i, 3 - 4i, -5 + 6i]
      mag = a.abs
      angle = a.angle
      reconstructed = mag * (Numo::NMath.cos(angle) + (Numo::NMath.sin(angle) * 1i))
      a.each_with_index do |expected, i|
        assert_in_delta(expected.real, reconstructed[i].real, 1e-6)
        assert_in_delta(expected.imag, reconstructed[i].imag, 1e-6)
      end
    end
  end
end
