// Features & Mods > Better Button Icons: the "Console Button Prompts" mod for LIGHTNING RETURNS
// (www.nexusmods.com/lightningreturnsfinalfantasy13/mods/18), imported from its ZIP. The mod is a program that changes the
// game's archives (LRConsoleButtonPrompts.exe: never run here) and its PatchData.bin, itself a ZIP with one texture for
// each console: ps3/ and x360/gui/resident/_system.win32.imgb/button_set01.txbh.dds, 128 x 128 A8R8G8B8 -- LR's controller
// prompts (WhiteRecomp's XIII: 256 x 128). Here only those two are taken, checked and written as button_ps.dds and
// button_xb.dds in the launcher's data folder; the game's files are not changed. The game is given the folder
// (XRC_BUTTON_ICONS in the .cfg) and shows them by the controller plugged in or as Force Console Buttons says
// (hle_d3d9.c bbi_*); keyboard keys or controller buttons: ovr_weiss.c lr_prompts.
package launcher

import "core:fmt"
import "core:os"
import "core:path/filepath"
import "core:strings"

BB_URL :: "https://www.nexusmods.com/lightningreturnsfinalfantasy13/mods/18"
BB_DIR :: "button_icons"
BB_W :: 128
BB_H :: 128
BB_BYTES :: BB_W * BB_H * 4

bb_dir :: proc() -> string {return data_path(BB_DIR)}
bb_ready :: proc() -> bool {
	d := bb_dir()
	return file_exists(pjoin({d, "button_ps.dds"}, context.temp_allocator)) && file_exists(pjoin({d, "button_xb.dds"}, context.temp_allocator))
}
bb_open_page :: proc() {open_url(BB_URL)}

// the .cfg's lines: the imported icons' folder, whenever they are there (this computer's: not for a cross-compiled build)
// -- the in-game menu's BUTTON PROMPTS offers PlayStation and Xbox by it --, and the switch Off: Auto without them
bb_cfg_line :: proc(b: ^strings.Builder) {
	if !bb_ready() {return}
	fmt.sbprintf(b, "XRC_BUTTON_ICONS=%s\n", bb_dir())
	if !settings.button_icons {fmt.sbprintf(b, "XRC_BUTTON_ICONS_AUTO=0\n")}
}

// Features & Mods > Force Console Buttons: the dropdown's values as the .cfg and the settings file write them
// (XRC_FORCE_BUTTONS; hle_d3d9.c bbi_init); 0 Auto writes nothing
FORCE_BUTTON_IDS := [6]string{"auto", "keyboard", "generic", "ps", "xb", "game"} // (game: LR's own option, ovr_weiss.c lr_prompts)
FORCE_BUTTON_NAMES := [6]string{"Auto", "Keyboard", "Generic Buttons", "PS Buttons", "XB Buttons", "Game's Setting"}
force_buttons_cfg_line :: proc(b: ^strings.Builder, x: ^Cross_Target) {
	if x != nil && (x.android || x.ios) {fmt.sbprintf(b, "XRC_FORCE_BUTTONS=%s\n", MOBILE_BUTTON_IDS[clamp(settings.mobile_buttons, 0, len(MOBILE_BUTTON_IDS) - 1)]); return}
	f := clamp(settings.force_buttons, 0, len(FORCE_BUTTON_IDS) - 1)
	if f > 0 {fmt.sbprintf(b, "XRC_FORCE_BUTTONS=%s\n", FORCE_BUTTON_IDS[f])}
}

// the phones' choices (the Cross-Compile tab's Android / iOS Console Buttons, XRC_FORCE_BUTTONS in the app's .cfg): no
// keyboard there, the game's own controller buttons unless told otherwise (hle_d3d9.c BBI_MOBILE: a "keyboard" that
// gets there all the same is generic too). Always written. The imported icons go into the app: bb_app_files
MOBILE_BUTTON_IDS := [4]string{"generic", "auto", "ps", "xb"}
MOBILE_BUTTON_NAMES := [4]string{"Generic Buttons", "Auto", "PS Buttons", "XB Buttons"}
mobile_buttons_note :: proc() -> string {
	switch settings.mobile_buttons {
	case 1: return "By the controller connected; none: the game's own buttons"
	case 2, 3: return bb_ready() ? "These buttons, whatever is connected: your imported icons go into the app" : "Import the icons first (Features & Mods > Better Button Icons); until then the game's own"
	}
	return "Always the game's own controller buttons"
}
// the imported icons' files for an app (button_icons/ in the APK's assets, in the .app): none when not imported
bb_app_files :: proc() -> []string {
	if !bb_ready() {return nil}
	l := make([dynamic]string, context.temp_allocator)
	for n in ([]string{"button_ps.dds", "button_xb.dds", "cinema_ps.dds", "cinema_xb.dds"}) {if file_exists(pjoin({bb_dir(), n}, context.temp_allocator)) {append(&l, n)}}
	return l[:]
}

