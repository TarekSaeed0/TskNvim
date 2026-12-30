return {
	{
		"neovim/nvim-lspconfig",
		init = function()
			vim.api.nvim_create_autocmd("LspAttach", {
				group = vim.api.nvim_create_augroup("tsknvim_enable_document_color", { clear = true }),
				callback = function(args)
					local bufnr = args.buf
					if not vim.api.nvim_buf_is_valid(bufnr) then
						return
					end

					local client = vim.lsp.get_client_by_id(args.data.client_id)
					if client and client:supports_method("textDocument/documentColor", bufnr) then
						pcall(vim.lsp.document_color.enable, true, { bufnr = bufnr }, { style = "virtual" })
					end
				end,
			})
		end,
		opts = {
			diagnostics = {
				virtual_text = false,
				virtual_lines = true,
				float = { border = "rounded" },
			},
			servers = {
				rust_analyzer = { mason = false },
			},
		},
	},
}
