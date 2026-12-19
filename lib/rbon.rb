# frozen_string_literal: true

require 'stringio'
require_relative 'rbon/dump'
require_relative 'rbon/load'

# RBON (Ruby Object Notation) dumps and loads restricted Ruby data structures.
module RBON
  VERSION = '2.0.261219'

  # Dumps Items to an RBON String or IO.
  def self.dump(object, io: StringIO.new, **)
    Dump.new(**).dump(object, io:)
  end

  # Loads Items from an RBON String or IO.
  def self.load(io, **)
    Load.new(**).load(io)
  end
end
