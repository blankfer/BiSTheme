-- BiSTheme / dev / widths.lua - how wide the phone's letters are (Arial Narrow, thousandths of the size, from " " to "~").
--
-- The mocks measure a letter by a flat share of its size, close enough for windows; a row on the phone is decided by a few
-- pixels (25 Dec 2026: seven lines were cut in the real client that no test had seen). widths(words, size) -> pixels.
local W = {
  228, 228, 291, 456, 456, 729, 547, 157, 273, 273, 319, 479, 228, 273, 228, 228, 456, 456, 456,
  456, 456, 456, 456, 456, 456, 456, 228, 228, 479, 479, 479, 456, 832, 547, 547, 592, 592, 547,
  501, 638, 592, 228, 410, 547, 456, 683, 592, 638, 547, 638, 592, 547, 501, 592, 547, 774, 547,
  547, 501, 228, 228, 228, 385, 456, 273, 456, 456, 410, 456, 456, 228, 456, 456, 182, 182, 410,
  182, 683, 456, 456, 456, 456, 273, 410, 228, 456, 410, 592, 410, 410, 410, 274, 213, 274, 479 }
return function(words, size)
  local n = 0
  words = tostring(words or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  for i = 1, #words do
    local b = words:byte(i)
    if b < 128 or b >= 192 then n = n + (W[b - 31] or 500) end      -- (a letter of two bytes counts once)
  end
  return n * size / 1000
end
