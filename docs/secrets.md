# Secrets (sops-nix + age)

Secrets are optional. The configuration builds and boots without any key, and
nothing is decrypted until a host or user declares `sops.secrets`.

How it works: secret files are encrypted with [sops](https://github.com/getsops/sops)
to one or more **age public keys** (recipients) and committed. On the machine,
[sops-nix](https://github.com/Mic92/sops-nix) decrypts them at runtime with the
matching **private key**, which never leaves that machine. Builds and CI only
ever see ciphertext.

| Kind | Encrypted file | Private key | Decrypted to |
| --- | --- | --- | --- |
| Host | `hosts/<host>/secrets.yaml` | `/var/lib/sops-nix/key.txt` | `/run/secrets/<name>` (boot/switch) |
| User | `secrets/<user>.yaml` | `~/.config/sops/age/keys.txt` | `~/.config/sops-nix/secrets/<name>` (login) |

SSH keys are deliberately not used as age keys; existing machine credentials
are never imported.

Tools are not installed globally; run them from the pinned nixpkgs:
`nix shell nixpkgs#sops nixpkgs#age`.

## 1. Generate keys

User key (one per person, reusable across laptops):

```sh
mkdir -p ~/.config/sops/age
age-keygen -o ~/.config/sops/age/keys.txt
chmod 600 ~/.config/sops/age/keys.txt
age-keygen -y ~/.config/sops/age/keys.txt   # prints the public key
```

Host key (one per laptop):

```sh
age-keygen | sudo install -D -m 600 /dev/stdin /var/lib/sops-nix/key.txt
sudo age-keygen -y /var/lib/sops-nix/key.txt
```

Recovery key (one per team or person): generate it on a trusted machine, store
the private key offline (password manager, printed copy in a safe), and delete
the local file. Only its public key goes into `.sops.yaml`:

```sh
age-keygen -o recovery.txt && age-keygen -y recovery.txt
# back up recovery.txt offline, then: shred -u recovery.txt
```

Back up the user key the same way; losing every private key for a file means
losing its secrets.

## 2. Register recipients

Uncomment `.sops.yaml` and fill in the public keys. Every rule should include
the recovery key, and host rules should include the admin's user key so the
file can be edited from a user account.

## 3. Create and edit secrets

```sh
sops hosts/laptop/secrets.yaml      # opens $EDITOR on the decrypted content
sops secrets/alice.yaml
git add hosts/laptop/secrets.yaml secrets/alice.yaml
```

## 4. Use secrets

Host (`hosts/laptop/default.nix`):

```nix
sops.defaultSopsFile = ./secrets.yaml;
sops.secrets."example-token" = {
  owner = config.user.name;   # default owner is root
};
# Reference the path, never the value: config.sops.secrets."example-token".path
```

User (in the host file, or a Home Manager module):

```nix
home-manager.users.${config.user.name}.sops = {
  defaultSopsFile = ../../secrets/alice.yaml;
  secrets.github-token = { };
};
# Available at ~/.config/sops-nix/secrets/github-token after login.
```

Never interpolate a secret's value into Nix (`builtins.readFile` on a decrypted
file and similar): it would end up world-readable in the Nix store.

## 5. Rotate

- **Add or remove a recipient** (new laptop, departed person): edit
  `.sops.yaml`, then re-encrypt the data key for the new recipient list:
  `sops updatekeys hosts/laptop/secrets.yaml`.
- **Rotate the data key** of a file: `sops rotate -i <file>`.
- **A private key leaked**: remove its recipient and run `updatekeys`, then
  change the secret values themselves at their source. Old ciphertext stays in
  Git history and remains readable with the leaked key.

## 6. Recover

On a fresh machine with no working key: restore the recovery private key to
`~/.config/sops/age/keys.txt` temporarily, generate the new user/host keys,
add them to `.sops.yaml`, run `sops updatekeys` on each file, then remove the
recovery key from the machine again.
