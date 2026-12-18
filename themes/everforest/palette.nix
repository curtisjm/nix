# MIT, sainnhe. Dark medium palette, retaining native cterm indices.
# https://github.com/sainnhe/everforest/blob/755cfac99d7390ca5c23de120a5145267e73f496/autoload/everforest.vim
let
  color = hex: index: [
    hex
    index
  ];
in
{
  bg_dim = color "#232a2e" "233";
  bg0 = color "#2d353b" "235";
  bg1 = color "#343f44" "236";
  bg2 = color "#3d484d" "237";
  bg3 = color "#475258" "238";
  bg4 = color "#4f585e" "239";
  bg5 = color "#56635f" "240";
  bg_visual = color "#543a48" "52";
  bg_red = color "#514045" "52";
  bg_yellow = color "#4d4c43" "136";
  bg_green = color "#425047" "22";
  bg_blue = color "#3a515d" "17";
  bg_purple = color "#4a444e" "54";
  fg = color "#d3c6aa" "223";
  red = color "#e67e80" "167";
  orange = color "#e69875" "208";
  yellow = color "#dbbc7f" "214";
  green = color "#a7c080" "142";
  aqua = color "#83c092" "108";
  blue = color "#7fbbb3" "109";
  purple = color "#d699b6" "175";
  grey0 = color "#7a8478" "243";
  grey1 = color "#859289" "245";
  grey2 = color "#9da9a0" "247";
  statusline1 = color "#a7c080" "142";
  statusline2 = color "#d3c6aa" "223";
  statusline3 = color "#e67e80" "167";
}