// the ZIP is the button mod's: its program and its data
bb_is_mod :: proc(entries: []Zip_Entry) -> bool {
	exe, data := false, false
	for e in entries {
		l := strings.to_lower(e.name, context.temp_allocator)
		if strings.has_suffix(l, "lrconsolebuttonprompts.exe") {exe = true}
		if strings.has_suffix(l, "patchdata.bin") {data = true}
	}
	return exe && data
}

// a .dds of the texture as hdt_load_file reads it: 128 x 128, 32 bits, B G R A, one level
@(private = "file")
bb_dds_ok :: proc(d: []u8) -> bool {
	dw :: proc(d: []u8, o: int) -> u32 {return u32(d[o]) | u32(d[o + 1]) << 8 | u32(d[o + 2]) << 16 | u32(d[o + 3]) << 24}
	if len(d) != 128 + BB_BYTES || dw(d, 0) != 0x20534444 || dw(d, 4) != 124 || dw(d, 12) != BB_H || dw(d, 16) != BB_W {return false}
	if dw(d, 80) & 0x41 != 0x41 || dw(d, 88) != 32 || dw(d, 92) != 0x00ff0000 || dw(d, 96) != 0x0000ff00 || dw(d, 100) != 0x000000ff || dw(d, 104) != 0xff000000 {return false}
	// (the prompts: partly see-through, partly solid -- something else would not be)
	clear_px, solid_px := 0, 0
	for i := 128 + 3; i < len(d); i += 4 {if d[i] == 0 {clear_px += 1} else if d[i] == 0xff {solid_px += 1}}
	return clear_px >= BB_W * BB_H / 8 && solid_px >= 500
}

bb_import :: proc(t: ^Task, path: string, f: ^os.File, entries: []Zip_Entry) {
	set_status(t, 0, "Checking %s", filepath.base(path))
	dest := bb_dir()
	tmp := pjoin({dest, "unpack"}, context.temp_allocator)
	_ = os.remove_all(tmp)
	if !make_dirs(tmp) {logf(t, "Cannot make %s.", tmp); t.failed = true; return}
	defer os.remove_all(tmp)
	bin := pjoin({tmp, "PatchData.bin"}, context.temp_allocator)
	for e in entries {
		if !strings.has_suffix(strings.to_lower(e.name, context.temp_allocator), "patchdata.bin") {continue}
		if e.usize > 16 << 20 || !zip_extract(f, e, bin) {logf(t, "Cannot unpack %s from the ZIP: %s.", e.name, zip_why()); t.failed = true; return}
		break
	}
	z, zerr := os.open(bin)
	if zerr != nil {logf(t, "Cannot read %s.", bin); t.failed = true; return}
	defer os.close(z)
	inner, ok := zip_entries(z, context.temp_allocator)
	names := [2]string{"button_ps.dds", "button_xb.dds"}
	got: [2][]u8
	if ok {
		for dir, i in ([2]string{"ps3/", "x360/"}) {
			for e in inner {
				l, _ := strings.replace_all(strings.to_lower(e.name, context.temp_allocator), "\\", "/", context.temp_allocator)
				if !strings.has_prefix(l, dir) || !strings.has_suffix(l, "button_set01.txbh.dds") || e.usize != 128 + BB_BYTES {continue}
				out := pjoin({tmp, names[i]}, context.temp_allocator)
				if !zip_extract(z, e, out) {logf(t, "Cannot unpack %s from the ZIP: %s.", e.name, zip_why()); t.failed = true; return}
				if d, err := os.read_entire_file(out, context.temp_allocator); err == nil && bb_dds_ok(d) {got[i] = d}
				break
			}
		}
	}
	if got[0] == nil || got[1] == nil {
		logf(t, "%s does not hold the button icons this launcher expects (the mod's version 1). Get it with Get.", filepath.base(path))
		t.failed = true
		return
	}
	for d, i in got {
		if os.write_entire_file(pjoin({dest, names[i]}, context.temp_allocator), d) != nil {logf(t, "Cannot write in %s.", dest); t.failed = true; return}
		logf(t, "%s: the %s icons", names[i], i == 0 ? "PlayStation" : "Xbox 360")
	}
	settings.button_icons = true
	save_settings()
	gdir := game_out_dir()
	if file_exists(pjoin({gdir, GAME_NAME + ".cfg"}, context.temp_allocator)) {_ = write_cfg(gdir)}
	logf(t, "Better Button Icons imported into %s. It is On: with a PlayStation controller the game shows its buttons, with any other the Xbox 360 ones.", dest)
	set_status(t, 1, "Imported")
}
