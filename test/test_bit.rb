# frozen_string_literal: true

require_relative 'test_helper'

class NArrayBitTest < NArrayTestBase
  def test_numo_bit # rubocop:disable Metrics/AbcSize, Metrics/MethodLength, Minitest/MultipleAssertions
    assert_operator(Numo::Bit, :<, Numo::NArray)

    [[proc { |tp, a| tp[*a] }, ''],
     [proc { |tp, a| tp[*a][true] }, '[true]'],
     [proc { |tp, a| tp[*a] }, '[0..-1]']].each do |init, _ref|
      # test "Numo::Bit,[0,1,1,0,1,0,0,1]#{ref}" do
      src = [0, 1, 1, 0, 1, 0, 0, 1]
      a = init.call(Numo::Bit, src)
      assert_equal(Numo::Bit.asarray(src), a)
      assert_equal(Numo::Bit[0, 0, 0, 0, 0, 0, 0, 0], a & 0)
      assert_equal(Numo::Bit.asarray(src), a & 1)
      assert_equal(Numo::Bit.asarray(src), a | 0)
      assert_equal(Numo::Bit[1, 1, 1, 1, 1, 1, 1, 1], a | 1)
      assert_equal(Numo::Bit.asarray(src.map { |x| x ^ 0 }), a ^ 0)
      assert_equal(Numo::Bit.asarray(src.map { |x| x ^ 1 }), a ^ 1)
      assert_equal(Numo::Bit.asarray(src.map { |x| 1 - x }), ~a)
      assert_equal(4, a.count_true)
      assert_equal(4, a.count_false)
      assert_equal(Numo::Int32[1, 2, 4, 7], a.where)
      assert_equal(Numo::Int32[[1, 2, 4, 7], [0, 3, 5, 6]], a.where2)
      assert_equal(Numo::Int32[2, 3, 5, 8], a.mask(Numo::DFloat[1, 2, 3, 4, 5, 6, 7, 8]))
      refute_predicate(a, :all?)
      assert_predicate(a, :any?)
      assert_predicate(a, :any?)
      formatted_a = a.format('%.1f')
      assert_kind_of(Numo::RObject, formatted_a)
      assert_equal(Numo::RObject['0.0', '1.0', '1.0', '0.0', '1.0', '0.0', '0.0', '1.0'], formatted_a)
      formatted_a = a.format_to_a('%.1f')
      assert_kind_of(Array, formatted_a)
      assert_equal(['0.0', '1.0', '1.0', '0.0', '1.0', '0.0', '0.0', '1.0'], formatted_a)
      assert_match(/Numo::Bit(\(view\))?#shape=\[8\]\n\[0, 1, 1, 0, 1, 0, 0, 1\]/, a.inspect)
      assert_equal(Numo::Bit[1, 1, 1, 1, 1, 1, 1, 1], a.fill(1))
      assert_equal(Numo::Bit[1, 1, 1, 1, 1, 1, 1, 1], a)
      assert_equal(Numo::Bit[0, 0, 0, 0, 0, 0, 0, 0], a.fill(0))
      assert_equal(Numo::Bit[0, 0, 0, 0, 0, 0, 0, 0], a)
    end

    [[proc { |tp, a| tp[*a] }, ''],
     [proc { |tp, a| tp[*a][true, 0..-1] }, '[true,true]']].each do |init, _ref|
      # test "Numo::Bit,[[0,1,1,0],[1,0,0,1]]#{ref}" do
      src = [[0, 1, 1, 0], [1, 0, 0, 1]]
      src.size
      a = init.call(Numo::Bit, src)
      assert_equal(0, a[5])
      assert_equal(1, a[-1])
      assert_equal(src[1][0], a[1, 0])
      assert_equal(src[1][1], a[1, 1])
      assert_equal(src[1][2], a[1, 2])
      assert_equal(Numo::Bit[0, 1], a[3..4])
      assert_equal(Numo::Bit[1, 1], a[0, 1..2])
      assert_equal(Numo::Bit.asarray(src[0]), a[0, :*])
      assert_equal(Numo::Bit.asarray(src[1]), a[1, :*])
      assert_equal(Numo::Bit[src[0][1], src[1][1]], a[:*, 1])
      assert_equal(4, a.count_true)
      assert_equal(4, a.count_false)
      assert_equal(Numo::Int32[1, 2, 4, 7], a.where)
      assert_equal(Numo::Int32[[1, 2, 4, 7], [0, 3, 5, 6]], a.where2)
      assert_equal(Numo::DFloat[2, 3, 5, 8], a.mask(Numo::DFloat[[1, 2, 3, 4], [5, 6, 7, 8]]))
      refute_predicate(a, :all?)
      assert_predicate(a, :any?)
      refute_predicate(a, :none?)
    end

    [[proc { |tp, a| tp[*a] }, '']].each do |init, _ref|
      # test "Numo::Bit,[]#{ref}" do
      src = []
      a = init.call(Numo::Bit, src)
      assert_equal(Numo::Bit.asarray(src), a)
      assert_equal(Numo::Bit[], a & 0)
      assert_equal(Numo::Bit.asarray(src), a & 1)
      assert_equal(Numo::Bit.asarray(src), a | 0)
      assert_equal(Numo::Bit[], a | 1)
      assert_equal(Numo::Bit.asarray(src.map { |x| x ^ 0 }), a ^ 0)
      assert_equal(Numo::Bit.asarray(src.map { |x| x ^ 1 }), a ^ 1)
      assert_equal(Numo::Bit.asarray(src.map { |x| 1 - x }), ~a)
      assert_equal(0, a.count_true)
      assert_equal(0, a.count_false)
      assert_empty(a.where)
      assert_equal([Numo::Int32[], Numo::Int32[]], a.where2)
      assert_empty(a.mask(Numo::DFloat[]))
      refute_predicate(a, :all?)
      refute_predicate(a, :any?)
      assert_predicate(a, :none?)
    end
  end

  def test_store_to_view
    n = 14
    x = Numo::Bit.zeros(n + 2, n + 2, 3)
    ~x[1..-2, 1..-2, 0].inplace # rubocop:disable Lint/Void
    assert_equal(n * n, x.where.size)

    x1 = Numo::Bit.ones(n, n)
    x0 = Numo::Bit.zeros(n, n)
    y0 = Numo::Bit.zeros(n + 2, n + 2)
    x = Numo::NArray.dstack([x1, x0, x0])
    y = Numo::NArray.dstack([y0, y0, y0])
    y[1..-2, 1..-2, true] = x
    assert_empty((~y[1..-2, 1..-2, 0]).where)
    assert_empty(y[true, true, 1].where)
  end

  def test_store_array_emptied_by_conversion
    emptier = Class.new do
      def initialize(ary) = @ary = ary

      def ==(_other)
        @ary.replace([])
        false
      end
    end
    ary = Array.new(8, 1)
    ary[0] = emptier.new(ary)

    assert_equal([1, 0, 0, 0, 0, 0, 0, 0], Numo::Bit.ones(8).store(ary).to_a)
  end

  def test_store_array_range_element_is_stored_once
    assert_equal([0, 1, 0, 0], Numo::Bit.zeros(4).store([(0...2)]).to_a)
    assert_equal([0] + ([1] * 63), Numo::Bit.cast([(0...64)]).to_a)
  end

  def test_store_array_fills_every_slot_after_a_range
    assert_equal([0, 1, 0, 0], Numo::Bit.ones(4).store([(0...2), 0, 0]).to_a)
  end

  def test_assign_nil
    x = Numo::RObject.cast([1, 2, 3])
    x[Numo::Bit.cast([0, 1, 0])] = nil
    assert_equal([1, nil, 3], x.to_a)
  end

  def test_index_by_bit_view
    a = Numo::DFloat.new(3, 3).seq
    bit = Numo::Bit[1, 0, 1]
    assert_equal([0.0, 6.0], a[bit, 0].to_a)
    assert_equal([0.0, 6.0], a[bit[0..2], 0].to_a)
    assert_equal([0.0, 6.0], a[bit[true], 0].to_a)
  end

  def test_flipud
    m = Numo::Bit.zeros(7, 7)
    m = m.flipud
    m[true, 1] = 1
    assert_equal(
      Numo::Bit[
        [0, 1, 0, 0, 0, 0, 0],
        [0, 1, 0, 0, 0, 0, 0],
        [0, 1, 0, 0, 0, 0, 0],
        [0, 1, 0, 0, 0, 0, 0],
        [0, 1, 0, 0, 0, 0, 0],
        [0, 1, 0, 0, 0, 0, 0],
        [0, 1, 0, 0, 0, 0, 0]
      ],
      m
    )
  end

  def test_all_and_any_with_a_reduce_mark
    b = Numo::Bit[[1, 1, 0], [1, 0, 0]]
    assert_equal(Numo::Bit[1, 0, 0], b[:sum, true].all?)
    assert_equal(Numo::Bit[1, 1, 0], b[:sum, true].any?)
    assert_equal(Numo::Bit[0, 0, 1], b[:sum, true].none?)
    assert_equal(Numo::Bit[1, 0, 0], b.transpose[true, :sum].all?)
    assert_equal(Numo::Bit[[1, 0, 0]], b[:sum, true].all?(keepdims: true))
    assert_instance_of(Numo::Bit, Numo::Bit[[1], [0]][:sum, true].all?)
    assert_equal(Numo::Bit[0], Numo::Bit[[1], [0]][:sum, true].all?)
    assert_instance_of(Numo::Bit, b.all?(axis: [0, 1]))
    assert_instance_of(Numo::Bit, b.any?(axis: [0, 1]))
    assert_same(false, b[:sum, :sum].all?)
    assert_same(true, b[:sum, :sum].any?)
    assert_same(true, Numo::Bit[[1, 1], [1, 1]][:sum, :sum].all?)
    assert_same(false, Numo::Bit[[0, 0], [0, 0]][:sum, :sum].any?)
    assert_same(true, Numo::Bit[[0, 0], [0, 0]][:sum, :sum].none?)
  end

  def test_mean
    m = Numo::Bit[[0, 1, 0, 1], [1, 0, 0, 1]]
    assert_in_delta(0.5, m.mean)
    assert_equal(Numo::DFloat[0.5, 0.5, 0, 1], m.mean(axis: 0))
    assert_equal(Numo::DFloat[0.5, 0.5], m.mean(axis: 1))
  end

  def test_var
    m = Numo::Bit[[0, 1, 0, 1], [1, 0, 0, 1]]
    assert_in_delta(0.2857143, m.var)
    assert_equal(Numo::DFloat[0.5, 0.5, 0, 0], m.var(axis: 0))
    m_var = m.var(axis: 1)
    assert_kind_of(Numo::DFloat, m_var)
    assert_equal(1, m_var.ndim)
    assert_equal(2, m_var.shape[0])
    assert_in_delta(0.3333333, m_var[0])
    assert_in_delta(0.3333333, m_var[1])
  end

  def test_stddev
    m = Numo::Bit[[0, 1, 0, 1], [1, 0, 0, 1]]
    assert_in_delta(0.5345225, m.stddev)
    m_stddev = m.stddev(axis: 0)
    assert_kind_of(Numo::DFloat, m_stddev)
    assert_equal(1, m_stddev.ndim)
    assert_equal(4, m_stddev.shape[0])
    assert_in_delta(0.7071068, m_stddev[0])
    assert_in_delta(0.7071068, m_stddev[1])
    assert_in_delta(0, m_stddev[2])
    assert_in_delta(0, m_stddev[3])
    m_stddev = m.stddev(axis: 1)
    assert_kind_of(Numo::DFloat, m_stddev)
    assert_equal(1, m_stddev.ndim)
    assert_equal(2, m_stddev.shape[0])
    assert_in_delta(0.5773503, m_stddev[0])
    assert_in_delta(0.5773503, m_stddev[1])
  end

  def test_rms
    m = Numo::Bit[[0, 1, 0, 1], [1, 0, 0, 1]]
    assert_in_delta(0.7071068, m.rms)
    m_rms = m.rms(axis: 0)
    assert_kind_of(Numo::DFloat, m_rms)
    assert_equal(1, m_rms.ndim)
    assert_equal(4, m_rms.shape[0])
    assert_in_delta(0.7071068, m_rms[0])
    assert_in_delta(0.7071068, m_rms[1])
    assert_in_delta(0, m_rms[2])
    assert_in_delta(1, m_rms[3])
    m_rms = m.rms(axis: 1)
    assert_kind_of(Numo::DFloat, m_rms)
    assert_equal(1, m_rms.ndim)
    assert_equal(2, m_rms.shape[0])
    assert_in_delta(0.7071068, m_rms[0])
    assert_in_delta(0.7071068, m_rms[1])
  end

  def test_stats_of_a_view_copied_to_a_buffer
    a = (Numo::Int32.new(4, 6, 5).seq % 7).lt(2)
    cases = [
      [a.transpose, {}],
      [a[1..2, 1..3, true], {}],
      [a[[3, 0, 1], true, true], {}],
      [a[[3, 0, 1], true, true], { axis: [0, 2] }],
      [a[0, 0, [0, 3]], {}],
      [a, { axis: [0, 2] }],
      [a.reshape(1, 120), {}],
      [a.reverse(0, 2), {}],
      [a.transpose, { axis: [0, 2] }]
    ]
    stats = %i[mean var stddev rms]
    cases.each_with_index do |(v, kw), i|
      d = Numo::DFloat.cast(v.copy)
      stats.each do |m|
        expected = Numo::DFloat.cast(d.public_send(m, **kw))
        actual = Numo::DFloat.cast(v.public_send(m, **kw))
        assert_equal(expected.shape, actual.shape, "#{m} of case #{i}")
        assert_operator((expected - actual).abs.max, :<, 1e-12, "#{m} of case #{i}")
      end
    end
    assert_in_delta(1.0, Numo::Bit.new(1000, 1000).fill(1).transpose.mean)
  end

  def test_fill_of_a_view_past_the_first_word
    a = Numo::Bit.new(4, 11).fill(0)
    a[[0, 3], true].fill(1)
    assert_equal(22, a.count_true)
    assert_equal([1, 0, 0, 1], a[true, 0].to_a)

    b = Numo::Bit.new(8, 9).fill(0)
    b[[3, 0, 5], true].fill(1)
    assert_equal(27, b.count_true)
    assert_equal([1, 0, 0, 1, 0, 1, 0, 0], b[true, 0].to_a)

    [0, 31, 32, 33, 64, 65, 100].each do |offset|
      c = Numo::Bit.new(200).fill(0)
      c[offset...(offset + 8)].fill(1)
      assert_equal((offset...(offset + 8)).to_a, c.where.to_a)
    end

    d = Numo::Bit.new(4, 11).fill(1)
    d[[1, 2], true].fill(0)
    assert_equal(22, d.count_true)
    assert_equal([1, 0, 0, 1], d[true, 0].to_a)
  end

  def test_write_to_an_empty_bit_array
    assert_equal([0, 3], Numo::Bit.zeros(0, 3).shape)
    assert_equal([0, 3], Numo::Bit.ones(0, 3).shape)
    assert_equal([0, 3], Numo::Bit.new(0, 3).fill(1).shape)
    assert_equal([0, 3], Numo::Bit.new(0, 3).dup.shape)
    assert_equal([0, 3], Numo::Bit.new(0, 3).store(Numo::Bit.new(0, 3)).shape)
    assert_equal([0, 3], Numo::Bit.new(0, 3).store([Numo::Bit[1, 0, 1]]).shape)

    m = Numo::DFloat.new(5, 3).seq > 4
    assert_equal([0, 3], m[3...3, true].dup.shape)
    assert_equal([0, 3], Marshal.load(Marshal.dump(m[3...3, true])).shape)
    m[3...3, true] = Numo::Bit.new(0, 3)
    assert_equal(10, m.count_true)

    assert_equal([0, 3, 4], Numo::Bit.new(2, 3, 4).fill(1)[1..0, [1, 1, 0], true].dup.shape)
  end

  def test_each_with_index
    actual = []
    Numo::Bit.cast(1).each_with_index { |x, *i| actual << [x, i] }
    assert_equal([[1, [0]]], actual)

    actual = []
    (Numo::DFloat.cast(1.5) > 0).each_with_index { |x, *i| actual << [x, i] }
    assert_equal([[1, [0]]], actual)

    a = Numo::Bit[[1, 0, 1], [0, 1, 1]]
    actual = []
    a.each_with_index { |x, *i| actual << [x, i] }
    assert_equal([[1, [0, 0]], [0, [0, 1]], [1, [0, 2]], [0, [1, 0]], [1, [1, 1]], [1, [1, 2]]], actual)

    actual = []
    a[true, 1..2].each_with_index { |x, *i| actual << [x, i] }
    assert_equal([[0, [0, 0]], [1, [0, 1]], [1, [1, 0]], [1, [1, 1]]], actual)

    actual = []
    a[[1, 0], [2, 0]].each_with_index { |x, *i| actual << [x, i] }
    assert_equal([[1, [0, 0]], [0, [0, 1]], [1, [1, 0]], [1, [1, 1]]], actual)
  end

  def test_swap_byte_on_a_bit_array_only_moves_the_endian_flag
    bits = [1, 0, 1, 1, 0, 0, 1, 0,
            1, 1, 0, 1, 0, 1, 1, 0,
            0, 0, 1, 1, 1, 0, 0, 1]
    a = Numo::Bit.cast(bits).reshape(3, 8)
    values = a.to_a

    s = a.swap_byte
    assert_equal(values, s.to_a)
    assert_predicate(s, :byte_swapped?)
    refute_predicate(s, :host_order?)
    refute_predicate(a, :byte_swapped?)
    refute_predicate(s.swap_byte, :byte_swapped?)
    assert_equal(values, a.hton.to_a)
    assert_equal(values, a.to_swapped.to_a)
    assert_same(a, a.to_host)
    assert_predicate(a.to_swapped.to_host, :host_order?)

    view = a[true, 2...6]
    assert_equal(view.to_a, view.swap_byte.to_a)
    assert_equal(values, a.to_a)

    x = a.inplace
    assert_same(x, x.swap_byte)
    assert_predicate(x, :byte_swapped?)
    assert_equal(values, x.to_a)
  end

  def test_swap_byte_on_a_large_bit_array_does_not_run_past_the_buffer
    script = <<~RUBY
      require "numo/narray"
      b = Numo::Bit.new(1 << 26).fill(1)
      done = %i[swap_byte hton to_network to_swapped].select do |m|
        Integer(b.send(m).count_true) == (1 << 26)
      end
      print done.join(",")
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
        flunk('swap_byte on a large bit array did not finish in 60 seconds')
      end
      sleep 0.05
    end
    assert_predicate(Process.last_status, :success?)
    assert_equal('swap_byte,hton,to_network,to_swapped', reader.value)
  end
end
