// The Features & Mods tab: options that change what the game plays rather than how it is built. Each one goes into
// the built game's WeissRecomp.cfg (build_game.odin cfg_game_lines), so a change applies the next time the game starts,
// no Build needed (a built game's .cfg is rewritten at once, as on the Options tab).
//   Language
//     Voice       English, or Japanese: XRC_VOICE, which the runtime writes into the game's Environment.ini (VoiceLanguage,
//                 as the retail launcher does; src/runtime/hle_weiss.c xrc_lr_prestart). Both voice sets come with the
//                 game (weiss_data/sys/filelista + movie/movie*a English, filelistv + movie*v Japanese: Convert Movies does both).
//     Subtitles & UI  the game's text language (SUBTITLE_IDS: every one its files hold -- tested: the title menu translated;
//                 LR's data has all eight, Korean and Traditional Chinese included (the NA / Europe install -- checked
//                 2026-12-02 with --export-text on the NA install), the string the runtime gives it (XRC_LANGUAGE;
//                 src/runtime/hle_system.c steam_language -- else Steam's language for the game)
//   Cutscenes
//     Brightness, Contrast, Saturation  sliders, percent (100 = as is): XRC_MOVIE_BRIGHTNESS / _CONTRAST / _SATURATION, folded
//                 into the movie's YCbCr matrix as each movie opens (src/runtime/hle_bink.c; LR has no Cutscene Colors row)
//   Boosters    one switch: XRC_BOOST=1 (xrc_work overrides/Lightning Returns/ovr_weiss_boost.c). In the game, F2-F4 and
//               F8-F10 then turn each booster on and off, and the F1 menu has them all (all off at the start; the keys are
//               not the game's then): game speed 1x..8x by 0.25x and the time's speed (the Doomsday clock) 0x..4x by 0.25x
//               (F1 menu sliders); F2 max stats (Lightning's HP, Strength, Magic at the game's caps); F3 max gil
//               (999,999,999); F4 one-hit kills; F8 max EP (abilities free); F9 quest rewards x1/x2/x4/x8 (the stat
//               bonuses); F10 invincible. The real values come back when off, and saves hold them. Each change shows the
//               boosters' states at the top left for a moment.
package launcher

import "core:fmt"
import "core:os"
import "core:strings"
import "core:sync"
import "shared:iv_system/platform"
import "shared:iv_system/ren"
import ui "shared:iv_ui"

// the Boosters' keys in the game (ovr_weiss_boost.c), shown under the switch while it is on
BOOST_KEYS := [8][2]string {
	{"F1", "Game speed: 1x to 8x in steps of 0.25x (F1 opens the menu, F1 again picks the slider, Left / Right change it)"},
	{"Time Hack", "In the F1 menu: the Doomsday clock's speed, 0x to 4x in steps of 0.25x; 0x stops it with no Chronostasis effect"},
	{"F2", "Max stats on / off: Lightning's HP, Strength and Magic at the game's caps; your own come back when off"},
	{"F3", "Max gil on / off: 999,999,999 gil; your own gil comes back when off"},
	{"F4", "One-hit kills on / off"},
	{"F8", "Max EP on / off: EP always full, abilities cost nothing; your own EP comes back when off"},
	{"F9", "Quest rewards: the stat bonuses quests give (HP, Strength, Magic, ATB, EP) 1x, 2x, 4x, 8x, then back to 1x"},
	{"F10", "Invincible on / off: Lightning takes no damage in battle"},
}
// the Booster hotkeys (Input Map, inputmap.odin)
HOT_ROWS := [11]Hot_Row {
	{10, "Speedhack Button"},
	{0, "Game Speed Up"},
	{1, "Game Speed Down"},
	{2, "Time Hack Up"},
	{3, "Time Hack Down"},
	{4, "Max Stats"},
	{5, "Max Gil"},
	{6, "One-Hit Kills"},
	{7, "Max EP"},
	{8, "Quest Rewards"},
	{9, "Invincible"},
}
hot_rows :: proc() -> []Hot_Row {return HOT_ROWS[:]}
// a BOOST_KEYS row's hotkey (HOT_IDS index; -1 none): rows 0, 1 the speed and Time Hack (the F1 menu's sliders), then b1, b2, ...
boost_row_hot :: proc(i: int) -> int {return i < 2 ? -1 : 2 + i}

