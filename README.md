# wipelock

Lock your MacBook's keyboard and trackpad and black out the screen while you clean it.

To unlock, **type the unlock phrase (default `unlock`) one key at a time**. Wiping with a cloth presses many keys at once and in random order, so it can't type the phrase by accident.

## Install

**Homebrew**

```sh
brew install candemirtas004/tap/wipelock
```

**Or without Homebrew**: paste this in Terminal. It downloads a prebuilt universal binary (Apple Silicon + Intel), verifies its checksum and installs it to `/usr/local/bin`, asking for your password if needed:

```sh
curl -fsSL https://raw.githubusercontent.com/candemirtas004/wipelock/main/install.sh | sh
```

Neither option needs Xcode. Requires macOS 13 (Ventura) or later.

### One-time permission

wipelock needs **Accessibility** permission to block the keyboard. Because it runs inside your terminal, the permission goes to your **terminal app**:

1. Run `wipelock -t 30`. If permission is missing, wipelock opens **System Settings → Privacy & Security → Accessibility** for you and tells you which app to enable.
2. Turn on your terminal app (Terminal, iTerm2, Ghostty, …).
3. Quit the terminal completely (**⌘Q**), reopen it, and run `wipelock -t 30` again.

The screen fades to black. Type `unlock` one key at a time, or wait 30 seconds for the auto-unlock.

### Update / uninstall

- Homebrew: `brew upgrade wipelock` / `brew uninstall wipelock`
- Install script: run it again to update; `sudo rm /usr/local/bin/wipelock` to uninstall

### Build from source

Needs Swift 5.9+ (Xcode or `xcode-select --install`):

```sh
git clone https://github.com/candemirtas004/wipelock.git
cd wipelock
make build
sudo install -m 755 .build/release/wipelock /usr/local/bin/wipelock
```

### Releasing (maintainers)

Bump `version` in `Sources/wipelock/main.swift`, then push a matching tag. GitHub Actions builds, tests and publishes the release that `install.sh` downloads:

```sh
git tag v0.1.1 && git push origin v0.1.1
```

Then update the Homebrew formula in [candemirtas004/homebrew-tap](https://github.com/candemirtas004/homebrew-tap) (`Formula/wipelock.rb`): set `url` to the new tag and `sha256` to the value in the release's `.sha256` asset.

## Usage

```sh
wipelock                    # lock keyboard + trackpad, black screen, type "unlock" to exit
wipelock -p temizlik        # custom unlock phrase
wipelock -t 120             # auto-unlock after 2 minutes (default 600, 0 = never)
wipelock -k                 # keyboard only; trackpad stays usable
```

| Option | Description |
|---|---|
| `-p, --phrase <word>` | Unlock phrase, ≥ 4 ASCII letters/digits (default `unlock`) |
| `-t, --timeout <sec>` | Safety auto-unlock (default `600`, `0` disables) |
| `-k, --keyboard-only` | Don't block mouse/trackpad |

### Unlock rules

- Each key must be pressed **on its own** (no other key held down, no ⌘/⌃/⌥).
- No more than **2 seconds** between keys.
- Any wrong key, modifier or multi-key press resets progress. Dots on screen show progress.

## What it does

- Swallows all keyboard events, including media/brightness keys, ⌘Tab, ⌘Q and Force Quit (⌘⌥⎋).
- Also swallows clicks, cursor movement, scrolling and trackpad gestures (unless `-k`).
- Fades every display to black (above the menu bar and Dock) and hides the cursor; fades back out on unlock.
- Keeps the display awake, and restores Caps Lock to its original state on exit.

## Limitations

- **The power button / Touch ID can't be blocked.** macOS handles them below user space, and a press will lock or sleep the Mac.
- Emergency exit: from another machine via SSH, run `pkill wipelock`, or wait for the timeout.
