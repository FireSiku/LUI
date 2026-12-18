# LUI v2612 Alpha

## Changes since last update

- Unitframes: Added configurable dispel indicators to raid frames.
- Unitframes: Added 10- and 20-player raid previews.
- Unitframes: Aligned health percentages with the health bar.
- Unitframes: Updated oUF to 14.3.2.
- Core: Grid2 setup now shows five players per row and hides Blizzard raid frames.
- Chat: Fixed repeated battleground join and leave messages.

## Changes since last version

- Infotext: Added WoW version labels and available Forever rulesets to the Friends list.
- Core: Updated Retail interface versions for patch 12.1.7.
- UIElements: Kept the Retail LFG queue eye under Blizzard Edit Mode control to prevent conflicting position updates.
- Unitframes: Prevented duplicate Blizzard raid frames by using oUF's existing Blizzard-frame suppression for the LUI raid layout.
- Micromenu: Prevented bank and item-use taint when tracking Blizzard bag visibility.
- Bags: Respected Blizzard's bag-close ownership checks and restored shared sort and loot-insertion preferences when disabling LUI Bags, preserving later external changes.
- Bags: Restored Retail bank artwork and slot positions without reinitializing Blizzard item buttons, and kept bag-slot tooltips and configured item-count colors up to date.

---

# LUI v2611 Alpha

## Changes since last update

- Core: Added a first-use welcome dialog and permanent links to the LUI Guide, Discord and changelog in General > Welcome.
- Core: Added optional Bartender4 and Dominos setup under Control Panel > Addon Setup, with two bottom bars and sidebar positioning in a separate LUI profile copy, preserving the original profile and keybindings.
- Core: Added optional Grid2, VuhDo, HealBot and Danders Frames setup in a separate LUI profile or skin copy, preserving the original, spells, click bindings and aura indicators. Reapplying setup updates the same LUI copy.
- Core: Included addon setup progress in optional LUI Debug reports and clarified log-file locations for Retail and Forever.
- Core: Added selective sharing of LUI settings, with imports into the active profile and recovery of the last snippet import.
- UIElements: Added button styling for dropdowns in Friends, Who, Group Finder and the Adventure Guide.
- UIElements: Styled profession controls and Forever's profession tabs.
- UIElements: Applied the selected button style to expand and collapse controls in the LUI options tree and to option confirmation dialogs.
- Unitframes: Added frame-relative positioning for unitframes and group anchors, including Cooldown Manager anchors, previews and saved mover positions.
- Unitframes: Expanded positioning ranges for player and target cast bars.
- Unitframes: Added simultaneous cast bar previews with individual and global stop controls.
- Unitframes: Added optional out-of-combat fading for frames and portraits, with mouseover visibility, an option to show frames while a target is selected, and existing range fading.
- Unitframes: Included all raid subgroups in the compact layout and added a 40-player raid preview.
- Unitframes: Hid stale player leader and assistant indicators after the last group member leaves.
- Artwork: Validated custom panel anchors and prevented invalid or circular parent references.
- Artwork: Added Danders Frames to the raid-panel presets and optional artwork sizing that follows the attached frame.
- Artwork: Added Dominos sidebar auto-positioning and kept closed Bartender sidebars hidden after position updates.
- Artwork: Fixed the right bottom line ignoring the shared themed-line color and opacity.
- Artwork: Applied saved opacity to sidebars and the complete orb, and saved visible class colors when creating a theme.
- Micromenu: Applied saved opacity to icons, borders and toggle artwork, and refreshed matching raid-menu colors immediately.
- Colors: Refreshed enabled modules after shared palette changes without overwriting individual settings, and applied configured level-difficulty colors to Friends and Guild lists.
- Unitframes: Updated embedded oUF to 14.3.1, including Forever combo-point and global-cooldown fixes, corrected range checks and restricted-unit handling. Retained LUI's additional Forever combo-point safeguards and updated aura creation to the current oUF API.
- Bags: Prevented old item slots from reappearing after switching to smaller bags.
- Chat: Fixed errors when opening temporary whisper conversations and applied chat styling to the new window.
- Tooltip: Removed Blizzard's right-click instruction from unit tooltips after native tooltip updates.

---

# LUI v2610 Alpha

## Changes since last update

- Unitframes: Expanded positioning ranges for player and target cast bars.
- Unitframes: Added simultaneous cast bar previews with individual and global stop controls.
- UIElements: Added button styling for dropdowns in Friends, Who, Group Finder and the Adventure Guide.
- UIElements: Styled profession controls and Forever's profession tabs.
- Bags: Prevented old item slots from reappearing after switching to smaller bags.
- Chat: Fixed errors when opening temporary whisper conversations and applied chat styling to the new window.

