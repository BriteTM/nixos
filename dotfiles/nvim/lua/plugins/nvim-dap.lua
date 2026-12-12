return {
	"mfussenegger/nvim-dap",
	dependencies = {
		"rcarriga/nvim-dap-ui",
		"nvim-neotest/nvim-nio",
	},
	config = function()
		local dap = require("dap")
		local dapui = require("dapui")

		dapui.setup({
			layouts = {
				{
					elements = {
						{ id = "scopes",      size = 0.55 },
						{ id = "watches",     size = 0.25 },
						{ id = "breakpoints", size = 0.20 },
					},
					size = 34, -- compact sidebar for 128-col width
					position = "left",
				},
				{
					elements = {
						{ id = "repl", size = 1.0 }, -- full bottom tray for probe-rs RTT logs
					},
					size = 8,
					position = "bottom",
				},
			},
			floating = {
				border = "rounded",
			},
		})

		vim.keymap.set("n", "<leader>du", dapui.toggle, { desc = "Debug: Toggle UI" })

		dap.listeners.after.event_initialized["dapui_config"] = function()
			dapui.open()
		end
		dap.listeners.before.event_terminated["dapui_config"] = function()
			dapui.close()
		end
		dap.listeners.before.event_exited["dapui_config"] = function()
			dapui.close()
		end
		dap.listeners.before.disconnect["dapui_config"] = function()
			dapui.close()
		end

		local probe_rs_cmd = vim.fn.exepath("probe-rs")
		if probe_rs_cmd == "" then
			probe_rs_cmd = vim.fn.expand("~/.cargo/bin/probe-rs")
		end

		dap.adapters["probe-rs-debug"] = {
			type = "server",
			port = "${port}",
			executable = {
				command = probe_rs_cmd,
				args = { "dap-server", "--port", "${port}" },
			},
		}

		dap.listeners.before["event_probe-rs-rtt-channel-config"]["plugins.nvim-dap-probe-rs"] = function(
			session, body)
			session:request("rttWindowOpened", { body.channelNumber, true })
		end

		dap.listeners.before["event_probe-rs-rtt-data"]["plugins.nvim-dap-probe-rs"] = function(_, body)
			require("dap.repl").append(body.data)
		end

		-- Overwrite all rust configurations so rustaceanvim doesn't inject a cargo build launcher
		dap.configurations.rust = {
			{
				name = "Flash & Debug Physical ESP32-C3 (No Build)",
				type = "probe-rs-debug",
				request = "launch",
				cwd = "${workspaceFolder}",
				chip = "esp32c3",
				flashingConfig = {
					flashingEnabled = true,
					haltAfterReset = false,
				},
				coreConfigs = {
					{
						coreIndex = 0,
						programBinary = function()
							local root = vim.fs.root(0, "Cargo.toml") or vim.fn.getcwd()
							local meta_raw = vim.fn.system({
								"cargo", "metadata", "--no-deps", "--format-version", "1",
								"--manifest-path", root .. "/Cargo.toml",
							})
							if vim.v.shell_error ~= 0 then
								vim.notify("Failed to read Cargo.toml metadata:\n" .. meta_raw, vim.log.levels.ERROR)
								return dap.ABORT
							end

							local decoded = vim.json.decode(meta_raw)
							local pkg = decoded.packages[1]
							local bin_name = pkg.name
							for _, t in ipairs(pkg.targets) do
								if vim.tbl_contains(t.kind, "bin") then
									bin_name = t.name
									break
								end
							end

							local bin_path = root .. "/target/riscv32imc-unknown-none-elf/debug/" .. bin_name
							if vim.fn.filereadable(bin_path) == 0 then
								vim.notify("Binary not found at " .. bin_path .. "\nBuild in terminal first.",
									vim.log.levels.WARN)
								return dap.ABORT
							end

							return bin_path
						end,
					},
				},
			},
		}
	end,
}
