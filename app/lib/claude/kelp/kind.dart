/// What a piece of Kelp is. The meaning of each is in `doc/highlighting.md` of
/// https://github.com/purplenoodlesoop/kelp; the underscores
/// are for the words that Dart keeps for itself.
enum Kind {
  plain,
  keyword,
  operator_,
  punctuation,
  comment,
  doc,
  number,
  character,
  string,
  escape,
  interpolation,
  external_,
  type,
  typeVariable,
  effect,
  class_,
  module,
  variant,
  literal,
  declaration,
  function,
  constant,
  parameter,
  local,
  field,
}

/// A part of a text, from its start to its end, and what it is.
typedef Piece = ({Kind kind, int start, int end});
