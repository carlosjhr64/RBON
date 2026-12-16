# rubocop:disable Style/FrozenStringLiteralComment
# rubocop:disable Layout/SpaceAfterComma, Layout/SpaceInsideArrayLiteralBrackets
# rubocop:disable Style/MutableConstant, Style/StringLiterals
# rubocop:disable Style/TrailingCommaInHashLiteral

A = nil
B = 0
C = 1.0
D = "Two"
E = "three\nThree\nTHREE"
F = :Four
G = []
H = {}

I = [F,G,H]
J = [H,F,G]
K = [G,H,F]

L = {
  a: A,
  b: B,
  c: C,
  d: D,
  e: E,
  f: F,
  g: G,
  h: H,
}

M = {
  l: L,
  i: I,
  f: F,
}

N = [ L, M, F]

# rubocop:enable Style/FrozenStringLiteralComment
# rubocop:enable Layout/SpaceAfterComma, Layout/SpaceInsideArrayLiteralBrackets
# rubocop:enable Style/MutableConstant, Style/StringLiterals
# rubocop:enable Style/TrailingCommaInHashLiteral
