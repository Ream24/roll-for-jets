--!strict
-- Hangar buttons on phones (width under 960 px): offsets from the centre of Play, in pixels.
-- Landscape puts Fast Spin and Auto Roll left of Play and Index and Inventory right of it, so
-- nothing covers the coin counter above Play. Portrait (under 510 px) stacks both pairs above Play
-- and the coin counter on top. UI/Index sits one button height + 8 above Inventory.
return {
	Width = 122,
	Height = 34,
	SideX = 141, -- Play half width 70 + gap 10 + button half width 61
	SideLowY = 20,
	SideHighY = -22, -- matches Index, which UI/Index places 34 + 8 above Inventory
	StackX = 66,
	StackLowY = -62,
	StackHighY = -104,
	StackWalletY = -144,
	-- Flight: on short screens (landscape phones) Boost sits left of the jump button, bottoms aligned.
	ShortScreen = 500,
	BoostSize = 80,
	BoostGap = 12,
}
