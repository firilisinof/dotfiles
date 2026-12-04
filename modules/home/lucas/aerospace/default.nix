{ lib, pkgs, ... }:

let
  grid = pkgs.writeShellScript "aerospace-grid" ''
    set -euo pipefail
    aerospace=/opt/homebrew/bin/aerospace

    context=$("$aerospace" list-windows --focused --format '%{window-id} %{workspace}') || exit 0
    read -r original workspace <<< "$context"
    windows=$("$aerospace" list-windows --workspace "$workspace" --format '%{window-id} %{window-layout}')
    tiled=()
    while read -r id layout; do
      case "$layout" in
        *_tiles|*_accordion) tiled+=("$id") ;;
      esac
    done <<< "$windows"
    if (( ''${#tiled[@]} != 4 )); then
      /usr/bin/osascript -e 'display notification "Use a workspace with exactly four tiled windows." with title "AeroSpace"'
      exit 0
    fi

    # start at the top of a single column, then join each adjacent pair into a row
    up='focus --ignore-floating up'
    "$aerospace" eval "test %{window-id} = $original && \
      flatten-workspace-tree && layout --root v_tiles && \
      focus --window-id ''${tiled[0]} && $up && $up && $up && \
      join-with down && focus --ignore-floating down && join-with down && \
      balance-sizes && focus --window-id $original"
  '';
in
{
  xdg.configFile."aerospace/aerospace.toml" = {
    text = ''
      config-version = 2
      persistent-workspaces = ["0", "1", "2"]
      on-focused-monitor-changed = ["move-mouse monitor-lazy-center"]

      [gaps]
      inner.horizontal = 6
      inner.vertical = 6
      outer.left = 6
      outer.right = 6
      outer.top = 6
      outer.bottom = 6

      [mode.main.binding]
      alt-h = "focus left"
      alt-j = "focus down"
      alt-k = "focus up"
      alt-l = "focus right"
      alt-shift-h = "move left"
      alt-shift-j = "move down"
      alt-shift-k = "move up"
      alt-shift-l = "move right"
      alt-slash = "layout tiles horizontal vertical"
      alt-comma = "layout accordion horizontal vertical"
      alt-shift-g = "exec-and-forget ${grid}"
      alt-minus = "resize smart -50"
      alt-equal = "resize smart +50"
      alt-shift-enter = "fullscreen"
      alt-shift-space = "layout floating tiling"
      alt-enter = "exec-and-forget /usr/bin/open -b com.mitchellh.ghostty"
      alt-tab = "workspace-back-and-forth"
      alt-shift-tab = "move-workspace-to-monitor --wrap-around next"

      ${lib.concatMapStringsSep "\n" (n: ''
        alt-${toString n} = "workspace ${toString n}"
        alt-shift-${toString n} = "move-node-to-workspace ${toString n}"
      '') (lib.range 0 9)}

      [[on-window-detected]]
      if = """test %{app-bundle-id} = com.apple.Safari || \
              test %{app-bundle-id} = com.google.Chrome || \
              test %{app-bundle-id} = org.mozilla.firefox"""
      run = "move-node-to-workspace 1"

      [[on-window-detected]]
      if = """test %{app-bundle-id} = com.openai.codex || \
              test %{app-bundle-id} = com.anthropic.claudefordesktop || \
              test %{app-bundle-id} = com.google.antigravity"""
      run = "move-node-to-workspace 2"

      [[on-window-detected]]
      if = """test %{app-bundle-id} = com.apple.Music || \
              test %{app-bundle-id} = com.automattic.beeper.desktop || \
              test %{app-bundle-id} = com.hnc.Discord || \
              test %{app-bundle-id} = com.apple.MobileSMS"""
      run = "move-node-to-workspace 0"

      [[on-window-detected]]
      if = """test %{app-bundle-id} = com.apple.finder || \
              test %{app-bundle-id} = com.apple.systempreferences || \
              test %{app-bundle-id} = com.bitwarden.desktop || \
              test %{app-bundle-id} = com.apple.calculator || \
              test %{app-bundle-id} = com.apple.ActivityMonitor || \
              test %{app-bundle-id} = com.apple.DiskUtility || \
              test %{app-bundle-id} = com.apple.Dictionary || \
              test %{app-bundle-id} = com.apple.ScreenContinuity"""
      run = "layout floating"
    '';
    onChange = ''
      if /opt/homebrew/bin/aerospace list-modes --current >/dev/null 2>&1; then
        /opt/homebrew/bin/aerospace reload-config --no-gui
      fi
    '';
  };

  launchd.agents.aerospace = {
    enable = true;
    config = {
      ProgramArguments = [
        "/usr/bin/open"
        "-g"
        "-a"
        "/Applications/AeroSpace.app"
      ];
      RunAtLoad = true;
      LimitLoadToSessionType = "Aqua";
    };
  };
}
