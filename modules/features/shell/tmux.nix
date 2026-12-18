{
  flake.modules.homeManager.shell =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      programs.tmux = {
        enable = true;
        terminal = "tmux-256color";
        shell = lib.getExe pkgs.zsh;
        historyLimit = 100000;
        baseIndex = 1;
        keyMode = "vi";
        mouse = true;
        focusEvents = true;
        aggressiveResize = true;
        prefix = "C-Space";
        escapeTime = 0;
        extraConfig = ''
          set -g prefix2 None
          bind q source-file "${config.xdg.configHome}/tmux/tmux.conf" \; display "Configuration reloaded"
          bind -T copy-mode-vi v send -X begin-selection
          bind -T copy-mode-vi y send -X copy-selection-and-cancel

          bind h split-window -v -c "#{pane_current_path}"
          bind v split-window -h -c "#{pane_current_path}"
          bind x kill-pane
          bind -n C-M-Left select-pane -L
          bind -n C-M-Right select-pane -R
          bind -n C-M-Up select-pane -U
          bind -n C-M-Down select-pane -D
          bind -n C-M-S-Left resize-pane -L 5
          bind -n C-M-S-Right resize-pane -R 5
          bind -n C-M-S-Up resize-pane -U 5
          bind -n C-M-S-Down resize-pane -D 5

          bind c new-window -c "#{pane_current_path}"
          bind r command-prompt -I "#W" "rename-window -- '%%'"
          bind k kill-window
          ${lib.concatMapStringsSep "\n" (i: "bind -n M-${toString i} select-window -t ${toString i}") (
            lib.range 1 9
          )}
          bind -n M-Left select-window -t -1
          bind -n M-Right select-window -t +1
          bind -n M-S-Left swap-window -t -1 \; select-window -t -1
          bind -n M-S-Right swap-window -t +1 \; select-window -t +1

          bind R command-prompt -I "#S" "rename-session -- '%%'"
          bind C new-session -c "#{pane_current_path}"
          bind K kill-session
          bind P switch-client -p
          bind N switch-client -n
          bind -n M-Up switch-client -p
          bind -n M-Down switch-client -n

          set -as terminal-features ",*:RGB"
          set -g renumber-windows on
          set -s set-clipboard on
          set -g allow-passthrough on
          set -g detach-on-destroy off
          set -s extended-keys on
          set -s extended-keys-format csi-u

          set -g status-position top
          set -g status-interval 5
          set -g status-left-length 30
          set -g status-right-length 50
          set -g window-status-separator ""
          set -gw automatic-rename on
          set -gw automatic-rename-format '#{b:pane_current_path}'
          source-file -q "${config.xdg.stateHome}/fleet/current/tmux.conf"
        '';
      };

      fleet.theme.apps.tmux = {
        render = { roles, ... }: {
          "tmux.conf" = with roles; ''
            set -g status-style "bg=default,fg=${fg}"
            set -g status-left "#[fg=${bg},bg=${accent},bold] #S #[bg=default] "
            set -g status-right "#[fg=${accent}]#{?pane_in_mode,COPY ,}#{?client_prefix,PREFIX ,}#{?window_zoomed_flag,ZOOM ,}#[fg=${fg}]#h "
            set -g window-status-format "#[fg=${fg}] #I:#W "
            set -g window-status-current-format "#[fg=${accent},bold] #I:#W "
            set -g pane-border-style "fg=${border}"
            set -g pane-active-border-style "fg=${accent}"
            set -g message-style "bg=${raised},fg=${accent}"
            set -g message-command-style "bg=${raised},fg=${accent}"
            set -g mode-style "bg=${selection},fg=${fg}"
            set -gw clock-mode-colour "${accent}"
          '';
        };
        reload = ''
          tmux=${lib.getExe config.programs.tmux.package}
          if "$tmux" list-sessions >/dev/null 2>&1; then
            "$tmux" source-file "$1/tmux.conf"
          else
            echo "tmux: next launch" >&2
          fi
        '';
      };
    };
}
