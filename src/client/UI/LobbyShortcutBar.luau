--!strict
--#selene: allow(mixed_table)
-- Compact mobile-first bottom shortcut bar for 1-tap access to all 7 core Sky-Carrier stations.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local LobbyInteractionCatalog =
	require("@game/ReplicatedStorage/Shared/Modules/LobbyInteractionCatalog")
local LobbyLayoutConfig = require("@game/ReplicatedStorage/Shared/Modules/LobbyLayoutConfig")

export type LobbyShortcutBarProps = {
	activeStationId: () -> string?,
	onToggleStation: (string) -> (),
}

local create = Vide.create

local function hexToColor3(hex: string): Color3
	local rgb = LobbyLayoutConfig.hexToRgb(hex)
	return Color3.fromRGB(rgb.r, rgb.g, rgb.b)
end

local function makeShortcutButton(
	layoutOrder: number,
	shortcut: LobbyInteractionCatalog.HudShortcutSpec,
	props: LobbyShortcutBarProps
): TextButton
	local accentColor = hexToColor3(shortcut.accentHex)
	local stationId = shortcut.stationId

	local function isSelected(): boolean
		return props.activeStationId() == stationId
	end

	return create("TextButton")({
		Name = "Shortcut_" .. shortcut.id,
		LayoutOrder = layoutOrder,
		Size = UDim2.fromOffset(88, Theme.Touch.MinTargetPx),
		BackgroundColor3 = function()
			return if isSelected() then Theme.Colors.SurfaceHover else Theme.Colors.Background
		end,
		BorderSizePixel = 0,
		Active = true,
		AutoButtonColor = true,
		Font = Theme.Typography.HeadingFont,
		TextSize = Theme.Typography.CaptionSize,
		TextColor3 = function()
			return if isSelected() then accentColor else Theme.Colors.TextPrimary
		end,
		Text = shortcut.label,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Activated = function()
			props.onToggleStation(stationId)
		end,

		create("UIFlexItem")({
			FlexMode = Enum.UIFlexMode.Fill,
		}),

		create("UISizeConstraint")({
			MinSize = Vector2.new(Theme.Touch.MinTargetPx, Theme.Touch.MinTargetPx),
		}),

		create("UICorner")({
			CornerRadius = Theme.Radii.Small,
		}),

		create("UIStroke")({
			Color = function()
				return if isSelected() then accentColor else Theme.Colors.Border
			end,
			Thickness = function()
				return if isSelected() then 2 else 1
			end,
		}),

		create("Frame")({
			Name = "AccentBar",
			Size = UDim2.new(1, 0, 0, 3),
			Position = UDim2.fromOffset(0, 0),
			BackgroundColor3 = accentColor,
			BorderSizePixel = 0,
		}),
	})
end

local function LobbyShortcutBar(props: LobbyShortcutBarProps): Frame
	local shortcuts = LobbyInteractionCatalog.HUD_SHORTCUTS

	return create("Frame")({
		Name = "LobbyShortcutBar",
		LayoutOrder = 3,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Active = true,
		BackgroundColor3 = Theme.Colors.Surface,
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,

		create("UICorner")({
			CornerRadius = Theme.Radii.Medium,
		}),

		create("UIStroke")({
			Color = Theme.Colors.Border,
			Thickness = 1,
		}),

		create("UIPadding")({
			PaddingLeft = UDim.new(0, Theme.Spacing.Sm),
			PaddingRight = UDim.new(0, Theme.Spacing.Sm),
			PaddingTop = UDim.new(0, Theme.Spacing.Sm),
			PaddingBottom = UDim.new(0, Theme.Spacing.Sm),
		}),

		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Horizontal,
			Wraps = true,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, Theme.Spacing.Xs),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),

		makeShortcutButton(1, shortcuts[1], props),
		makeShortcutButton(2, shortcuts[2], props),
		makeShortcutButton(3, shortcuts[3], props),
		makeShortcutButton(4, shortcuts[4], props),
		makeShortcutButton(5, shortcuts[5], props),
		makeShortcutButton(6, shortcuts[6], props),
		makeShortcutButton(7, shortcuts[7], props),
	})
end

return LobbyShortcutBar
