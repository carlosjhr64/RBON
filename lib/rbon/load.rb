# frozen_string_literal: true

require 'stringio'

# RBON (Ruby Object Notation) loader.
module RBON
  # Deserializes RBON text from a String or IO without using eval.
  class Load
    # Raised when RBON input contains invalid syntax or unexpected tokens.
    class Error < StandardError
    end

    DEFAULT_MAX_DEPTH = 16

    PATTERNS = {
      key: /\A([A-Za-z_]\w*[?!]?):\s*(.*)\z/,
      string: /\A"((?:[^"\\]|\\.)*)",?\z/,
      strings: /\A"((?:[^"\\]|\\.)*)"\s*\+\z/
    }.freeze

    def initialize(max_depth: DEFAULT_MAX_DEPTH)
      @max_depth = max_depth
      @lines = nil
      @depth = 0
    end

    # Loads RBON Items from a String, IO, or StringIO.
    def load(io)
      @lines = Scalar.read_lines(io)
      return nil if @lines.empty?

      parse_root
    ensure
      @lines = nil
      @depth = 0
    end

    private

    def closing?(pattern, message)
      line = @lines.first || raise(Error, message)
      pattern.match?(line)
    end

    def parse_array
      enter_container do
        array = []
        array << parse_value until closing?(/\A\],?\z/, 'Unclosed array')
        @lines.shift
        array
      end
    end

    def enter_container
      @depth += 1
      raise Error, 'Max nesting depth exceeded' if @depth > @max_depth

      yield
    ensure
      @depth -= 1
    end

    def parse_value
      parse_line(@lines.shift || raise(Error, 'Unexpected end of input'))
    end

    def parse_hash
      enter_container do
        hash = {}
        store_pair(hash) until closing?(/\A\},?\z/, 'Unclosed hash')
        @lines.shift
        hash
      end
    end

    def parse_root
      value = parse_value
      return value if @lines.empty?

      raise Error, "Unexpected line: #{Scalar.snippet(@lines.first)}"
    end

    def parse_line(line)
      case line
      when '[' then parse_array
      when '{' then parse_hash
      when PATTERNS[:strings] then parse_strings(Regexp.last_match(1))
      else parse_scalar(line)
      end
    end

    def parse_scalar(line)
      value = Scalar.parse(line)
      enter_container { value } if [Array, Hash].include?(value.class)
      value
    end

    def store_pair(hash)
      key, value = parse_pair
      raise Error, "Duplicate key: #{Scalar.snippet(key)}" if hash.key?(key)

      hash[key] = value
    end

    def parse_pair
      line = @lines.shift
      key, rest = PATTERNS[:key].match(line)&.captures
      raise Error, "Expected key-value pair: #{Scalar.snippet(line)}" unless key
      raise Error, "Missing value for key #{Scalar.snippet(key)}" if rest.empty?

      [key.to_sym, parse_line(rest)]
    end

    def parse_strings(first)
      parts = [Scalar.unescape(first)]
      while (match = PATTERNS[:strings].match(@lines.first.to_s))
        @lines.shift
        parts << Scalar.unescape(match[1])
      end
      parts << parse_final_string
      parts.join
    end

    def parse_final_string
      line = @lines.shift
      match = line && PATTERNS[:string].match(line)
      raise Error, "Unterminated string: #{Scalar.snippet(line)}" unless match

      Scalar.unescape(match[1])
    end
  end

  # Parses single-line scalar RBON tokens and unescapes Ruby string bodies.
  # rubocop:disable-next Style/ClassAndModuleChildren
  module Load::Scalar
    MAX_SNIPPET = 40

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

    # Reads, validates UTF-8 encoding, strips, and filters comments/blanks.
    def self.read_lines(io)
      read_raw(io).map(&:strip).reject { it.empty? || it.start_with?('#') }
    rescue EncodingError
      raise Load::Error, 'Invalid UTF-8 input'
    end

    # Truncates and escapes untrusted input for safe error messages.
    def self.snippet(text)
      str = text.to_s
      (str.length > MAX_SNIPPET ? "#{str[0, MAX_SNIPPET]}..." : str).inspect
    end

    # Parses a single-line scalar token or raises Load::Error.
    def self.parse(line)
      return LITERALS[line] if LITERALS.key?(line)
      return [] if PATTERNS[:empty_array].match?(line)
      return {} if PATTERNS[:empty_hash].match?(line)

      match_token(line)
    end

    # Unescapes Ruby double-quoted string escape sequences in one pass.
    def self.unescape(body)
      body.gsub(ESCAPE_PATTERN) { decode(Regexp.last_match) }
    end

    def self.match_token(line)
      case line
      when PATTERNS[:integer] then line.to_i
      when PATTERNS[:float] then parse_float(line)
      when PATTERNS[:symbol] then line[1..].chomp(',').to_sym
      when PATTERNS[:string] then unescape(Regexp.last_match(1))
      else raise Load::Error, "Unsupported Item: #{snippet(line)}"
      end
    end
    private_class_method :match_token

    def self.parse_float(line)
      value = line.to_f
      return value if value.finite?

      raise Load::Error, "Non-finite Float: #{snippet(line)}"
    end
    private_class_method :parse_float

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

    def self.read_raw(io)
      text = case io
             when String then io
             when IO, StringIO then io.read
             else raise TypeError, "Need IO or String, got #{io.class}."
             end
      check_encoding(text).delete_prefix("\uFEFF").lines("\n")
    end
    private_class_method :read_raw

    def self.decode_points(points)
      codes = points.split
      raise Load::Error, 'Empty Unicode escape' if codes.empty?

      codes.map { decode_codepoint(it) }.join
    end
    private_class_method :decode_points

    # :reek:FeatureEnvy
    def self.check_encoding(str)
      return str.encode(Encoding::UTF_8) if str.ascii_only?
      return str if str.encoding == Encoding::UTF_8 && str.valid_encoding?

      raise Load::Error, 'Invalid UTF-8 input'
    end
    private_class_method :check_encoding
  end

  Load.private_constant :Scalar
end
