# frozen_string_literal: true

require 'stringio'
require_relative 'rbon/dump'
require_relative 'rbon/load'

# RBON (Ruby Object Notation) dumps and loads restricted Ruby data structures.
module RBON
  VERSION = '1.0.261217'

  # Dumps Items to an RBON String or IO.
  # :reek:LongParameterList
  def self.dump(object, io: StringIO.new, tab: '  ',
                max_depth: Dump::DEFAULT_MAX_DEPTH)
    Dump.new(tab: tab, max_depth: max_depth).dump(object, io: io)
  end

  # Loads Items from an RBON String or IO.
  def self.load(io, max_depth: Load::DEFAULT_MAX_DEPTH)
    Load.new(max_depth: max_depth).load(io)
  end
end
