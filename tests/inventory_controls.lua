local checks = 0
local function check(value, message) assert(value, message); checks = checks + 1 end
local function click(button) button:GetHandler("OnClicked")(button) end
local function control() return WINDOW_MANAGER:CreateControl(nil, GuiRoot) end

local wheel, nativeList, nativeHidden = control(), control(), control()
nativeHidden:SetHidden(true)
local native = control()
local children = { wheel, nativeList, nativeHidden }
function native:GetNumChildren() return #children end
function native:GetChild(index) return children[index] end
local quickslotOpen = false
KEYBOARD_QUICKSLOT_CIRCLE_FRAGMENT = { IsShowing = function() return quickslotOpen end }
INVENTORY_FRAGMENT = { IsShowing = function() return not quickslotOpen end }
INVENTORY_MENU_BAR = { ToggleQuickslotsTab = function() quickslotOpen = not quickslotOpen end }
QUICKSLOT_KEYBOARD = { control = native, wheelControl = wheel }
ITEMFILTERTYPE_QUICKSLOT = 900
IsItemPlayerLocked = function(bag, slot) return bags[bag][slot].playerLocked == true end
local upgrade, bagLimit, bankAvailable = 0, 4, true
local dialog, price, bankClicks
GetCurrentBackpackUpgrade = function() return upgrade end
GetMaxBackpackUpgrade = function() return bagLimit end
GetNextBackpackUpgradePrice = function() return 100 end
GetNextBankUpgradePrice = function() return 200 end
IsBankUpgradeAvailable = function() return bankAvailable end
DisplayBankUpgrade = function() bankClicks = (bankClicks or 0) + 1 end
ZO_Dialogs_ShowDialog = function(name, data) dialog, price = name, data.cost end
mockCharacterGold = 1000
bags = { [BAG_BACKPACK] = {
    [0] = { id = 701, name = "Alpha potion", qty = 3, quality = 2, filter = ITEMFILTERTYPE_QUICKSLOT, playerLocked = true },
    [1] = { id = 702, name = "Beta sword", qty = 1, quality = 2, filter = ITEMFILTERTYPE_WEAPONS },
}, [BAG_BANK] = {}, [BAG_SUBSCRIBER_BANK] = {}, [BAG_WORN] = {} }
G.sceneName, G.selectedCharacter = "inventory", GridBagsSnapshots.characterId
G.saved.enabled, G.saved.externalFilters = true, false
G.saved.sort, G.backpack.filter, G.backpack.query = "slot", nil, ""
G.nativeFiltersMode, G.planMode, bankOpen = false, true, false
G:Refresh()
check(not G.quickslotButton:IsHidden() and not G.backpack.upgrade:IsHidden(), "live backpack offers Quickslots and capacity")
check(not G.backpack.cells[1].padlock:IsHidden() and G.backpack.cells[2].padlock:IsHidden(),
    "the padlock appears only on the locked item")
click(G.backpack.upgrade)
check(dialog == "BUY_BAG_SPACE_FROM_INVENTORY" and price == 100, "capacity opens the native confirmation at the live price")
dialog = nil; mockCharacterGold = 50; click(G.backpack.upgrade)
check(not dialog, "insufficient funds prevent an upgrade dialog")
mockCharacterGold = 1000; upgrade = bagLimit; click(G.backpack.upgrade)
check(not dialog, "maximum capacity prevents another upgrade")

click(G.quickslotButton); G:Refresh()
check(G.backpack.titleLabel:GetText() == "Quickslots" and G.backpack.cells[2]:IsHidden(),
    "quickslot setup includes only eligible live items")
check(nativeList:IsHidden() and not wheel:IsHidden() and G.backpack.upgrade:IsHidden(),
    "GridBags replaces the list while the native wheel stays visible")
check(G.backpack.cells[1]:GetHandler("OnDragStart") == mockNativeHandlers.OnDragStart
    and G.backpack.cells[1].planButton:IsHidden(), "wheel assignment keeps native drag and hides planning marks")
G.saved.enabled = false; G:Refresh()
check(not nativeList:IsHidden() and nativeHidden:IsHidden() and not G.returnToGrid:IsHidden(),
    "standard view restores native quickslot controls")
click(G.returnButton); click(G.quickslotButton); G:Refresh()
check(not G:IsQuickslotScene() and not G.backpack.cells[2]:IsHidden(), "returning to backpack restores its grid")
bags[BAG_BACKPACK][0].playerLocked = nil; G:Refresh()
check(G.backpack.cells[1].padlock:IsHidden(), "recycled item control clears the padlock after unlocking")

G.sceneName, bankOpen, bankingBag = "bank", true, BAG_BANK
G:Refresh(); click(G.bank.upgrade)
check(G.backpack.upgrade:IsHidden() and not G.bank.upgrade:IsHidden() and bankClicks == 1,
    "personal bank capacity opens ESO's bank upgrade flow")
bankAvailable = false; click(G.bank.upgrade)
check(bankClicks == 1, "unavailable bank upgrade cannot be invoked")

print("PASS: " .. checks .. " inventory controls, quickslots and upgrade dialog checks (Lua 5.1 mock).")
