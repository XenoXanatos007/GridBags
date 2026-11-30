local V = GridBagsVendor
local checks = 0
local function check(value, message) assert(value, message); checks = checks + 1 end
local function click(button, mouse) button:GetHandler("OnClicked")(button, mouse) end
local requests = {}
local junkCalls = 0
local bulk = { keybind = "UI_SHORTCUT_NEGATIVE", visible = function() return true end,
    callback = function() junkCalls = junkCalls + 1 end }
local mode
STORE_WINDOW = { windowMode = 1, keybindStripDescriptor = { bulk },
    modeBar = { SelectFragment = function(_, id) mode = id end },
    SetUpBuySlot = function(_, row, item) row:GetNamedChild("Button").index = item.slotIndex end }
ZO_STORE_WINDOW_MODE_NORMAL, INTERACTION_VENDOR = 1, 2
SI_STORE_MODE_BUY, SI_STORE_MODE_BUY_BACK, SI_STORE_MODE_REPAIR = 3, 4, 5
KEYBIND_STRIP = { AddKeybindButtonGroup = function() end, RemoveKeybindButtonGroup = function() end,
    UpdateKeybindButtonGroup = function() end }
ZO_StoreWindow = WINDOW_MANAGER:CreateControl(nil, GuiRoot)
ZO_StoreWindowMenu = WINDOW_MANAGER:CreateControl(nil, GuiRoot)
ZO_StoreManager_GetStoreItems = function()
    return { { name = "Vendor potion", slotIndex = 7, stackBuyPrice = 12, displayQuality = 1 } }
end
GetInteractionType = function() return INTERACTION_VENDOR end
CanStoreRepair = function() return true end
IsStoreEmpty = function() return false end
GetItemInfo = function(bag, slot)
    local item = bags[bag][slot]
    return "icon.dds", item.qty, item.price, true, false, 0, 0, 1, 1
