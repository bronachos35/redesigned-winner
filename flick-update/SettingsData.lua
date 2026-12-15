-- ModuleScript named SettingsData in ReplicatedStorage. The list of settings shown in the menu (SettingsClient and CrosshairPreview read it).
local rgb = Color3.fromRGB
local COLORS = {White = rgb(255, 255, 255), Green = rgb(49, 254, 80), Cyan = rgb(0, 224, 253), Yellow = rgb(253, 219, 63), Orange = rgb(254, 138, 43), Red = rgb(254, 64, 64), Pink = rgb(255, 78, 207)}
local COLOR_NAMES = {"White", "Green", "Cyan", "Yellow", "Orange", "Red", "Pink"}
-- row: {key, title, description, kind, ...}  n/d/p = slider (min, max, step, default), b = on/off (default),
-- c = tap to cycle (options, default), s = colour swatches (options, default), e = edit button layout
local TABS = {
	{"Crosshair", {
		{"CrosshairStyle", "Style", "The shape of the crosshair.", "c", {"Dot", "Circle", "T shape", "Cross", "Cross + dot"}, "Dot"},
		{"CrosshairColor", "Colour", "Pick one that stands out on every map.", "s", COLOR_NAMES, "White"},
		{"CrosshairLength", "Length", "How long each line is.", "n", 2, 24, 1, 8},
		{"CrosshairThickness", "Thickness", "How thick the lines are.", "n", 1, 8, 1, 2},
		{"CrosshairGap", "Gap", "The space in the middle.", "n", 0, 20, 1, 5},
		{"CrosshairOpacity", "Opacity", "Lower is more see-through.", "p", 0.1, 1, 0.05, 1},
		{"CrosshairOutline", "Outline", "A black edge so it shows on bright maps.", "b", true},
		{"CrosshairScoped", "Show while scoped", "Keep the crosshair on screen when aiming down the scope.", "b", true},
		{"HitMarkers", "Hit marker", "Flash a marker on the crosshair when a shot lands.", "b", true},
	}},
	{"Controls", {
		{"LookSens", "Look sensitivity", "How fast the camera turns.", "d", 0.1, 2, 0.05, 0.5},
		{"AimSens", "Aim sensitivity", "Camera speed while aiming down sights.", "d", 0.1, 2, 0.05, 0.4},
		{"AimMode", "Aim", "Hold to aim, or press once to aim and again to stop. Phones: the Aim button.", "c", {"Hold", "Toggle"}, "Hold"},
		{"InvertLook", "Invert look", "Push up to look down.", "b", false},
		{"AimAssist", "Aim assist", "Touch and controller only: slows and gently pulls your aim near an enemy.", "b", true},
		{"AimAssistStrength", "Aim assist", "How strongly it slows and pulls.", "p", 0, 1, 0.05, 0.6},
		{"BtnLayout", "Button layout", "Move, resize, fade or hide the on-screen buttons.", "e"},
		{"FireScopes", "Fire button scopes", "Phones: hold the fire button to scope in, let go to shoot. Off: a separate Aim button.", "b", true},
	}},
	{"Video", {
		{"Fov", "Field of view", "How wide you can see.", "n", 70, 120, 1, 95},
		{"ScopeSee", "Scope see-through", "How see-through the scope overlay is.", "p", 0, 1, 0.05, 0.2},
		{"GunBob", "Gun bob and sway", "How much the gun moves as you walk and look around.", "p", 0, 1, 0.05, 1},
		{"CameraShake", "Camera shake", "How hard the camera kicks when you shoot or swing.", "p", 0, 1, 0.05, 1},
		{"ShowFps", "FPS and ping", "Show them in the bottom-left corner.", "b", false},
	}},
	{"Sound", {
		{"MasterVolume", "Master volume", "Every sound in the game.", "p", 0, 1, 0.05, 1},
		{"MusicVolume", "Music volume", "The background music in the menus and in rounds.", "p", 0, 1, 0.05, 0.5},
		{"CrateVolume", "Crate opening", "The sounds when you open a crate from the shop.", "p", 0, 1, 0.05, 1},
		{"HitSound", "Hit sound", "The sound when a shot or swing lands.", "b", true},
		{"HitVolume", "Hit sound volume", "How loud the hit sound is.", "p", 0, 1, 0.05, 1},
		{"KillSound", "Kill sound", "The sound when you get a kill.", "b", true},
		{"KillFxSounds", "Kill effect sounds", "Play a sound with kill effects.", "b", true},
	}},
	{"Game", {
		{"AutoSpawn", "Auto spawn", "Go straight back into the round after you are eliminated.", "b", false},
		{"KillEffects", "Kill effects", "What happens when a player is eliminated.", "b", true},
		{"KillFeed", "Kill feed", "The list of your kills in the top-right corner.", "b", true},
		{"KillText", "Kill text", "The name that pops up under the crosshair when you get a kill.", "b", true},
		{"RewardText", "Reward text", "The small cash and bonus text beside the crosshair.", "b", true},
		{"LevelPopups", "Level up & quest", "The pop-up in the middle of the screen when you level up or finish a quest.", "b", true},
	}},
}
local function defaultOf(it)
	local k = it[4]
	if k == "n" or k == "d" or k == "p" then return it[8] end
	if k == "b" then return it[5] end
	if k == "c" or k == "s" then return it[6] end
	return ""
end
local DEF = {}
for _, tab in TABS do
	for _, it in tab[2] do DEF[it[1]] = defaultOf(it) end
end
return {TABS = TABS, COLORS = COLORS, COLOR_NAMES = COLOR_NAMES, defaultOf = defaultOf, DEF = DEF}
