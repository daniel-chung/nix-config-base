# nix-config-base

Shared macOS setup for Apple Silicon Macs, built with nix-darwin and Home Manager.

This repo holds settings that every machine uses. Each machine has its own repo that uses this one as a flake input and adds its own settings. This repo is public, so it must not contain anything personal or work-related, such as names, emails, keys or employer tools.

| File | What it holds |
| --- | --- |
| `flake.nix` | Inputs, the shared modules, and the `mkMac` helper |
| `modules/system.nix` | macOS settings, Homebrew apps, Dock, keyboard, Touch ID for sudo |
| `modules/home.nix` | zsh, git defaults, tmux, starship, ghostty, fzf, nvim config clone |
| `flake.lock` | Pinned versions (keep committed) |

## Use it in a machine repo

A machine repo needs three files.

`flake.nix`:

```nix
{
  inputs.base.url = "github:YOURNAME/nix-config-base";

  outputs = { base, ... }: {
    darwinConfigurations.personal = base.lib.mkMac {
      user = "yourusername";              # output of `whoami`
      darwinModules = [ ./system.nix ];
      homeModules = [ ./home.nix ];
    };
  };
}
```

`home.nix`, where the git identity and `rebuild` alias must go:

```nix
{ ... }: {
  programs.git.settings.user = {
    name = "Your Name";
    email = "you@example.com";
  };
  programs.zsh.shellAliases.rebuild =
    "sudo darwin-rebuild switch --flake ~/.config/nix-config#personal";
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
| `darwinModules` | Extra nix-darwin modules (optional) |
| `homeModules` | Extra Home Manager modules (optional) |

If a machine repo builds its own system without `mkMac`, it can import `darwinModules.default` and `homeModules.default` directly. Those modules expect a `user` argument passed through `specialArgs`.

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
