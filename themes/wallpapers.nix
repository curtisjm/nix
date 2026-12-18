{ pkgs, roles }:
let
  inherit (roles)
    bg
    raised
    secondary
    accent
    tertiary
    ;
  render =
    name: design:
    let
      svg = pkgs.writeText "${name}.svg" ''
        <svg xmlns="http://www.w3.org/2000/svg" width="3200" height="2000" viewBox="0 0 1600 1000">
          <defs>
            <radialGradient id="sky" cx="65%" cy="35%" r="70%">
              <stop stop-color="${raised}"/><stop offset="1" stop-color="${bg}"/>
            </radialGradient>
            <linearGradient id="ink" x2="1" y2=".45">
              <stop stop-color="${secondary}"/><stop offset=".56" stop-color="${accent}"/>
              <stop offset="1" stop-color="${tertiary}"/>
            </linearGradient>
          </defs>
          <rect width="1600" height="1000" fill="url(#sky)"/>
          ${design}
        </svg>
      '';
    in
    pkgs.runCommand "${name}.png" { } ''
      ${pkgs.librsvg}/bin/rsvg-convert ${svg} > "$out"
    '';
  lines = draw: pkgs.lib.concatMapStrings draw (pkgs.lib.range 0 47);
in
{
  orbit = render "orbit" ''
    <g fill="none" stroke="url(#ink)" stroke-opacity=".45" transform="translate(1010 442) rotate(-28)">
      ${lines (
        i:
        ''<ellipse rx="${toString (320 + i * 12)}" ry="${toString (104 + i * 5)}" transform="rotate(${toString i})"/>''
      )}
    </g>
    <circle cx="1010" cy="442" r="74" fill="url(#ink)"/>
    <circle cx="992" cy="430" r="68" fill="${raised}"/>
    <circle cx="638" cy="220" r="9" fill="${secondary}"/>
  '';
  tide = render "tide" ''
    <g fill="none" stroke="url(#ink)" stroke-width="1.6" stroke-opacity=".65">
      ${lines (
        i:
        ''<path d="M-20 ${toString (290 + i * 13)} C510 1040 990 ${toString (-410 + i * 24)} 1620 ${toString (480 + i * 6)}"/>''
      )}
    </g>
  '';
}
