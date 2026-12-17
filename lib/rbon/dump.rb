# frozen_string_literal: true

require 'stringio'

module RBON
  # Serializes RBON Items into valid, human-readable Ruby syntax.
  class Dump
    # Raised when an unsupported value, invalid key, or cycle is encountered.
    class Error < StandardError
    end

    KEY_PATTERN = /\A[A-Za-z_]\w*[?!]?\z/
    TAB_PATTERN = /\A[ \t]*\z/
    DEFAULT_MAX_DEPTH = 16

    def initialize(tab: '  ', max_depth: DEFAULT_MAX_DEPTH)
      unless tab.is_a?(String) && TAB_PATTERN.match?(tab)
        raise ArgumentError, "Invalid tab: #{tab.inspect}"
      end

      @tab = tab
      @max_depth = max_depth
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

    def guard_cycle(object)
      id = object.object_id
      raise Error, 'Circular reference detected' unless @ancestors.add?(id)
      raise Error, 'Max nesting depth exceeded' if @ancestors.size > @max_depth

      yield
    ensure
      @ancestors.delete(id)
    end

    # :reek:FeatureEnvy
    def dump_string(string, indent)
      valid = string.ascii_only? ||
              (string.encoding == Encoding::UTF_8 && string.valid_encoding?)
      raise Error, 'Invalid UTF-8 String' unless valid

      text = string.lines.map(&:inspect).join(" +\n#{indent}")
      @io.print(text.empty? ? '""' : text)
    end

    def dump_array(array, indent)
      dump_block(array, indent, '[]') { traverse(it, "#{indent}#{@tab}") }
    end

    def traverse(object, indent)
      case object
      when Hash then dump_hash(object, indent)
      when Array then dump_array(object, indent)
      when String then dump_string(object, indent)
      else dump_scalar(object)
      end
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
      return if key.is_a?(Symbol) && KEY_PATTERN.match?(key)

      raise Error, "Bad #{label} #{key.class}: #{key.inspect}"
    end

    def dump_scalar(object)
      text = object.inspect
      case object
      when Symbol then dump_symbol(object, text)
      when Float then dump_float(object, text)
      when Integer, NilClass, TrueClass, FalseClass then @io.print(text)
      else raise Error, "Unsupported class #{object.class}: #{text}"
      end
    end

    def dump_symbol(symbol, text)
      validate_key(symbol, 'Symbol')
      @io.print(text)
    end

    def dump_float(float, text)
      raise Error, "Non-finite Float: #{text}" unless float.finite?

      @io.print(text)
    end
  end
end
