# frozen_string_literal: true

require 'stringio'
require_relative 'rbon/dump'
require_relative 'rbon/load'

# RBON (Ruby Object Notation) dumps and loads restricted Ruby data structures.
module RBON
  VERSION = '1.0.261218'

  # Dumps Items to an RBON String or IO.
  # rubocop: disable-next Metrics/ParameterLists
  # :reek:LongParameterList
  def self.dump(object,
                io: StringIO.new,
                tab: '  ',
                max_depth: Dump::DEFAULT_MAX_DEPTH,
                max_line_length: Dump::DEFAULT_MAX_LINE_LENGTH,
                max_lines: Dump::DEFAULT_MAX_LINES,
                max_key_length: Dump::DEFAULT_MAX_KEY_LENGTH,
                max_int: Dump::DEFAULT_MAX_INT)
    Dump.new(tab:, max_depth:, max_line_length:,
             max_lines:, max_key_length:, max_int:)
        .dump(object, io:)
  end

  # Loads Items from an RBON String or IO.
  def self.load(io, max_depth: Load::DEFAULT_MAX_DEPTH)
    Load.new(max_depth:).load(io)
  end
end
