# nix-config-base

Shared macOS setup for Apple Silicon Macs, built with nix-darwin and Home Manager.

This repo holds settings that every machine uses. Each machine has its own repo that uses this one as a flake input and adds its own settings. This repo is public, so it must not contain anything personal or work-related, such as names, emails, keys or employer tools.

| File | What it holds |
| --- | --- |
| `flake.nix` | Inputs, the shared modules, and the `mkMac` helper |
| `modules/system.nix` | macOS settings, Homebrew apps, Dock, keyboard, Touch ID for sudo |
| `modules/home.nix` | zsh, git defaults, tmux, starship, ghostty, fzf, nvim config clone |
| `scripts/setup.sh` | Sets up a new Mac (not used by builds) |
| `flake.lock` | Pinned versions (keep committed) |

## Set up a new Mac

Log in as an administrator and run:

```bash
curl -fsSL https://raw.githubusercontent.com/daniel-chung/nix-config-base/main/scripts/setup.sh | bash
```

`scripts/setup.sh`:
1. Installs the Xcode command line tools, Homebrew and Nix if they're missing.
2. Asks for the macOS username (default: the current user), a configuration name (default `work`), your git name and email, and where to create the repo (default `~/.config/nix-config`).
3. Writes `flake.nix`, `home.nix` and `system.nix` there, then locks and commits them.
4. Applies the configuration.

When it finishes, open a new terminal. From then on, run `rebuild` to apply changes.

### Pass answers as flags

To skip the prompts, put flags after `bash -s --`:

```bash
curl -fsSL https://raw.githubusercontent.com/daniel-chung/nix-config-base/main/scripts/setup.sh \
  | bash -s -- --user yourusername --name work --git-name "Your Name" --git-email you@work.com
```

| Flag | Meaning |
| --- | --- |
| `--user` | macOS username (default: the current user) |
| `--name` | Configuration name, used as `#name` with `darwin-rebuild` (default `work`) |
| `--git-name`, `--git-email` | Git identity for this machine |
| `--dir` | Where to create the repo (default `~/.config/nix-config`) |
| `--files-only` | Create the repo and check that it builds, without changing the system |

### If the folder already exists

The script won't write into a folder that has files in it. Move the old one aside, or choose another folder with `--dir`:

```bash
mv ~/.config/nix-config ~/.config/nix-config-old
```

### Run it from a local copy

To try unpushed changes to this repo, run the script from your clone and point it at the local base:

```bash
BASE_URL=path:$HOME/.config/nix-config-base bash ~/.config/nix-config-base/scripts/setup.sh
```

The `curl` command always gets the version on GitHub's `main` branch, so push script or base changes before using it on another Mac.

Machine configurations never use this script, because Nix only reads files that `flake.nix` refers to.

## Use it in a machine repo

`scripts/setup.sh` creates these files for you. To write them by hand, a machine repo needs three files.

`flake.nix`:

```nix
{
  inputs.base.url = "github:daniel-chung/nix-config-base";

  outputs = { base, ... }: {
    darwinConfigurations.personal = base.lib.mkMac {
      user = "yourusername";              # output of `whoami`
      name = "personal";                  # must match the name above
      darwinModules = [ ./system.nix ];
      homeModules = [ ./home.nix ];
    };
  };
}
```

`home.nix`, where the git identity must go:

```nix
{ ... }: {
  programs.git.settings.user = {
    name = "Your Name";
    email = "you@example.com";
  };
}
```

`system.nix`, for apps only this machine needs:

```nix
{ ... }: {
  homebrew.casks = [ "spotify" ];
}
```

Lists and attribute sets from a machine repo are added to the ones here. Setting the same single option, such as a number or string, to different values in two places causes an error. To replace a value from this repo, use `lib.mkForce`.

### What `mkMac` takes

| Argument | Meaning |
| --- | --- |
| `user` | macOS username. Sets the primary user and the Home Manager user. |
| `name` | The configuration's name, such as `personal` or `work`. Must match the `darwinConfigurations` attribute. |
| `flakePath` | Where the machine repo is cloned (optional, default `~/.config/nix-config`) |
| `darwinModules` | Extra nix-darwin modules (optional) |
| `homeModules` | Extra Home Manager modules (optional) |

`mkMac` adds a `rebuild` alias that runs `sudo darwin-rebuild switch --flake <flakePath>#<name>`. A machine repo can replace it by setting `programs.zsh.shellAliases.rebuild` in its `home.nix`.

If a machine repo builds its own system without `mkMac`, it can import `darwinModules.default` and `homeModules.default` directly. Those modules expect a `user` argument passed through `specialArgs`, and the `rebuild` alias isn't included.

## Change shared settings

1. Edit the files here, then commit and push.
2. In each machine repo, pull the change in and apply it:

   ```bash
   nix flake update base
   rebuild
   ```

3. Commit the machine repo's updated `flake.lock`.

Machines only get a change when you run `nix flake update base` there, so you can update one machine at a time.

### Test before pushing

From a machine repo, build against your local copy of this repo:

```bash
rebuild --override-input base path:$HOME/.config/nix-config-base
```

Run `git add` on any new file here first, because flakes ignore untracked files.

## Update packages

```bash
nix flake update
```

Test it from a machine repo as shown above, then commit the new `flake.lock`. Machine repos get the new versions the next time they run `nix flake update base`.
