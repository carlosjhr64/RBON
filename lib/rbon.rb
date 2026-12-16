# frozen_string_literal: true

require 'stringio'
require_relative 'rbon/dump'
require_relative 'rbon/load'

# RBON (Ruby Object Notation) dumps and loads restricted Ruby data structures.
module RBON
  VERSION = '0.2.261216'

  # Dumps Items to an RBON String or IO.
  def self.dump(...) = Dump.new.dump(...)

  # Loads Items from an RBON String or IO.
  def self.load(...) = Load.new.load(...)
end