LANGUAGES :: [2]string{"English", "Japanese"}
// the text languages: names shown, and Steam's names the game takes (hle_system.c steam_language)
// (LIGHTNING RETURNS maps Steam's name straight to its code, 0x004324f0's table at 0x00df86d0, with no region filter; its
// exe has no edition key -- the Asian edition's LRFF13.exe is byte for byte the North America / Europe one)
SUBTITLE_NAMES :: [8]string{"English", "Japanese", "French", "German", "Italian", "Spanish", "Korean", "Traditional Chinese"}
SUBTITLE_IDS :: [8]string{"english", "japanese", "french", "german", "italian", "spanish", "koreana", "tchinese"}
subtitle_id :: proc(k: int) -> string {ids := SUBTITLE_IDS; return ids[k] if k >= 0 && k < len(ids) else "english"}
// the choices this game offers: all of them, in every edition
subtitle_count :: proc() -> int {return len(SUBTITLE_IDS)}
// the language the game is given (XRC_LANGUAGE)
subtitle_for_game :: proc(k: int) -> string {return subtitle_id(k) if k < subtitle_count() else "english"}

// the tab's scroll position, and its scroll bar's drag (grab: the mouse's offset in the thumb)
feat_scroll: int
feat_h: int // (the rows' height as drawn last frame: the card's height and its scroll range -- 0: not drawn yet)
feat_drag: bool
feat_grab: int

sculpt_char: int // (Body Sculpting: the character whose shapes show)

