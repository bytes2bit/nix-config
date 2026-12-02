# Common commands. HOST defaults to this machine's short hostname, which must
# match a name under nixosConfigurations in flake.nix. Override: make build HOST=vm
HOST ?= $(shell hostname -s)
NIX ?= nix --extra-experimental-features "nix-command flakes"

.PHONY: help build eval test vm apply boot rollback fmt fmt-check update update-claude

help:
	@echo "make build          Build HOST's system without activating it (./result)"
	@echo "make eval           Evaluate every output and check formatting/assertions (no builds)"
	@echo "make test           Boot the vm host in QEMU and run the smoke test (needs KVM)"
	@echo "make vm             Start the vm host interactively (login: dev / dev)"
	@echo "make apply          Build and switch HOST to this configuration now"
	@echo "make boot           Build and activate HOST on next boot"
	@echo "make rollback       Switch back to the previous system generation"
	@echo "make fmt            Format all Nix files"
	@echo "make fmt-check      Fail if any Nix file is not formatted"
	@echo "make update         Update flake.lock (nixpkgs, home-manager, sops-nix)"
	@echo "make update-claude  Pin Claude Desktop to the newest signed release"
	@echo "HOST=$(HOST)"

build:
	nixos-rebuild build --flake .#$(HOST)

eval:
	$(NIX) flake check --no-build

test:
	$(NIX) build -L .#checks.x86_64-linux.vm-test

vm:
	$(NIX) run .#nixosConfigurations.vm.config.system.build.vm

apply:
	sudo nixos-rebuild switch --flake .#$(HOST)

boot:
	sudo nixos-rebuild boot --flake .#$(HOST)

rollback:
	sudo nixos-rebuild switch --rollback

fmt:
	$(NIX) fmt

fmt-check:
	$(NIX) fmt -- --ci

update:
	$(NIX) flake update

update-claude:
	$(NIX) shell --inputs-from . nixpkgs#gnupg nixpkgs#curl -c ./pkgs/claude-desktop/update.sh
