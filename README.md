# WeissRecomp

Re-compilation of LIGHTNING RETURNS: FINAL FANTASY XIII, currently targeting x64 Windows, x64/ARM64 Linux and macOS.

WeissRecomp builds a native port of **LIGHTNING RETURNS: FINAL FANTASY XIII** on your own computer. It uses your own Steam version of the game to do this. It is the third of the series, after [WhiteRecomp](https://github.com/ps4star/WhiteRecomp) (FINAL FANTASY XIII) and [AlbaRecomp](https://github.com/ps4star/AlbaRecomp) (FINAL FANTASY XIII-2), and is built with the same translator, runtime and launcher.

Official Discord: https://discord.gg/FHpmpnBJC

The core translation component (XRC; x86 -> C translator+re-compiler) is open source! It lives at https://github.com/ps4star/XRC

> [!IMPORTANT]
> WeissRecomp does **not** contain the game or any copyrighted game data or assets. You need a legitimate copy of LIGHTNING RETURNS: FINAL FANTASY XIII installed from Steam (the current Steam version).

> [!NOTE]
> The game has been played from the start through the opening: the intro movie, the opening cutscene, the first battle and the first field with its tutorials. Much of the game hasn't been played on the port yet, so please report anything that goes wrong (with the game's `WeissRecomp.log`, beside it).

## Download

