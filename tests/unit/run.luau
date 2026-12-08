--!strict

local process = require("@lune/process")
local frktest = require("../vendor/frktest/frktest")
local consoleReporter = require("../vendor/frktest/reporters/console_reporter")

consoleReporter.init()

require("./perf_core.spec")
require("./world_audit.spec")
require("./match_logic.spec")
require("./combat_logic.spec")
require("./match_rewards.spec")
require("./player_settings.spec")
require("./player_profile.spec")

local ok = frktest.run()
if not ok then
	process.exit(1)
end
