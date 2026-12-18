-- Cmd+Shift+A: if the current tab has several panes, give each pane its own tab. Otherwise gather every tab's panes
-- into the current tab as a grid.

local shell = "com.superlogical.terminal.shell"

local function must(result, err)
  if err ~= nil then error(err, 0) end
  return result
end

local function tiled_layout(window)
  for _, layer in ipairs(window.layers or {}) do
    if layer.kind == "tiled" then return layer.layout end
  end
end

-- The blocks of a layout from session.view, left to right and top to bottom.
local function leaves(node, out)
  if node == nil then return out end
  if node.split ~= nil then
    leaves(node.split.before, out)
    leaves(node.split.after, out)
  else
    table.insert(out, node.block_id)
  end
  return out
end

-- Every pane but the focused one goes to a new tab of its own, placed after this tab in grid order.
local function spread(active, panes)
  local keep = active.focused_block_id or panes[1]
  local before = nil
  local view = must(rex.session.view{})
  for i, w in ipairs(view.windows) do
    if w.window_id == active.window_id then before = view.windows[i + 1] and view.windows[i + 1].window_id end
  end
  for _, b in ipairs(panes) do
    if b ~= keep then
      -- A tab can only be made with a new pane, so start a placeholder, move the pane in beside it, and close it.
      local w = must(rex.session.new_window{
        focus = false,
        layout = { block = { flavor = shell, options = { command = { "true" }, shell = "none" } } },
      })
      must(rex.session.move_block{ block_id = b, anchor_block_id = w.block_ids[1] })
      must(rex.call("block.close", { session_id = active.session_id, block_id = w.block_ids[1] }))
      if before ~= nil then must(rex.session.move_window{ window_id = w.window_id, before_window_id = before }) end
    end
  end
  must(rex.session.focus_window{ window_id = active.window_id })
  return { tabs = #panes }
end

-- Every pane in the session goes into this tab: as many columns as rows, or one more, filled column by column.
local function gather(view, active)
  local order = leaves(tiled_layout(active), {})
  for _, w in ipairs(view.windows) do
    if w.window_id ~= active.window_id then
      for _, b in ipairs(leaves(tiled_layout(w), {})) do
        must(rex.session.detach_block{ block_id = b })
        table.insert(order, b)
      end
    end
  end

  local n = #order
  local cols = math.ceil(math.sqrt(n))
  local rows = math.ceil(n / cols)
  for c = 2, cols do
    local top = order[(c - 1) * rows + 1]
    if top ~= nil then
      must(rex.session.move_block{
        block_id = top, anchor_block_id = order[(c - 2) * rows + 1],
        direction = "horizontal", side = "after", ratio = 1 / (cols - c + 2),
      })
    end
  end
  for c = 1, cols do
    local start = (c - 1) * rows + 1
    local count = math.min(rows, n - start + 1)
    for r = 2, count do
      must(rex.session.move_block{
        block_id = order[start + r - 1], anchor_block_id = order[start + r - 2],
        direction = "vertical", side = "after", ratio = 1 / (count - r + 2),
      })
    end
  end
  must(rex.session.focus_block{ block_id = order[1] })
  return { panes = n }
end

rex.action{
  name = "grid_toggle",
  title = "Toggle Tabs and Grid",
  description = "Gives each pane of this tab its own tab, or, when this tab has one pane, gathers every tab into a grid.",
  keywords = "grid tile collapse merge join tabs panes expand spread",
  run = function(ctx, args)
    local view = must(rex.session.view{})
    local active
    for _, w in ipairs(view.windows or {}) do
      if w.window_id == view.active_window_id then active = w end
    end
    if active == nil then return {} end
    active.session_id = view.session_id
    local panes = leaves(tiled_layout(active), {})
    if #panes > 1 then return spread(active, panes) end
    if #view.windows > 1 then return gather(view, active) end
    return {}
  end,
}

rex.bind("shift+cmd+a", "grid_toggle")
