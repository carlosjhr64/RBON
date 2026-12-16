# rubocop:disable Style/FrozenStringLiteralComment, Style/MutableConstant

require 'stringio'
# :reek:IrresponsibleModule
module RBON
  VERSION = '0.2.261216'
  require_relative 'rbon/dump'
  require_relative 'rbon/load'

  # For simple String => Items conversions
  def self.load(...)
    Load.new.load(...)
  end

  # For simple Items => String conversions
  def self.dump(...)
    Dump.new.dump(...)
  end
end
# rubocop:enable Style/FrozenStringLiteralComment, Style/MutableConstant
