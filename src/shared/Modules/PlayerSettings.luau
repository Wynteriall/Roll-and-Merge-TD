--!strict
-- Pure, Roblox-independent schema, validation/sanitization, presets, and display/accessibility
-- helpers for the 4-tab Settings & Accessibility suite.

local GameConfig = require("./GameConfig")
local MatchTypes = require("./MatchTypes")

type Rarity = MatchTypes.Rarity
type RgbColor = MatchTypes.RgbColor

export type SettingsTab = "Display" | "Accessibility" | "Performance" | "AudioControls"

export type HudScalePreset = "Compact" | "Standard" | "Large"
export type DamageNumbersMode = "All" | "CritsAndSkills" | "Off"
export type EnemyHealthBarMode = "Always" | "DamagedOnly" | "BossesOnly" | "Off"
export type UnitBadgeMode = "NameAndStack" | "StackOnly" | "Off"
export type RangeRingMode = "OnSelect" | "DragAndSelect" | "Off"
export type StackVisualMode = "Trio3D" | "SingleCompact"
export type GridContrastMode = "Subtle" | "HighContrast"
export type CoopVfxMode = "Full" | "Dimmed" | "Hidden"
export type BannerDensityMode = "Full" | "Compact"

export type ColorblindMode = "Off" | "Deuteranopia" | "Protanopia" | "Tritanopia"
export type TextSizeMode = "Normal" | "Large"

export type PerformancePreset = "Quality" | "Balanced" | "BatterySaver" | "Custom"
export type VfxDensityMode = "Full" | "Reduced" | "Minimal"

export type AudioChannel = "Master" | "Music" | "CombatSfx" | "UiSfx" | "AlertSfx"
export type SafeSellGuardMode = "Off" | "LegendaryAndChampion" | "EpicPlus"
export type TooltipTriggerMode = "Tap" | "Hold" | "Off"
export type HapticsMode = "On" | "BossAndMerge" | "Off"
export type DragSnapMode = "Standard" | "Magnetic"

export type PlayerSettingsData = {
	version: number,

	-- Tab 1: Display & HUD
	hudScale: HudScalePreset,
	damageNumbers: DamageNumbersMode,
	enemyHealthBars: EnemyHealthBarMode,
	unitBadges: UnitBadgeMode,
	rangeRing: RangeRingMode,
	stackVisuals: StackVisualMode,
	gridContrast: GridContrastMode,
	coopVfx: CoopVfxMode,
	bannerDensity: BannerDensityMode,

	-- Tab 2: Accessibility
	colorblindMode: ColorblindMode,
	shapeBadges: boolean,
	highContrastText: boolean,
	textSize: TextSizeMode,
	reducedMotion: boolean,
	visualAudioCues: boolean,

	-- Tab 3: Performance & Graphics
	performancePreset: PerformancePreset,
	vfxDensity: VfxDensityMode,
	shadowsAndPostFx: boolean,
	showFpsPing: boolean,

	-- Tab 4: Audio & Controls
	masterVolume: number,
	masterMuted: boolean,
	musicVolume: number,
	musicMuted: boolean,
	combatSfxVolume: number,
	combatSfxMuted: boolean,
	uiSfxVolume: number,
	uiSfxMuted: boolean,
	alertSfxVolume: number,
	alertSfxMuted: boolean,
	safeSellGuard: SafeSellGuardMode,
	confirmLegendaryPeel: boolean,
	keywordTooltips: TooltipTriggerMode,
	mobileHaptics: HapticsMode,
	defaultDoubleSpeed: boolean,
	dragSnapAssist: DragSnapMode,
}

local PlayerSettings = {}

PlayerSettings.SETTINGS_VERSION = 1

local HUD_SCALE_MULTIPLIERS: { [HudScalePreset]: number } = {
	Compact = 0.9,
	Standard = 1.0,
	Large = 1.15,
}
PlayerSettings.HUD_SCALE_MULTIPLIERS = HUD_SCALE_MULTIPLIERS

local RARITY_SHAPE_TAGS: { [Rarity]: string } = {
	Common = "[C]",
	Rare = "[R]",
	Epic = "[E]",
	Legendary = "[L]",
	Champion = "[CH]",
}
PlayerSettings.RARITY_SHAPE_TAGS = RARITY_SHAPE_TAGS

