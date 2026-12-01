{ lib, ... }:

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
