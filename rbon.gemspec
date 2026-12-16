Gem::Specification.new do |s|
  ## INFO ##
  s.name     = 'rbon'
  s.version  = '1.0.261216'
  s.homepage = 'https://github.com/carlosjhr64/rbon'
  s.author   = 'CarlosJHR64'
  s.email    = 'carlosjhr64@gmail.com'
  s.date     = '2026-12-16'
  s.licenses = ['MIT']
  ## DESCRIPTION ##
  s.summary  = <<~SUMMARY
    RBON is not JSON!
  SUMMARY
  s.description = <<~DESCRIPTION
    RBON is not JSON!

    Use RBON to store your configration "Items",
    if by "Items" you mean that:
    `Key = (Symbol=~/^\w+[?!]?$/)`
    and
    `Item = (Key | String | Integer | Float | nil | bool)`
    and
    `Items = (Item | Array[Items] | Hash[Key, Items])`.
  DESCRIPTION
  ## FILES ##
  s.require_paths = ['lib']
  s.files = %w[
    .version
    CREDITS.md
    README.md
    lib/rbon.rb
    lib/rbon/dump.rb
    lib/rbon/load.rb
  ]
  ## REQUIREMENTS ##
  s.required_ruby_version = '~> 4.0', '>= 4.0.0'
end