## Changes since last version

- Core: Corrected Forever character and ruleset keys while preserving saved profile selections.
- Core: Fixed profile imports failing when saved unitframe layouts are included.
- Core: Activated the options window when opening it to avoid an extra click before scrolling.
- Infotext: Gold records now use complete Forever character names and skip realm connections on that client.
- Bags: Preserved item icon cropping after native texture updates on Forever.
- Bags: Kept native bag functions secure on Forever to prevent blocked bank initialization and free first-slot purchases.
- Merchant: Paced automatic sales and stopped queued sales when closing the merchant or receiving no inventory response.
- Unitframes: Fixed combat feedback errors when damage amounts are restricted on Retail and Warcraft Forever.
- Unitframes: Updated embedded oUF to 14.2.1, including Forever stagger compatibility and corrected leader tags.
- Tooltip: Prevented Forever surnames from being repeated as realm names in unit tooltips.

---

# LUI v2610

## Changes since last version

- Core: Added shared Retail and Warcraft Forever support, including Retail 12.1.5 compatibility and client-specific options.
- Core: Fixed options-addon loading errors, confirmation dialogs and older-profile conversion.
- Core: Isolated LUI confirmation and input dialogs from Blizzard's shared popup state while preserving button styles.
- Core: Fixed profile backups and restores losing custom or module settings. Failed backups preserve the previous backup, and imported profile names support accented characters.
- Core: Corrected color-picker input so displayed rounding no longer changes the selected color.
- Core: Added scrolling combat-text outline choices and improved custom-font handling for scrolling text and damage numbers above units.
- Core: Corrected media paths that could interrupt startup with strict LibSharedMedia validation.
- Core: Reduced repeated updates in unitframes, infotext, bags, experience bars, button styling and window layouts.
- Unitframes: Updated embedded oUF to upstream snapshot 14.2.0-9-g3692cb6, including restricted GUID handling.
- Unitframes: Updated arena preparation displays for restricted specialization data.
- Unitframes: Fixed portrait errors during combat and shapeshifting.
- Unitframes: Added shared font settings and a separate aura-count font option. Castbar outlines and raid information text positions now follow their settings.
- Unitframes: Restored healing-prediction and absorb defaults. Background opacity and brightness now apply independently to health and resource bars.
- Unitframes: Corrected class-resource handling, druid mana, resource colors and text, bar toggles and overlapping auxiliary bars.
- Unitframes: Restored Blizzard castbars during temporary action UIs and updated nameplate castbar handling.
- Unitframes: Added optional shield icons for uninterruptible casts, with adjustable size, position and left, right or both-side placement.
- Unitframes: Added a configurable pet happiness indicator for Hunters in Warcraft Forever.
- Unitframes: Improved unitframe and castbar preview cleanup and transitions into combat.
- Unitframes: Combat-feedback settings now apply immediately, with corrected resource-gain text and colors.
- Unitframes: Indicator settings refresh only the selected unit frames and their previews.
- Unitframes: Fixed aura row settings and copying or resetting aura layouts.
- Unitframes: Castbar anchors now follow their settings, and copying General settings respects size and position options.
- Unitframes: Raid name shortening now follows frame width and font changes without splitting accented characters.
- Artwork: Corrected profile switching, disabled-panel visibility and right-side background colors.
- Artwork: Fixed chat and panel toggles during rapid clicks, animation refreshes and combat. Individual buttons and the orb now keep their visibility state in sync.
- Artwork: Blizzard raid frames keep their normal visibility when attached to artwork panels. The orb and panel buttons toggle only their background.
- Micromenu: Added Raid Menu group options, difficulty settings, Edit Mode access, leave-group controls and a right-click action to clear unit markers.
- Micromenu: Character-panel clicks now use Blizzard's native button to avoid secret-value errors in its status bars.
- Infotext: Added optional Raider.IO Mythic+ scores and character details to the friends list, improved name sizing and added Enter confirmation for Battle.net broadcasts.
- Infotext: Improved tooltip anchoring and Friends/Guild window behavior during mouse transitions, row changes and scrollbar use.
- Infotext: Added an Alliance, Horde or Both filter to the Gold tooltip and a separate Warband bank balance on supported clients.
- Tooltip: Improved compatibility with Blizzard tooltip handlers and made scale changes apply immediately.
- Tooltip: Prevented LUI hover and hide callbacks from taking over active Blizzard widget tooltips.
- Bags: Added an optional keyring shortcut for Forever and retained its native bank window.
- Bags: Fixed blocked item use after visiting the bank on Retail, searches containing special characters and stray pixels around item slots.
- Experience Bars: Added rested XP shading, an optional rested percentage and the full rested reserve in the tooltip, including split and reversed bars. Grouped bar locking with the tracker controls.
- Minimap: Fixed position, scale and shape handling when disabling and re-enabling the module, kept notification icons in place after Edit Mode and tracking updates, and preserved mail notifications during setup and after hiding the UI or minimap.
- Minimap: Fixed blocked minimap pings while preserving the right-click tracking menu and mouse-wheel zoom.
- Mirror Bar: Fixed pause handling for breath, fatigue and other mirror timers.
- Chat: Fixed font-size resets, voice-control restoration, cleared chat input handling and clickable IP address links.
- UIElements: Added a setting for Forever's native swing timer.
- UIElements: Expanded button styling across additional Blizzard windows, dialogs and settings controls, including graphics-quality panels, collections, group tools and Forever windows.
- UIElements: Added optional positioning and a preview for the Dungeon Finder queue eye.
- UIElements: Improved styling and restoration of native buttons while keeping restricted controls and item-slot artwork separate.
- Addons: Corrected Darion skin texture paths for users who have Masque installed separately.