-- Accessible palettes tuned for maximum separation under each color vision deficiency.
local COLORBLIND_RARITY_PALETTES: { [ColorblindMode]: { [Rarity]: RgbColor } } = {
	Off = GameConfig.RARITY_COLORS,
	Deuteranopia = {
		Common = { r = 182, g = 190, b = 204 },
		Rare = { r = 64, g = 156, b = 255 },
		Epic = { r = 166, g = 122, b = 255 },
		Legendary = { r = 255, g = 212, b = 64 },
		Champion = { r = 255, g = 128, b = 32 },
	},
	Protanopia = {
		Common = { r = 186, g = 192, b = 206 },
		Rare = { r = 56, g = 168, b = 255 },
		Epic = { r = 148, g = 132, b = 255 },
		Legendary = { r = 255, g = 224, b = 78 },
		Champion = { r = 0, g = 218, b = 196 },
	},
	Tritanopia = {
		Common = { r = 184, g = 192, b = 202 },
		Rare = { r = 46, g = 204, b = 196 },
		Epic = { r = 226, g = 112, b = 178 },
		Legendary = { r = 255, g = 186, b = 132 },
		Champion = { r = 248, g = 74, b = 88 },
	},
}

local function makeValidSet(values: { string }): { [string]: boolean }
	local set: { [string]: boolean } = {}
	for i = 1, #values do
		set[values[i]] = true
	end
	return set
end

local VALID_HUD_SCALE = makeValidSet({ "Compact", "Standard", "Large" })
local VALID_DAMAGE_NUMBERS = makeValidSet({ "All", "CritsAndSkills", "Off" })
local VALID_ENEMY_HP_BARS = makeValidSet({ "Always", "DamagedOnly", "BossesOnly", "Off" })
local VALID_UNIT_BADGES = makeValidSet({ "NameAndStack", "StackOnly", "Off" })
local VALID_RANGE_RING = makeValidSet({ "OnSelect", "DragAndSelect", "Off" })
local VALID_STACK_VISUALS = makeValidSet({ "Trio3D", "SingleCompact" })
local VALID_GRID_CONTRAST = makeValidSet({ "Subtle", "HighContrast" })
local VALID_COOP_VFX = makeValidSet({ "Full", "Dimmed", "Hidden" })
local VALID_BANNER_DENSITY = makeValidSet({ "Full", "Compact" })
local VALID_COLORBLIND = makeValidSet({ "Off", "Deuteranopia", "Protanopia", "Tritanopia" })
local VALID_TEXT_SIZE = makeValidSet({ "Normal", "Large" })
local VALID_PERF_PRESET = makeValidSet({ "Quality", "Balanced", "BatterySaver", "Custom" })
local VALID_VFX_DENSITY = makeValidSet({ "Full", "Reduced", "Minimal" })
local VALID_SAFE_SELL = makeValidSet({ "Off", "LegendaryAndChampion", "EpicPlus" })
local VALID_TOOLTIPS = makeValidSet({ "Tap", "Hold", "Off" })
local VALID_HAPTICS = makeValidSet({ "On", "BossAndMerge", "Off" })
local VALID_DRAG_SNAP = makeValidSet({ "Standard", "Magnetic" })

local function sanitizeEnum(raw: any, validSet: { [string]: boolean }, fallback: any): any
	if type(raw) == "string" and validSet[raw] then
		return raw
	end
	return fallback
end

local function sanitizeBool(raw: any, fallback: boolean): boolean
	if type(raw) == "boolean" then
		return raw
	end
	return fallback
end

local function sanitizeVolume(raw: any, fallback: number): number
	if type(raw) == "number" and raw == raw then
		return math.clamp(math.floor(raw + 0.5), 0, 100)
	end
	return fallback
end

function PlayerSettings.createDefault(): PlayerSettingsData
	return {
		version = PlayerSettings.SETTINGS_VERSION,

		-- Display & HUD
		hudScale = "Standard",
		damageNumbers = "All",
		enemyHealthBars = "Always",
		unitBadges = "NameAndStack",
		rangeRing = "DragAndSelect",
		stackVisuals = "Trio3D",
		gridContrast = "Subtle",
		coopVfx = "Full",
		bannerDensity = "Full",

		-- Accessibility
		colorblindMode = "Off",
		shapeBadges = true,
		highContrastText = false,
		textSize = "Normal",
		reducedMotion = false,
		visualAudioCues = false,

		-- Performance & Graphics
		performancePreset = "Quality",
		vfxDensity = "Full",
		shadowsAndPostFx = true,
		showFpsPing = false,

		-- Audio & Controls
		masterVolume = 100,
		masterMuted = false,
		musicVolume = 75,
		musicMuted = false,
		combatSfxVolume = 85,
		combatSfxMuted = false,
		uiSfxVolume = 90,
		uiSfxMuted = false,
		alertSfxVolume = 100,
		alertSfxMuted = false,
		safeSellGuard = "LegendaryAndChampion",
		confirmLegendaryPeel = true,
		keywordTooltips = "Tap",
		mobileHaptics = "On",
		defaultDoubleSpeed = true,
		dragSnapAssist = "Standard",
	}