end
SellInventoryItem = function(bag, slot, qty) requests[#requests + 1] = {bag, slot, qty} end
local function item(id, name, qty, price)
    return { id = id, name = name, qty = qty, price = price, filter = ITEMFILTERTYPE_CONSUMABLE }
end
INVENTORY_FRAGMENT, KEYBOARD_QUICKSLOT_CIRCLE_FRAGMENT = nil, nil
G:Initialize()
G.sceneName, bankOpen, gamepad = "inventory", false, false
G.saved.externalFilters, G.planMode = false, true
G.selectedCharacter = GridBagsSnapshots.characterId
bags = { [BAG_BACKPACK] = {
    [0] = item(810, "Marked ruby", 3, 9),
    [1] = item(811, "Marked amber", 2, 5),
    [2] = item(812, "Locked jewel", 1, 20),
    [3] = item(813, "Ordinary ore", 1, 4),
}, [BAG_BANK] = {}, [BAG_SUBSCRIBER_BANK] = {}, [BAG_WORN] = {} }
bags[BAG_BACKPACK][2].playerLocked = true
G.saved.sort = "slot"
G:Refresh()
click(G.backpack.cells[1].saleMark)
click(G.backpack.cells[2].saleMark)
click(G.backpack.cells[3].saleMark)
check(V:IsMarked(V:Read(0)) and V:IsMarked(V:Read(1)) and not V:IsMarked(V:Read(2)),
    "backpack marks exact unlocked stacks ahead of the visit")
check(not IsItemJunk(BAG_BACKPACK, 0) and not IsItemJunk(BAG_BACKPACK, 1), "sale marks are independent of ESO junk")

G.sceneName = nil
local scene = SCENE_MANAGER:GetScene("store")
scene.callback(nil, SCENE_SHOWN)
check(not V.window:IsHidden() and V.buy.cells[1].index == 7 and V.sell.cells[1].item.uid == "810",
    "merchant shows separate native buy and backpack sell grids")
check(V.buy.cells[1]:GetHandler("OnMouseDoubleClick") == mockNativeHandlers.OnMouseDoubleClick,
    "the buy grid keeps native purchasing")
check(V.review and V.review.qty == 3 and #requests == 0 and not bulk.visible(),
    "merchant opening shows one review without submitting a sale or offering bulk junk sales")
bulk.callback()
check(junkCalls == 0 and #requests == 0, "native bulk callback is guarded during the merchant visit")
V:Request(V.review, false)
check(#requests == 0, "a marked stack cannot be submitted without its individual confirmation")
V:ResolveReview("sell")
check(#requests == 1 and requests[1][3] == 3 and V.pending, "confirm submits exactly the shown stack")
V:Receipt("Marked ruby", 3, 27)
check(V.pending and not V.review, "receipt still needs the backpack update")
bags[BAG_BACKPACK][0] = nil
V:Observe()
check(not V:Marks()["810"] and V.review and V.review.uid == "811" and #requests == 1,
    "verified sale clears one mark and opens a fresh confirmation for the next stack")
bags[BAG_BACKPACK][1].playerLocked = true
V:ResolveReview("sell")
check(#requests == 1 and V:Marks()["811"], "a lock applied after review blocks confirmation")
V:Select(V:Read(2))
check(#requests == 1, "a normally selected locked item is also blocked")

V.sell.cells[3]:GetHandler("OnMouseDoubleClick")(V.sell.cells[3], MOUSE_BUTTON_INDEX_LEFT)
check(#requests == 2 and requests[2][2] == 3, "ordinary items sell on double-click")
timestamp = timestamp + 5
V:Observe()
check(V.stopped and not V.pending and #requests == 2, "unverified sale stops further requests")
V:Auxiliary(SI_STORE_MODE_BUY_BACK)
check(mode == SI_STORE_MODE_BUY_BACK and not V.returnWindow:IsHidden(), "buyback remains reachable")
scene.callback(nil, SCENE_HIDING)
check(V.window:IsHidden() and V.reviewBox:IsHidden() and bulk.visible(), "closing restores native controls")

bags[BAG_BACKPACK][1].playerLocked = nil
scene.callback(nil, SCENE_SHOWN)
check(V.review and V.review.uid == "811", "a blocked mark survives to a later visit")
bags[BAG_BACKPACK][1].qty = 4
V:ResolveReview("sell")
check(#requests == 2 and not V.review, "quantity changes require a new review")
V:Next()
check(V.review and V.review.qty == 4, "a fresh review shows current quantity and price")
V:ResolveReview("skip")
V:Select(V:Read(1))
check(not V.review and #requests == 2, "skip excludes a marked stack for the rest of the visit")
V:Close()

local buyback = {}
GetNumBuybackItems = function() return #buyback end
GetBuybackItemLink = function(index) return buyback[index].link end
GetBuybackItemInfo = function(index) return "", "", buyback[index].qty end
local saleItems = bags[BAG_BACKPACK]
saleItems[0] = item(900, "Junk beetle", 3, 5); saleItems[0].junk = true
saleItems[1] = item(901, "Junk gem", 2, 7); saleItems[1].junk = true
saleItems[2] = item(902, "Locked junk", 1, 20); saleItems[2].junk, saleItems[2].playerLocked = true, true
saleItems[3] = item(903, "Dual marked junk", 1, 8); saleItems[3].junk = true
V:Marks()["903"] = V:Read(3).link
requests = {}
scene.callback(nil, SCENE_SHOWN)
check(V.junkReview and #V.junkReview.items == 2 and V.junkReview.excluded == 2 and #requests == 0,
    "merchant opening previews only unlocked vanilla junk without the individual sale mark")
check(V.junkRows[1].name:GetText() == "Junk beetle" and V.junkRows[2].amount:GetText() == "x2 | 14 gold",
    "confirmation lists each junk stack, quantity and value")
saleItems[1].qty = 4
V:ConfirmJunk()
check(#requests == 0 and V.junkReview.changed and V.junkReview.items[2].qty == 4,
    "batch confirmation refreshes changed quantities without submitting any sale")
local firstLink = V:Read(0).link
buyback[1] = { link = firstLink, qty = 3 }
V:ConfirmJunk()
check(#requests == 1 and requests[1][2] == 0, "batch confirmation starts exactly one approved junk sale")
saleItems[0] = nil
V:Observe()
check(V.pending and #requests == 1, "an existing Buyback entry and disappearance alone cannot verify a sale")
buyback[2] = { link = firstLink, qty = 3 }
V:Observe()
check(V.pending and #requests == 2 and requests[2][2] == 1, "new Buyback evidence advances a confirmed batch without a receipt")
V:Receipt("Junk gem", 4, 28)
saleItems[1] = nil
V:Observe()
check(not V.junkBatch and V.review and V.review.uid == "903" and #requests == 2,
    "batch completes and the dual-marked stack still requires separate review")
check(saleItems[2] and saleItems[3], "locked and individually marked junk remains in the backpack")
V:ResolveReview("stop")
saleItems[4] = item(904, "Manual junk", 1, 2); saleItems[4].junk = true
V:Refresh()
bulk.callback()
check(V.junkReview and #V.junkReview.items == 1 and #requests == 2,
    "native Sell All Junk shortcut opens the reviewed batch")
V:CancelJunkReview()
check(not V.junkReview and #requests == 2, "cancel sells nothing")
for slot = 5, 15 do
    saleItems[slot] = item(900 + slot, "More junk " .. slot, 1, 2)
    saleItems[slot].junk = true
end
check(V:OpenJunkReview() and #V.junkReview.items == 12 and V.junkNext.enabled,
    "manual junk review supports more than a single page")
click(V.junkNext)
check(V.junkPage:GetText() == "Page 2 / 2" and V.junkRows[2].name:GetText() == "More junk 15",
    "the remaining stacks are visible on the next page")
V:ConfirmJunk()
saleItems[4] = nil
timestamp = timestamp + 5
V:Observe()
check(not V.junkBatch and V.stopped and #requests == 3,
    "missing receipt and matching Buyback evidence stops the unsold batch remainder")
V:Close()
print("PASS: " .. checks .. " vendor grid, marking, individual confirmation and receipt checks (Lua 5.1 mock).")
