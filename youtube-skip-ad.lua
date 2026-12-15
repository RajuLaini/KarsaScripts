--[[
  YouTube Skip Iklan (Karsa Script)
  Penulis: Raju Laini & Oliver Wood

  Melewati iklan yang sudah bisa dilewati secara otomatis di aplikasi YouTube resmi.
  - Selalu memainkan bunyi ding kecil saat iklan berhasil dilewati.
  - Menyediakan setelan on/off untuk ucapan "Iklan berhasil dilewati".

  PENAFIAN:
  Skrip ini ditujukan khusus untuk aplikasi YouTube resmi (com.google.android.youtube).
  Jika disalin atau dimodifikasi untuk aplikasi YouTube tidak resmi, hal tersebut
  sepenuhnya di luar tanggung jawab kami.
--]]

local manifest = {
  id = 'karsa-scripts.youtube-skip-ad',
  name = 'YouTube Skip Iklan',
  author = 'Raju Laini & Oliver Wood',
  version = '1.0.0',
  homepage = 'https://github.com/RajuLaini/KarsaScripts',
  minApiVersion = 6,
  testedApiVersion = 8,
  description = 'Melewati iklan di aplikasi YouTube resmi secara otomatis dengan bunyi ding kecil dan ucapan opsional.',
  apps = { 'com.google.android.youtube' },
  permissions = { 'screen', 'actions', 'speech' },
  settings = {
    {
      key = 'enabled',
      type = 'switch',
      title = 'Aktifkan lewati iklan otomatis',
      summary = 'Otomatis menekan tombol Lewati saat iklan bisa dilewati',
      default = true,
    },
    {
      key = 'announceSkip',
      type = 'switch',
      title = 'Ucapkan saat iklan dilewati',
      summary = 'Aktif: bunyi ding lalu ucapkan "Iklan berhasil dilewati". Nonaktif: hanya bunyi ding kecil.',
      default = true,
    },
  },
  commands = {
    {
      id = 'toggleAnnounce',
      title = 'Aktifkan atau matikan ucapan lewati iklan',
    },
    {
      id = 'skipNow',
      title = 'Coba lewati iklan sekarang',
    },
  },
}

local YOUTUBE_PACKAGE = 'com.google.android.youtube'

local SKIP_IDS = {
  'skip_ad_button',
  'skip_ad_button_container',
  'skip_ad_button_text',
  'modern_skip_ad_text',
  'skip_button',
}

local AD_INDICATOR_IDS = {
  'ad_progress_text',
  'ad_badge',
  'ad_countdown',
  'modern_ad_countdown',
}

local FEED_LIST_IDS = {
  results = true,
  section_list = true,
}

local EXACT_SKIP_LABELS = {
  ['lewati'] = true,
  ['lewati iklan'] = true,
  ['lewati iklan ini'] = true,
  ['skip'] = true,
  ['skip ad'] = true,
  ['skip ads'] = true,
}

local SKIP_COOLDOWN_MS = 2500
local DEBOUNCE_MS = 150
local POLL_INTERVAL_MS = 700
local MAX_AD_POLLS = 25

local debounceTimer = nil
local pollTimer = nil
local pollCount = 0
local lastSkipAt = 0
local isChecking = false

local function shortId(item)
  if not item or not item.id then
    return ''
  end
  return string.match(item.id, '[^/]*$') or ''
end

local function trim(text)
  if type(text) ~= 'string' then
    return ''
  end
  return string.match(text, '^%s*(.-)%s*$') or ''
end