end

function PlayerSettings.clone(settings: PlayerSettingsData): PlayerSettingsData
	return table.clone(settings)
end

function PlayerSettings.inferPerformancePreset(settings: PlayerSettingsData): PerformancePreset
	if
		settings.vfxDensity == "Full"
		and settings.stackVisuals == "Trio3D"
		and settings.shadowsAndPostFx == true
	then
		return "Quality"
	elseif
		settings.vfxDensity == "Reduced"
		and settings.stackVisuals == "Trio3D"
		and settings.shadowsAndPostFx == false
	then
		return "Balanced"
	elseif
		settings.vfxDensity == "Minimal"
		and settings.stackVisuals == "SingleCompact"
		and settings.shadowsAndPostFx == false
	then
		return "BatterySaver"
	end
	return "Custom"
end

function PlayerSettings.applyPerformancePreset(
	settings: PlayerSettingsData,
	preset: PerformancePreset
): PlayerSettingsData
	local nextSettings = table.clone(settings)
	if preset == "Quality" then
		nextSettings.vfxDensity = "Full"
		nextSettings.stackVisuals = "Trio3D"
		nextSettings.shadowsAndPostFx = true
		nextSettings.performancePreset = "Quality"
	elseif preset == "Balanced" then
		nextSettings.vfxDensity = "Reduced"
		nextSettings.stackVisuals = "Trio3D"
		nextSettings.shadowsAndPostFx = false
		nextSettings.performancePreset = "Balanced"
	elseif preset == "BatterySaver" then
		nextSettings.vfxDensity = "Minimal"
		nextSettings.stackVisuals = "SingleCompact"
		nextSettings.shadowsAndPostFx = false
		nextSettings.performancePreset = "BatterySaver"
	else
		nextSettings.performancePreset = PlayerSettings.inferPerformancePreset(nextSettings)
	end
	return nextSettings
end

function PlayerSettings.resetTab(settings: PlayerSettingsData, tab: SettingsTab): PlayerSettingsData
	local defaults = PlayerSettings.createDefault()
	local nextSettings = table.clone(settings)

	if tab == "Display" then
		nextSettings.hudScale = defaults.hudScale
		nextSettings.damageNumbers = defaults.damageNumbers
		nextSettings.enemyHealthBars = defaults.enemyHealthBars
		nextSettings.unitBadges = defaults.unitBadges
		nextSettings.rangeRing = defaults.rangeRing
		nextSettings.stackVisuals = defaults.stackVisuals
		nextSettings.gridContrast = defaults.gridContrast
		nextSettings.coopVfx = defaults.coopVfx
		nextSettings.bannerDensity = defaults.bannerDensity
		nextSettings.performancePreset = PlayerSettings.inferPerformancePreset(nextSettings)
	elseif tab == "Accessibility" then
		nextSettings.colorblindMode = defaults.colorblindMode
		nextSettings.shapeBadges = defaults.shapeBadges
		nextSettings.highContrastText = defaults.highContrastText
		nextSettings.textSize = defaults.textSize
		nextSettings.reducedMotion = defaults.reducedMotion
		nextSettings.visualAudioCues = defaults.visualAudioCues
	elseif tab == "Performance" then
		nextSettings.performancePreset = defaults.performancePreset
		nextSettings.vfxDensity = defaults.vfxDensity
		nextSettings.stackVisuals = defaults.stackVisuals
		nextSettings.shadowsAndPostFx = defaults.shadowsAndPostFx
		nextSettings.showFpsPing = defaults.showFpsPing
	elseif tab == "AudioControls" then
		nextSettings.masterVolume = defaults.masterVolume
		nextSettings.masterMuted = defaults.masterMuted
		nextSettings.musicVolume = defaults.musicVolume
		nextSettings.musicMuted = defaults.musicMuted
		nextSettings.combatSfxVolume = defaults.combatSfxVolume
		nextSettings.combatSfxMuted = defaults.combatSfxMuted
		nextSettings.uiSfxVolume = defaults.uiSfxVolume
		nextSettings.uiSfxMuted = defaults.uiSfxMuted
		nextSettings.alertSfxVolume = defaults.alertSfxVolume
		nextSettings.alertSfxMuted = defaults.alertSfxMuted
		nextSettings.safeSellGuard = defaults.safeSellGuard
		nextSettings.confirmLegendaryPeel = defaults.confirmLegendaryPeel
		nextSettings.keywordTooltips = defaults.keywordTooltips
		nextSettings.mobileHaptics = defaults.mobileHaptics
		nextSettings.defaultDoubleSpeed = defaults.defaultDoubleSpeed
		nextSettings.dragSnapAssist = defaults.dragSnapAssist
	end

	return nextSettings
