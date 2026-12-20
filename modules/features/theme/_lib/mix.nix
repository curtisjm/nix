lib: bg: percent: color:
"#"
+
  lib.concatMapStrings
    (
      offset:
      let
        channel = hex: lib.fromHexString (builtins.substring offset 2 hex);
        value = builtins.div ((100 - percent) * channel bg + percent * channel color) 100;
      in
      lib.fixedWidthString 2 "0" (lib.toHexString value)
    )
    [
      1
      3
      5
    ]
