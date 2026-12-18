# bat and Codex both load TextMate themes with syntect.
lib:
{ roles, ... }:
let
  inherit (roles)
    bg
    fg
    accent
    secondary
    tertiary
    border
    error
    ;
  green = builtins.elemAt roles.ansi 2;
  yellow = builtins.elemAt roles.ansi 3;

  # Tint diff backgrounds with 15% of the status color so syntax remains legible.
  tint =
    color:
    "#"
    +
      lib.concatMapStrings
        (
          offset:
          let
            channel = hex: lib.fromHexString (builtins.substring offset 2 hex);
            value = builtins.div (85 * channel bg + 15 * channel color) 100;
          in
          lib.fixedWidthString 2 "0" (lib.toHexString value)
        )
        [
          1
          3
          5
        ];
  added = tint green;
  removed = tint error;
  token = scope: foreground: {
    inherit scope;
    settings = { inherit foreground; };
  };
in
{
  inherit added removed;
  textmate = lib.generators.toPlist { escape = true; } {
    name = "Fleet";
    settings = [
      {
        settings = {
          background = bg;
          foreground = fg;
          lineHighlight = roles.raised;
          inherit (roles) selection;
          gutterForeground = border;
        };
      }
      (token "comment, punctuation.definition.comment" border)
      (token "keyword, storage, entity.name.tag" secondary)
      (token "entity.name.function, support.function, markup.heading" accent)
      (token "entity.name.type, support.type, support.class, variable.language" tertiary)
      (token "constant, variable.parameter, entity.other.attribute-name" yellow)
      (token "string, markup.inline.raw, markup.raw.inline" green)
      (token "invalid" error)
      {
        scope = "markup.inserted";
        settings = {
          foreground = green;
          background = added;
        };
      }
      {
        scope = "markup.deleted";
        settings = {
          foreground = error;
          background = removed;
        };
      }
    ];
  };
}