end

function PlayerSettings.sanitize(raw: any): PlayerSettingsData
	local defaults = PlayerSettings.createDefault()
	if type(raw) ~= "table" then
		return defaults
	end
	local src = raw :: { [string]: any }
	local out: PlayerSettingsData = {
		version = PlayerSettings.SETTINGS_VERSION,

		hudScale = sanitizeEnum(src.hudScale, VALID_HUD_SCALE, defaults.hudScale),
		damageNumbers = sanitizeEnum(
			src.damageNumbers,
			VALID_DAMAGE_NUMBERS,
			defaults.damageNumbers
		),
		enemyHealthBars = sanitizeEnum(
			src.enemyHealthBars,
			VALID_ENEMY_HP_BARS,
			defaults.enemyHealthBars
		),
		unitBadges = sanitizeEnum(src.unitBadges, VALID_UNIT_BADGES, defaults.unitBadges),
		rangeRing = sanitizeEnum(src.rangeRing, VALID_RANGE_RING, defaults.rangeRing),
		stackVisuals = sanitizeEnum(src.stackVisuals, VALID_STACK_VISUALS, defaults.stackVisuals),
		gridContrast = sanitizeEnum(src.gridContrast, VALID_GRID_CONTRAST, defaults.gridContrast),
		coopVfx = sanitizeEnum(src.coopVfx, VALID_COOP_VFX, defaults.coopVfx),
		bannerDensity = sanitizeEnum(
			src.bannerDensity,
			VALID_BANNER_DENSITY,
			defaults.bannerDensity
		),

		colorblindMode = sanitizeEnum(
			src.colorblindMode,
			VALID_COLORBLIND,
			defaults.colorblindMode
		),
		shapeBadges = sanitizeBool(src.shapeBadges, defaults.shapeBadges),
		highContrastText = sanitizeBool(src.highContrastText, defaults.highContrastText),
		textSize = sanitizeEnum(src.textSize, VALID_TEXT_SIZE, defaults.textSize),
		reducedMotion = sanitizeBool(src.reducedMotion, defaults.reducedMotion),
		visualAudioCues = sanitizeBool(src.visualAudioCues, defaults.visualAudioCues),

		performancePreset = sanitizeEnum(
			src.performancePreset,
			VALID_PERF_PRESET,
			defaults.performancePreset
		),
		vfxDensity = sanitizeEnum(src.vfxDensity, VALID_VFX_DENSITY, defaults.vfxDensity),
		shadowsAndPostFx = sanitizeBool(src.shadowsAndPostFx, defaults.shadowsAndPostFx),
		showFpsPing = sanitizeBool(src.showFpsPing, defaults.showFpsPing),

		masterVolume = sanitizeVolume(src.masterVolume, defaults.masterVolume),
		masterMuted = sanitizeBool(src.masterMuted, defaults.masterMuted),
		musicVolume = sanitizeVolume(src.musicVolume, defaults.musicVolume),
		musicMuted = sanitizeBool(src.musicMuted, defaults.musicMuted),
		combatSfxVolume = sanitizeVolume(src.combatSfxVolume, defaults.combatSfxVolume),
		combatSfxMuted = sanitizeBool(src.combatSfxMuted, defaults.combatSfxMuted),
		uiSfxVolume = sanitizeVolume(src.uiSfxVolume, defaults.uiSfxVolume),
		uiSfxMuted = sanitizeBool(src.uiSfxMuted, defaults.uiSfxMuted),
		alertSfxVolume = sanitizeVolume(src.alertSfxVolume, defaults.alertSfxVolume),
		alertSfxMuted = sanitizeBool(src.alertSfxMuted, defaults.alertSfxMuted),
		safeSellGuard = sanitizeEnum(src.safeSellGuard, VALID_SAFE_SELL, defaults.safeSellGuard),
		confirmLegendaryPeel = sanitizeBool(
			src.confirmLegendaryPeel,
			defaults.confirmLegendaryPeel
		),
		keywordTooltips = sanitizeEnum(
			src.keywordTooltips,
			VALID_TOOLTIPS,
			defaults.keywordTooltips
		),
		mobileHaptics = sanitizeEnum(src.mobileHaptics, VALID_HAPTICS, defaults.mobileHaptics),
		defaultDoubleSpeed = sanitizeBool(src.defaultDoubleSpeed, defaults.defaultDoubleSpeed),
		dragSnapAssist = sanitizeEnum(src.dragSnapAssist, VALID_DRAG_SNAP, defaults.dragSnapAssist),
	}
	out.performancePreset = PlayerSettings.inferPerformancePreset(out)
	return out
