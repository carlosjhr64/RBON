# frozen_string_literal: true

require 'stringio'

# RBON (Ruby Object Notation) dumper.
module RBON
  # Serializes RBON Items into valid, human-readable Ruby syntax.
  class Dump
    # Raised when an unsupported value, invalid key, limit, or cycle occurs.
    class Error < StandardError
    end

    TAB_PATTERN = /\A[ \t]*\z/
    DEFAULTS = {
      max_depth: 10,
      max_line_length: 80,
      max_lines: 50,
      max_key_length: 24,
      max_int: (2**31) - 1
    }.freeze

    # Dumps object to io, returning the String for StringIO or nil otherwise.
    def dump(object, io: StringIO.new)
      IOPrint.new(io, @tab, @scalar).dump(object)
      io.is_a?(StringIO) ? io.string : nil
    end
    alias pretty_generate dump

    def initialize(tab: '  ', **limits)
      unless tab.is_a?(String) && TAB_PATTERN.match?(tab)
        raise ArgumentError, "Invalid tab: #{tab.inspect}"
      end

      @tab = tab
      @scalar = Scalar.new(**DEFAULTS, **limits)
    end
  end

  # Streams RBON containers and scalars to an IO with indentation and guards.
  # rubocop:disable-next Style/ClassAndModuleChildren
  class Dump::IOPrint
    def initialize(io, tab, scalar)
      @io = io
      @tab = tab
      @scalar = scalar
      @ancestors = Set.new
    end

    # Writes object followed by a trailing newline.
    def dump(object)
      traverse(object, '')
      @io.print("\n")
    end

    private

    def dump_pair(key, value, indent)
      @scalar.validate_key(key, 'Key')
      @io.print("#{key}: ")
      traverse(value, indent)
    end

    def traverse(object, indent)
      case object
      when Hash then dump_hash(object, indent)
      when Array then dump_array(object, indent)
      when String then @io.print(@scalar.format_string(object, indent))
      else @io.print(@scalar.format_scalar(object))
      end
    end

    def dump_hash(hash, indent)
      dump_block(hash, indent, '{}') { dump_pair(*it, "#{indent}#{@tab}") }
    end

    def dump_array(array, indent)
      dump_block(array, indent, '[]') { traverse(it, "#{indent}#{@tab}") }
    end

    def dump_block(items, indent, delimiters, &)
      guard_cycle(items) do
        return @io.print(delimiters) if items.empty?

        @io.print("#{delimiters[0]}\n")
        dump_entries(items, "#{indent}#{@tab}", &)
        @io.print("\n#{indent}#{delimiters[1]}")
      end
    end

    def dump_entries(items, indent)
      items.each_with_index do |entry, index|
        @io.print(index.zero? ? indent : ",\n#{indent}")
        yield(entry)
      end
    end

    def guard_cycle(object)
      id = object.object_id
      unless @ancestors.add?(id)
        raise Dump::Error, 'Circular reference detected'
      end

      @scalar.check_depth(@ancestors.size)
      yield
    ensure
      @ancestors.delete(id)
    end
  end

  # Validates RBON limits and formats scalar values for Dump::IOPrint.
  # rubocop:disable-next Style/ClassAndModuleChildren
  class Dump::Scalar
    KEY_PATTERN = /\A[A-Za-z_]\w*[?!]?\z/
    MAX_SNIPPET = 40

    # Immutable container for RBON::Dump validation limits.
    Limits = Data.define(
      :max_depth, :max_line_length, :max_lines, :max_key_length, :max_int
    )
    private_constant :Limits

    # Raises Dump::Error if nesting depth exceeds max_depth.
    def check_depth(depth)
      return if depth <= @limits.max_depth

      raise Dump::Error, 'Max nesting depth exceeded'
    end

    def initialize(**limits)
      @limits = Limits.new(**limits)
    end

    # Validates a Hash key or Symbol against KEY_PATTERN and max_key_length.
    # :reek:FeatureEnvy
    def validate_key(key, label)
      raise Dump::Error, "Bad #{label} #{key.class}" unless key.is_a?(Symbol)
      return if KEY_PATTERN.match?(key) && key.length <= @limits.max_key_length

      raise Dump::Error, "Bad #{label} Symbol: #{self.class.snippet(key.name)}"
    end

    # Validates and formats non-String scalar values.
    def format_scalar(object)
      case object
      when Symbol then format_symbol(object)
      when Float then format_float(object)
      when Integer then format_integer(object)
      when NilClass, TrueClass, FalseClass then object.inspect
      else raise Dump::Error, "Unsupported class #{object.class}"
      end
    end

    # Validates and formats a UTF-8 String with multi-line concatenation.
    def format_string(string, indent)
      check_encoding(string)
      return '""' if string.empty?

      lines = string.lines("\n")
      check_lines(lines, string)
      lines.map(&:inspect).join(" +\n#{indent}")
    end

    # Truncates and escapes text for safe error messages.
    def self.snippet(text)
      str = text.to_s
      (str.length > MAX_SNIPPET ? "#{str[0, MAX_SNIPPET]}..." : str).inspect
    end

    private

    def format_symbol(symbol)
      validate_key(symbol, 'Symbol')
      symbol.inspect
    end

    # :reek:FeatureEnvy
    def format_float(float)
      return float.inspect if float.finite?

      raise Dump::Error, "Non-finite Float: #{float}"
    end

    # :reek:FeatureEnvy
    def format_integer(integer)
      return integer.inspect if integer.abs <= @limits.max_int

      bits = integer.bit_length
      detail = bits > 256 ? "#{bits}-bit" : self.class.snippet(integer)
      raise Dump::Error, "Out of bounds Integer: #{detail}"
    end

    def check_lines(lines, string)
      if lines.size > @limits.max_lines
        raise Dump::Error, "Too many lines: #{self.class.snippet(string)}"
      end

      check_line_lengths(lines)
    end

    # :reek:FeatureEnvy
    def check_encoding(string)
      return if string.ascii_only?
      return if string.encoding == Encoding::UTF_8 && string.valid_encoding?

      raise Dump::Error, 'Invalid UTF-8 String'
    end

    def check_line_lengths(lines)
      too_long = lines.find do |line|
        line.delete_suffix("\n").length > @limits.max_line_length
      end
      return unless too_long

      raise Dump::Error, "Line too long: #{self.class.snippet(too_long)}"
    end
  end

  Dump.private_constant :IOPrint, :Scalar
end
