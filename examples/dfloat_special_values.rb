# frozen_string_literal: true

require 'numo/narray'

names = %i[
  POSITIVE_INFINITY NEGATIVE_INFINITY NAN NOT_AVAILABLE NOT_APPLICABLE
  NOT_INITIALIZED NOT_REPORTED INVALID_MEASUREMENT WITHHELD
]

values = Numo::DFloat.cast(names.map { |name| Numo::DFloat.const_get(name) })
restored = Numo::DFloat.from_binary(values.to_binary, values.shape)
encodings = restored.to_binary.unpack('Q*')

row = "%<name>-20s  %<encoding>-18s  %<nan>-5s  %<sign>s\n"
printf row, name: 'Constant', encoding: 'Encoding', nan: 'NaN?', sign: 'Infinity sign'
names.each_with_index do |name, index|
  value = restored[index]
  printf row, name: name, encoding: format('0x%<bits>016x', bits: encodings[index]), nan: value.nan?,
              sign: value.infinite?.inspect
end
