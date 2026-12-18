# frozen_string_literal: true

require 'stringio'

# RBON (Ruby Object Notation) loader.
module RBON
  # Deserializes RBON text from a String or IO without using eval.
  class Load
    # Raised when RBON input contains invalid syntax, limits, or bad tokens.
    class Error < StandardError
    end

    DEFAULTS = {
      max_depth: 10,
      max_line_length: 80,
      max_lines: 50,
      max_key_length: 24,
      max_int: (2**31) - 1
    }.freeze

    def initialize(**limits)
      @scalar = Scalar.new(**DEFAULTS, **limits)
    end

    # Loads RBON Items from a String, IO, or StringIO.
    def load(io)
      lines = Scalar.read_lines(io)
      return nil if lines.empty?

      Parser.new(lines, @scalar).parse
    end
  end

  # Parses pre-filtered RBON lines into Ruby Arrays, Hashes, and scalars.
  # rubocop:disable-next Style/ClassAndModuleChildren
  class Load::Parser
    PATTERNS = {
      key: /\A([A-Za-z_]\w*[?!]?):\s*(.*)\z/,
      string: /\A"((?:[^"\\]|\\.)*)",?\z/,
      strings: /\A"((?:[^"\\]|\\.)*)"\s*\+\z/
    }.freeze

    def initialize(lines, scalar)
      @lines = lines
      @scalar = scalar
      @depth = 0
    end

    # Parses the root value and verifies no trailing lines remain.
    def parse
      value = parse_value
      return value if @lines.empty?

      error('Unexpected line', @lines.first)
    end

    private

    def enter_container
      @depth += 1
      @scalar.check_depth(@depth)
      yield
    ensure
      @depth -= 1
    end

    def parse_value
      parse_line(@lines.shift || raise(Load::Error, 'Unexpected end of input'))
    end

    def parse_array
      enter_container do
        array = []
        array << parse_value until closing?(/\A\],?\z/, 'Unclosed array')
        @lines.shift
        array
      end
    end

    def closing?(pattern, message)
      line = @lines.first || raise(Load::Error, message)
      pattern.match?(line)
    end

    def parse_scalar(line)
      value = @scalar.parse(line)
      enter_container { value } if [Array, Hash].include?(value.class)
      value
    end

    def parse_hash
      enter_container do
        hash = {}
        store_pair(hash) until closing?(/\A\},?\z/, 'Unclosed hash')
        @lines.shift
        hash
      end
    end

    def parse_line(line)
      case line
      when '[' then parse_array
      when '{' then parse_hash
      when PATTERNS[:strings] then parse_strings(Regexp.last_match(1))
      else parse_scalar(line)
      end
    end

    def error(message, value)
      raise Load::Error, "#{message}: #{@scalar.class.snippet(value)}"
    end

    def store_pair(hash)
      key, rest = shift_pair
      sym = @scalar.check_key(key).to_sym
      error('Duplicate key', sym) if hash.key?(sym)
      hash[sym] = parse_line(rest)
    end

    def shift_pair
      line = @lines.shift
      key, rest = PATTERNS[:key].match(line)&.captures
      error('Expected key-value pair', line) unless key
      error('Missing value for key', key) if rest.empty?
      [key, rest]
    end

    def shift_final_string
      line = @lines.shift
      match = line && PATTERNS[:string].match(line)
      error('Unterminated string', line) unless match
      match[1]
    end

    def parse_strings(first)
      parts = [@scalar.class.unescape(first)]
      while (match = PATTERNS[:strings].match(@lines.first.to_s))
        @lines.shift
        append_part(parts, match[1], 2)
      end
      append_part(parts, shift_final_string, 1)
      @scalar.check_string(parts.join)
    end

    def append_part(parts, raw, extra)
      @scalar.check_line_count(parts.size + extra, raw)
      parts << @scalar.class.unescape(raw)
    end
  end

  # Validates RBON limits and parses single-line scalar tokens.
  # rubocop:disable-next Style/ClassAndModuleChildren
  class Load::Scalar
    MAX_FLOAT_LENGTH = 40

    # Immutable container for RBON::Load validation limits.
    Limits = Data.define(
      :max_depth, :max_line_length, :max_lines, :max_key_length, :max_int
    )
    private_constant :Limits

    LITERALS = {
      'nil' => nil, 'nil,' => nil,
      'false' => false, 'false,' => false,
      'true' => true, 'true,' => true
    }.freeze

    PATTERNS = {
      integer: /\A-?(?:0|[1-9]\d*),?\z/,
      float: /\A-?(?:0|[1-9]\d*)\.\d+(?:[eE][+-]?\d+)?,?\z/,
      symbol: /\A:([A-Za-z_]\w*[?!]?),?\z/,
      string: /\A"((?:[^"\\]|\\.)*)",?\z/,
      empty_array: /\A\[\],?\z/,
      empty_hash: /\A\{\},?\z/
    }.freeze

    # Reads, validates UTF-8, strips, and filters comments/blank lines.
    def self.read_lines(io)
      Text.read_lines(io)
    end

    # Raises Load::Error if nesting depth exceeds max_depth.
    def check_depth(depth)
      return if depth <= @limits.max_depth

      raise Load::Error, 'Max nesting depth exceeded'
    end

    def initialize(**limits)
      @limits = Limits.new(**limits)
    end

    # Parses a single-line scalar token or raises Load::Error.
    def parse(line)
      return LITERALS[line] if LITERALS.key?(line)
      return [] if PATTERNS[:empty_array].match?(line)
      return {} if PATTERNS[:empty_hash].match?(line)

      match_token(line)
    end

    # Validates string line count and line lengths, returning string.
    def check_string(string)
      return string if string.empty?

      lines = string.lines("\n")
      check_line_count(lines.size, string)
      check_line_lengths(lines)
      string
    end

    # Raises Load::Error if string line count exceeds max_lines.
    def check_line_count(count, sample)
      return if count <= @limits.max_lines

      raise Load::Error, "Too many lines: #{Text.snippet(sample)}"
    end

    # Parses a float literal and rejects overly long or non-finite values.
    def self.parse_float(line)
      value = line.length <= MAX_FLOAT_LENGTH ? line.to_f : Float::INFINITY
      return value if value.finite?

      raise Load::Error, "Invalid Float: #{Text.snippet(line)}"
    end

    # Raises Load::Error if key or symbol length exceeds max_key_length.
    def check_key(key)
      return key if key.length <= @limits.max_key_length

      raise Load::Error, "Key too long: #{Text.snippet(key)}"
    end

    # Truncates and escapes untrusted input for safe error messages.
    def self.snippet(text)
      Text.snippet(text)
    end

    # Unescapes Ruby double-quoted string escape sequences in one pass.
    def self.unescape(body)
      Text.unescape(body)
    end

    private

    def parse_symbol(line)
      name = line[1..].delete_suffix(',')
      check_key(name)
      name.to_sym
    end

    def match_token(line)
      case line
      when PATTERNS[:integer] then parse_integer(line)
      when PATTERNS[:float] then self.class.parse_float(line)
      when PATTERNS[:symbol] then parse_symbol(line)
      when PATTERNS[:string] then parse_string(Regexp.last_match(1))
      else raise Load::Error, "Unsupported Item: #{Text.snippet(line)}"
      end
    end

    def parse_string(body)
      check_string(Text.unescape(body))
    end

    def check_line_lengths(lines)
      too_long = lines.find do |line|
        line.delete_suffix("\n").length > @limits.max_line_length
      end
      return unless too_long

      raise Load::Error, "Line too long: #{Text.snippet(too_long)}"
    end

    def parse_integer(line)
      max = @limits.max_int
      if line.length <= max.to_s.length + 2
        value = line.to_i
        return value if value.abs <= max
      end

      raise Load::Error, "Out of bounds Integer: #{Text.snippet(line)}"
    end
  end

  # Reads UTF-8 RBON input, unescapes strings, and formats error snippets.
  # rubocop:disable-next Style/ClassAndModuleChildren
  module Load::Scalar::Text
    MAX_SNIPPET = 40

    ESCAPES = {
      '\\' => '\\', '"' => '"', "'" => "'", '#' => '#',
      'a' => "\a", 'b' => "\b", 'e' => "\e", 'f' => "\f",
      'n' => "\n", 'r' => "\r", 's' => ' ', 't' => "\t", 'v' => "\v"
    }.freeze

    ESCAPE_PATTERN = /
      \\(?:
        (#{Regexp.union(ESCAPES.keys)}) |
        x([0-7][0-9a-fA-F]) |
        u([0-9a-fA-F]{4}) |
        u\{([0-9a-fA-F\s]+)\} |
        .|\z
      )
    /x

    # Truncates and escapes untrusted input for safe error messages.
    def self.snippet(text)
      str = text.to_s
      (str.length > MAX_SNIPPET ? "#{str[0, MAX_SNIPPET]}..." : str).inspect
    end

    # Unescapes Ruby double-quoted string escape sequences in one pass.
    def self.unescape(body)
      body.gsub(ESCAPE_PATTERN) { decode(Regexp.last_match) }
    end

    # Reads, validates UTF-8 encoding, strips, and filters comments/blanks.
    def self.read_lines(io)
      read_raw(io).map(&:strip).reject { it.empty? || it.start_with?('#') }
    rescue EncodingError
      raise Load::Error, 'Invalid UTF-8 input'
    end

    def self.decode(match)
      char, byte, uchar, points = match.captures
      return ESCAPES[char] if char
      return decode_codepoint(byte || uchar) if byte || uchar
      return decode_points(points) if points

      raise Load::Error, "Invalid escape sequence: #{snippet(match[0])}"
    end
    private_class_method :decode

    def self.decode_codepoint(hex)
      hex.to_i(16).chr(Encoding::UTF_8)
    rescue RangeError
      raise Load::Error, "Invalid Unicode codepoint: #{snippet(hex)}"
    end
    private_class_method :decode_codepoint

    def self.decode_points(points)
      codes = points.split
      raise Load::Error, 'Empty Unicode escape' if codes.empty?

      codes.map { decode_codepoint(it) }.join
    end
    private_class_method :decode_points

    def self.read_raw(io)
      text = case io
             when String then io
             when IO, StringIO then io.read
             else raise TypeError, "Need IO or String, got #{io.class}."
             end
      check_encoding(text).delete_prefix("\uFEFF").lines("\n")
    end
    private_class_method :read_raw

    # :reek:FeatureEnvy
    def self.check_encoding(str)
      return str.encode(Encoding::UTF_8) if str.ascii_only?
      return str if str.encoding == Encoding::UTF_8 && str.valid_encoding?

      raise Load::Error, 'Invalid UTF-8 input'
    end
    private_class_method :check_encoding
  end

  Load::Scalar.private_constant :Text
  Load.private_constant :Parser, :Scalar
end
