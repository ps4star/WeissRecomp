# WeissRecomp

<a href="https://recomplauncher.com"><picture><source media="(prefers-color-scheme: dark)" srcset="https://recomplauncher.com/assets/press/launcher/badge-light.svg"><img alt="Get it on RecompLauncher" src="https://recomplauncher.com/assets/press/launcher/badge-dark.svg" height="48"></picture></a> <a href="https://discord.gg/akt9j2qSM9"><img alt="Join the Discord" src="https://img.shields.io/badge/Discord-Join%20the%20server-5865F2?style=for-the-badge&logo=discord&logoColor=white" height="48"></a>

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

The `WeissRecomp-vN-windows-x64.zip`, `-linux-x64.tar.gz` and `-linux-arm64.tar.gz` files on the same page are these launchers packed for [RecompLauncher](https://recomplauncher.com), with its `recomplauncher.json`: there you pick your LIGHTNING RETURNS: FINAL FANTASY XIII folder, RecompLauncher has WeissRecomp build the game, and Play starts it.

## Quick start

1. **Start the launcher.** It finds the game through Steam. If it doesn't, press **Browse…** and pick the `LIGHTNING RETURNS FINAL FANTASY XIII` folder (the one containing `LRFF13.exe` and `weiss_data`).
2. **Install what it says is missing.** Usually that's just a C compiler. The launcher offers to install one, and asks for administrator permission only for an install that needs it.
3. **Options** (optional). See [Options](#options) below. The cutscenes need nothing: they play from the game's own movie files (see [Cutscenes](#cutscenes)).
4. **Build.** This compiles the game, which takes a few minutes. The result is `WeissRecomp.exe` (Linux: `WeissRecomp`) beside the launcher, with `WeissRecomp.cfg` next to it, which records where your game and saves are.
5. **Run** starts the game. You can also start `WeissRecomp.exe` directly.

**The launcher's language:** the drop-down at the top right of its window (English, 日本語, 繁體中文, 简体中文, 한국어, Русский, Deutsch, Français, Español, Português (Brasil), Italiano, Polski). It changes only the launcher's own text.

**As AppImage** (Linux launchers: the switch above **Build**). When it's on, Build makes one file, `WeissRecomp-x86_64.AppImage` (or `-aarch64` on ARM64), instead of `WeissRecomp` and its `WeissRecomp.cfg`: the game, its settings and an icon packed into a single program you can keep anywhere.

A **Build** compiles only what changed since the last one, so a second Build is much quicker than the first. **Clear Cache** (left of Build) deletes everything the launcher and the game have stored: the whole data folder (`%LOCALAPPDATA%\lrff13-launcher` on Windows, `~/Library/Application Support/lrff13-launcher` on macOS, `~/.local/share/lrff13-launcher` on Linux) and, beside the launcher, the built game with its `.cfg`, logs, crash reports and the Vulkan pipeline cache (nothing else in that folder; the list of the pipelines your game has needed, `vk_pipelist.bin`, stays, so the next game builds them ahead again from its start), so the next Build starts over. Use it if a Build behaves strangely. After you update the launcher, it notices that your game was built by the older one and asks you to **Clear Cache and Build**. Kept: your saves (`cdrive`) and the launcher's settings.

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

- **Game Options:** passed to the game when it starts, so they take effect the next time you start the game, with no rebuild. Most of them can also be changed while you play, in the in-game options menu (**F1**, or **Start and Select together** on a controller; **LB and RB** instead with Input Map > Options Menu).
- **Build Options:** only what changes how the game is compiled: **Compiler**, **Optimization Level**, **Profile-Guided Optimization** (no profile for this game yet: it is skipped), **Link-Time Optimization**, **Experimental Optimizations** and **Debug & Profile Tools**.

**GPU** picks the graphics card the game draws with. **Auto** (the default) takes the best one, and shows its name: a dedicated graphics card always comes before a GPU built into the processor, and among GPUs of the same kind the one with the newest Vulkan version, the most features and extensions and the most video memory wins. So on a laptop with both, the game uses the dedicated card. Every GPU the computer has is listed by name; choose one to make the game use it whatever the others are. If the chosen GPU is gone later (an external GPU unplugged, a new card), the game takes the best one instead, and the row says so. The game's log lists every GPU with its score and says which one it took. No Build needed.

Things that work differently from WhiteRecomp:

- **Resolution:** the launcher's **Resolution** (and **Aspect Ratio**: 16:9, 16:10, ultrawide, 4:3) is what the game renders at, always. The resolution in LIGHTNING RETURNS' own **Settings** menu is not used, so there is nothing to set outside the launcher. On any shape that isn't 16:9 the 3D picture keeps its real proportions: a wider screen shows more at the sides, a taller one more above and below. The menus and the HUD stay 16:9 in the middle. The game's window can be resized or maximized, and **F11** switches fullscreen on and off. **Auto** has no list: the game draws at the size of the window's inside, measured as it starts -- the window opens maximized, or with **Start Fullscreen** the whole screen -- at whatever shape that is (from square to 48:9). The resolution chosen before stays as the fallback, used only where nothing could be measured. With Auto, resizing the window later changes the resolution too: about a second after the window stops changing size, the game draws again at its new inside size (not while a movie plays). `XRC_LIVE_RES=0` in the .cfg keeps the start's size instead (the picture is then scaled to the window, as with any other resolution).
  - **Aspect Ratio** includes 48:9 (three displays side by side), and every shape goes down to about as many pixels as 640 x 360, for slow GPUs.
- **Internal Resolution** (shown when the Anti-alias Method is FSR or DLSS): the height the game draws at before FSR or DLSS upscales the picture to the resolution above (the **Output Resolution**). **Native** (default) draws at the output resolution, so FSR or DLSS only anti-aliases; a lower one (360p up to 4320p, with its share of the output shown) is faster on the GPU and a little softer. No Build needed.
- **Brightness**, **Contrast**, **Saturation:** the game's own picture, in percent: **100%** (default) leaves it exactly as the game draws it. Brightness (50 to 150%) is a gain, so black stays black; Contrast (50 to 150%) works about mid-grey; Saturation (0 to 200%) is the colour strength, above 100% for richer colours and 0% for black and white. They cover everything the game draws, the HUD and menus included, but not the cutscene movies, which keep their own sliders; the in-game F1 menu is not affected either. No Build needed, and they apply at once: also in the in-game menu (Graphics: **GAME BRIGHTNESS**, **GAME CONTRAST**, **GAME SATURATION**).
- **Display:** the display the game opens on, for a computer with more than one: **Primary** (default) is the system's main display; **Display 1** to **Display 4** open on that display (on the primary one if it isn't connected), fullscreen there too; **Last Used** opens where the window was when the game last closed. In the game, the in-game menu's **DISPLAY** row (shown with two or more displays) moves it to another display at once. No Build needed.
- **Keep Mouse in Window** (Windows and Linux): **On** keeps the pointer inside the game's window while it has the focus (Alt+Tab still works); **Off** (default) lets it move to other displays. No Build needed; also in the in-game menu.
- **Effects Resolution:** the resolution the light-adding effects are drawn at: **Half** (default) costs about a quarter of the GPU time of **Full** and looks a little softer; **Full** is as sharp as the rest; **Quarter** costs about a sixteenth, visibly softer, for the weakest GPUs. No Build needed.
- **Frame rate:** **FPS** 30 (the game's own), 60 or more, with the game's clock kept at real time.
- **Volume:** **Music**, **Sound Effects** and **Voices** sliders (Options > Audio & Controls), 0 to 200% each.
- **Anti-aliasing:** FXAA (default), TAA, FSR 3.1, FSR 4.1 (AMD; FSR 4.1 Lite on Ryzen AI and handheld APUs), DLSS 4 (J, K) and DLSS 4.5 (L, M) (NVIDIA), at native resolution or upscaling from the Internal Resolution, as in WhiteRecomp; no MSAA (LIGHTNING RETURNS has none). Please report anything that looks wrong with the temporal methods.
- **Voice:** English or Japanese (Features & Mods > Language), with **Subtitles & UI** in English, Japanese, French, German, Italian, Spanish, Korean or Traditional Chinese (all of them are in the game's files, the North America / Europe edition's included).
- **Input Map:** controller and keyboard remapping as in WhiteRecomp. Controllers are read through SDL2 (Xbox, PlayStation, Switch and most others), presented to the game as an Xbox 360 controller; one SDL2 has no layout for is given a standard one. **Options Menu** picks the buttons that open the in-game options menu: **Start + Select** (default) or **LB + RB**; F1 always works, and Cross-Compile builds take the setting too.
- **Steam Integration:** untested on this game so far.
- **HD Fonts & GUI:** the one HD mod for this game so far, Dendonflo's [HD Fonts and GUI](https://www.nexusmods.com/lightningreturnsfinalfantasy13/mods/33) (Features & Mods > HD Textures): **Get** opens its page (download its MANUAL INSTALL ZIP), **Import ZIP…** unpacks it beside the game's files (nothing in the game folder is changed), and the **HD Textures** switch turns it on or off. Its `version.dll` is never used: the port reads the textures itself.
- **Better Button Icons:** the [Console Button Prompts](https://www.nexusmods.com/lightningreturnsfinalfantasy13/mods/18) mod's PlayStation and Xbox 360 button icons (Features & Mods > Button Icons): **Get** opens its page, **Import ZIP…** takes the two sets of icons out of its ZIP (the mod's program is not run and your game files are not changed). With **Button Icons** On, a PlayStation controller shows its own buttons and any other controller the Xbox 360 ones.
- **Force Console Buttons** (Features & Mods > Button Icons): what the game's prompts show. **Auto** (default) follows what you used last, keyboard keys or controller buttons; **Keyboard**, **Generic Buttons** (the game's own controller pictures), **PS Buttons** and **XB Buttons** (the imported icons) stay the same whatever you use; **Game's Setting** leaves it to the game's own option. You can switch it while you play, too: **BUTTON PROMPTS** in the in-game options menu (Controls) has the same choices and changes the prompts at once (PS and XB appear there once the icons are imported).
- **Field of View:** the 3D view's field of view as a share of the game's own, **80%** to **150%** (**100%**, the default, is exactly the game's); the HUD, menus and movies are untouched. **F5** / **F6** in the game step it by 5%, **F7** puts it back to 100%. No Build needed; also in the in-game menu (Graphics).
- **Boosters** (Features & Mods > Boosters, off by default; no Build needed): with it on, these keys turn each one on and off in the game. All start off, and each change shows the states at the top left for a few seconds. They are also in the in-game menu (F1). A save made while one is on holds your real values.
  - **F1 menu, Game Speed:** 1x to 8x in steps of 0.25x (the Doomsday clock runs that much faster too).
  - **F1 menu, Time Hack:** the Doomsday clock's speed, 0x to 4x (1x is the game's). At 0x the clock stands still, with no Chronostasis needed. Chronostasis itself and the game's own waits (resting) keep their speed.
  - **F2, Max Stats:** Lightning's HP, Strength and Magic at the game's caps. What quests give goes to your real values meanwhile; off, they come back.
  - **F3, Max Gil:** 999,999,999 gil; spending is free, and your own gil (plus what you earn) comes back when it's off.
  - **F4, One-Hit Kills:** any hit defeats the enemy it lands on (an enemy a scene needs alive keeps the HP it must).
  - **F8, Max EP:** EP always full, so abilities cost nothing; EP you gain goes to your real EP.
  - **F9, Quest Rewards:** x1, x2, x4, x8: the stat bonuses quests give (HP, Strength, Magic, ATB, EP) multiplied. What was given stays when it's turned off.
  - **F10, Invincible:** Lightning takes no damage in battle.

**Save Backups:** each time the game saves over a save (a slot that already held one), the save it replaces is kept first in the save folder's `xrc_backups` folder. A new save in an empty slot keeps nothing, and a save with the same contents is not kept again; the newest 20 of each slot are kept. **Game Options > Saves > View Save Backups** lists them, newest first, with when each was saved and replaced. **Restore** puts one back, in its own slot by default or as **A new save** (the lowest free slot, as if you had saved in a new slot in-game); a different save already in that slot is kept in the backups first, so nothing is lost. **Delete** (twice: **Delete for Good?**) removes one for good. Restoring needs the game closed. `XRC_SAVE_BACKUPS=0` turns them off; `XRC_SAVE_BACKUPS_MAX=N` keeps N per slot.

## Cross-Compile

The **Cross-Compile** tab builds the game for another kind of computer, with the Options tab's options, as WhiteRecomp's does: **Linux ARM64** (a Raspberry Pi 5, an ARM laptop), **Android ARM64** (an APK the launcher writes and signs itself; keep `android_key.bin` and `android_cert.der` in its data folder, since Android updates the app only when it's signed by the same key), **iOS / iPadOS** (an .ipa to sideload; it needs Apple's iPhoneOS SDK in the data folder's `ios_sdk` folder) or **Windows ARM64** (Windows 11 on ARM PCs; on Windows the launcher installs LLVM-MinGW for it at the first Build). It needs Clang and LLVM's linker (lld). Each output folder's `README.txt` has the steps. None of these has been tried with LIGHTNING RETURNS on a device yet: reports are welcome.

**Game Data in App** (Android and iOS; default **Off**): your `LIGHTNING RETURNS FINAL FANTASY XIII` folder's files go into the app itself, so there is nothing to copy to the device. On Android they go into data APKs beside `WeissRecomp.apk` (`WeissRecomp-data1.apk`, `-data2.apk` ...: an APK holds at most 4 GB), which you install together with it, as one app: from a PC with `adb install-multiple -r WeissRecomp.apk WeissRecomp-data1.apk ...` (the `README.txt` has the whole line), or on the phone with a split-APK installer such as SAI. On iOS they go into the `.ipa`. The PC's files are only read, and a Build where only the program changed keeps the data APKs as they are. **Cutscenes in the App** (default **On**): Android takes the cutscenes Convert Movies made (the `.mp4` files), and the game's own movie file whole for any cutscene not converted (played with Bink2); iOS the game's own movie files whole, and the `.mp4` of any cutscene whose movie file isn't whole; **Off** makes a much smaller app without cutscenes. With **Game Data in App** off, copy the folder to the device as before.

**Turnip Driver** (Android; default **Off**): the APK carries Mesa's open **Turnip** Vulkan driver (Mesa 26.3.2) and uses it in place of the phone's own driver on **Qualcomm Adreno 6xx, 7xx and 8xx** GPUs (Snapdragon phones and handhelds). A newer driver can fix rendering faults or slow shader building that an old phone driver has. Other phones (Mali, Xclipse, Adreno 5xx and older) keep their own driver automatically, and the log says why. To go back without rebuilding, put `XRC_VK_DRIVER=system` in the app's own `.cfg`. iOS always uses Apple's Metal through MoltenVK, so this option does not apply there.

**CPU Core Layout** (Android; default **Auto**): which CPU cores the game's threads run on. **Auto** picks per device: **Shared** on phones, **Spread** on gaming handhelds (AYN, Retroid, AYANEO, Anbernic and other makers' devices). **Shared** runs the game's threads on the fastest core, taking turns with the main thread (best where the other cores stay at low clocks, as on most phones). **Spread** runs them on the other fast cores beside the main thread (handhelds with a fan or a performance mode). **Pair** runs them on the core that shares the fastest core's clock, as the Snapdragon 8 Elite's second prime core (other phones: Shared). **System** sets no cores at all and leaves every thread to Android. In Auto, Shared and Pair, the main core's partner cores (the 8 Elite's second prime core) are kept free of the helper threads (shader building, file reading). The choice goes into the APK's settings as `XRC_CPU_LAYOUT` (`shared`, `spread`, `pair` or `system`; Auto writes none); to try another without rebuilding, put that line in the app's own `.cfg`. The log's `cores:` lines show the cores found and the layout used.

**Console Buttons** (Android and iOS; default **Generic Buttons**): the controller buttons the game's prompts show on the phone. **Generic Buttons** are the game's own, with or without a controller connected; **Auto** goes by the controller connected (none: the game's own); **PS Buttons** and **XB Buttons** are the icons imported with Better Button Icons, which the build puts into the app. There are no keyboard prompts on phones. Also in the in-game options menu on the device (**BUTTON PROMPTS**).

**Classic Touch Controls** (Android and iOS; default **Off**): the touch buttons as they were before the current layout: **A** and **B** at the bottom right, **1** and **0** at the top, **LB** and **RB** in the top corners with **E** (the Y button) and **M** (the X button) under LB, and an **OPTIONS** bar at the bottom centre. **Off** is the current layout: the A B X Y diamond at the bottom right, LB LT and RB RT down the top corners, and L3, 1, the options button, 0 and R3 across the top. The sticks work the same either way. It goes into the app when you Build; an `XRC_TOUCH_LAYOUT=classic` line in the game's .cfg in the app's own folder on the device does the same.

**Touch layout editor** (Android and iOS, in the game): the in-game menu's **EDIT TOUCH LAYOUT** (Controls) lets you place every touch button yourself. Buttons move in groups by default (**MOVE: GROUP**): tap one and drag, and its whole group comes along in the same shape (the face buttons A B X Y, LB with LT, RB with RT, the top row; the Classic layout's own groups); pinching, **SIZE**, **OPACITY** and **RESET** then act on the whole group. Tap **MOVE: GROUP** to switch to **MOVE: BUTTON** and place buttons one at a time (the choice is remembered). Tap a button to choose it and drag it anywhere; put a second finger down and pinch to resize it, or use **SIZE -** / **SIZE +** (50% to 250%); **OPACITY -** / **OPACITY +** fade it (10% to 100%). **RESET** puts the chosen button back, **RESET ALL** all of them; **DONE** saves. The game gets no input while the editor is open. The layout is kept on the device (a `.touch` file beside the game's .cfg), separately for the new and the Classic layout, and stays through updates of the app.

**Haptics and vibration** (Android): each touch button pressed gives a short click from the phone (**TOUCH HAPTICS** in the in-game menu, on by default). While you play with the touch buttons, the game's vibration (hits in battle; **VIBRATION** in the in-game menu) now buzzes the phone itself too; with a controller in use it rumbles the controller, as before. A phone without a vibrator simply stays still.

**Achievements on Android and iOS:** there's no Steam on a phone, so the game keeps your achievements itself. Each one it unlocks (at the same moments as on Steam) shows an in-game pop-up at the top of the screen, with its title and description, once, and is recorded in `xrc_achievements.txt` beside the saves (`cdrive/Users/Player/AppData/Local/SquareEnix/LightningReturnsFinalFantasyXIII` in the app's folder). The game's own counters that some achievements need (Steam stats on a PC) are kept there too. They don't reach your Steam account.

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
