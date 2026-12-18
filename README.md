# RBON

* [VERSION 1.0.261218](https://github.com/carlosjhr64/rbon/releases)
* [github](https://www.github.com/carlosjhr64/rbon)
* [rubygems](https://rubygems.org/gems/rbon)

## INSTALL:

* Required Ruby version: `>= 4.0`
```shell
$ gem install rbon
```

## DESCRIPTION:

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

## SYNOPSIS:

```ruby
require 'rbon'

ITEMS = {
  author: "CarlosJHR64",
  year: 2021,
  Key_List: [
    :yes!,
    :wut?,
    :no
  ],
}

# RBON::Dump.new(String tab:'  ', Integer max_depth:16)
dumper = RBON::Dump.new

# Key   = (Symbol=~/\A[A-Za-z_]\w*[?!]?\z/)
# Item  = (Key | String | Integer | Float | nil | bool)
# Items = (Item | Array[Items] | Hash[Key, Items])
# RBON::Dump#dump(Items item, IO io: StringIO.new) => String?
dump = dumper.dump ITEMS

dump.class #=> String
dump       #~> ^\{\s*author: "CarlosJHR64"

# The dump is just a very restricted strict ruby code for Items:
unsafe = eval dump
ITEMS == unsafe #=> true

# But don't eval an untrusted RBON dump, load it in RBON instead:
# RBON::Load.new(Integer max_depth:16)
loader = RBON::Load.new

# RBON::Load#load((IO | String) io) => Items
safe = loader.load dump
ITEMS == safe #=> true

# For simple Items<=>String conversion, just use:
dump = RBON.dump ITEMS
ITEMS == RBON.load(dump) #=> true

# A freshly touched config file is not an error:
RBON.load('') #=> nil
```

## THE FORMAT:

Dump writes one entry per line, and Load
reads that layout. The example above dumps
as exactly the Hash you would expect, and a
String with a newline in it becomes quoted
segments joined by `+`, one segment per line:

```text
{
  greeting: "hello\n" +
  "world",
  empty: [],
  ratio: 1.5
}
```

Load is forgiving about the things hand
editing actually does. Indentation does not
matter, commas between entries are optional,
blank lines are ignored, a full-line `#`
comment may appear anywhere, CRLF line
endings work, and a leading UTF-8 BOM is
stripped. An empty or comment-only file
loads as `nil`, the same as `eval("")`.

It is strict about everything else. The
format is the dump layout, not Ruby in
general, so compact forms like `[1, 2]` and
`{a: 1}`, single-quoted strings, trailing
comments after a value, and a value on the
line after its key are all errors, even
though Ruby would accept them.

* Keys and Symbol values are ASCII:
  a letter or `_`, then word characters,
  then an optional `?` or `!`. `:yes!` and
  `:wut?` work; `:"1abc"` and `:éclair`
  do not. Keyword names are fine, and
  `nil: nil` keeps the key and the value
  distinct.
* Strings are UTF-8 and double-quoted.
  ASCII-only strings in another encoding are
  accepted and normalized; anything else
  non-UTF-8, or invalid UTF-8, is an error
  on both dump and load, never a silent
  conversion. The usual escapes work
  (`\n`, `\t`, `\"`, `\\`, `\x41`,
  `\u00E9`, `\u{1F600}`), unknown or
  truncated escapes are errors, and
  `#{...}` in a string is literal text.
* Integers are decimal, with no leading
  zeros, underscores, or `+` sign, so `010`
  cannot be mistaken for octal. Floats need
  digits on both sides of the point, may
  carry an exponent, and must be finite:
  `1.0e999` is an error, not Infinity.
* Duplicate keys in a Hash are an error.
  The same key in a nested Hash is fine.

## OPTIONS:

`RBON.dump` takes `io:`, `tab:`, and
`max_depth:`; `RBON.load` takes `max_depth:`.
If you would rather reuse an instance,
`RBON::Dump.new` takes `tab:` and `max_depth:`
(with `io:` passed to `#dump`), and
`RBON::Load.new` takes `max_depth:`. Dumping
to a `StringIO` returns the String; dumping
to any other IO writes to it and returns
`nil`. Loading accepts a String, an IO, or a
StringIO.

`tab:` is the indent, two spaces by default.
It must be spaces or tabs, and anything else
raises `ArgumentError`, because a creative
indent could produce a file that does not
load back.

`max_depth:` is how many Arrays and Hashes
may nest, 16 by default, counted the same
way on dump and load and including empty
containers. Scalars do not count. Sixteen is
more nesting than a config file has any
business with, and it keeps a hostile or
runaway file from exhausting the stack.
Correctly setting it is delegated to the
programmer or the application: raise it if
your data really nests deeper, but know that
a very large value hands the limit back to
Ruby's own stack, where the failure is
`SystemStackError` rather than an RBON error.

## ERRORS:

Bad Items on dump raise `RBON::Dump::Error`,
and bad input on load raises
`RBON::Load::Error`. There is no common
base class, because `rbon/dump` and
`rbon/load` can each be required on their
own.

Dump rejects unsupported classes, keys and
Symbols outside the pattern, non-UTF-8
strings, non-finite Floats, circular
references, and nesting past `max_depth`.
Load rejects anything outside the format
above, plus unclosed containers, trailing
lines after the root value, and input that
is not UTF-8. A bad `tab:` raises
`ArgumentError`, and loading something that
is not a String or an IO raises `TypeError`.

## NOTES:

RBON stores plain data. A String, Array, or
Hash subclass dumps as its plain counterpart
and loads back plain, a Hash default is not
kept, and a substructure shared in two places
is written out twice and comes back as two
objects. Cycles are an error rather than a
hang. A `Dump` instance streams to its IO as
it walks, so an unsupported value deep in a
Hash leaves a partial dump behind, and one
instance is not meant to be shared across
threads; `RBON.dump` builds a fresh one per
call.

## LICENSE:

Copyright (c) 2026 CarlosJHR64

Permission is hereby granted, free of charge,
to any person obtaining a copy of this software and
associated documentation files (the "Software"),
to deal in the Software without restriction,
including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and
to permit persons to whom the Software is furnished to do so,
subject to the following conditions:

The above copyright notice and this permission notice
shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS",
WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED,
INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM,
DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH
THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.