return {
  {
    "obsidian.nvim",
    event = "DeferredUIEnter",
    after = function()
      local config_path = vim.env.XDG_CONFIG_HOME or vim.env.HOME .. "/.config"
      local obsidian_config_file = config_path .. "/obsidian/obsidian.json"
      local obsidian_workspaces = {}
      local isInsideWorkspace = false

      if vim.uv.fs_stat(obsidian_config_file) then
        local obsidian_config = vim.json.decode(vim.fn.readblob(obsidian_config_file))
        for _, vault in pairs(obsidian_config.vaults) do
          table.insert(obsidian_workspaces, { name = vim.fs.basename(vault.path), path = vault.path })
          if vim.env.PWD:match(vault.path) then
            isInsideWorkspace = true
          end
        end
      end

      if #obsidian_workspaces == 0 then
        return
      end

      local utils = require("kadachi-nvim.utils")

      local obsidian = require("obsidian")
      local daily = require("obsidian.daily")
      local picker = require("obsidian.picker")

      obsidian.setup({
        workspaces = obsidian_workspaces,

        legacy_commands = false,

        checkbox = {
          enabled = true,
          create_new = true,
          order = { " ", "/", "x" },
        },

        completion = {
          default = true,
        },

        daily_notes = {
          folder = "Diarias",
          date_format = "YYYY/MM/YYYY-MM-DD",
        },

        file = {
          ignore_filters = {
            ".trash/*",
          },
        },

        footer = {
          enabled = false,
        },

        frontmatter = {
          enabled = false,
        },

        ui = {
          enable = false,
        },
      })

      local function open_note_in_floating_window(path)
        utils.open_file_in_floating_window(path, utils.remove_file_extension(vim.fs.basename(path)))
      end

      local function open_last_note(floating)
        if vim.g.obsidian_last_note == nil then
          return vim.print("No notes have been opened this session")
        end
        if floating then
          open_note_in_floating_window(vim.g.obsidian_last_note)
        else
          vim.cmd("edit " .. vim.g.obsidian_last_note)
        end
      end

      vim.keymap.set({ "n" }, "<leader>ow", "<cmd>Obsidian workspace<CR>")
      vim.keymap.set({ "n" }, "<leader>of", "<cmd>Obsidian quick_switch<CR>")
      vim.keymap.set({ "n" }, "<leader>og", "<cmd>Obsidian search<CR>")
      vim.keymap.set({ "n" }, "<leader>od", "<cmd>Obsidian today<CR>")
      vim.keymap.set({ "n" }, "<leader>ol", open_last_note)
      -- Open in floating window
      vim.keymap.set({ "n" }, "<leader>wof", function()
        picker.find_notes({
          prompt_title = "Quick Switch",
          callback = function(paths)
            open_note_in_floating_window(paths[1])
          end,
        })
      end)
      vim.keymap.set({ "n" }, "<leader>wog", function()
        picker.grep_notes({
          callback = function(files)
            open_note_in_floating_window(files[1].filename)
          end,
        })
      end)
      vim.keymap.set({ "n" }, "<leader>wod", function()
        local note = daily.today()
        if not note:exists() then
          note:write()
        end
        open_note_in_floating_window(note.path.filename)
      end)
      vim.keymap.set({ "n" }, "<leader>wol", function()
        open_last_note(true)
      end)

      vim.api.nvim_create_autocmd("User", {
        pattern = "ObsidianNoteEnter",
        callback = function()
          vim.g.obsidian_last_note = vim.api.nvim_buf_get_name(0)
          vim.keymap.set({ "n", "v", "i" }, "<C-l>", "<cmd>Obsidian toggle_checkbox<cr>", {
            buffer = true,
            desc = "Toggle checkbox",
          })
        end,
      })

      vim.api.nvim_create_autocmd("User", {
        pattern = "ObsidianNoteLeave",
        callback = function()
          vim.api.nvim_command("write")
        end,
      })

      -- Set the default workspace if not inside one
      if not isInsideWorkspace then
        if vim.env.PWD:match(vim.env.HOME .. "/Trabajo") or utils.get_system_name() == "mizuki" then
          obsidian.Workspace.set("Trabajo")
        ---@diagnostic disable-next-line: undefined-global
        elseif Obsidian.workspace.name ~= "Personal" then
          obsidian.Workspace.set("Personal")
        end
      end
    end,
  },
}
