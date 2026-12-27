if vim.g.did_load_completion_plugin then
  return
end
vim.g.did_load_completion_plugin = true

local cmp = require('cmp')
local compare = cmp.config.compare
local lspkind = require('lspkind')
local luasnip = require('luasnip')
local types = require('cmp.types')

local kind_priority = {
  [types.lsp.CompletionItemKind.Field] = 1,
  [types.lsp.CompletionItemKind.Property] = 1,
  [types.lsp.CompletionItemKind.EnumMember] = 2,
  [types.lsp.CompletionItemKind.Method] = 3,
  [types.lsp.CompletionItemKind.Function] = 3,
  [types.lsp.CompletionItemKind.Constructor] = 3,
  [types.lsp.CompletionItemKind.Variable] = 4,
  [types.lsp.CompletionItemKind.Constant] = 4,
  [types.lsp.CompletionItemKind.Value] = 4,
  [types.lsp.CompletionItemKind.Struct] = 5,
  [types.lsp.CompletionItemKind.Class] = 5,
  [types.lsp.CompletionItemKind.Interface] = 5,
  [types.lsp.CompletionItemKind.Enum] = 5,
  [types.lsp.CompletionItemKind.TypeParameter] = 5,
  [types.lsp.CompletionItemKind.Module] = 5,
  [types.lsp.CompletionItemKind.Keyword] = 6,
  [types.lsp.CompletionItemKind.Operator] = 6,
  [types.lsp.CompletionItemKind.Event] = 6,
  [types.lsp.CompletionItemKind.Unit] = 6,
  [types.lsp.CompletionItemKind.Reference] = 6,
  [types.lsp.CompletionItemKind.Snippet] = 7,
  [types.lsp.CompletionItemKind.File] = 8,
  [types.lsp.CompletionItemKind.Folder] = 8,
  [types.lsp.CompletionItemKind.Color] = 8,
  [types.lsp.CompletionItemKind.Text] = 9,
}

local function is_plain_text(entry)
  return entry.source.name == 'buffer' or entry:get_kind() == types.lsp.CompletionItemKind.Text
end

local function deprioritize_text(entry1, entry2)
  local text1 = is_plain_text(entry1)
  local text2 = is_plain_text(entry2)
  if text1 ~= text2 then
    return not text1
  end
  return nil
end

local function compare_kind_priority(entry1, entry2)
  local kind1 = kind_priority[entry1:get_kind()] or 100
  local kind2 = kind_priority[entry2:get_kind()] or 100
  if kind1 ~= kind2 then
    return kind1 < kind2
  end
  return nil
end

vim.opt.completeopt = { 'menu', 'menuone', 'noselect' }

local function has_words_before()
  local unpack_ = unpack or table.unpack
  local line, col = unpack_(vim.api.nvim_win_get_cursor(0))
  return col ~= 0 and vim.api.nvim_buf_get_lines(0, line - 1, line, true)[1]:sub(col, col):match('%s') == nil
end

---@param source string|table
local function complete_with_source(source)
  if type(source) == 'string' then
    cmp.complete { config = { sources = { { name = source } } } }
  elseif type(source) == 'table' then
    cmp.complete { config = { sources = { source } } }
  end
end

