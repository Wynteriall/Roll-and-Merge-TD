--!strict
--#selene: allow(mixed_table)
-- Compact stub station focus panel opened by walk-up ProximityPrompts or HUD shortcuts.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local LobbyInteractionCatalog =
	require("@game/ReplicatedStorage/Shared/Modules/LobbyInteractionCatalog")
local LobbyLayoutConfig = require("@game/ReplicatedStorage/Shared/Modules/LobbyLayoutConfig")

type LobbyInteractionView = LobbyInteractionCatalog.LobbyInteractionView
type StationPromptSpec = LobbyInteractionCatalog.StationPromptSpec

export type LobbyStationPanelProps = {
	interactionState: () -> LobbyInteractionView,
	onCloseStation: () -> (),
	onStationAction: (string, string) -> (),
}

local create = Vide.create

local function hexToColor3(hex: string): Color3
	local rgb = LobbyLayoutConfig.hexToRgb(hex)
	return Color3.fromRGB(rgb.r, rgb.g, rgb.b)
end

local function makeActionButton(
	actionIndex: number,
	getPrompt: () -> StationPromptSpec?,
	props: LobbyStationPanelProps
): TextButton
	return create("TextButton")({
		Name = string.format("StationAction_%d", actionIndex),
		LayoutOrder = actionIndex,
		Size = UDim2.fromOffset(140, Theme.Touch.MinTargetPx),
		Visible = function()
			local prompt = getPrompt()
			return prompt ~= nil and prompt.stubActions[actionIndex] ~= nil
		end,
		BackgroundColor3 = Theme.Colors.SurfaceHover,
		BorderSizePixel = 0,
		Active = true,
		AutoButtonColor = true,
		Font = Theme.Typography.HeadingFont,
		TextSize = Theme.Typography.CaptionSize,
		TextColor3 = Theme.Colors.TextPrimary,
		TextWrapped = true,
		Text = function()
			local prompt = getPrompt()
			if prompt == nil then
				return ""
			end
			return prompt.stubActions[actionIndex] or ""
		end,
		Activated = function()
			local prompt = getPrompt()
			if prompt ~= nil then
				local label = prompt.stubActions[actionIndex]
				if label ~= nil then
					props.onStationAction(prompt.stationId, label)
				end
			end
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
			Color = Theme.Colors.Border,
			Thickness = 1,
		}),
	})
end

local function LobbyStationPanel(props: LobbyStationPanelProps): Frame
	local function getPrompt(): StationPromptSpec?
		local stationId = props.interactionState().activeStationId
		if stationId == nil then
			return nil
		end
		return LobbyInteractionCatalog.getStationPrompt(stationId)
	end

	local function getAccentColor(): Color3
		local prompt = getPrompt()
		if prompt == nil then
			return Theme.Colors.Accent
		end
		return hexToColor3(prompt.accentHex)
	end

	return create("Frame")({
		Name = "LobbyStationPanel",
		LayoutOrder = 1,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Visible = function()
			return getPrompt() ~= nil
		end,
		Active = true,
		BackgroundColor3 = Theme.Colors.Surface,
		BackgroundTransparency = 0.06,
		BorderSizePixel = 0,

		create("UISizeConstraint")({
			MaxSize = Vector2.new(620, 260),
		}),

		create("UICorner")({
			CornerRadius = Theme.Radii.Medium,
		}),

		create("UIStroke")({
			Color = getAccentColor,
			Thickness = 1.5,
		}),

		create("UIPadding")({
			PaddingLeft = UDim.new(0, Theme.Spacing.Md),
			PaddingRight = UDim.new(0, Theme.Spacing.Md),
			PaddingTop = UDim.new(0, Theme.Spacing.Sm),
			PaddingBottom = UDim.new(0, Theme.Spacing.Sm),
		}),

		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Vertical,
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			VerticalAlignment = Enum.VerticalAlignment.Top,
			Padding = UDim.new(0, Theme.Spacing.Sm),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),

		create("Frame")({
			Name = "HeaderRow",
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, Theme.Touch.MinTargetPx),
			BackgroundTransparency = 1,

			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Left,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, Theme.Spacing.Sm),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			create("Frame")({
				Name = "TitleGroup",
				LayoutOrder = 1,
				Size = UDim2.new(1, -56, 1, 0),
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
					Name = "TitleLabel",
					LayoutOrder = 1,
					Size = UDim2.new(1, 0, 0, 22),
					BackgroundTransparency = 1,
					Font = Theme.Typography.HeadingFont,
					TextSize = Theme.Typography.TitleSize,
					TextColor3 = getAccentColor,
					TextXAlignment = Enum.TextXAlignment.Left,
					Text = function()
						local prompt = getPrompt()
						return if prompt ~= nil then prompt.panelTitle else ""
					end,
				}),

				create("TextLabel")({
					Name = "SubtitleLabel",
					LayoutOrder = 2,
					Size = UDim2.new(1, 0, 0, 18),
					BackgroundTransparency = 1,
					Font = Theme.Typography.BodyFont,
					TextSize = Theme.Typography.CaptionSize,
					TextColor3 = Theme.Colors.TextSecondary,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Text = function()
						local prompt = getPrompt()
						return if prompt ~= nil then prompt.panelSubtitle else ""
					end,
				}),
			}),

			create("TextButton")({
				Name = "CloseButton",
				LayoutOrder = 2,
				Size = UDim2.fromOffset(Theme.Touch.MinTargetPx, Theme.Touch.MinTargetPx),
				BackgroundColor3 = Theme.Colors.Background,
				BorderSizePixel = 0,
				Active = true,
				AutoButtonColor = true,
				Font = Theme.Typography.HeadingFont,
				TextSize = Theme.Typography.BodySize,
				TextColor3 = Theme.Colors.TextPrimary,
				Text = "X",
				Activated = props.onCloseStation,

				create("UICorner")({
					CornerRadius = Theme.Radii.Small,
				}),

				create("UIStroke")({
					Color = Theme.Colors.Border,
					Thickness = 1,
				}),
			}),
		}),

		create("Frame")({
			Name = "ActionsRow",
			LayoutOrder = 2,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,

			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Horizontal,
				Wraps = true,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, Theme.Spacing.Sm),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			makeActionButton(1, getPrompt, props),
			makeActionButton(2, getPrompt, props),
			makeActionButton(3, getPrompt, props),
		}),

		create("TextLabel")({
			Name = "StubStatusLabel",
			LayoutOrder = 3,
			Size = UDim2.new(1, 0, 0, 18),
			Visible = function()
				local msg = props.interactionState().lastStubMessage
				return msg ~= nil and #msg > 0
			end,
			BackgroundTransparency = 1,
			Font = Theme.Typography.MonoFont,
			TextSize = Theme.Typography.CaptionSize,
			TextColor3 = Theme.Colors.Success,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = function()
				return props.interactionState().lastStubMessage or ""
			end,
		}),
	})
end

return LobbyStationPanel
