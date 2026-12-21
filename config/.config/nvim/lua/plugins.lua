-- Plugin management with lazy.nvim. Versions are pinned in lazy-lock.json.

local lazypath = vim.fn.stdpath('data') .. '/lazy/lazy.nvim'
if not vim.uv.fs_stat(lazypath) then
	local out = vim.fn.system({
		'git', 'clone', '--filter=blob:none', '--branch=stable',
		'https://github.com/folke/lazy.nvim.git', lazypath,
	})
	if vim.v.shell_error ~= 0 then
		error('Failed to clone lazy.nvim:\n' .. out)
	end
end
vim.opt.rtp:prepend(lazypath)

require('lazy').setup({
	-- Git integration
	'tpope/vim-fugitive',
	'lewis6991/gitsigns.nvim',

	-- UI
	'navarasu/onedark.nvim',
	'nvim-lualine/lualine.nvim',
	{ 'akinsho/bufferline.nvim', version = '*', dependencies = { 'nvim-tree/nvim-web-devicons' } },
	{ 'nvim-tree/nvim-tree.lua', dependencies = { 'nvim-tree/nvim-web-devicons' }, opts = {} },

	-- Fuzzy finder
	{ 'nvim-telescope/telescope.nvim', dependencies = { 'nvim-lua/plenary.nvim' } },
	{ 'nvim-telescope/telescope-fzf-native.nvim', build = 'make' },

	-- Editing
	'Raimondi/delimitMate',
	'lukas-reineke/indent-blankline.nvim',

	-- Syntax & Language support
	'hashivim/vim-terraform',
	'Joorem/vim-haproxy',
	'pearofducks/ansible-vim',
	'towolf/vim-helm',

	-- Completion
	'hrsh7th/nvim-cmp',
	'hrsh7th/cmp-nvim-lsp',
	'hrsh7th/cmp-buffer',
	'saadparwaiz1/cmp_luasnip',
	'L3MON4D3/LuaSnip',

	-- Utilities
	'dstein64/vim-startuptime',
}, {
	ui = { border = 'rounded' },
	change_detection = { notify = false },
	-- No plugin needs luarocks: without this, lazy tries to build its own Lua
	rocks = { enabled = false },
})
