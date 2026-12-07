--!strict
--#selene: allow(mixed_table)
-- Compact launch-pad ready feedback banner shown when standing on a walk-on launch pad.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local LobbyInteractionCatalog =
	require("@game/ReplicatedStorage/Shared/Modules/LobbyInteractionCatalog")
local LobbyLayoutConfig = require("@game/ReplicatedStorage/Shared/Modules/LobbyLayoutConfig")

type LobbyInteractionView = LobbyInteractionCatalog.LobbyInteractionView
type LaunchPadSpec = LobbyInteractionCatalog.LaunchPadSpec

export type LobbyLaunchBannerProps = {
	interactionState: () -> LobbyInteractionView,
	onTriggerLaunch: (string) -> (),
}

local create = Vide.create

local function hexToColor3(hex: string): Color3
	local rgb = LobbyLayoutConfig.hexToRgb(hex)
	return Color3.fromRGB(rgb.r, rgb.g, rgb.b)
end

local function LobbyLaunchBanner(props: LobbyLaunchBannerProps): Frame
	local function getPad(): LaunchPadSpec?
		local padId = props.interactionState().activePadId
		if padId == nil then
			return nil
		end
		return LobbyInteractionCatalog.getLaunchPad(padId)
	end

	local function getAccentColor(): Color3
		local pad = getPad()
		if pad == nil then
			return Theme.Colors.Accent
		end
		return hexToColor3(pad.accentHex)
	end

	local function isQueued(): boolean
		return props.interactionState().padStatus == "Queued"
	end

	return create("Frame")({
		Name = "LobbyLaunchBanner",
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 64),
		Visible = function()
			return getPad() ~= nil
		end,
		Active = true,
		BackgroundColor3 = Theme.Colors.Background,
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,

		create("UISizeConstraint")({
			MaxSize = Vector2.new(540, 72),
		}),

		create("UICorner")({
			CornerRadius = Theme.Radii.Medium,
		}),

		create("UIStroke")({
			Color = function()
				return if isQueued() then Theme.Colors.Success else getAccentColor()
			end,
			Thickness = 2,
		}),

		create("UIPadding")({
			PaddingLeft = UDim.new(0, Theme.Spacing.Md),
			PaddingRight = UDim.new(0, Theme.Spacing.Sm),
			PaddingTop = UDim.new(0, Theme.Spacing.Sm),
			PaddingBottom = UDim.new(0, Theme.Spacing.Sm),
		}),

		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, Theme.Spacing.Sm),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),

		create("Frame")({
			Name = "InfoColumn",
			LayoutOrder = 1,
			Size = UDim2.new(1, -148, 1, 0),
			BackgroundTransparency = 1,

			create("UIFlexItem")({
				FlexMode = Enum.UIFlexMode.Fill,
			}),

			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Vertical,
				HorizontalAlignment = Enum.HorizontalAlignment.Left,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 2),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			create("TextLabel")({
				Name = "PadTitleLabel",
				LayoutOrder = 1,
				Size = UDim2.new(1, 0, 0, 22),
				BackgroundTransparency = 1,
				Font = Theme.Typography.HeadingFont,
				TextSize = Theme.Typography.BodySize,
				TextColor3 = getAccentColor,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Text = function()
					local pad = getPad()
					return if pad ~= nil then pad.label else ""
				end,
			}),

			create("TextLabel")({
				Name = "PadStatusLabel",
				LayoutOrder = 2,
				Size = UDim2.new(1, 0, 0, 18),
				BackgroundTransparency = 1,
				Font = Theme.Typography.BodyFont,
				TextSize = Theme.Typography.CaptionSize,
				TextColor3 = function()
					return if isQueued() then Theme.Colors.Success else Theme.Colors.TextSecondary
				end,
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = function()
					local pad = getPad()
					if pad == nil then
						return ""
					end
					if isQueued() then
						return string.format("QUEUED (STUB) · 1/%d", pad.capacity)
					end
					return string.format("PAD READY · %s (1/%d)", pad.modeHint, pad.capacity)
				end,
			}),
		}),

		create("TextButton")({
			Name = "LaunchStubButton",
			LayoutOrder = 2,
			Size = UDim2.fromOffset(132, Theme.Touch.MinTargetPx),
			BackgroundColor3 = function()
				return if isQueued() then Theme.Colors.Success else getAccentColor()
			end,
			BorderSizePixel = 0,
			Active = true,
			AutoButtonColor = true,
			Font = Theme.Typography.HeadingFont,
			TextSize = Theme.Typography.BodySize,
			TextColor3 = Theme.Colors.Background,
			Text = function()
				return if isQueued() then "QUEUED" else "LAUNCH"
			end,
			Activated = function()
				local pad = getPad()
				if pad ~= nil then
					props.onTriggerLaunch(pad.padId)
				end
			end,

			create("UISizeConstraint")({
				MinSize = Vector2.new(Theme.Touch.MinTargetPx, Theme.Touch.MinTargetPx),
			}),

			create("UICorner")({
				CornerRadius = Theme.Radii.Small,
			}),
		}),
	})
end

return LobbyLaunchBanner