---

# LUI v2609 Alpha 11

## Changes since last version

- Micromenu: Opening talents or the spellbook no longer prevents moving or adding spells on Blizzard action bars, including after leveling up with an unspent talent point and an active reminder.
- Micromenu: Left-click opens talents and right-click opens the spellbook. Talent reminders and tutorial pointers keep working when moved to LUI's menu.
- Micromenu: The Dungeon Finder queue eye remains visible while searching, even when LUI hides Blizzard's micromenu.
- Micromenu: The Raid Menu can now be closed while the micromenu is collapsed. Rapid clicks, automatic closing and position updates no longer leave it in the wrong state.
- Micromenu: Raid Menu transitions interrupted by combat finish correctly after combat ends.
- Artwork: Fixed panels and sidebars getting stuck or switching twice during repeated clicks and combat transitions.
- UIElements: Button artwork is now included in LUI, so a separate Interface/Buttons folder is no longer needed.
- UIElements: Added independent style choices for the Escape menu and other buttons, including Blizzard Dark, LUI Classic and LUI HD.
- UIElements: Added high-resolution button artwork and a matching Blizzard Dark appearance for LUI options and confirmation dialogs. Classic and HD artwork now use consistent styling across older and newer menu buttons.
- UIElements: Newly opened windows and tabs receive their button styling immediately. Changing styles updates visible buttons without waiting for background discovery.
- UIElements: Fixed missing LUI HD button faces in Group Finder, Guilds and Communities, including disabled buttons. Bag close buttons, specialization controls and window size buttons now follow button customization.
- UIElements: Spell and macro action buttons keep their original appearance. Styling also skips protected or inaccessible addon controls.
- UIElements: Styles can be changed without reloading, and disabling button customization restores Blizzard artwork. Changes made in combat apply after combat ends.
- Core: Added optional action-bar diagnostics with /luidrag to help investigate blocked spell placement and talent reminders. Reports remain local and recording is off by default.

---

# LUI v2609 Alpha 10

## Changes since last version

- Infotext: Fixed missing text and incorrect sizing at login and after loading screens.
- Infotext: Saved fonts, colors and positions now apply correctly when displays refresh or are re-enabled.
- Infotext: A refresh error no longer hides an already working display.
- Infotext: Fixed missing Memory tooltip entries for addons with identical names and incorrect realm names in the Gold tooltip.
- Infotext: Fixed a Loot Specialization display issue and invalid entries in the settings.
- Infotext: Friends names now stay on one line, and the window allows more room for area and realm names.
- Infotext: Added Extra Window Width under Individual Settings > Friends.
- Infotext: Fixed Friends and Guild row spacing, scrolling, note placement and hidden messages.
- Infotext: Reduced repeated Friends and Guild data requests when refreshing their windows.
- Infotext: Friends mouse-control hints now close with the window.
- Micromenu: Raid Menu background, border colors and transparency now apply correctly, including colors linked to the micromenu.
- Micromenu: Added Hide Blizzard Raid Menu, enabled by default; disabling it or the LUI menu restores Blizzard's controls when out of combat.
- Minimap: Area names and coordinates now use the saved text color and transparency consistently.
- Artwork: Renamed Raid to Raid Panel to distinguish the artwork settings from the Raid Menu tools.
- Core: Added LUI DEBUG in the options and through /luidebug to record troubleshooting reports.
- Core: Debug recording is off by default and continues until stopped; starting and stopping require confirmation outside combat and reload the UI.
- Core: Debug reports include errors, versions, module states and recent activity, with the latest three sessions retained.
- Core: Install !BugGrabber to include general Lua errors; blocked actions and Lua warnings can be recorded without it.
- Core: Debug reports can be copied or shared as a saved file, with instructions in the window; nothing is uploaded automatically.
- Core: The optional LUIDiagnostics addon is included alongside LUI and LUIOptions, with updated installation and troubleshooting instructions.

