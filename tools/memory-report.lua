#!/usr/bin/env lua

-- NES memory usage report
--
-- Analyzes memory allocation using the linker configuration
-- and map file. Reports used and available memory, and utilization
-- percentage for each memory region.

-- Path to the linker configuration file.
-- Assumes nes.cfg is located in the project root by default.
NES_CONFIG = "nes.cfg"
DEFAULT_MAP_FILE = "build/main.nes.map"

local script_path = arg[0]
local nesfile_path = arg[1] or DEFAULT_MAP_FILE
local script_dir = script_path:match("(.*[/\\])") or "./"
package.path = script_dir .. "?.lua;" .. package.path

local ansi = require("ansicolors")

local reserved_segments = {
	OAM_RAM = true,
	STACK = true,
	HDR = true,
	CHR = true,
	VRAM = true,
	PALETTE = true,
}

-- Error reporter helper
local function report_error(err)
	return string.format("error: %s", err)
end

-- Parse MEMORY section of nes.cfg
local function parse_memory_config()
	local mem_data = {}

	local pattern = '([%w_]+):%s*start=%$(%x+),%s*size=%$(%x+),%s*type=(%w+),%s*file=([^,;]+)'

	for line in io.lines(NES_CONFIG) do
		local name, start, size, mem_type, file = line:match(pattern)

		if name ~= nil then
			table.insert(mem_data, {
				name = name,
				start = tonumber(start, 16),
				size = tonumber(size, 16),
				mem_type = mem_type,
				file = file,
			})
		end
	end

	return mem_data
end

-- Parse SEGMENTS section of nes.cfg
local function parse_segment_config()
	local segment_data = {}
	local in_segments = false

	local pattern = '^%s*([%w_]+):%s*load=([%w_]+)'

	for line in io.lines(NES_CONFIG) do
		if not in_segments then
			if line:match('^%s*SEGMENTS%s*{') then
				in_segments = true
			end
		else
			if line:match('^%s*}%s*$') then
				break
			end

			local name, load = line:match(pattern)

			if name ~= nil then
				table.insert(segment_data, {
					name = name,
					load = load,
				})
			end
		end
	end

	return segment_data
end

-- Parse segment list from linker map file
local function parse_map_segment_file()
	local segment_usage = {}
	local pattern = '^([%w_]+)%s+(%x+)%s+(%x+)%s+(%x+)%s+(%x+)%s*$'

	local found_segment_list = false
	local found_segment_data = false

	for line in io.lines(nesfile_path) do
		if not found_segment_list then
			if line:match('^Segment list:') then
				found_segment_list = true
			end
		else
			local name, start, finish, size, align = line:match(pattern)

			if name then
				found_segment_data = true

				table.insert(segment_usage, {
					name = name,
					start = tonumber(start, 16),
					finish = tonumber(finish, 16),
					size = tonumber(size, 16),
					align = tonumber(align, 16),
				})
			elseif found_segment_data and line:match('^%s*$') then
				break
			end
		end
	end

	return segment_usage
end

-- Match linker segments with MEMORY regions and calculate usage
local function build_memory_report(mem_data, segment_data, usage_data)
	local usage_by_segment = {}
	local used_by_memory = {}
	local report = {}

	for _, segment in ipairs(usage_data) do
		usage_by_segment[segment.name] = segment.size
	end

	for _, segment in ipairs(segment_data) do
		local size = usage_by_segment[segment.name] or 0
		local load = segment.load

		used_by_memory[load] = (used_by_memory[load] or 0) + size
	end

	for _, memory in ipairs(mem_data) do
		local used = used_by_memory[memory.name] or 0

		table.insert(report, {
			name = memory.name,
			total = memory.size,
			used = used,
			available = memory.size - used,
			usage = (used / memory.size) * 100,
		})
	end

	return report
end

-- Usage helper, prints how to use the script
local function help()
	print(string.format("Usage: lua %s <filename.map>", script_path))
end

local function format_available(memory, unknown)
	local available = string.format("%5d bytes", memory.available)
	if unknown then
		return string.format("%5s bytes", "?")
	end

	if reserved_segments[memory.name] then
		return ansi("%{cyan}" .. available)
	end

	local color
	if memory.usage < 60 then
		color = "green"
	elseif memory.usage >= 90 then
		color = "red"
	else
		color = "yellow"
	end

	return ansi("%{" .. color .. "}" .. available)
end

local function main()
	local errors = {}
	local mem_data
	local segment_data
	local usage_data

	if not nesfile_path then
		print(report_error("map filename is required"))
		help()
		os.exit(1)
	end

	mem_data = parse_memory_config()
	if #mem_data == 0 then
		table.insert(
			errors,
			report_error("cannot get memory data from " .. NES_CONFIG)
		)
	end

	segment_data = parse_segment_config()
	if #segment_data == 0 then
		table.insert(
			errors,
			report_error("cannot get segment data from " .. NES_CONFIG)
		)
	end

	usage_data = parse_map_segment_file()
	if #usage_data == 0 then
		table.insert(
			errors,
			report_error("cannot read map file")
		)
	end

	if #errors ~= 0 then
		print(table.concat(errors, "\n"))
		help()
		os.exit(1)
	end

	local report = build_memory_report(
		mem_data,
		segment_data,
		usage_data
	)

	table.insert(report, 2, {
		name = "STACK",
		used = 0x100,
		total = 0x100,
		available = 0,
		usage = 100,
		reserved = true,
	})

	for _, memory in ipairs(report) do
		local label = reserved_segments[memory.name] and "Reserved" or "Used"
		local name = string.format("%-10s", memory.name)
		local usage = string.format("%5d / %5d bytes", memory.used, memory.total)
		local percentage = string.format("%5.1f%%", memory.usage)

		print(string.format(
			"%s %-8s %s (%s) Available: %s",
			name,
			label,
			usage,
			percentage,
			format_available(memory)
		))
	end

	local hardware_memory = {
		{
			name = "VRAM",
			size = 0x800,
			available = 0,
			usage = 0x20,
			unknown = true,
			reserved = true,
		},
		{
			name = "PALETTE",
			size = 0x20,
			available = 0,
			usage = 100,
			reserved = true,
		},
	}

	for _, memory in ipairs(hardware_memory) do
		local used = memory.unknown and "?" or tostring(memory.size)
		local percentage = memory.unknown
			and string.format("%6s", "?.?%")
			or string.format("%5.1f%%", memory.usage)
		print(string.format(
			"%-10s %-8s %5s / %5d bytes (%s) Available: %s",
			memory.name,
			"Reserved",
			used,
			memory.size,
			percentage,
			format_available(memory, memory.unknown)
		))
	end
end

main()
