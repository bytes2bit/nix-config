# Reusable system baseline for every machine. Hardware lives in hosts/<name>/.
{
  config,
  inputs,
  lib,
  ...
}:
{
  imports = [
    inputs.home-manager.nixosModules.home-manager
    inputs.sops-nix.nixosModules.sops
    ./claude-desktop.nix
    ./hyprland
  ];

  # The only custom option: the primary user's login name, set per host.
  options.user.name = lib.mkOption {
    type = lib.types.str;
    description = "Primary username for this system (set per host).";
  };

  config = {
    nixpkgs.config.allowUnfreePredicate =
      pkg:
      builtins.elem (lib.getName pkg) [
        "claude-desktop"
        "chatgpt"
      ];

    nix = {
      channel.enable = false;
      # Resolve `nixpkgs#foo` and `<nixpkgs>` to the pinned input, not the registry.
      registry.nixpkgs.flake = inputs.nixpkgs;
      nixPath = [ "nixpkgs=${inputs.nixpkgs}" ];
      settings.experimental-features = [
        "nix-command"
        "flakes"
      ];
      optimise.automatic = true;
      # Rebuilds run at batch priority and idle I/O, so the desktop stays
      # responsive while `nh os switch` compiles.
      daemonCPUSchedPolicy = "batch";
      daemonIOSchedClass = "idle";
    };

    # Compressed swap in RAM: on 8 GB, Rust and browser tabs fit side by side
    # instead of stalling on disk swap. Disk swap (if any) stays as overflow.
    zramSwap = {
      enable = true;
      memoryPercent = 50;
    };
    boot.kernel.sysctl = {
      # Tuned for zram, where swapping is cheap (as Fedora and Pop!_OS do).
      "vm.swappiness" = 180;
      "vm.page-cluster" = 0;
      # Lets `perf` profile your own processes without root.
      "kernel.perf_event_paranoid" = 1;
    };
    # Under memory pressure, kill the runaway app, not the whole session.
    systemd.oomd.enableUserSlices = true;

    boot.loader = {
      systemd-boot = {
        enable = true;
        configurationLimit = 10;
      };
      efi.canTouchEfiVariables = true;
      timeout = 3;
    };

    hardware.enableRedistributableFirmware = true;
    services.fwupd.enable = true;

    networking = {
      networkmanager.enable = true;
      firewall.enable = true;
    };
    systemd.services.NetworkManager-wait-online.enable = false;

    hardware.bluetooth.enable = true;

    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      pulse.enable = true;
      wireplumber.enable = true;
    };

    # Laptop power: balanced/power-saver profiles; lid and suspend use logind defaults.
    services.power-profiles-daemon.enable = true;
    # Shut down cleanly at 2% battery instead of losing power mid-write.
    services.upower = {
      enable = true;
      criticalPowerAction = "PowerOff";
    };

    # The console follows the host's keyboard layout (services.xserver.xkb.*).
    console.useXkbConfig = true;

    security.sudo.wheelNeedsPassword = true;

    programs.nh = {
      enable = true;
      flake = lib.mkDefault "/home/${config.user.name}/nix-config";
      clean = {
        enable = true;
        extraArgs = "--keep 10 --keep-since 14d";
      };
    };

    # Home Manager owns compinit and the prompt.
    programs.zsh = {
      enable = true;
      enableBashCompletion = false;
      enableGlobalCompInit = false;
      promptInit = "";
    };

    users.users.${config.user.name} = {
      isNormalUser = true;
      extraGroups = [
        "networkmanager"
        "wheel"
      ];
      shell = config.programs.zsh.package;
    };

    # Host-level secrets. Nothing is decrypted until a host declares sops.secrets.
    sops.age = {
      keyFile = "/var/lib/sops-nix/key.txt";
      sshKeyPaths = [ ];
    };
    sops.gnupg.sshKeyPaths = [ ];

    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
      backupFileExtension = "hm-backup";
      extraSpecialArgs = { inherit inputs; };
      sharedModules = [
        inputs.sops-nix.homeManagerModules.sops
        inputs.nix-index-database.homeModules.nix-index
      ];
      users.${config.user.name}.imports = [ ../home/base.nix ];
    };
  };
}
