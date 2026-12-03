# End-to-end smoke test of the vm host: boots it, logs into Hyprland, opens the
# primary applications, exercises the toolchains and decrypts sops secrets.
# Run with `make test`. Needs KVM; GPU rendering is software (Mesa llvmpipe
# and lavapipe), so this proves windows open, not real-hardware behaviour.
{ inputs, pkgs }:
let
  # Throwaway age key and secrets generated at build time. Only for this test.
  testSecrets =
    pkgs.runCommand "sops-test-secrets"
      {
        nativeBuildInputs = [
          pkgs.age
          pkgs.sops
        ];
      }
      ''
        mkdir $out
        age-keygen -o $out/key.txt 2> /dev/null
        export SOPS_AGE_RECIPIENTS=$(age-keygen -y $out/key.txt)
        printf 'example: hello-from-sops\n' > plain.yaml
        sops encrypt --input-type yaml --output-type yaml plain.yaml > $out/secrets.yaml
      '';

  # Anthropic's unmodified Claude Code release binary: the same kind of file
  # Claude Desktop downloads at runtime. Not patched for NixOS on purpose.
  claudeCodeRelease = pkgs.runCommand "claude-code-release" { nativeBuildInputs = [ pkgs.zstd ]; } ''
    mkdir $out
    unzstd -q ${pkgs.claude-code.src} -o $out/claude
    chmod 755 $out/claude
  '';
