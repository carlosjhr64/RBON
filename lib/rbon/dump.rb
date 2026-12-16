# rubocop:disable Style/FrozenStringLiteralComment
# rubocop:disable Layout/ArgumentAlignment, Layout/EmptyLineAfterGuardClause
# rubocop:disable Layout/IndentationWidth, Layout/SpaceAfterColon
# rubocop:disable Layout/SpaceAfterComma, Layout/SpaceAroundOperators
# rubocop:disable Layout/SpaceBeforeBlockBraces, Layout/SpaceInsideBlockBraces
# rubocop:disable Metrics/AbcSize, Metrics/MethodLength
# rubocop:disable Style/Alias, Style/AndOr, Style/ItBlockParameter
# rubocop:disable Style/MultilineTernaryOperator, Style/ParallelAssignment
# rubocop:disable Style/SlicingWithRange, Style/StringConcatenation
# rubocop:disable Style/SymbolProc, Style/TernaryParentheses

module RBON
# :reek:IrresponsibleModule
class Dump
  # :reek:IrresponsibleModule
  class Error < StandardError
  end

  def initialize(tab:'  ')
    @tab, @io = tab, nil
  end

  # :reek:ManualDispatch
  def dump(object, io:StringIO.new)
    @io = io
    traverse(object,'')
    @io.print "\n"
    @io.respond_to?(:string)? @io.string : nil
  end
  alias :pretty_generate :dump

  private

  def traverse(object, indent)
    case object
    when Hash
      hash(object, indent)
    when Array
      array(object, indent)
    when Symbol, String, Integer, Float, NilClass, TrueClass, FalseClass
      item(object, indent)
    else
      raise RBON::Dump::Error,
      "Unsupported class #{object.class}: #{object.inspect}"
    end
  end

  # :reek:FeatureEnvy
  def item(item, indent)
    case item
    when String
      @io.print (item=='')?
        '""' : item.lines.map{_1.inspect}.join(" +\n"+indent)
    else
      @io.print item.inspect
    end
  end

  # :reek:DuplicateMethodCall
  # :reek:TooManyStatements
  def array(array, indent)
    if array.empty?
      @io.print '[]'
    else
      @io.print "[\n"+indent+@tab
      traverse(array[0], indent+@tab)
      array[1..-1].each do |object|
        @io.print ",\n"+indent+@tab
        traverse(object, indent+@tab)
      end
      @io.print "\n"+indent+']'
    end
  end

  # :reek:DuplicateMethodCall
  # :reek:TooManyStatements
  def hash(hash, indent)
    if hash.empty?
      @io.print '{}'
    else
      @io.print "{\n"+indent+@tab
      array = hash.to_a
      key_object(*array[0], indent+@tab)
      array[1..-1].each do |key,object|
        @io.print ",\n"+indent+@tab
        key_object(key,object, indent+@tab)
      end
      @io.print "\n"+indent+'}'
    end
  end

  # :reek:FeatureEnvy
  def key_object(key, object, indent)
    unless key.is_a?(Symbol) and key.match?('^\w+[?!]?$')
      raise RBON::Dump::Error, "Bad Key #{key.class}: #{key.inspect}"
    end
    @io.print "#{key}: "
    traverse(object, indent)
  end
end
end

# rubocop:enable Style/FrozenStringLiteralComment
# rubocop:enable Layout/ArgumentAlignment, Layout/EmptyLineAfterGuardClause
# rubocop:enable Layout/IndentationWidth, Layout/SpaceAfterColon
# rubocop:enable Layout/SpaceAfterComma, Layout/SpaceAroundOperators
# rubocop:enable Layout/SpaceBeforeBlockBraces, Layout/SpaceInsideBlockBraces
# rubocop:enable Metrics/AbcSize, Metrics/MethodLength
# rubocop:enable Style/Alias, Style/AndOr, Style/ItBlockParameter
# rubocop:enable Style/MultilineTernaryOperator, Style/ParallelAssignment
# rubocop:enable Style/SlicingWithRange, Style/StringConcatenation
# rubocop:enable Style/SymbolProc, Style/TernaryParentheses
