return {
	"folke/snacks.nvim",
	commit = "882c996cf28183f4d63640de0b4c02ec886d01f2",
	lazy = false,
	priority = 1000,
	init = function()
		-- telling snacks that Rex supports Kitty's image protocol, which Rex does not announce
		if vim.env.TERM_PROGRAM == "rex" then vim.env.SNACKS_KITTY = "1" end
	end,
	opts = {
		image = { enabled = true, doc = { enabled = true, inline = true, float = false } },
	},
}
