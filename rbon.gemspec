Gem::Specification.new do |s|
  ## INFO ##
  s.name     = 'rbon'
  s.version  = '1.0.261218'
  s.homepage = 'https://github.com/carlosjhr64/rbon'
  s.author   = 'CarlosJHR64'
  s.email    = 'carlosjhr64@gmail.com'
  s.date     = '2026-12-18'
  s.licenses = ['MIT']
  ## DESCRIPTION ##
  s.summary  = <<~SUMMARY
    RBON is not JSON!
  SUMMARY
  s.description = <<~DESCRIPTION
    RBON is not JSON!

    Use RBON to store your configuration "Items",
    if by "Items" you mean that:
    `Key = (Symbol=~/\A[A-Za-z_]\w*[?!]?\z/)`
    and
    `Item = (Key | String | Integer | Float | nil | bool)`
    and
    `Items = (Item | Array[Items] | Hash[Key, Items])`.

    A dump is restricted Ruby code you can read
    and edit by hand, but loading it does not
    run Ruby: no `eval`, no `require`, no
    interpolation. RBON parses the file line by
    line and either returns plain Items or
    raises an error. That is the point. A config
    file can be wrong, stale, or hostile without
    getting to execute anything.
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