draw_features :: proc(g: ^Gui, w: ^platform.Window, r: ui.Rect) {
	running := sync.atomic_load(&task.running)
	active := !running
	head, rest := ui.cut_top(r, px(g, 24))
	label(g, g.font, running ? "These can be changed once the current task has finished." : "These apply the next time the game starts; no Build needed.", head, DIM)
	_, rest = ui.cut_top(rest, px(g, 8))
	row_h := px(g, 50)
	label_w := clamp(feat_label_need + px(g, 16), px(g, 230), max(px(g, 230), r.w * 2 / 5)) // (the widest label drawn last frame, 12-14: long translations were cut with "…")
	ctrl_w := px(g, 270)
	label_seen = 0
	// the card as tall as its rows; taller than the tab, it fills the tab and scrolls (the wheel over it, or its scroll
	// bar), as the Options tab does
	// (measured: the height the rows took last frame -- a count kept by hand fell behind the sections added since, and the
	// last ones, Boosters among them, could not be scrolled to. 12-14: no count at all)
	total := feat_h > 0 ? feat_h + px(g, 16) : rest.h + 1 // (the first frame: the whole tab, scrolling -- the next has the rows measured; the window redraws every frame)
	oc := rest
	if total <= rest.h {oc, _ = ui.cut_top(rest, total)}
	card(g, oc)
	view := ui.inset_xy(oc, px(g, 20), px(g, 8))
	max_scroll := max(0, total - oc.h)
	oi := view
	if max_scroll > 0 {
		sb_w := px(g, 8)
		track := ui.Rect{view.x + view.w - sb_w + px(g, 12), view.y, sb_w, view.h}
		oi.w -= px(g, 12)
		ch := view.h + max_scroll
		if live(g) && g.drag_id == "" {
			min_th := px(g, 28)
			th := ui.thumb(track, ch, view.h, feat_scroll, true, min_th)
			if inside(oc, g.mouse) {feat_scroll -= frame_wheel * px(g, 16)}
			if g.clicked && inside(ui.outset(track, px(g, 4)), g.mouse) {
				if inside(th, g.mouse) {feat_drag = true; feat_grab = g.mouse.y - th.y} else {feat_scroll += g.mouse.y < th.y ? -view.h : view.h}
				g.clicked = false
			}
			if feat_drag {
				if g.down {feat_scroll = ui.thumb_offset(track, ch, view.h, g.mouse.y, feat_grab, true, min_th)} else {feat_drag = false}
			}
		}
		feat_scroll = clamp(feat_scroll, 0, max_scroll)
		th := ui.thumb(track, ch, view.h, feat_scroll, true, px(g, 28))
		fill_round(g, track, sb_w / 2, ren.Color{0, 0, 0, 12})
		fill_round(g, th, sb_w / 2, feat_drag || inside(ui.outset(track, px(g, 4)), g.mouse) ? ren.Color{0, 0, 0, 110} : ren.Color{0, 0, 0, 70})
	} else {feat_scroll = 0}
	// (the rows scrolled out of the view are clipped; the mouse outside the view reaches none of them -- except a slider
	// being dragged, which follows it anywhere)
	saved_mouse := g.mouse
	if !inside(view, g.mouse) && g.drag_id == "" {g.mouse = {-1 << 20, -1 << 20}}
	defer g.mouse = saved_mouse
	ren.push_clip(g.dl, {view.x - px(g, 6), view.y, oi.w + px(g, 12), view.h})
	defer ren.pop_clip(g.dl)
	oi.y -= feat_scroll
	row := 0
	first := true
	changed := false
	section :: proc(g: ^Gui, oi: ui.Rect, row: ^int, first: ^bool, name: string) {
		top := row^ > 0 ? px(g, 18) : px(g, 4)
		y := oi.y + row^ + top
		section_head(g, oi.x, y, oi.w, name)
		row^ += top + px(g, 34)
		first^ = true
	}
	next_row :: proc(g: ^Gui, oi: ui.Rect, row: ^int, first: ^bool, row_h, label_w, ctrl_w: int, name: string) -> (ctrl, note: ui.Rect) {
		y := oi.y + row^
		if !first^ {separator(g, {oi.x, y, oi.w, 1})}
		first^ = false
		label_seen = max(label_seen, text_w(g.font, tr(name)))
		label(g, g.font, name, {oi.x, y, label_w, row_h}, TEXT)
		ctrl = {oi.x + label_w, y + (row_h - px(g, 32)) / 2, ctrl_w, px(g, 32)}
		note = {ctrl.x + ctrl_w + px(g, 16), y, oi.w - label_w - ctrl_w - px(g, 16), row_h}
		row^ += row_h
		return
	}
	names := LANGUAGES
	section(g, oi, &row, &first, "Language")
	{
		ctrl, note := next_row(g, oi, &row, &first, row_h, label_w, ctrl_w, "Voice:")
		if n, ch := dropdown(g, "voice", ctrl, names[:], settings.voice_jp ? 1 : 0, active = active); ch {settings.voice_jp = n == 1; changed = true}
		note_text(g, "The spoken language, cutscenes included", note, DIM)
	}
	{
		ctrl, note := next_row(g, oi, &row, &first, row_h, label_w, ctrl_w, "Subtitles & UI:")
		subs := SUBTITLE_NAMES
		sel := settings.subs if settings.subs < subtitle_count() else 0
		if n, ch := dropdown(g, "subtitles", ctrl, subs[:subtitle_count()], sel, active = active && settings.translation == ""); ch {settings.subs = n; changed = true}
		note_text(g, settings.translation != "" ? "The Translation's below" : "The language of subtitles, menus and all other text", note, DIM)
	}
	{ // (Translation: an imported pack -- translation.odin)
		ctrl, note := next_row(g, oi, &row, &first, row_h, label_w, ctrl_w, "Translation:")
		if tl_draw_row(g, w, ctrl, note, active) {changed = true}
	}
	section(g, oi, &row, &first, "Cutscenes")
	{ // (no Cutscene Colors row: LR's movies play from the MP4s with the YCbCr matrix its Bink gives -- src/runtime/hle_bink.c --
		// so there is no retail misreading to choose between, as there is in FF13; the picture adjustments below fold into it)
		// the picture: percent, 100 = as is (XRC_MOVIE_BRIGHTNESS / _CONTRAST / _SATURATION, read when the game starts); saved when
		// the slider is let go
		Adj :: struct {name, id, tip: string, v: ^int, lo, hi: int}
		adjs := [3]Adj{
			{"Brightness:", "movie_brightness", "Cutscene brightness (a gain: black stays black)", &settings.movie_brightness, 50, 150},
			{"Contrast:", "movie_contrast", "Cutscene contrast, about mid-gray", &settings.movie_contrast, 50, 150},
			{"Saturation:", "movie_saturation", "Cutscene color strength (0%: black and white)", &settings.movie_saturation, 0, 200},
		}
		for a in adjs {
			c2, n2 := next_row(g, oi, &row, &first, row_h, label_w, ctrl_w, a.name)
			v, _, done := slider(g, a.id, c2, a.v^, a.lo, a.hi, active)
			a.v^ = v
			if done {changed = true}
			label(g, g.font, fmt.tprintf("%d%%", v), {n2.x, n2.y, px(g, 56), n2.h}, TEXT)
			bx := n2.x + px(g, 60)
			if v != 100 {
				if button(g, {bx, n2.y + (n2.h - px(g, 28)) / 2, px(g, 80), px(g, 28)}, "Reset", active) {a.v^ = 100; changed = true}
				bx += px(g, 92)
			}
			note_text(g, a.tip, {bx, n2.y, n2.x + n2.w - bx, n2.h}, DIM)
		}
	}
	section(g, oi, &row, &first, "Outerworld")
	{ // (Outerworld, offline: the console's photo and message menu, made to work with no server -- XRC_SNAP_OFFLINE=1 in the
		// .cfg, no Build; ovr_weiss.c. Photos into Pictures\LIGHTNING RETURNS Outerworld. Also in the game's F1 menu)
		ctrl, note := next_row(g, oi, &row, &first, row_h, label_w, ctrl_w, "Outerworld (Offline):")
		if on, ch := toggle(g, ctrl, settings.snap_offline, active); ch {settings.snap_offline = on; changed = true}
		note_text(g, settings.snap_offline ? "Main Menu > Outerworld: the snapshot camera saves photos to Pictures\\LIGHTNING RETURNS Outerworld" : "Off: no Outerworld in the main menu, as in the PC game", note, DIM)
	}
	section(g, oi, &row, &first, "Save Folders")
	{ // (each: its own .dat files, not its subfolders' -- taken in when newer than the game's, as Steam's cloud copies are)
		remove := -1
		for d, k in settings.save_dirs {
			y := oi.y + row
			if !first {separator(g, {oi.x, y, oi.w, 1})}
			first = false
			n := count_dat(d)
			// (widths from the translated texts: Remove and the note as wide as they want, the folder the rest)
			bw := max(px(g, 100), text_w(g.font, tr("Remove")) + px(g, 22))
			nt := !dir_exists(d) ? tr("Not found") : n == 1 ? tr("1 .dat file") : trf("%d .dat files", n)
			nw := clamp(text_w(g.small, nt) + px(g, 10), px(g, 120), max(px(g, 120), oi.w / 3))
			label(g, g.font, d, {oi.x, y, oi.w - bw - nw - px(g, 20), row_h}, TEXT)
			note_text(g, nt, {oi.x + oi.w - bw - nw - px(g, 10), y, nw, row_h}, !dir_exists(d) ? BAD : DIM)
			if button(g, {oi.x + oi.w - bw, y + (row_h - px(g, 32)) / 2, bw, px(g, 32)}, "Remove", active) {remove = k}
			row += row_h
		}
		if remove >= 0 {delete(settings.save_dirs[remove]); ordered_remove(&settings.save_dirs, remove); changed = true}
		ctrl, note := next_row(g, oi, &row, &first, row_h, label_w, ctrl_w, len(settings.save_dirs) == 0 ? "No folders added" : "")
		if button(g, {ctrl.x, ctrl.y, px(g, 160), ctrl.h}, "Add Folder…", active) {browse_for_saves(w)}
		note_text(g, "Folders with save files (.dat) for the game to take in too; the newest copy of each save wins", note, DIM)
	}
	section(g, oi, &row, &first, "HD Textures")
	{ // (the HD Fonts and GUI mod for LIGHTNING RETURNS: its hd_textures/ unpacked into weiss_data_hd/ beside the game's weiss_data -- hd.odin;
	  // the runtime swaps the game's textures for its by their contents, as the mod's version.dll does -- hle_d3d9.c hdt_*)
		playing := sync.atomic_load(&game_running) // (the game reads the textures while it runs: the import and Remove wait until it closes)
		gui := hd_gui_ready()
		importing := false
		if running { 	// (the import's title, under the task's lock)
			sync.mutex_lock(&task.mutex)
			importing = task.name == "HD Textures" || task.name == "HD Fonts and GUI" || task.name == "Import"
			sync.mutex_unlock(&task.mutex)
		}
		ctrl, note := next_row(g, oi, &row, &first, row_h, label_w, ctrl_w, "HD Fonts & GUI:")
		bs := button_strip(g, ctrl, &note, []string{gui ? "Import Again…" : "Import ZIP…", "Remove", "Get"})
		if button(g, bs[0], gui ? "Import Again…" : "Import ZIP…", active && !playing) {browse_for_hd_zip(w)}
		if button(g, bs[1], "Remove", active && !playing && gui) {
			task_start("Remove HD Textures", proc(t: ^Task) {
				if hd_gui_remove() {log_line(t, "HD Fonts and GUI removed: the game's own textures. HD Textures is Off.")} else {log_line(t, "Could not delete the HD textures (a file in use?)."); t.failed = true}
			})
		}
		if button(g, bs[2], "Get") {hd_gui_open_page()}
		gmsg := "Get opens the mod's page (Nexus Mods: download its MANUAL INSTALL ZIP); Import ZIP… unpacks its textures (about 0.7 GB) beside the game's"
		if importing {
			sync.mutex_lock(&task.mutex)
			gmsg = fmt.tprintf(tr("Importing: %s"), task.status)
			sync.mutex_unlock(&task.mutex)
		} else if gui {
			gmsg = fmt.tprintf(tr("Imported from %s (%s files): sharper fonts, menus, maps and portraits; the game's own files are unchanged"), hd_info("archive", gui = true), hd_info("files", gui = true))
		} else if playing {
			gmsg = "The game is running: import once it has closed"
		}
		note_text(g, gmsg, note, importing ? ACCENT : DIM)

		ctrl, note = next_row(g, oi, &row, &first, row_h, label_w, ctrl_w, "HD Textures:")
		if on, ch := toggle(g, ctrl, gui && settings.hd_on, active && gui); ch && gui {settings.hd_on = on; changed = true}
		note_text(g, !gui ? "Import the mod first" : settings.hd_on ? "The game uses the HD Fonts & GUI textures (the next time it starts)" : "The game's own textures", note, DIM)
	}
	section(g, oi, &row, &first, "Button Icons")
	{ // (the Console Button Prompts mod for LIGHTNING RETURNS: its two button textures taken from its ZIP -- buttons.odin; hle_d3d9.c bbi_*, ovr_weiss.c lr_prompts)
		ready := bb_ready()
		ctrl, note := next_row(g, oi, &row, &first, row_h, label_w, ctrl_w, "Better Button Icons:")
		{
			bs := button_strip(g, ctrl, &note, []string{ready ? "Import ZIP Again…" : "Import ZIP…", "Get"})
			if button(g, bs[0], ready ? "Import ZIP Again…" : "Import ZIP…", active) {browse_for_hd_zip(w)}
			if button(g, bs[1], "Get") {bb_open_page()}
		}
		note_text(g, ready ? "Imported: PlayStation and Xbox 360 icons" : "Get downloads the mod's ZIP (Nexus Mods: Console Button Prompts); Import ZIP… takes its button icons", note, DIM)
		ctrl, note = next_row(g, oi, &row, &first, row_h, label_w, ctrl_w, "Button Icons:")
		if on, ch := toggle(g, ctrl, ready && settings.button_icons, active && ready); ch && ready {settings.button_icons = on; changed = true}
		note_text(g, !ready ? "Import the mod first" : settings.button_icons ? "With a PlayStation controller its buttons, with any other the Xbox 360 ones" : "The game's own prompts (as its settings say)", note, DIM)
		ctrl, note = next_row(g, oi, &row, &first, row_h, label_w, ctrl_w, "Force Console Buttons:")
		names := FORCE_BUTTON_NAMES
		fsel := clamp(settings.force_buttons, 0, len(names) - 1)
		if n, ch := dropdown(g, "force_buttons", ctrl, names[:], fsel, active = active); ch {settings.force_buttons = n; changed = true}
		fnote := "Keyboard keys or controller buttons, whichever you used last"
		switch fsel {
		case 1: fnote = "Always the keyboard's keys"
		case 2: fnote = "Always the game's own controller buttons"
		case 3, 4: fnote = ready ? "Always these, whatever is plugged in" : "Import the mod above for these icons (else the game's own)"
		}
		note_text(g, fsel == 5 ? "As the game's own option says" : fnote, note, DIM)
	}
	section(g, oi, &row, &first, "Boosters")
	{ // (for a quicker or easier playthrough: XRC_BOOST=1 in the .cfg (build_game.odin); in the game F2-F4, F8-F10 and the F1 menu -- ovr_weiss_boost.c)
		ctrl, note := next_row(g, oi, &row, &first, row_h, label_w, ctrl_w, "Boosters:")
		if on, ch := toggle(g, ctrl, settings.boost, active); ch {settings.boost = on; changed = true}
		note_text(g, settings.boost ? "In the game these keys (Input Map > Booster Hotkeys) turn each one on and off (all start off; the state shows at the top left; saves keep your real values):" : "Off: the hotkeys (Input Map > Booster Hotkeys) do what the game makes them do", note, DIM)
		if settings.boost {
			for k, i in BOOST_KEYS {
				kc, kn := next_row(g, oi, &row, &first, row_h, label_w, ctrl_w, boost_row_hot(i) >= 0 ? boost_row_key(boost_row_hot(i)) : k[0]) // (the Input Map's hotkey)
				label(g, g.font, k[1], {kc.x, kc.y, kc.w + kn.w + px(g, 16), kc.h}, TEXT)
			}
		}
	}
	feat_h = row
	feat_label_need = label_seen
	if changed {
		save_settings()
		gdir := game_out_dir()
		if file_exists(pjoin({gdir, GAME_NAME + ".cfg"}, context.temp_allocator)) {_ = write_cfg(gdir)}
	}
}

// Save Folders: one more (Add Folder…), each once
add_save_dir :: proc(p: string) {
	for d in settings.save_dirs {if d == p {return}}
	append(&settings.save_dirs, strings.clone(p))
	save_settings()
	gdir := game_out_dir()
	if file_exists(pjoin({gdir, GAME_NAME + ".cfg"}, context.temp_allocator)) {_ = write_cfg(gdir)}
}
// the .dat files in a folder (its own, not its subfolders': what the game looks at)
count_dat :: proc(dir: string) -> int {
	n := 0
	if list, err := os.read_all_directory_by_path(dir, context.temp_allocator); err == nil {
		for e in list {if e.type != .Directory && strings.has_suffix(strings.to_lower(e.name, context.temp_allocator), ".dat") {n += 1}}
	}
	return n
}

feat_label_need: int // (the widest row label drawn last frame: the label column)
label_seen: int // (Features & Mods / Cross-Compile: the widest label this frame)
