# rubocop:disable Style/FrozenStringLiteralComment
# rubocop:disable Layout/EmptyLineAfterGuardClause, Layout/EmptyLineBetweenDefs
# rubocop:disable Layout/IndentationWidth, Layout/SpaceAfterComma
# rubocop:disable Layout/SpaceAroundEqualsInParameterDefault
# rubocop:disable Layout/SpaceAroundOperators, Layout/SpaceBeforeBlockBraces
# rubocop:disable Layout/SpaceInsideBlockBraces, Lint/InheritException
# rubocop:disable Metrics/AbcSize, Metrics/ClassLength
# rubocop:disable Metrics/CyclomaticComplexity, Metrics/MethodLength
# rubocop:disable Naming/AccessorMethodName, Style/EmptyLiteral
# rubocop:disable Style/ItBlockParameter, Style/MultilineWhenThen
# rubocop:disable Style/MutableConstant, Style/NumericPredicate
# rubocop:disable Style/ParallelAssignment, Style/RedundantReturn
# rubocop:disable Style/SlicingWithRange, Style/StringConcatenation

module RBON
# :reek:IrresponsibleModule
# :reek:TooManyConstants
class Load
  # :reek:IrresponsibleModule
  class Error < StandardError
  end

  # :reek:IrresponsibleModule
  class CloseArray < Exception
  end
  # :reek:IrresponsibleModule
  class CloseHash < Exception
  end
  # :reek:IrresponsibleModule
  class EOL < Exception
    # End Of List
  end

  X = '\\'
  XX = X+X
  XQ = X+'"'
  XN = X+'n'
  XT = X+'t'

  NILS   = /^nil,?$/
  FALSES = /^false,?$/
  TRUES  = /^true,?$/

  INTEGER = /^\d+,?$/
  FLOAT   = /^\d+\.\d+,?$/

  KEY    = /^\w+[?!]?:/
  SYMBOL = /^:\w+[?!]?,?$/

  STRING  = /^".*",?$/
  STRINGS = /^".*"\s*[+]$/

  EMPTY_ARRAY = /^\[\],?$/
  OPEN_ARRAY  = '['
  CLOSE_ARRAY = /^\],?$/

  EMPTY_HASH = /^\{\},?$/
  OPEN_HASH  = '{'
  CLOSE_HASH = /^\},?$/

  def initialize
    @opened, @io = 0, nil
  end

  def load(io)
    @io = io
    readlines
    build
  end

  private

  # :reek:DuplicateMethodCall
  def readlines
    case @io
    when String
      @io = @io.lines.map(&:strip).reject{_1.start_with? '#'}
    when IO
      @io = @io.readlines.map(&:strip).reject{_1.start_with? '#'}
    else
      raise TypeError, "RBON#load: Need IO or String, got #{@io.class}."
    end
  end

  # :reek:DuplicateMethodCall
  # :reek:TooManyStatements
  def build(items=nil)
    loop do
      item = get_item
      case items
      when NilClass
        items = item
      when Array
        items.push item
      when Hash
        items[item[0]]=item[1]
      else
        raise RBON::Load::Error
      end
    end
    # Loop never breaks out... must be rescued below
  rescue CloseArray
    raise RBON::Load::Error unless items.is_a? Array
    return items
  rescue CloseHash
    raise RBON::Load::Error unless items.is_a? Hash
    return items
  rescue EOL
    raise RBON::Load::Error unless @opened == 0
    return items
  end

  # :reek:UtilityFunction
  def chomp(string)
    string.chomp(',')[1..-2].gsub(XX,X).gsub(XQ,'"').gsub(XT,"\t").gsub(XN,"\n")
  end

  # :reek:DuplicateMethodCall
  # :reek:TooManyStatements
  def get_strings
    strings = ''
    while @io[0].match? STRINGS
      string = @io.shift
      strings << chomp(string.sub(/\s*[+]$/,''))
    end
    string = @io.shift
    raise RBON::Load::Error unless string.match? STRING
    strings << chomp(string)
    return strings
  end

  # :reek:TooManyStatements
  def get_item
    line = @io.shift or raise EOL
    case line
    when NILS
      nil
    when FALSES
      false
    when TRUES
      true
    when INTEGER
      line.to_i
    when FLOAT
      line.to_f
    when KEY
      key, string = line.split(/:\s*/,2)
      @io.unshift string
      item = get_item
      [key.to_sym, item]
    when SYMBOL
      then line[1..-1].chomp(',').to_sym
    when STRING
      chomp(line)
    when STRINGS
      @io.unshift line
      get_strings
    when EMPTY_ARRAY then []
    when OPEN_ARRAY
      @opened += 1
      build(Array.new)
    when CLOSE_ARRAY
      @opened -= 1
      raise CloseArray
    when EMPTY_HASH then {}
    when OPEN_HASH
      @opened += 1
      build(Hash.new)
    when CLOSE_HASH
      @opened -= 1
      raise CloseHash
    else
      raise RBON::Load::Error, "Unsupported Item: '#{line}'"
    end
  end
end
end

# rubocop:enable Style/FrozenStringLiteralComment
# rubocop:enable Layout/EmptyLineAfterGuardClause, Layout/EmptyLineBetweenDefs
# rubocop:enable Layout/IndentationWidth, Layout/SpaceAfterComma
# rubocop:enable Layout/SpaceAroundEqualsInParameterDefault
# rubocop:enable Layout/SpaceAroundOperators, Layout/SpaceBeforeBlockBraces
# rubocop:enable Layout/SpaceInsideBlockBraces, Lint/InheritException
# rubocop:enable Metrics/AbcSize, Metrics/ClassLength
# rubocop:enable Metrics/CyclomaticComplexity, Metrics/MethodLength
# rubocop:enable Naming/AccessorMethodName, Style/EmptyLiteral
# rubocop:enable Style/ItBlockParameter, Style/MultilineWhenThen
# rubocop:enable Style/MutableConstant, Style/NumericPredicate
# rubocop:enable Style/ParallelAssignment, Style/RedundantReturn
# rubocop:enable Style/SlicingWithRange, Style/StringConcatenation
