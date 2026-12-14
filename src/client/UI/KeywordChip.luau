--!strict
--#selene: allow(mixed_table)
-- Reusable tap/hold keyword pill honoring PlayerSettings.keywordTooltips ("Tap" | "Hold" | "Off"),
-- textSize, highContrastText, and colorblindMode.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local KeywordRegistry = require("@game/ReplicatedStorage/Shared/Modules/KeywordRegistry")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")
local HudHelpers = require("./HudHelpers")

type PlayerSettingsData = PlayerSettings.PlayerSettingsData

export type KeywordChipProps = {
	keywordId: () -> string,
	settings: () -> PlayerSettingsData,
	onInspectKeyword: ((string) -> ())?,
	layoutOrder: number?,
	useShortLabel: boolean?,
	minWidth: number?,
}

local create = Vide.create
local HOLD_DURATION_SECONDS = 0.35

local function KeywordChip(props: KeywordChipProps): TextButton
	local holdSeq = 0

	Vide.cleanup(function()
		holdSeq += 1
	end)

	local entryDerived = Vide.derive(function(): KeywordRegistry.KeywordEntry?
		return KeywordRegistry.getKeyword(props.keywordId())
	end)

	local isInteractiveDerived = Vide.derive(function(): boolean
		return props.onInspectKeyword ~= nil and props.settings().keywordTooltips ~= "Off"
	end)

	local accentColorDerived = Vide.derive(function(): Color3
		local entry = entryDerived()
		if entry == nil then
			return Theme.Colors.Accent
		end
		return HudHelpers.getKeywordAccentColor(entry.accent, props.settings())
	end)

	local function cancelHold(): ()
		holdSeq += 1
	end

	return create("TextButton")({
		Name = function()
			return "KeywordChip_" .. props.keywordId()
		end,
		LayoutOrder = props.layoutOrder or 1,
		Size = UDim2.fromOffset(props.minWidth or 76, Theme.Touch.MinTargetPx),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Theme.Colors.SurfaceHover,
		BorderSizePixel = 0,
		Active = isInteractiveDerived,
		AutoButtonColor = isInteractiveDerived,
		Font = Theme.Typography.HeadingFont,
		TextSize = function()
			return Theme.Typography.CaptionSize + PlayerSettings.getTextSizeDelta(props.settings())
		end,
		TextColor3 = function()
			local cfg = props.settings()
			if not isInteractiveDerived() then
				return HudHelpers.getMutedTextColor(cfg)
			end
			if cfg.highContrastText then
				return Theme.Colors.TextPrimary
			end
			return accentColorDerived()
		end,
		Text = function()
			local entry = entryDerived()
			if entry == nil then
				return props.keywordId()
			end
			local baseLabel = if props.useShortLabel == true then entry.shortLabel else entry.title
			if props.settings().keywordTooltips == "Hold" then
				return baseLabel .. " ?"
			end
			return baseLabel
		end,
		Activated = function()
			local cb = props.onInspectKeyword
			if cb == nil then
				return
			end
			if props.settings().keywordTooltips == "Tap" then
				cb(props.keywordId())
			end
		end,
		MouseButton1Down = function()
			local cb = props.onInspectKeyword
			if cb == nil or props.settings().keywordTooltips ~= "Hold" then
				return
			end
			holdSeq += 1
			local mySeq = holdSeq
			local targetId = props.keywordId()
			task.delay(HOLD_DURATION_SECONDS, function()
				if holdSeq == mySeq then
					cb(targetId)
				end
			end)
		end,
		MouseButton1Up = cancelHold,
		MouseLeave = cancelHold,
		InputEnded = function(input: InputObject)
			if
				input.UserInputState == Enum.UserInputState.Cancel
				or input.UserInputState == Enum.UserInputState.End
			then
				cancelHold()
			end
		end,

		create("UISizeConstraint")({
			MinSize = Vector2.new(
				props.minWidth or Theme.Touch.MinTargetPx,
				Theme.Touch.MinTargetPx
			),
		}),

		create("UIPadding")({
			PaddingLeft = UDim.new(0, Theme.Spacing.Sm),
			PaddingRight = UDim.new(0, Theme.Spacing.Sm),
		}),

		create("UICorner")({
			CornerRadius = Theme.Radii.Small,
		}),

		create("UIStroke")({
			Color = function()
				if not isInteractiveDerived() then
					return Theme.Colors.Border
				end
				return accentColorDerived()
			end,
			Thickness = function()
				return if props.settings().highContrastText then 2 else 1
			end,
		}),
	})
end

return KeywordChip
