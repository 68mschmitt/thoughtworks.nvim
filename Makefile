.PHONY: test lint format check

test:
	nvim --headless --noplugin -u scripts/minimal_init.lua \
		-c "PlenaryBustedDirectory tests/ { minimal_init = 'scripts/minimal_init.lua' }"

lint:
	luacheck lua/ --globals vim

format:
	stylua --check lua/ tests/

format-fix:
	stylua lua/ tests/

check: lint format test
