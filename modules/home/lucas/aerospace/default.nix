{ lib, pkgs, ... }:

let
  mainWorkspaces = lib.range 1 5;
  secondaryWorkspaces = [
    6
    7
    8
    9
    0
  ];
  workspaces = mainWorkspaces ++ secondaryWorkspaces;

  # IDs from KeyboardSettings.appex, including reverse and slow variants
  windowShortcuts = [
    9 # active or next window
    11 # floating window
    27 # next window in the app
    220 # previous window in the app
    221 # previous window
    222 # Stage Manager
  ]
  ++ lib.range 32 37 # Mission Control, App Exposé and Show Desktop
  ++ lib.range 79 82 # previous and next Space
  ++ lib.range 118 149 # desktops 1 through 16 on the number row and keypad
  ++ lib.range 233 258; # minimize, zoom, resize, tile and arrange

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
      experimental-native-tabs = true
      persistent-workspaces = ${builtins.toJSON (map toString workspaces)}
      on-focused-monitor-changed = ["move-mouse monitor-lazy-center"]

      [workspace-to-monitor-force-assignment]
      ${lib.concatMapStringsSep "\n" (n: ''${toString n} = "main"'') mainWorkspaces}
      ${lib.concatMapStringsSep "\n" (n: ''${toString n} = ["secondary", "main"]'') secondaryWorkspaces}

      [gaps]
      inner.horizontal = 6
      inner.vertical = 6
      outer.left = 6
      outer.right = 6
      outer.top = 6
      outer.bottom = 6

      [mode.main.binding]
      alt-h = "focus --boundaries all-monitors-outer-frame left"
      alt-j = "focus --boundaries all-monitors-outer-frame down"
      alt-k = "focus --boundaries all-monitors-outer-frame up"
      alt-l = "focus --boundaries all-monitors-outer-frame right"
      alt-shift-h = "move --boundaries all-monitors-outer-frame left"
      alt-shift-j = "move --boundaries all-monitors-outer-frame down"
      alt-shift-k = "move --boundaries all-monitors-outer-frame up"
      alt-shift-l = "move --boundaries all-monitors-outer-frame right"

      alt-ctrl-h = "workspace --wrap-around prev"
      alt-ctrl-l = "workspace --wrap-around next"
      alt-ctrl-shift-h = "move-node-to-workspace --focus-follows-window --wrap-around prev"
      alt-ctrl-shift-l = "move-node-to-workspace --focus-follows-window --wrap-around next"
      alt-tab = "workspace-back-and-forth"
      alt-m = "focus-monitor --wrap-around next"
      alt-shift-m = "move-node-to-monitor --wrap-around next"

      alt-slash = "layout tiles horizontal vertical"
      alt-comma = "layout accordion horizontal vertical"
      alt-shift-g = "exec-and-forget ${grid}"
      alt-minus = "resize smart -50"
      alt-equal = "resize smart +50"
      alt-f = "fullscreen"
      alt-shift-space = "layout floating tiling"
      alt-shift-t = "layout tiling"
      alt-ctrl-f = "layout --for-next-detected-window floating"

      ${lib.concatMapStringsSep "\n" (n: ''
        alt-${toString n} = "workspace ${toString n}"
        alt-shift-${toString n} = "move-node-to-workspace ${toString n}"
      '') workspaces}

      [[on-window-detected]]
      if = """test %{app-bundle-id} = com.apple.Safari || \
              test %{app-bundle-id} = com.google.Chrome || \
              test %{app-bundle-id} = org.mozilla.firefox"""
      run = "move-node-to-workspace 1"

      [[on-window-detected]]
      if = "test %{app-bundle-id} = md.obsidian"
      run = "move-node-to-workspace 2"

      [[on-window-detected]]
      if = "test %{app-bundle-id} = com.mitchellh.ghostty"
      run = "move-node-to-workspace 3"

      [[on-window-detected]]
      if = "test %{app-bundle-id} = com.microsoft.VSCode"
      run = "move-node-to-workspace 4"

      [[on-window-detected]]
      if = """test %{app-bundle-id} = com.anthropic.claudefordesktop || \
              test %{app-bundle-id} = com.google.antigravity || \
              test %{app-bundle-id} = com.openai.codex"""
      run = "move-node-to-workspace 8"

      [[on-window-detected]]
      if = """test %{app-bundle-id} = com.apple.iCal || \
              test %{app-bundle-id} = com.apple.mail || \
              test %{app-bundle-id} = com.todoist.mac.Todoist"""
      run = "move-node-to-workspace 9"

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
              test %{app-bundle-id} = com.apple.ScreenContinuity || \
              test %{app-bundle-id} = com.apple.TV || \
              test %{app-bundle-id} = com.apple.QuickTimePlayerX"""
      run = "layout floating"

      # every other app, except dialogs, which stay where they open
      [[on-window-detected]]
      if = "test-not %{window-layout} = floating"
      run = "move-node-to-workspace 7"
    '';
    onChange = ''
      if /opt/homebrew/bin/aerospace list-modes --current >/dev/null 2>&1; then
        /opt/homebrew/bin/aerospace reload-config --no-gui
      fi
    '';
  };

  # preserve custom key combinations and unrelated shortcuts in the same dictionary
  home.activation.disableWindowShortcuts = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run /usr/bin/osascript -l JavaScript <<'JS'
    ObjC.import('Foundation')
    const prefs = $.NSUserDefaults.alloc.initWithSuiteName('com.apple.symbolichotkeys')
    const key = 'AppleSymbolicHotKeys'
    const existing = prefs.dictionaryForKey(key)
    const shortcuts = existing.isNil() ? $.NSMutableDictionary.alloc.init : existing.mutableCopy
    for (const id of ${builtins.toJSON (map toString windowShortcuts)}) {
      const current = shortcuts.objectForKey(id)
      const entry = current.isNil() ? $.NSMutableDictionary.alloc.init : current.mutableCopy
      entry.setObjectForKey($(false), 'enabled')
      shortcuts.setObjectForKey(entry, id)
    }
    prefs.setObjectForKey(shortcuts, key)
    if (!prefs.synchronize) throw new Error('Failed to save macOS window shortcuts')
    JS
    run /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
  '';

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