cmp.setup {
  performance = {
    debounce = 20,
    throttle = 15,
    fetching_timeout = 200,
  },
  completion = {
    completeopt = 'menu,menuone,noinsert',
    -- autocomplete = false,
  },
  sorting = {
    priority_weight = 2,
    comparators = {
      deprioritize_text,
      compare.offset,
      compare.exact,
      compare.score,
      compare_kind_priority,
      compare.recently_used,
      compare.locality,
      compare.sort_text,
      compare.length,
      compare.order,
    },
  },
  formatting = {
    format = lspkind.cmp_format {
      mode = 'symbol_text',
      with_text = true,
      maxwidth = 50,         -- prevent the popup from showing more than provided characters (e.g 50 will not show more than 50 characters)
      ellipsis_char = '...', -- when popup menu exceed maxwidth, the truncated part would show ellipsis_char instead (must define maxwidth first)

      menu = {
        buffer = '[BUF]',
        nvim_lsp = '[LSP]',
        nvim_lsp_signature_help = '[LSP]',
        nvim_lsp_document_symbol = '[LSP]',
        nvim_lua = '[API]',
        path = '[PATH]',
        luasnip = '[SNIP]',
      },
    },
  },
  snippet = {
    expand = function(args)
      require('luasnip').lsp_expand(args.body) -- For `luasnip` users.
    end,
  },
  -- For an understanding of why these mappings were
  -- chosen, you will need to read `:help ins-completion`
  --
  -- No, but seriously. Please read `:help ins-completion`, it is really good!
  mapping = cmp.mapping.preset.insert {
    -- Abort the selection menu
    ['<C-e>'] = cmp.mapping.abort(),
    -- Select the [n]ext item
    ['<C-n>'] = cmp.mapping.select_next_item(),
    -- Select the [p]revious item
    ['<C-p>'] = cmp.mapping.select_prev_item(),

    -- Scroll the documentation window [b]ack / [f]orward
    ['<C-b>'] = cmp.mapping.scroll_docs(-4),
    ['<C-f>'] = cmp.mapping.scroll_docs(4),

    -- Accept ([y]es) the completion.
    --  This will auto-import if your LSP supports it.
    --  This will expand snippets if the LSP sent a snippet.
    ['<C-y>'] = cmp.mapping.confirm { select = true },

    -- If you prefer more traditional completion keymaps,
    -- you can uncomment the following lines
    --['<CR>'] = cmp.mapping.confirm { select = true },
    --['<Tab>'] = cmp.mapping.select_next_item(),
    --['<S-Tab>'] = cmp.mapping.select_prev_item(),

    -- Manually trigger a completion from nvim-cmp.
    --  Generally you don't need this, because nvim-cmp will display
    --  completions whenever it has completion options available.
    ['<C-Space>'] = cmp.mapping.complete {},

    -- Think of <c-l> as moving to the right of your snippet expansion.
    --  So if you have a snippet that's like:
    --  function $name($args)
    --    $body
    --  end
    --
    -- <c-l> will move you to the right of each of the expansion locations.
    -- <c-h> is similar, except moving you backwards.
    ['<C-l>'] = cmp.mapping(function()
      if luasnip.expand_or_locally_jumpable() then
        luasnip.expand_or_jump()
      end
    end, { 'i', 's' }),
    ['<C-h>'] = cmp.mapping(function()
      if luasnip.locally_jumpable(-1) then
        luasnip.jump(-1)
      end
    end, { 'i', 's' }),

    -- For more advanced Luasnip keymaps (e.g. selecting choice nodes, expansion) see:
    --    https://github.com/L3MON4D3/LuaSnip?tab=readme-ov-file#keymaps
  },
  sources = cmp.config.sources {
    -- The insertion order influences the priority of the sources
    { name = 'nvim_lsp' },
    { name = 'nvim_lsp_signature_help' },
    { name = 'path' },
    { name = 'buffer', keyword_length = 3 },
  },
  enabled = function()
    return vim.bo[0].buftype ~= 'prompt'
  end,
  experimental = {
    native_menu = false,
    ghost_text = true,
  },
}

cmp.setup.filetype('lua', {
  sources = cmp.config.sources {
    { name = 'nvim_lua' },
    { name = 'nvim_lsp' },
    { name = 'path' },
    { name = 'buffer', keyword_length = 3 },
  },
})

-- Autocomplete for command line search
-- Use buffer source for `/` and `?` (if you enabled `native_menu`, this won't work anymore).
cmp.setup.cmdline({ '/', '?' }, {
  mapping = cmp.mapping.preset.cmdline(),
  sources = {
    { name = 'nvim_lsp_document_symbol', keyword_length = 3 },
    { name = 'buffer' },
    { name = 'cmdline_history' },
  },
  view = {
    entries = { name = 'wildmenu', separator = '|' },
  },
})

-- Autocomplete for command line command history
-- Use cmdline & path source for ':' (if you enabled `native_menu`, this won't work anymore).
cmp.setup.cmdline(':', {
  mapping = cmp.mapping.preset.cmdline(),
  sources = cmp.config.sources {
    { name = 'cmdline' },
    { name = 'cmdline_history' },
    { name = 'path' },
  },
})

vim.keymap.set({ 'i', 'c', 's' }, '<C-n>', cmp.complete, { noremap = false, desc = '[cmp] complete' })
vim.keymap.set({ 'i', 'c', 's' }, '<C-f>', function()
  complete_with_source('path')
end, { noremap = false, desc = '[cmp] path' })
vim.keymap.set({ 'i', 'c', 's' }, '<C-o>', function()
  complete_with_source('nvim_lsp')
end, { noremap = false, desc = '[cmp] lsp' })
vim.keymap.set({ 'c' }, '<C-h>', function()
  complete_with_source('cmdline_history')
end, { noremap = false, desc = '[cmp] cmdline history' })
vim.keymap.set({ 'c' }, '<C-c>', function()
  complete_with_source('cmdline')
end, { noremap = false, desc = '[cmp] cmdline' })
