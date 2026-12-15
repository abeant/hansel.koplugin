--[[--
A home sync that reaches Grimmory must start the manifest walk. Pages past the
first are served from the local catalog, so without the walk they only hold the
books this device has already seen.
]]

package.path = "./?.lua;./tests/?.lua;" .. package.path

local Stub = require("kostub")
local env = Stub.install()
local UIManager = env.UIManager

local BOOKS = {}
for i = 1, 4 do BOOKS[i] = { id = tostring(i), title = "Book " .. i } end

local source = "network"
local function page(_, p, size)
    return { books = BOOKS, total = 101, page = p, size = size, source = source }
end
package.loaded["lib.library"] = {
    page = page,
    fetch_page = page,
    fetch_feed = page,
    query = function(_, p, size) return page("all", p, size) end,
    book = function(id) return BOOKS[tonumber(id)] end,
}
package.loaded["lib.covers"] = {
    cached = function() return nil end,
    fetch_visible = function() end,
    cancel = function() end,
    prefetch_next = function() end,
    usage_bytes = function() return 0 end,
}
package.loaded["lib.catalog"] = {
    get_book = function(id) return BOOKS[tonumber(id)] end,
    all_books = function() return BOOKS end,
    book_count = function() return #BOOKS end,
    flush = function() end,
}

package.loaded["lib.session"] = {
    network_available = function() return true end,
    peek_token = function() return "jwt" end,
    status = function() return { kind = "connected" } end,
}

local ensured = 0
package.loaded["lib.manifest"] = {
    ensure = function() ensured = ensured + 1 end,
    cancel = function() end,
    busy = function() return false end,
}

local Settings = require("lib.settings")
Settings.load()
Settings.set("server_url", "http://grimmory.local:6060")
Settings.set("t1_username", "device")
env.NetworkMgr.online = true

local checks = 0
local function eq(actual, expected, message)
    checks = checks + 1
    assert(actual == expected, ("FAIL %s: %s ~= %s"):format(message,
        tostring(actual), tostring(expected)))
end

local Home = require("ui.home")
local home = Home:new{ plugin = { open_book = function() end } }
UIManager:drain()

ensured = 0
source = "network"
home._syncing = false
home:_sync_grimmory()
UIManager:drain()
eq(ensured, 1, "network sync starts the manifest walk")

ensured = 0
source = "cache"
home._syncing = false
home:_sync_grimmory()
UIManager:drain()
eq(ensured, 0, "sync served from cache does not start the walk")

print("home sync: " .. checks .. " ok")