Get the launcher for your system from the [Releases page](https://github.com/ps4star/WeissRecomp/releases):

| System | File |
| --- | --- |
| Windows (64-bit) | `WeissRecompLauncher_windows.exe` |
| Linux (x86-64) | `WeissRecompLauncher_linux` (run `chmod +x` on it first; less tested than Windows; needs glibc 2.35 or newer: Ubuntu 22.04, Debian 12, Fedora 36, SteamOS 3 and later) |
| Linux (ARM64) | `WeissRecompLauncher_linux_arm64` (run `chmod +x` on it first; glibc 2.35 or newer, as above; untested with this game so far: it builds and runs the game on the ARM64 computer itself, which needs Clang, Vulkan drivers and SDL2) |
| macOS 10.15 Catalina or newer on Intel, macOS 11 or newer on Apple silicon | `WeissRecompLauncher_macos.zip`: unzip it and open `WeissRecomp.app`. It isn't signed, so the first time right-click it and choose **Open** (or run `xattr -dr com.apple.quarantine WeissRecomp.app`). **Experimental and untested so far**: see [macOS](#macos). |

There is no Android build of WeissRecomp.

Put the launcher in a folder of its own. **Build** creates the game beside it.

## Quick start

1. **Start the launcher.** It finds the game through Steam. If it doesn't, press **Browse…** and pick the `LIGHTNING RETURNS FINAL FANTASY XIII` folder (the one containing `LRFF13.exe` and `weiss_data`).
2. **Install what it says is missing.** Usually that's just a C compiler. The launcher offers to install one, and asks for administrator permission only for an install that needs it.
3. **Options** (optional). See [Options](#options) below. The cutscenes need nothing: they play from the game's own movie files (see [Cutscenes](#cutscenes)).
4. **Build.** This compiles the game, which takes a few minutes. The result is `WeissRecomp.exe` (Linux: `WeissRecomp`) beside the launcher, with `WeissRecomp.cfg` next to it, which records where your game and saves are.
5. **Run** starts the game. You can also start `WeissRecomp.exe` directly.

**The launcher's language:** the drop-down at the top right of its window (English, 日本語, 繁體中文, 简体中文, 한국어, Русский, Deutsch, Français, Español, Português (Brasil), Italiano, Polski). It changes only the launcher's own text.

**As AppImage** (Linux launchers: the switch above **Build**). When it's on, Build makes one file, `WeissRecomp-x86_64.AppImage` (or `-aarch64` on ARM64), instead of `WeissRecomp` and its `WeissRecomp.cfg`: the game, its settings and an icon packed into a single program you can keep anywhere.

A **Build** compiles only what changed since the last one, so a second Build is much quicker than the first. **Clear Cache** (left of Build) deletes everything the launcher and the game have stored: the whole data folder (`%LOCALAPPDATA%\lrff13-launcher` on Windows, `~/Library/Application Support/lrff13-launcher` on macOS, `~/.local/share/lrff13-launcher` on Linux) and, beside the launcher, the built game with its `.cfg`, logs, crash reports and pipeline caches (nothing else in that folder), so the next Build starts over. Use it if a Build behaves strangely. After you update the launcher, it notices that your game was built by the older one and asks you to **Clear Cache and Build**. Kept: your saves (`cdrive`) and the launcher's settings.

## Requirements

- **LIGHTNING RETURNS: FINAL FANTASY XIII from Steam.** WeissRecomp reads the game program (`LRFF13.exe`, which must be the current Steam version, unmodified) and all the game's files from your install. A patched `LRFF13.exe` is refused: have Steam restore it (Properties > Installed Files > Verify integrity of game files). Both Steam editions work, the North America / Europe one and the region-locked Asian one: their `LRFF13.exe` is the same program.
- **Clang** (the C compiler the game is built with).
  - On Windows: LLVM-MinGW, or MSYS2's Clang. Visual C++ can't build the game.
  - On Linux: `clang`.
  - On macOS: Apple's command line tools (`xcode-select --install`; the launcher offers to start that).
  - The launcher lists every compiler it can use and offers to install Clang if there is none. On Windows, **Install it for me** downloads LLVM-MinGW (release 20261117, from its GitHub page; checked) into the launcher's own folder in AppData and uses its `clang.exe`: nothing to set up. If you installed Clang and the launcher still doesn't find it, use **Choose clang.exe…** in its "A C compiler is needed" dialog.
- **A GPU with Vulkan** (1.0 or newer; 1.3 is best).
- **SDL2 (Linux):** the launcher's window and the game both use it. When it is missing, the launcher says so and offers to install it. The macOS app carries its own.

## Cutscenes

LIGHTNING RETURNS' movies are Bink 2 videos packed in `weiss_data/movie`. They play as they are, through the game's own `bink2w32.dll` (translated along with the game): nothing to convert, the original picture and sound. **Cutscene Files** (Features & Mods > Cutscenes) shows **Bink2**.

**Convert Movies** (Home tab) is optional: it makes MP4 copies once, with the game's own `bink2w32.dll` (on Linux through Wine; the macOS app carries its own Wine), which FFmpeg plays with less work for a slow computer. Both voice languages' movies are converted; it takes a while and needs a few GB of free space. With MP4s there, **Cutscene Files** chooses between **MP4** and **Bink2**; a cutscene that won't open in one plays from the other. **Discard Movies** then cuts the movie archives down to free their space (those cutscenes play from their MP4s only). Have Steam verify the game's files to get them back.

**Brightness**, **Contrast** and **Saturation** (Features & Mods > Cutscenes; percent, 100 as is) adjust the movies' picture. They take effect the next time a movie starts, with no Build needed.

## macOS

macOS support has not been run on a Mac yet. Reports of what works and what doesn't are very welcome.

- **The game files:** LIGHTNING RETURNS: FINAL FANTASY XIII on Steam is a Windows game, so Steam for macOS won't install it. Copy the `LIGHTNING RETURNS FINAL FANTASY XIII` folder from a Windows PC (or from a CrossOver or Whisky install of Steam), then pick it with **Browse…**.
- **What Build makes:** a native game for your Mac (ARM64 on Apple silicon, x86-64 on Intel Macs) in `~/Library/Application Support/lrff13-launcher/game`, not beside the launcher. **Run** starts it.
- **A Mac app for the game:** each Build also puts **LIGHTNING RETURNS FINAL FANTASY XIII (WeissRecomp).app** in `~/Applications`. Start the game from there, Launchpad or Spotlight without opening the launcher.
- **Graphics, sound and controllers:** the app carries MoltenVK (Vulkan on Apple's Metal) and SDL2, so there is nothing to install.

## Options

The options are saved between sessions, on two tabs:

- **Game Options:** passed to the game when it starts, so they take effect the next time you start the game, with no rebuild. Most of them can also be changed while you play, in the in-game options menu (**F1**).
- **Build Options:** only what changes how the game is compiled: **Compiler**, **Optimization Level**, **Profile-Guided Optimization** (no profile for this game yet: it is skipped), **Link-Time Optimization**, **Experimental Optimizations** and **Debug & Profile Tools**.

**GPU** picks the graphics card the game draws with. **Auto** (the default) takes the best one, and shows its name: a dedicated graphics card always comes before a GPU built into the processor, and among GPUs of the same kind the one with the newest Vulkan version, the most features and extensions and the most video memory wins. So on a laptop with both, the game uses the dedicated card. Every GPU the computer has is listed by name; choose one to make the game use it whatever the others are. If the chosen GPU is gone later (an external GPU unplugged, a new card), the game takes the best one instead, and the row says so. The game's log lists every GPU with its score and says which one it took. No Build needed.

Things that work differently from WhiteRecomp:

- **Resolution:** the launcher's **Resolution** (and **Aspect Ratio**: 16:9, 16:10, ultrawide, 4:3) is what the game renders at, always. The resolution in LIGHTNING RETURNS' own **Settings** menu is not used, so there is nothing to set outside the launcher. The game's window can be resized or maximized, and **F11** switches fullscreen on and off.
- **Frame rate:** **FPS** 30 (the game's own), 60 or more, with the game's clock kept at real time.
- **Volume:** **Music**, **Sound Effects** and **Voices** sliders (Options > Audio & Controls), 0 to 200% each.
- **Anti-aliasing:** FXAA (default), TAA, FSR 3.1, FSR 4.1 (AMD; FSR 4.1 Lite on Ryzen AI and handheld APUs), DLSS 4.5 and DLSS 4.0 (NVIDIA) as in WhiteRecomp; no MSAA (LIGHTNING RETURNS has none). Please report anything that looks wrong with the temporal methods.
- **Voice:** English or Japanese (Features & Mods > Language), with **Subtitles & UI** in English, Japanese, French, German, Italian, Spanish, Korean or Traditional Chinese (all of them are in the game's files, the North America / Europe edition's included).
- **Input Map:** controller and keyboard remapping as in WhiteRecomp. Controllers are read through SDL2 (Xbox, PlayStation, Switch and most others), presented to the game as an Xbox 360 controller; one SDL2 has no layout for is given a standard one.
- **Steam Integration:** untested on this game so far.
- **HD Fonts & GUI:** the one HD mod for this game so far, Dendonflo's [HD Fonts and GUI](https://www.nexusmods.com/lightningreturnsfinalfantasy13/mods/33) (Features & Mods > HD Textures): **Get** opens its page (download its MANUAL INSTALL ZIP), **Import ZIP…** unpacks it beside the game's files (nothing in the game folder is changed), and the **HD Textures** switch turns it on or off. Its `version.dll` is never used: the port reads the textures itself.
- **Not in this release:** Boosters.

## Cross-Compile

The **Cross-Compile** tab builds the game for **Linux ARM64** (a Raspberry Pi 5, an ARM laptop), with the Options tab's options. It needs Clang and LLVM's linker (lld). This hasn't been tested with LIGHTNING RETURNS yet.

## What the download contains

- **The launcher program.** Packed inside it are:
  - **The translated game code:** C source files generated from the game program and compiled on your computer.
  - **The runtime those sources run on:** C sources for memory, threads, files, graphics (Vulkan), sound and movies.
  - **FFmpeg's libraries** (libavformat, libavcodec, libswresample, libavutil; LGPL 2.1 or later), which the game is linked with, and on Windows the FFmpeg program used by Convert Movies.
- **`THIRD_PARTY_LICENSES.txt`:** the licenses of the libraries and fonts in the launcher, and of FFmpeg, with where to get its source.

## Building the launcher

The launcher's sources are in [`launcher_src/`](launcher_src/). It's written in [Odin](https://odin-lang.org/) and is built inside the main project, because the bundle it carries (the translated code and the runtime) comes from that project's build.

## Thanks

- Everyone who tested and reported on [WhiteRecomp](https://github.com/ps4star/WhiteRecomp) and [AlbaRecomp](https://github.com/ps4star/AlbaRecomp): WeissRecomp runs on the same runtime.
