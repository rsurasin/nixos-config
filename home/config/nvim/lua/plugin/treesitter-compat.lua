-- WORKAROUND: nvim-treesitter's `master` branch is frozen and doesn't support Neovim 0.12+
-- Neovim 0.12 removed the `all = false` option, so queries always give a *list* of nodes per
-- capture. `master` still expects a single node, which fails with:
--   "attempt to call method 'range' (a nil value)"
-- (e.g. Markdown code fences, HTML <script type="...">, folds)
-- This restores `all = false`, only for callers that explicitly ask for it.
-- NOTE: Must run before nvim-treesitter loads (see `init` in plugins.lua)
-- TODO: Remove after migrating to nvim-treesitter's `main` branch
if vim.fn.has('nvim-0.12') == 0 then return end

local query = require('vim.treesitter.query')

-- Keep only the last node of each capture, same as `all = false` did
local function last_nodes(match)
  local nodes = {}
  for id, captured in pairs(match) do
    nodes[id] = captured[#captured]
  end
  return nodes
end

for _, name in ipairs({ 'add_predicate', 'add_directive' }) do
  local add = query[name]
  query[name] = function(pred_name, handler, opts)
    if type(opts) == 'table' and opts.all == false then
      local original = handler
      handler = function(match, ...) return original(last_nodes(match), ...) end
    end
    return add(pred_name, handler, opts)
  end
end

-- The Query class isn't exported, so get it from a parsed query (the Lua parser ships with Neovim)
local Query = getmetatable(query.parse('lua', '(chunk) @chunk')).__index
local iter_matches = Query.iter_matches
function Query:iter_matches(node, source, start, stop, opts)
  local iter = iter_matches(self, node, source, start, stop, opts)
  if not (opts and opts.all == false) then return iter end
  return function()
    local pattern, match, metadata, tree = iter()
    if pattern == nil then return end
    return pattern, last_nodes(match), metadata, tree
  end
end
