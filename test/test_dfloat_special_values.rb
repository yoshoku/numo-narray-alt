# frozen_string_literal: true

require_relative 'test_helper'

class NArraySpecialValuesTest < NArrayTestBase
  def test_robject_power_with_integer_exponents
    values = Numo::RObject[2, 3]
    assert_equal(Numo::RObject[4, 9], values ** 2)
    assert_equal(Numo::RObject[8, 9], values ** Numo::Int32[3, 2])
  end

  def test_dcomplex_compensated_sum_with_nan_handling
    values = Numo::DComplex[Complex(1, 2), Complex(3, -1), Complex(-2, 0.5)]
    assert_equal(Complex(2, 1.5), values.kahan_sum)

    values[2] = Complex(Float::NAN, 0)
    assert_equal(Complex(4, 1), values.kahan_sum(nan: true))
  end

  def test_floating_dtypes_expose_nan_infinity_and_machine_epsilon
    # NumPy 2.4.6: np.finfo(dtype).eps for float32/complex64 and float64/complex128.
    epsilons = {
      Numo::SFloat => 1.1920928955078125e-7,
      Numo::SComplex => 1.1920928955078125e-7,
      Numo::DFloat => 2.220446049250313e-16,
      Numo::DComplex => 2.220446049250313e-16,
    }
    epsilons.each do |dtype, epsilon|
      assert_equal(epsilon, dtype::EPS)
      assert_equal(dtype::EPSILON, dtype::EPS)
      assert(dtype::NAN.nan?)
      assert_equal(1, dtype::INF.infinite?)
      assert(dtype[dtype::NAN].isnan.all?)
      assert(dtype[dtype::INF].isposinf.all?)
    end
  end

  def test_numo_dfloat_special_values_preserve_their_binary64_encodings
    encodings = {
      POSITIVE_INFINITY:   0x7ff0000000000000,
      NEGATIVE_INFINITY:   0xfff0000000000000,
      NAN:                 0x7ff8000000000000,
      NOT_AVAILABLE:       0x7ff8000000000001,
      NOT_APPLICABLE:      0x7ff8000000000002,
      NOT_INITIALIZED:     0x7ff8000000000003,
      NOT_REPORTED:        0x7ff8000000000004,
      INVALID_MEASUREMENT: 0x7ff8000000000005,
      WITHHELD:            0x7ff8000000000006,
    }
    values = encodings.keys.map { |name| Numo::DFloat.const_get(name) }

    assert(values.all? { |value| value.is_a?(Float) })
    assert_equal(1, values[0].infinite?)
    assert_equal(-1, values[1].infinite?)
    assert(values.drop(2).all?(&:nan?))

    array = Numo::DFloat[*values]
    assert_equal(encodings.values, array.to_binary.unpack("Q*"))

    extracted = values.each_index.map { |index| array[index] }
    assert_equal(encodings.values, extracted.pack("G*").unpack("Q>*"))

    assigned = Numo::DFloat.zeros(values.size)
    values.each_with_index { |value, index| assigned[index] = value }
    assert_equal(encodings.values, assigned.to_binary.unpack("Q*"))
  end
end