Thanks to Ullwarth for the infotext sizing report and suggested retry approach, and to the community for testing and feedback.

---

# LUI v2609

## Changes since last version

- Core: Updated LUI for Retail Patch 12.1 and the embedded oUF framework to 14.0.3.
- Core: Updated Blizzard API compatibility and protected class and resource color handling.
- Core: Fixed profile switching, conversion, import/export and per-profile backups.
- Core: Restored shared color menus with separate opacity controls and fixed module colors resetting after reloads.
- Core: Restored options pages, hid unavailable modules and fixed options layout and Blizzard frame scaling issues.
- Core: Removed obsolete Cooldown, Fader, installer, updater and addon-integration code.
- Unitframes: Added optional raid-group text to the player frame, with font, color and position settings.
- Unitframes: Added configurable raid-group labels that follow the raid layout and hide for empty groups.
- Unitframes: Added group labels to player and raid previews, with settings in both Compact and Categorized options.
- Unitframes: Added configurable absorb text with short or full values and an option to hide zero values.
- Unitframes: Absorb bars now remain visible at full health, with an indicator for shields exceeding maximum health.
- Unitframes: Fixed frame layers so world nameplates cannot appear between backgrounds, bars and indicators.
- Unitframes: Updated health, power, cast bars, prediction, resources, range and indicators for the current API.
- Unitframes: Updated auras to Blizzard's AuraContainer system and fixed icons, filters, timers, cooldowns and borders.
- Unitframes: Restored name-length, raid-status and palette options, and skipped combat-feedback updates when disabled.
- Unitframes: Protected frame changes now wait until combat ends.
- Chat: Fixed short channel names, fading, links, copy-chat and scroll reminder buttons.
- Chat: Restored edit-box positioning, history, channel colors, textures and borders, and clarified related settings.
- Tooltip: Fixed blacked-out backgrounds, tiled seams and overlapping borders.
- Tooltip: Added border texture selection while keeping the Blizzard border as the default.
- Tooltip: Reorganized appearance settings and separated health-bar, health-text and border color controls.
- Tooltip: Corrected own-guild and other-guild colors and removed Blizzard's frame-settings hint from LUI unit tooltips.
- Tooltip: Fixed forbidden-object errors from backdrop and anchoring changes on embedded Blizzard tooltips.
- Infotext: Updated Friends, Guild and other displays for the current APIs.
- Infotext: Clock instance labels no longer shift the time display; full instance details remain available in the tooltip.
- Infotext: Fixed Clock errors caused by unavailable fonts or missing difficulty names.
- Infotext: Armor now refreshes after portals and zone changes, showing -- when durability is unavailable.
- Infotext: Errors in one display no longer interrupt other displays, and incomplete displays can retry initialization.
- Infotext: Added background and border settings for Friends and Guild windows and removed tiled background seams.
- Infotext: Spread Memory updates across frames to prevent timeouts with many addons loaded.
- Infotext: Improved alignment with larger fonts and added global X/Y offsets and all standard screen anchors.
- Artwork: Fixed artwork, top-bar, micromenu and minimap backgrounds appearing behind world nameplates.
- Artwork: Restored custom panels, texture paths and per-panel themes, including top action-bar artwork settings.
- Artwork: Fixed sidebar presets and visibility for Blizzard bars, Bartender4 and Dominos, including Bartender4 positioning.
- Artwork: Added presets for both Blizzard Damage Meter windows.
- Micromenu: Added a separate Raid Menu background color.
- Addons: Fixed tooltip backgrounds for SavedInstances and other LibQTip addons.
- Bags: Added separate texture, thickness and color settings for bag and item borders, including bag slots and utility buttons.
- Bags: Separated background artwork, opacity and item backplates so colors no longer overwrite the selected artwork.
- Bags: Corrected border thickness and sizing for supported Blizzard, Stripped and Details textures.
- Bags: Fixed quality colors for common and poor items and equipped bags, and removed borders from empty slots and duplicate native borders.
- Bags: Added Fill Bags from Bottom, with sorting and slot layout following the selected direction.
- Bags: Newly looted items use the free area without moving existing items, while retaining normal stacking and bag restrictions.
- Bags: Fixed profile updates, toolbar styling, character-bag handling and missing separators in the gold display.
- Bank: Added optional LUI styling for character and Warband banks; Use LUI Bank is disabled by default.
- Bank: Bank styling uses bag textures and quality colors while retaining Blizzard's tabs, item actions and controls.
- Bank: Added row size, slot spacing, scale and optional extra spacing after every two columns.
- Bank: Added an independent Fill Bank from Bottom option.
- Bank: Adjusted the window to fit deposit controls and simplified Warband titles and tab styling.
- Experience Bars: Added optional automatic reputation tracking after positive reputation gains.
- Experience Bars: Fixed profile changes, missing-width errors and tracker refreshes.
- Experience Bars: Added configurable labels, reputation faction names and optional hover tooltips.
- Experience Bars: Added a lock option and drag area for positioning bars.
- Experience Bars: Added an option to give the secondary bar its own position and width.
- Experience Bars: Updated Azerite and House Favor tracking and handling of unavailable tracker data.
- Merchant: Updated coin display formatting for the current currency API.
- UIElements: Updated Experience Bars, Mirror Bar, Minimap, Micromenu, Merchant and UI Elements for Retail 12.1.