-- Membersihkan karakter format/arah tak terlihat (zero-width & bidi marks) sebelum dicocokkan.
local function cleanLower(text)
  if type(text) ~= 'string' or text == '' then
    return ''
  end
  local ok, stripped = pcall(function()
    local kept = {}
    for _, code in utf8.codes(text) do
      local invisible = (code >= 0x200B and code <= 0x200F)
        or (code >= 0x202A and code <= 0x202E)
        or code == 0x2060
        or code == 0xFEFF
      if not invisible then
        kept[#kept + 1] = utf8.char(code)
      end
    end
    return table.concat(kept)
  end)
  local result = trim(ok and stripped or text)
  return string.lower(result)
end

local function getSetting(key, fallback)
  local ok, val = pcall(sf.settings.get, key)
  if ok and val ~= nil then
    return val
  end
  return fallback
end

local function collectLabel(node)
  if not node then
    return ''
  end
  local text = cleanLower(node.text)
  if text ~= '' then
    return text
  end
  local desc = cleanLower(node.contentDescription)
  if desc ~= '' then
    return desc
  end
  local ok, child = pcall(function()
    return node:find({ matches = '.+' })
  end)
  if ok and child then
    local childText = cleanLower(child.text)
    if childText ~= '' then
      return childText
    end
    local childDesc = cleanLower(child.contentDescription)
    if childDesc ~= '' then
      return childDesc
    end
  end
  return ''
end

local function isCountdownText(label)
  if label == '' then
    return false
  end
  if string.find(label, '%d') then
    return true
  end
  if string.find(label, 'dalam', 1, true)
    or string.find(label, 'detik', 1, true)
    or string.find(label, 'tunggu', 1, true)
    or string.find(label, 'second', 1, true)
    or string.find(label, 'sec', 1, true)
    or string.find(label, 'in ', 1, true) then
    return true
  end
  return false
end

local function isExactSkipLabel(label)
  return EXACT_SKIP_LABELS[label] == true
end

local function isInsideFeedList(item)
  local current = item
  for _ = 1, 20 do
    local ok, parent = pcall(function()
      return current:parent()
    end)
    if not ok or not parent then
      return false
    end
    if FEED_LIST_IDS[shortId(parent)] then
      return true
    end
    current = parent
  end
  return false
end

local function findClickableTarget(node)
  if not node then
    return nil
  end
  if node.clickable and node.visible and node.enabled then
    return node
  end
  local current = node
  for _ = 1, 4 do
    local ok, parent = pcall(function()
      return current:parent()
    end)
    if not ok or not parent then
      return nil
    end
    if parent.clickable and parent.visible and parent.enabled then
      return parent
    end
    current = parent
  end
  return nil
end

local function isReadySkipButton(node, fromId)
  if not node or not node.visible or not node.enabled then
    return nil, 'not_ready'
  end

  local label = collectLabel(node)
  if label ~= '' and isCountdownText(label) then
    return nil, 'countdown'
  end

  if not fromId then
    if not isExactSkipLabel(label) then
      return nil, 'not_skip_label'
    end
    if isInsideFeedList(node) then
      return nil, 'inside_feed'
    end
  elseif label ~= '' and not isExactSkipLabel(label) then
    return nil, 'not_ready'
  end

  local target = findClickableTarget(node)
  if not target then
    return nil, 'not_clickable'
  end

  return target, 'ready'
end

local function findSkipCandidate()
  local sawAd = false

  for i = 1, #SKIP_IDS do
    local ok, node = pcall(sf.screen.find, SKIP_IDS[i])
    if ok and node then
      local target, reason = isReadySkipButton(node, true)
      if target then
        return target, false
      end
      if reason == 'countdown' or reason == 'not_ready' or reason == 'not_clickable' then
        sawAd = true
      end
    end
  end

  -- Cadangan jika YouTube mengubah view ID tombol Lewati.
  local okText, textNode = pcall(sf.screen.find, {
    matches = '^(lewati|lewati\\s+iklan|lewati\\s+iklan\\s+ini|skip|skip\\s+ad|skip\\s+ads)$',
    visible = true,
  })
  if okText and textNode then
    local target = isReadySkipButton(textNode, false)
    if target then
      return target, false
    end
  end

  if not sawAd then
    for i = 1, #AD_INDICATOR_IDS do
      local okAd, adNode = pcall(sf.screen.find, AD_INDICATOR_IDS[i])
      if okAd and adNode and adNode.visible then
        sawAd = true
        break
      end
    end
  end

  return nil, sawAd
end

local function clearDebounceTimer()
  if debounceTimer then
    pcall(sf.clearTimer, debounceTimer)
    debounceTimer = nil
  end
end

local function clearPollTimer()
  if pollTimer then
    pcall(sf.clearTimer, pollTimer)
    pollTimer = nil
  end
  pollCount = 0
end

local function clearAllTimers()
  clearDebounceTimer()
  clearPollTimer()
end

local function playDing()
  pcall(sf.playTone, 1046, 85, { volume = 0.35 })
end

local function notifySkipped()
  playDing()
  if getSetting('announceSkip', true) then
    pcall(sf.sleep, 95)
    pcall(sf.speak, 'Iklan berhasil dilewati', { interrupt = true })
  end
end

local function tryClick(target)
  local ok, clicked = pcall(function()
    return target:click()
  end)
  if ok and clicked then
    return true
  end
  local okFallback, clickedFallback = pcall(sf.screen.click, target)
  return okFallback and clickedFallback == true
end

local checkAndSkip

local function schedulePoll()
  if pollTimer then
    return
  end
  if pollCount >= MAX_AD_POLLS then
    return
  end
  pollTimer = sf.setTimeout(function()
    pollTimer = nil
    pollCount = pollCount + 1
    checkAndSkip(false)
  end, POLL_INTERVAL_MS)
end

local function runCheckInternal(manual)
  if not manual and not getSetting('enabled', true) then
    clearAllTimers()
    return false
  end

  local okApp, app = pcall(sf.app)
  if not okApp or not app or app.package ~= YOUTUBE_PACKAGE then
    return false
  end

  if not manual and lastSkipAt > 0 and (sf.clock() - lastSkipAt) < SKIP_COOLDOWN_MS then
    return false
  end

  local target, adActive = findSkipCandidate()
  if target then
    clearPollTimer()
    if tryClick(target) then
      lastSkipAt = sf.clock()
      sf.log.info('Tombol lewati iklan diklik')
      notifySkipped()
      return true
    end
    if manual then
      pcall(sf.speak, 'Gagal menekan tombol lewati iklan', { interrupt = true })
    end
    return false
  end

  if manual then
    pcall(sf.speak, 'Tombol lewati iklan tidak ditemukan', { interrupt = true })
  elseif adActive then
    schedulePoll()
  else
    clearPollTimer()
  end

  return false
end

checkAndSkip = function(manual)
  if isChecking then
    return false
  end
  isChecking = true
  local ok, result = pcall(runCheckInternal, manual)
  isChecking = false
  if not ok then
    sf.log.warn('Gagal memeriksa tombol lewati iklan: ' .. tostring(result))
    return false
  end
  return result
end

local function scheduleCheck(delayMs)
  if not getSetting('enabled', true) then
    return
  end
  clearDebounceTimer()
  debounceTimer = sf.setTimeout(function()
    debounceTimer = nil
    checkAndSkip(false)
  end, delayMs or DEBOUNCE_MS)
end

sf.onAppEnter(function()
  clearAllTimers()
  scheduleCheck(250)
end)

sf.onWindowChange(function()
  scheduleCheck(DEBOUNCE_MS)
end)

sf.onContentChange(function()
  if getSetting('enabled', true) then
    scheduleCheck(DEBOUNCE_MS)
  end
end)

sf.onAppLeave(function()
  clearAllTimers()
end)

sf.onSettingChange(function(key, value)
  if key == 'enabled' and not value then
    clearAllTimers()
  end
end)

sf.onCommand('toggleAnnounce', function()
  local current = getSetting('announceSkip', true)
  local nextValue = not current
  local ok = pcall(sf.settings.set, 'announceSkip', nextValue)
  if ok then
    playDing()
    pcall(sf.sleep, 95)
    if nextValue then
      pcall(sf.speak, 'Ucapan lewati iklan aktif', { interrupt = true })
    else
      pcall(sf.speak, 'Ucapan lewati iklan nonaktif, hanya bunyi ding', { interrupt = true })
    end
  end
end)

sf.onCommand('skipNow', function()
  checkAndSkip(true)
end)
