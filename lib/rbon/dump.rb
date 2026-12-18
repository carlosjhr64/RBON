# frozen_string_literal: true

require 'stringio'

module RBON
  # Serializes RBON Items into valid, human-readable Ruby syntax.
  # rubocop: disable-next Metrics/ClassLength
  # :reek:TooManyInstanceVariables
  # :reek:TooManyMethods
  # :reek:TooManyConstants
  class Dump
    # Raised when an unsupported value, invalid key, or cycle is encountered.
    class Error < StandardError
    end

    KEY_PATTERN = /\A[A-Za-z_]\w*[?!]?\z/
    TAB_PATTERN = /\A[ \t]*\z/
    DEFAULT_MAX_DEPTH = 14
    DEFAULT_MAX_LINE_LENGTH = 80
    DEFAULT_MAX_LINES = 50
    DEFAULT_MAX_KEY_LENGTH = 16
    DEFAULT_MAX_INT = (2**31) - 1

    # rubocop: disable-next Metrics
    # :reek:LongParameterList
    def initialize(tab: '  ',
                   max_depth: DEFAULT_MAX_DEPTH,
                   max_line_length: DEFAULT_MAX_LINE_LENGTH,
                   max_lines: DEFAULT_MAX_LINES,
                   max_key_length: DEFAULT_MAX_KEY_LENGTH,
                   max_int: DEFAULT_MAX_INT)
      unless tab.is_a?(String) && TAB_PATTERN.match?(tab)
        raise ArgumentError, "Invalid tab: #{tab.inspect}"
      end

      @tab = tab
      @max_depth = max_depth
      @max_line_length = max_line_length
      @max_lines = max_lines
      @max_key_length = max_key_length
      @max_int = max_int
      @io = nil
      @ancestors = Set.new
    end

    # Dumps object to io, returning the String for StringIO or nil otherwise.
    def dump(object, io: StringIO.new)
      @io = io
      traverse(object, '')
      @io.print("\n")
      io.is_a?(StringIO) ? io.string : nil
    ensure
      reset
    end
    alias pretty_generate dump

    private

    def reset
      @ancestors.clear
      @io = nil
    end

    # rubocop: disable-next Style/RedundantArgument
    # rubocop: disable-next Metrics
    # :reek:FeatureEnvy
    # :reek:TooManyStatements
    def dump_string(string, indent)
      valid = string.ascii_only? ||
              (string.encoding == Encoding::UTF_8 && string.valid_encoding?)
      raise Error, 'Invalid UTF-8 String' unless valid

      lines = string.lines("\n")
      if lines.size > @max_lines
        raise Error, "Too many lines: #{string.inspect[...37]}..."
      end
      if (too_long = lines.find { it.chomp("\n").length > @max_line_length })
        raise Error, "Line too long: #{too_long.inspect[...37]}..."
      end

      text = lines.map(&:inspect).join(" +\n#{indent}")
      @io.print(text.empty? ? '""' : text)
    end

    def guard_cycle(object)
      id = object.object_id
      raise Error, 'Circular reference detected' unless @ancestors.add?(id)
      raise Error, 'Max nesting depth exceeded' if @ancestors.size > @max_depth

      yield
    ensure
      @ancestors.delete(id)
    end

    def traverse(object, indent)
      case object
      when Hash then dump_hash(object, indent)
      when Array then dump_array(object, indent)
      when String then dump_string(object, indent)
      else dump_scalar(object)
      end
    end

    def dump_array(array, indent)
      dump_block(array, indent, '[]') { traverse(it, "#{indent}#{@tab}") }
    end

    def dump_hash(hash, indent)
      dump_block(hash, indent, '{}') { dump_pair(*it, "#{indent}#{@tab}") }
    end

    def dump_block(items, indent, delimiters, &)
      guard_cycle(items) do
        return @io.print(delimiters) if items.empty?

        @io.print("#{delimiters[0]}\n")
        dump_entries(items, "#{indent}#{@tab}", &)
        @io.print("\n#{indent}#{delimiters[1]}")
      end
    end

    def dump_pair(key, value, indent)
      validate_key(key, 'Key')
      @io.print("#{key}: ")
      traverse(value, indent)
    end

    def dump_entries(items, indent)
      items.each_with_index do |entry, index|
        @io.print(index.zero? ? indent : ",\n#{indent}")
        yield(entry)
      end
    end

    # :reek:FeatureEnvy
    def validate_key(key, label)
      return if key.is_a?(Symbol) &&
                KEY_PATTERN.match?(key) &&
                key.length <= @max_key_length

      raise Error, "Bad #{label} #{key.class}: #{key.inspect[...37]}..."
    end

    def dump_scalar(object)
      case object
      when Symbol then dump_symbol(object)
      when Float then dump_float(object)
      when Integer then dump_integer(object)
      when NilClass, TrueClass, FalseClass
        @io.print(object.inspect)
      else raise Error, "Unsupported class #{object.class}"
      end
    end

    def dump_symbol(symbol)
      validate_key(symbol, 'Symbol')
      @io.print(symbol.inspect)
    end

    # :reek:DuplicateMethodCall
    def dump_integer(integer)
      if integer.abs > @max_int
        raise Error, "Out of bounds Integer: #{integer.inspect[...37]}..."
      end

      @io.print(integer.inspect)
    end

    def dump_float(float)
      raise Error, "Non-finite Float: #{float}" unless float.finite?

      @io.print(float.inspect)
    end
  end
end