Thanks to Teks, BaeBlade, Jay, Nikko, Dvuk13 and the LUI community for testing and feedback.

---

# LUI v2608

## Changes since last version

- Core: Updated LUI for Retail Patch 12.1 and the embedded oUF framework to 14.0.1.
- Core: Updated version checks and compatibility with Blizzard's protected values and current APIs.
- Core: Added profile import/export, including module settings, custom artwork themes and unit-frame layouts.
- Core: Profile imports validate the data, preserve conflicting custom resources and require confirmation before replacing a profile.
- Core: Profile imports are blocked in combat; account-wide records such as gold totals are not transferred.
- Core: Fixed the Control Panel failing to open and corrected module states and options availability.
- Core: Updated release titles and framework documentation, and removed obsolete media files.
- Unitframes: Added movable previews for individual frames and groups, including a 25-player raid layout and supported pet and target frames.
- Unitframes: Previews use the selected layout, save positions through the frame mover and hide during combat or profile changes.
- Unitframes: Added separate Icons Per Row settings for buffs and debuffs; existing profiles keep their single-row layout until changed.
- Unitframes: Updated health and power text, prediction and absorbs for protected combat values.
- Unitframes: Fixed prediction and absorb settings applying immediately and corrected copied frame settings.
- Unitframes: Disabled power bars now stay hidden while configured power text continues updating.
- Unitframes: Replaced legacy aura handling with Blizzard's AuraContainer system and restored buff and debuff controls.
- Unitframes: Restored aura counts, timers, cooldown spirals, reverse mode and icon styling.
- Unitframes: Fixed duplicate or expired aura icons and party frames showing the target's debuffs.
- Unitframes: Updated cast bars, cast text, borders, colors and shielded-cast settings for oUF 14.
- Unitframes: Prevented duplicate cast bars when another frame represents the player.
- Unitframes: Updated totems, class resources, rune colors, indicators and range fading.
- Unitframes: Replaced legacy bar smoothing with oUF 14 interpolation.
- Unitframes: Restored settings updates across frame pages and corrected pet and target frame names, counts and option routing.
- Unitframes: Fixed V2 texture and cast-bar settings references.
- Unitframes: Restored non-player tooltips and Blizzard target pinging with protected unit information.
- Unitframes: Fixed missing frames for some classes and specializations, including Frost Mages and Death Knights.
- Unitframes: Protected size and layout changes now wait until combat ends.
- Micromenu: Added a Housing button with a visibility option and updated existing buttons for current Blizzard windows.
- Infotext: Fixed guild-member class colors for localized class names.
- Core: Corrected Clock, Artwork, Toggle and V2Textures refresh behavior.
- Addons: Deferred protected Bartender installer and sidebar changes until out of combat.
- Addons: Removed TutorialHelper hooks that could taint Blizzard action buttons.
- Addons: Fixed Lua compatibility issues in the Plexus integration and color-picker declarations.
