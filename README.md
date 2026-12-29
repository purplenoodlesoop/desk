# desk

A lean macOS workstation for Claude Code. Projects run down a sidebar, each
with its tabs — Claude sessions and shells — listed under it, and tabs can be
split to show side by side. Sessions and shells keep running when the window
closes and come back after a reboot.

desk drives the `claude` you already have installed, with your own settings,
hooks, plugins, skills and `CLAUDE.md`. It runs only on a claude.ai
subscription sign-in: API keys, auth tokens and provider variables are removed
before Claude Code starts, the account is checked before the first message, and
sends stop when Claude Code reports extra usage.

See [SPEC.md](SPEC.md) for the full design.

## Parts

- **deskd** — the backend, in [Kelp](https://github.com/purplenoodlesoop/kelp). It
  runs the installed Claude Code and shells, keeps state in SQLite, and serves the
  app over gRPC on a Unix socket. It runs as a launchd user agent.
- **desk.app** — the macOS app (Flutter). It renders what deskd reports and
  collects input.

## Requirements

- macOS with [Nix](https://nixos.org) (flakes enabled) and home-manager
- Xcode, if you build desk.app yourself
- [Claude Code](https://claude.com/product/claude-code), signed in with a
  claude.ai subscription (`claude auth login`)

## Install

deskd comes from the home-manager module this flake exports:

```nix
{
  inputs.desk.url = "github:purplenoodlesoop/desk";

  # in your home-manager configuration
  imports = [ inputs.desk.homeManagerModules.default ];
  services.desk.enable = true;
}
```

It listens on `~/Library/Application Support/desk/deskd.sock` and logs to
`~/Library/Logs/deskd.log`.

The app is ready to download for
[the Mac](https://github.com/purplenoodlesoop/desk/releases/download/updates/desk-macos.zip), where it updates itself from macOS 26 on,
and for [Android](https://github.com/purplenoodlesoop/desk/releases/download/updates/desk-android.apk).
Or build desk.app on the Mac yourself:

```sh
git clone https://github.com/purplenoodlesoop/desk
cd desk
nix run .#macos-app       # builds desk.app
nix run .#macos-install   # puts it into ~/Applications, once
```

From then on desk updates itself with [molt](https://github.com/purplenoodlesoop/molt),
on the Mac and on Android, from builds signed with two keys that the CI never has.
`nix run .#macos-release` lets Apple notarize the Mac app, `nix run .#publish-update`
signs it and the newest APK of the CI, puts them into the release `updates` and tells the push
service, to which every open desk listens, so that each hears of them at once.
The keys are in `MOLT_KEYS`, by default `~/.config/molt/keys`. Running it again does no
harm, and with a folder instead of GitHub it shows what it would put there and tells nobody.
An app built from a fork goes by the
[push service](https://github.com/purplenoodlesoop/molt#running-the-push-service) and the address of
the files in `nix/updates.nix`, and by the digest `MoltKey` and `molt.key` in its `Info.plist` and
`AndroidManifest.xml`.

## Development

- `nix flake check` runs every check: the contract, the backend and the app.
- `nix run .#generate` writes all generated code: the contract's for the backend
  and the app, and what the app's own generators make. `nix run .#deps` brings the
  lock files up to date, and `nix fmt` formats.
- `nix build -L .#check` checks the backend's types, `.#test.<Module>` runs its
  tests, and `nix run .#deskd-dev` runs it beside the one that is installed.
- `nix run .#deskd-stories` lives the stories of `deskd/Stories` once more and
  writes what the backend answered and told into them.
- `nix run .#app-smoke` uses the app's own code against a backend of its own,
  in a temporary folder and with a stand-in for Claude Code: tabs, messages,
  questions, shells, and a restart of the backend in the middle of a turn. Needs
  `nix run .#macos-app` once before, as `dev.sh` does.
- `app/tool/dev.sh <DESK_HOME>` runs the app headless with hot reload;
  `app/tool/snap.sh out.png` reloads it and writes a snapshot, and
  `app/tool/pointer.sh "x,y;x,y"` clicks or drags in it.

## License

MIT
