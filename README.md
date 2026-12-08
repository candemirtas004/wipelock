# wipelock

Lock your MacBook's keyboard and trackpad and black out the screen while you clean it.

To unlock, **type the unlock phrase (default `unlock`) one key at a time**. Wiping with a cloth presses many keys at once and in random order, so it can't type the phrase by accident.

## Requirements

- macOS 13 (Ventura) or later
- Swift 5.9+: install **Xcode** from the App Store, or just the Command Line Tools:

  ```sh
  xcode-select --install
  ```

## Installation

### 1. Clone and build

```sh
git clone https://github.com/candemirtas004/wipelock.git
cd wipelock
make build
```

This builds the release binary at `.build/release/wipelock`.

### 2. Put it on your PATH

**Option A: system-wide (`/usr/local/bin`, needs your password)**

```sh
sudo mkdir -p /usr/local/bin
sudo install -m 755 .build/release/wipelock /usr/local/bin/wipelock
```

> Don't run `sudo make install`. It runs the build as root, and the root-owned files it leaves in `.build/` break later builds. If that already happened, fix it with `sudo chown -R "$USER" .build`.

**Option B: user-only (`~/.local/bin`, no sudo)**

```sh
make install PREFIX=~/.local
```

If `~/.local/bin` isn't on your PATH yet, add it:

```sh
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc
source ~/.zshrc
```

Check that it works:

```sh
wipelock --version
```

### 3. Grant Accessibility permission

wipelock blocks input with a HID event tap, which macOS only allows for apps that have **Accessibility** permission. Because wipelock runs inside your terminal, the permission goes to the **terminal app**, not to wipelock itself.

1. Run `wipelock` once. macOS shows a permission prompt and wipelock exits with a message.
2. Open **System Settings → Privacy & Security → Accessibility**.
3. Turn on your terminal app (Terminal, iTerm2, Ghostty, …). If it isn't listed, click **+** and add it from `/Applications` (Terminal lives in `/Applications/Utilities`).
4. **Quit the terminal completely (⌘Q) and reopen it.** The permission only applies after a restart.

### 4. Try it safely

For the first run, use a short timeout so that it unlocks automatically, even if something goes wrong:

```sh
wipelock -t 30
```

The screen fades to black. Type `unlock` one key at a time, or wait 30 seconds.

### Updating

```sh
cd wipelock
git pull
make build
sudo install -m 755 .build/release/wipelock /usr/local/bin/wipelock   # or: make install PREFIX=~/.local
```

### Uninstalling

```sh
sudo rm /usr/local/bin/wipelock      # or: rm ~/.local/bin/wipelock
```

You can also remove your terminal from the Accessibility list if no other tool needs it.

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