end

function PlayerSettings.getHudScaleMultiplier(settings: PlayerSettingsData): number
	return HUD_SCALE_MULTIPLIERS[settings.hudScale] or 1.0
end

function PlayerSettings.getTextSizeDelta(settings: PlayerSettingsData): number
	return if settings.textSize == "Large" then 2 else 0
end

function PlayerSettings.getRarityColor(rarity: Rarity, colorblindMode: ColorblindMode): RgbColor
	local palette = COLORBLIND_RARITY_PALETTES[colorblindMode] or GameConfig.RARITY_COLORS
	return palette[rarity] or GameConfig.RARITY_COLORS["Common" :: Rarity]
end

function PlayerSettings.getRarityShapeTag(rarity: Rarity): string
	return RARITY_SHAPE_TAGS[rarity] or "[?]"
end

function PlayerSettings.formatUnitBadge(
	settings: PlayerSettingsData,
	unitId: MatchTypes.UnitId,
	rarity: Rarity,
	count: number
): string?
	if settings.unitBadges == "Off" then
		return nil
	end
	local prefix = if settings.shapeBadges then RARITY_SHAPE_TAGS[rarity] .. " " else ""
	if settings.unitBadges == "StackOnly" then
		if settings.shapeBadges then
			return string.format("%sx%d", prefix, count)
		end
		return string.format("x%d", count)
	end
	return string.format("%s%s x%d", prefix, unitId, count)
end

function PlayerSettings.requiresSellConfirmation(
	settings: PlayerSettingsData,
	rarity: Rarity
): boolean
	if settings.safeSellGuard == "Off" then
		return false
	elseif settings.safeSellGuard == "LegendaryAndChampion" then
		return rarity == "Legendary" or rarity == "Champion"
	end
	return rarity == "Epic" or rarity == "Legendary" or rarity == "Champion"
end

function PlayerSettings.requiresPeelConfirmation(
	settings: PlayerSettingsData,
	rarity: Rarity
): boolean
	return settings.confirmLegendaryPeel and rarity == "Legendary"
end

function PlayerSettings.shouldShowEnemyHpBar(
	settings: PlayerSettingsData,
	hp: number,
	maxHp: number,
	isBoss: boolean
): boolean
	local mode = settings.enemyHealthBars
	if mode == "Off" then
		return false
	elseif mode == "Always" then
		return true
	elseif mode == "BossesOnly" then
		return isBoss
	end
	return hp < maxHp
end

function PlayerSettings.shouldShowRangeRing(
	settings: PlayerSettingsData,
	isSelected: boolean,
	isDragging: boolean
): boolean
	local mode = settings.rangeRing
	if mode == "Off" then
		return false
	elseif mode == "OnSelect" then
		return isSelected and not isDragging
	end
	return isSelected or isDragging
end

function PlayerSettings.getEffectiveVolume(
	settings: PlayerSettingsData,
	channel: AudioChannel
): number
	if settings.masterMuted or settings.masterVolume <= 0 then
		return 0
	end
	local master = settings.masterVolume / 100
	if channel == "Master" then
		return master
	elseif channel == "Music" then
		if settings.musicMuted then
			return 0
		end
		return master * (settings.musicVolume / 100)
	elseif channel == "CombatSfx" then
		if settings.combatSfxMuted then
			return 0
		end
		return master * (settings.combatSfxVolume / 100)
	elseif channel == "UiSfx" then
		if settings.uiSfxMuted then
			return 0
		end
		return master * (settings.uiSfxVolume / 100)
	else
		if settings.alertSfxMuted then
			return 0
		end
		return master * (settings.alertSfxVolume / 100)
	end
end

table.freeze(PlayerSettings)

return PlayerSettings
