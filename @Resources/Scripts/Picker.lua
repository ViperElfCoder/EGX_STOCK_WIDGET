local ROWS, offset = 10, 0
local stocks, shown = {}, {}

function Initialize()
  for line in io.lines(SKIN:GetVariable('@') .. 'stocks.txt') do
    local code, name = line:match('^%s*([%w]+)%s*=%s*(.-)%s*$')
    if code then stocks[#stocks + 1] = { code = code, name = name } end
  end
  table.sort(stocks, function(a, b) return a.name:lower() < b.name:lower() end)
  shown = stocks
end

local SLOTS = 10

local function Slot(n) return SKIN:GetVariable('Slot' .. n) or '' end

local function SetSlot(n, code)
  SKIN:Bang('!SetVariable', 'Slot' .. n, code)
  SKIN:Bang('!WriteKeyValue', 'Variables', 'Slot' .. n, code)
end

local function Find(code)
  for n = 1, SLOTS do
    if Slot(n) == code then return n end
  end
end

function Draw()
  for i = 1, ROWS do
    local s = shown[offset + i]
    local text = s and s.name or ''
    if i == 1 and #shown == 0 then text = 'No match - search again' end
    SKIN:Bang('!SetOption', 'MeterRow' .. i, 'Text', text)
    SKIN:Bang('!SetOption', 'MeterRow' .. i, 'SolidColor', s and Find(s.code) and '37,99,235,255' or '36,36,36,255')
  end
  local from = #shown == 0 and 0 or offset + 1
  SKIN:Bang('!SetOption', 'MeterCount', 'Text', from .. '-' .. math.min(offset + ROWS, #shown) .. ' of ' .. #shown)
  SKIN:Bang('!UpdateMeter', '*')
  SKIN:Bang('!Redraw')
end

function Search()
  local q = (SKIN:GetVariable('Query') or ''):lower():match('^%s*(.-)%s*$')
  local first, rest = {}, {}
  for _, s in ipairs(stocks) do
    local n, c = s.name:lower(), s.code:lower()
    if n:find(q, 1, true) == 1 or c == q then first[#first + 1] = s
    elseif n:find(q, 1, true) or c:find(q, 1, true) then rest[#rest + 1] = s end
  end
  for _, s in ipairs(rest) do first[#first + 1] = s end
  shown, offset = first, 0
  Draw()
end

function Scroll(n)
  offset = math.max(0, math.min(offset + n, #shown - ROWS))
  Draw()
end

function Search()
  local q = (SKIN:GetVariable('Query') or ''):lower():match('^%s*(.-)%s*$')
  local first, rest = {}, {}
  for _, s in ipairs(stocks) do
    local n, c = s.name:lower(), s.code:lower()
    if n:find(q, 1, true) == 1 or c == q then first[#first + 1] = s
    elseif n:find(q, 1, true) or c:find(q, 1, true) then rest[#rest + 1] = s end
  end
  for _, s in ipairs(rest) do first[#first + 1] = s end
  shown, offset = first, 0
  Draw()
end

function Select(i)
  local s = shown[offset + i]
  if not s then return end
  local n = Find(s.code) or Find('')
  if not n then
    SKIN:Bang('!SetOption', 'MeterCount', 'Text', 'All 10 cards are open')
    SKIN:Bang('!UpdateMeter', 'MeterCount')
    SKIN:Bang('!Redraw')
    return
  end
  SetSlot(n, s.code)

  local config = SKIN:GetVariable('ROOTCONFIG') .. '\\Card' .. n
  local file = SKIN:GetVariable('ROOTCONFIGPATH') .. 'Card' .. n .. '\\TickrTiles.ini'
  SKIN:Bang('!WriteKeyValue', 'Variables', 'Ticker', s.code, file)
  SKIN:Bang('!WriteKeyValue', 'Variables', 'DisplayName', s.name, file)
  SKIN:Bang('!ActivateConfig', config, 'TickrTiles.ini')
  SKIN:Bang('!Refresh', config)

  -- place cards in rows to the right of the list
  local startX = SKIN:GetX() + 270
  local screen = tonumber(SKIN:GetVariable('SCREENAREAWIDTH')) or 1920
  local cols = math.max(1, math.floor((screen - startX) / 210))
  local x = startX + ((n - 1) % cols) * 210
  local y = SKIN:GetY() + math.floor((n - 1) / cols) * 190
  SKIN:Bang('!Move', x, y, config)
  Draw()
end

function Free(n)
  SetSlot(n, '')
  Draw()
end