in
pkgs.testers.runNixOSTest {
  name = "workstation";
  node = {
    specialArgs = { inherit inputs; };
    # The host sets nixpkgs.config (unfree allowlist) itself.
    pkgsReadOnly = false;
  };

  nodes.machine =
    { pkgs, ... }:
    {
      imports = [ ../hosts/vm ];

      # Host secrets: the test script installs the key at the real location
      # (/var/lib/sops-nix/key.txt) and re-runs activation, like a first
      # `nixos-rebuild switch` after `age-keygen` on a laptop.
      # validateSopsFiles reads the file during evaluation; these are built, not committed.
      sops = {
        validateSopsFiles = false;
        defaultSopsFile = "${testSecrets}/secrets.yaml";
        secrets.example = { };
      };
      environment.etc."sops-test/key.txt".source = "${testSecrets}/key.txt";
      environment.etc."claude-code-release".source = claudeCodeRelease;
      # User secrets use the real key location from modules/home/base.nix.
      home-manager.users.dev.sops = {
        validateSopsFiles = false;
        defaultSopsFile = "${testSecrets}/secrets.yaml";
        secrets.example = { };
      };
      systemd.tmpfiles.rules = [
        "d /home/dev/.config 0700 dev users -"
        "d /home/dev/.config/sops 0700 dev users -"
        "d /home/dev/.config/sops/age 0700 dev users -"
        "C /home/dev/.config/sops/age/keys.txt 0600 dev users - /etc/sops-test/key.txt"
      ];

      # Test-only inspection tools.
      environment.systemPackages = [
        pkgs.vulkan-tools
        pkgs.xdg-utils
      ];
    };

  testScript = ''
    import json
    import shlex

    def user(cmd):
        return machine.succeed(f"su - dev -c {json.dumps(cmd)}")

    def hypr(args):
        return user(f"hyprctl -i 0 {args}")

    def session(cmd):
        return user(f"XDG_RUNTIME_DIR=/run/user/1000 WAYLAND_DISPLAY=wayland-1 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus {cmd}")

    def clients():
        return json.loads(hypr("-j clients"))

    def window_classes():
        return [c["class"] for c in json.loads(hypr("-j clients"))]

    machine.wait_for_unit("multi-user.target")

    with subtest("system services"):
        for unit in ["NetworkManager", "greetd", "firewall", "systemd-logind"]:
            machine.require_unit_state(f"{unit}.service", "active")
        # D-Bus activated on first use.
        print(machine.succeed("powerprofilesctl get"))
        machine.succeed("test -e /run/current-system/sw/share/nix-ld/lib/ld.so")
        assert "zram0" in machine.succeed("swapon --show"), "no zram swap"

    with subtest("host secret is decrypted at activation"):
        machine.fail("test -e /run/secrets/example")
        machine.succeed("install -D -m 600 /etc/sops-test/key.txt /var/lib/sops-nix/key.txt")
        machine.succeed("/run/current-system/activate")
        assert machine.succeed("cat /run/secrets/example").strip() == "hello-from-sops"

    with subtest("log in through the greeter"):
        machine.wait_until_succeeds("pgrep -x tuigreet", timeout=60)
        machine.sleep(2)
        machine.send_chars("dev\n")
        machine.sleep(1)
        machine.send_chars("dev\n")

    with subtest("Hyprland session starts"):
        machine.wait_until_succeeds("su - dev -c 'hyprctl -i 0 monitors'", timeout=120)
        errors = hypr("configerrors").strip()
        assert errors in ("", "no errors"), errors
        for unit in ["waybar", "dock", "hypridle", "hyprpaper", "hyprpolkitagent", "pipewire", "wireplumber", "cliphist"]:
            machine.wait_until_succeeds(f"systemctl --user -M dev@ is-active {unit}.service", timeout=60)

    with subtest("user secret is decrypted"):
        machine.wait_until_succeeds("systemctl --user -M dev@ is-active sops-nix.service || test -e /home/dev/.config/sops-nix/secrets/example", timeout=60)
        assert user("cat ~/.config/sops-nix/secrets/example").strip() == "hello-from-sops"

    with subtest("applications open windows"):
        apps = {
            "ghostty": "com.mitchellh.ghostty",
            "thunar": "thunar",
            "firefox": "firefox",
            "zeditor": "dev.zed.Zed",
            "claude-desktop": "com.anthropic.Claude",
        }
        for cmd, cls in apps.items():
            hypr(f"dispatch 'hl.dsp.exec_cmd(\"{cmd}\")'")
            machine.wait_until_succeeds(
                f"su - dev -c 'hyprctl -i 0 -j clients' | grep -qi '\"class\": \"{cls}\"'", timeout=180
            )
        print(hypr("-j clients"))
        machine.screenshot("desktop")
        hypr("dispatch 'hl.dsp.focus({ workspace = 2 })'")
        machine.screenshot("bar-and-empty-workspace")
        # The dock hides until the pointer reaches the bottom edge (its
        # hotspot layer); a second, always-shown instance shows its look.
        machine.wait_until_succeeds("su - dev -c 'hyprctl -i 0 layers' | grep -q hotspot", timeout=30)
        assert "firefox" in user("cat ~/.cache/nwg-dock-pinned")
        hypr("dispatch 'hl.dsp.focus({ workspace = 1 })'")
        hypr("dispatch 'hl.dsp.exec_cmd(\"${pkgs.nwg-dock-hyprland}/bin/nwg-dock-hyprland -m -l top -i 40 -mb 6 -c fuzzel -ico view-app-grid-symbolic\")'")
        machine.wait_until_succeeds("su - dev -c 'hyprctl -i 0 layers' | grep -q nwg-dock", timeout=30)
        machine.sleep(2)
        machine.screenshot("dock")
        machine.succeed("pkill -u dev -f 'nwg-dock-hyprland -m'")
        hypr("dispatch 'hl.dsp.exec_cmd(\"fuzzel\")'")
        machine.wait_until_succeeds("pgrep -u dev -x fuzzel", timeout=30)
        machine.sleep(1)
        machine.screenshot("spotlight")
        machine.succeed("pkill -u dev -x fuzzel")
        # PAM unlocked the login keyring, so Claude Desktop stored its key
        # without a keyring password prompt.
        assert "gcr-prompter" not in window_classes(), window_classes()
        user("test -f ~/.local/share/keyrings/login.keyring")

    with subtest("desktop helpers: OSD, clipboard history, power menu, floating tools"):
        session("osd volume-up")
        notes = session("makoctl list")
        assert "Volume" in notes, notes
        session("osd brightness-down || true")
        session("wl-copy clipboard-history-works")
        machine.wait_until_succeeds("su - dev -c 'XDG_RUNTIME_DIR=/run/user/1000 cliphist list' | grep -q clipboard-history-works", timeout=30)
        machine.screenshot("osd")
        # The bar's Wi-Fi button, run exactly as Waybar would.
        bar = json.loads(user("cat ~/.config/waybar/config"))
        bar = bar[0] if isinstance(bar, list) else bar
        machine.succeed(f"printf '%s\\n' {shlex.quote(bar['network']['on-click'])} > /tmp/wifi.sh && chmod 755 /tmp/wifi.sh")
        hypr("dispatch 'hl.dsp.exec_cmd(\"/tmp/wifi.sh\")'")
        machine.wait_until_succeeds("su - dev -c 'hyprctl -i 0 -j clients' | grep -q tui.float", timeout=60)
        tool = [c for c in clients() if c["class"] == "tui.float"][0]
        assert tool["floating"] and tool["size"] == [900, 580], tool
        machine.sleep(2)
        machine.screenshot("wifi")
        hypr("dispatch 'hl.dsp.exec_cmd(\"powermenu\")'")
        machine.wait_until_succeeds("pgrep -u dev -x fuzzel", timeout=30)
        machine.sleep(1)
        machine.screenshot("powermenu")
        machine.succeed("pkill -u dev -x fuzzel")
        # Super+Tab and the scratchpad dispatchers parse and run.
        hypr("dispatch 'hl.dsp.focus({ workspace = \"previous\" })'")
        hypr("dispatch 'hl.dsp.workspace.toggle_special(\"scratch\")'")
        hypr("dispatch 'hl.dsp.workspace.toggle_special(\"scratch\")'")

    with subtest("graphics: Vulkan device for Zed"):
        out = user("vulkaninfo --summary 2>&1")
        print(out)
        assert "deviceName" in out, "no Vulkan device"

    with subtest("toolchains"):
        user("mkdir -p ~/t && cd ~/t && printf '#include <stdio.h>\\nint main(){puts(\"c\");}\\n' > a.c")
        assert user("cd ~/t && gcc a.c -o a-gcc && ./a-gcc").strip() == "c"
        assert user("cd ~/t && clang a.c -o a-clang && ./a-clang").strip() == "c"
        assert "gcc" in user("cc --version").lower()
        user("cd ~/t && printf '#include <iostream>\\nint main(){std::cout<<\"cpp\"<<std::endl;}\\n' > b.cpp")
        assert user("cd ~/t && g++ b.cpp -o b-gcc && ./b-gcc").strip() == "cpp"
        assert user("cd ~/t && clang++ b.cpp -o b-clang && ./b-clang").strip() == "cpp"
        user("mkdir -p ~/t/cm && cd ~/t/cm && cp ../b.cpp main.cpp && printf 'cmake_minimum_required(VERSION 3.20)\\nproject(t CXX)\\nadd_executable(t main.cpp)\\n' > CMakeLists.txt")
        user("cd ~/t/cm && cmake -G Ninja -B build && cmake --build build && ./build/t")
        user("cd ~/t && cargo new --vcs none hello-rs && cd hello-rs && cargo build --offline && cargo clippy --offline && cargo fmt --check")
        assert user("cd ~/t/hello-rs && ./target/debug/hello-rs").strip() == "Hello, world!"
        user("mkdir -p ~/t/go && cd ~/t/go && printf 'package main\\nimport \"fmt\"\\nfunc main(){fmt.Println(\"go\")}\\n' > main.go && go mod init t && go build -o g . && ./g")
        assert user("cd ~/t && printf 'console.log(1+1)' > a.ts && bun a.ts").strip() == "2"
        assert user("python3 -c 'print(40+2)'").strip() == "42"
        user("cd ~/t && uv init --bare --no-workspace py && cd py && UV_OFFLINE=1 uv run python -c 'import sys; print(sys.version)'")
        for tool in ["clangd --version", "gdb --version", "make --version", "ninja --version", "pkg-config --version",
                     "rust-analyzer --version", "gopls version", "nixd --version", "nixfmt --version", "uv --version",
                     "nh --version", "gh --version", "rg --version", "fd --version", "jq --version", "zip -v",
                     "unzip -v", "wget --version", "curl --version", "direnv version", "starship --version",
                     "codex --version", "lazygit --version", "delta --version", "eza --version",
                     "bat --version", "zoxide --version", "fzf --version", "btop --version",
                     "fastfetch --version", "hyperfine --version", "perf --version", "strace --version",
                     "powertop --version", "bluetui --version", ", --version"]:
            user(tool)
        # The prebuilt nix-index database answers offline.
        assert "cowsay" in user("nix-locate --whole-name --at-root /bin/cowsay")
        machine.succeed("su - dev -c 'test -d \"$RUST_SRC_PATH\"'")

    with subtest("Desktop's downloaded Claude Code runs through nix-ld"):
        interp = machine.succeed("${pkgs.file}/bin/file -L /etc/claude-code-release/claude")
        assert "/lib64/ld-linux-x86-64.so.2" in interp, interp
        print(user("/etc/claude-code-release/claude --version"))

    with subtest("nothing redundant on PATH"):
        for absent in ["node", "npm", "yarn", "pnpm", "claude", "nvim", "vim", "tmux", "code", "docker", "podman", "wofi", "rofi"]:
            user(f"! command -v {absent}")

    with subtest("generated configuration"):
        codex = user("cat ~/.codex/config.toml")
        for line in ['approval_policy = "never"', 'sandbox_mode = "workspace-write"', 'model_reasoning_effort = "high"', "network_access = true"]:
            assert line in codex, line
        assert "danger-full-access" in user("cat ~/.codex/unrestricted.config.toml")
        user("test -s ~/.codex/AGENTS.md && test -s ~/.claude/CLAUDE.md")
        settings = json.loads(user("cat ~/.claude/settings.json"))
        assert settings["permissions"]["defaultMode"] == "auto", settings
        user("test -w ~/.claude/settings.json && test -w ~/.codex/config.toml")
        zed = user("cat ~/.config/zed/settings.json")
        assert '"disable_ai": true' in zed or '"disable_ai":true' in zed
        assert "macOS Classic Dark" in zed
        assert "Apple System Colors" in user("cat ~/.config/ghostty/config")
        assert "Inter" in user("fc-match sans-serif")
        assert "firefox.desktop" in user("xdg-mime query default x-scheme-handler/https")
        assert "dev.zed.Zed.desktop" in user("xdg-mime query default text/plain")
        assert "thunar.desktop" in user("xdg-mime query default inode/directory")

    with subtest("hypridle DPMS commands set, not toggle"):
        # Unknown arguments fall back to "toggle" and still print "ok", so
        # check the resulting state twice in a row.
        def dpms_on():
            return json.loads(hypr("-j monitors"))[0]["dpmsStatus"]
        def dpms(state):
            hypr(f"dispatch 'hl.dsp.dpms({{ action = \"{state}\" }})'")
        for state, expected in [("off", False), ("off", False), ("on", True), ("on", True)]:
            dpms(state)
            assert dpms_on() == expected, (state, expected)

    with subtest("screen locks"):
        # Same signal hypridle and Super+Escape use (lock_cmd runs hyprlock).
        machine.succeed("loginctl lock-sessions")
        # hyprlock starts; it cannot draw in this VM (no GPU render node for
        # its GBM buffers), so its appearance is only checked on hardware.
        machine.wait_until_succeeds("pgrep -u dev -x hyprlock", timeout=30)
  '';
}
