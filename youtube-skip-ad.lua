--[[
  YouTube Skip Iklan (Karsa Script)
  Penulis: Raju Laini & Oliver Wood

  Melewati iklan yang sudah bisa dilewati secara otomatis di aplikasi YouTube resmi
  dan YouTube Music resmi.
  - Membisukan volume media secara otomatis saat iklan terdeteksi, lalu mengembalikannya
    begitu iklan dilewati, selesai, atau saat keluar dari YouTube / YouTube Music.
  - Selalu memainkan bunyi ding kecil saat iklan berhasil dilewati.
  - Menyediakan setelan on/off untuk ucapan "Iklan berhasil dilewati":
    saat nonaktif, pembacaan detik/hitung mundur iklan ikut dibisukan hingga bunyi ding.

  PENAFIAN:
  Skrip ini ditujukan khusus untuk aplikasi YouTube resmi (com.google.android.youtube)
  dan YouTube Music resmi (com.google.android.apps.youtube.music).
  Jika disalin atau dimodifikasi untuk aplikasi tidak resmi, hal tersebut
  sepenuhnya di luar tanggung jawab kami.
--]]

local manifest = {
  id = 'karsa-scripts.youtube-skip-ad',
  name = 'YouTube Skip Iklan',
  author = 'Raju Laini & Oliver Wood',
  version = '1.2.0',
  homepage = 'https://github.com/RajuLaini/KarsaScripts',
  minApiVersion = 6,
  testedApiVersion = 8,
  description = 'Melewati iklan otomatis, membisukan audio media saat iklan, dan membisukan detik iklan saat ucapan nonaktif di YouTube dan YouTube Music resmi.',
  apps = { 'com.google.android.youtube', 'com.google.android.apps.youtube.music' },
  permissions = { 'screen', 'actions', 'speech', 'system' },
  settings = {
    {
      key = 'enabled',
      type = 'switch',
      title = 'Aktifkan lewati iklan otomatis',
      summary = 'Otomatis menekan tombol Lewati saat iklan bisa dilewati',
      default = true,
    },
    {
      key = 'muteDuringAd',
      type = 'switch',
      title = 'Bisukan audio saat iklan',
      summary = 'Otomatis membisukan volume media saat iklan terdeteksi, lalu mengembalikannya setelah iklan selesai atau dilewati',
      default = true,
    },
    {
      key = 'announceSkip',
      type = 'switch',
      title = 'Ucapkan saat iklan dilewati',
      summary = 'Aktif: bunyi ding lalu ucapkan "Iklan berhasil dilewati". Nonaktif: detik iklan tidak dibacakan, hanya bunyi ding kecil saat iklan dilewati.',
      default = true,
    },
  },
  commands = {
    {
      id = 'toggleAnnounce',
      title = 'Aktifkan atau matikan ucapan lewati iklan',
    },
    {
      id = 'toggleMuteAd',
      title = 'Aktifkan atau matikan bisukan audio saat iklan',
    },
    {
      id = 'skipNow',
      title = 'Coba lewati iklan sekarang',
    },
    {
      id = 'reportTelegram',
      title = 'Kirim laporan ke Telegram',
    },
  },
}

local ALLOWED_PACKAGES = {
  ['com.google.android.youtube'] = true,
  ['com.google.android.apps.youtube.music'] = true,
}
local STORAGE_SAVED_VOLUME = 'savedMediaVolume'

local SKIP_IDS = {
  'skip_ad_button',
  'skip_ad_button_container',
  'skip_ad_button_text',
  'modern_skip_ad_text',
  'skip_button',
  'ad_skip_button',
}

local AD_INDICATOR_IDS = {
  'ad_progress_text',
  'ad_badge',
  'ad_badge_and_text',
  'ad_countdown',
  'modern_ad_countdown',
  'ad_countdown_text',
  'ad_overlay',
  'ad_info_button',
  'ad_cta_button',
  'visit_advertiser_button',
  'player_learn_more_button',
  'ad_cta_overlay',
  'ad_advertiser',
  'music_ad_overlay',
  'ad_skip_button',
}

local AD_SILENCE_IDS = {
  'skip_ad_button',
  'skip_ad_button_container',
  'skip_ad_button_text',
  'modern_skip_ad_text',
  'skip_button',
  'ad_skip_button',
  'ad_progress_text',
  'ad_badge',
  'ad_badge_and_text',
  'ad_countdown',
  'modern_ad_countdown',
  'ad_countdown_text',
  'ad_overlay',
}

local FEED_LIST_IDS = {
  results = true,
  section_list = true,
  browse_recycler_view = true,
  music_recycler_view = true,
}

local EXACT_SKIP_LABELS = {
  ['lewati'] = true,
  ['lewati iklan'] = true,
  ['lewati iklan ini'] = true,
  ['skip'] = true,
  ['skip ad'] = true,
  ['skip ads'] = true,
}

local AD_FALLBACK_REGEX = '^(iklan\\s*·|iklan\\s+\\d+\\s+dari\\s+\\d+|ad\\s*·|ad\\s+\\d+\\s+of\\s+\\d+|lewati\\s+dalam\\s+\\d+|skip\\s+in\\s+\\d+|video\\s+akan\\s+diputar\\s+setelah\\s+iklan|video\\s+will\\s+play\\s+after\\s+ad|lagu\\s+akan\\s+diputar\\s+setelah\\s+iklan|musik\\s+akan\\s+diputar\\s+setelah\\s+iklan|audio\\s+akan\\s+diputar\\s+setelah\\s+iklan|song\\s+will\\s+play\\s+after\\s+ad|music\\s+will\\s+play\\s+after\\s+ad)'

local SKIP_COOLDOWN_MS = 2000
local DEBOUNCE_MS = 80
local POLL_INTERVAL_MS = 500
local MAX_AD_POLLS = 120
local TELEGRAM_REPORT_URL = 'https://t.me/RajuLMiracle'
local MAX_RECENT_EVENTS = 5

local debounceTimer = nil
local pollTimer = nil
local pollCount = 0
local lastSkipAt = 0
local isChecking = false
local adCurrentlyActive = false
local noAdStreak = 0
local mutedByScript = false
local savedMediaVolume = nil
local recentEvents = {}

local function recordEvent(text)
  if type(text) ~= 'string' or text == '' then
    return
  end
  recentEvents[#recentEvents + 1] = text
  if #recentEvents > MAX_RECENT_EVENTS then
    table.remove(recentEvents, 1)
  end
end

local function getSetting(key, fallback)
  local ok, val = pcall(sf.settings.get, key)
  if ok and val ~= nil then
    return val
  end
  return fallback
end

local enabledCache = getSetting('enabled', true)
local muteDuringAdCache = getSetting('muteDuringAd', true)
local announceSkipCache = getSetting('announceSkip', true)

local function refreshSettingsCache()
  enabledCache = getSetting('enabled', true)
  muteDuringAdCache = getSetting('muteDuringAd', true)
  announceSkipCache = getSetting('announceSkip', true)
end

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

local function syncSilenceRules()
  pcall(sf.rules.clear)
  if enabledCache and not announceSkipCache then
    for i = 1, #AD_SILENCE_IDS do
      pcall(sf.rules.add, { id = AD_SILENCE_IDS[i], silence = 'all' })
    end
  end
end

local function recoverSavedVolume()
  local okStore, stored = pcall(sf.storage.get, STORAGE_SAVED_VOLUME)
  if not okStore or type(stored) ~= 'number' then
    return
  end
  local okVol, vol = pcall(sf.device.volume, 'media')
  if okVol and vol and vol.min ~= nil and vol.level ~= nil and (vol.level <= vol.min or vol.muted) then
    mutedByScript = true
    savedMediaVolume = stored
  else
    pcall(sf.storage.remove, STORAGE_SAVED_VOLUME)
  end
end

local function muteMediaForAd()
  if not muteDuringAdCache or mutedByScript then
    return
  end
  local okVol, vol = pcall(sf.device.volume, 'media')
  if not okVol or not vol or vol.level == nil or vol.min == nil then
    return
  end
  if vol.level <= vol.min or vol.muted then
    return
  end
  local okSet = pcall(sf.device.setVolume, 'media', vol.min)
  if okSet then
    mutedByScript = true
    savedMediaVolume = vol.level
    pcall(sf.storage.set, STORAGE_SAVED_VOLUME, vol.level)
    local msg = 'Audio media dibisukan (asal: ' .. tostring(vol.level) .. ')'
    recordEvent(msg)
    sf.log.info(msg)
  end
end

local function restoreMediaVolume()
  if not mutedByScript or savedMediaVolume == nil then
    mutedByScript = false
    savedMediaVolume = nil
    pcall(sf.storage.remove, STORAGE_SAVED_VOLUME)
    return
  end

  local targetVolume = savedMediaVolume
  local okVol, vol = pcall(sf.device.volume, 'media')
  -- Hormati jika pengguna sempat menaikkan volume secara manual di tengah iklan.
  if okVol and vol and vol.level ~= nil and vol.min ~= nil then
    if vol.level <= vol.min or vol.muted then
      pcall(sf.device.setVolume, 'media', targetVolume)
    end
  else
    pcall(sf.device.setVolume, 'media', targetVolume)
  end

  mutedByScript = false
  savedMediaVolume = nil
  pcall(sf.storage.remove, STORAGE_SAVED_VOLUME)
  local msg = 'Audio media dikembalikan ke volume: ' .. tostring(targetVolume)
  recordEvent(msg)
  sf.log.info(msg)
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
        return target, true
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
      return target, true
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

  if not sawAd then
    local okFallback, adFallback = pcall(sf.screen.find, {
      matches = AD_FALLBACK_REGEX,
      visible = true,
    })
    if okFallback and adFallback and not isInsideFeedList(adFallback) then
      sawAd = true
    end
  end

  return nil, sawAd
end

local function isOwnScriptSpeech(lower)
  return string.find(lower, 'iklan berhasil dilewati', 1, true) ~= nil
    or string.find(lower, 'ucapan lewati iklan', 1, true) ~= nil
    or string.find(lower, 'bisukan audio saat iklan', 1, true) ~= nil
    or string.find(lower, 'tombol lewati iklan', 1, true) ~= nil
    or string.find(lower, 'gagal menekan tombol lewati iklan', 1, true) ~= nil
end

local function isAdCountdownOrStatusSpeech(lower)
  if lower == '' then
    return false
  end

  if string.find(lower, 'lewati dalam', 1, true)
    or string.find(lower, 'lewati iklan', 1, true)
    or string.find(lower, 'dapat melewati', 1, true)
    or string.find(lower, 'video akan diputar setelah iklan', 1, true)
    or string.find(lower, 'lagu akan diputar setelah iklan', 1, true)
    or string.find(lower, 'musik akan diputar setelah iklan', 1, true)
    or string.find(lower, 'audio akan diputar setelah iklan', 1, true)
    or string.find(lower, 'iklan %d+ dari %d+')
    or string.find(lower, 'iklan ·', 1, true)
    or string.find(lower, 'skip in', 1, true)
    or string.find(lower, 'skip ad', 1, true)
    or string.find(lower, 'skip ads', 1, true)
    or string.find(lower, 'you can skip', 1, true)
    or string.find(lower, 'video will play after ad', 1, true)
    or string.find(lower, 'song will play after ad', 1, true)
    or string.find(lower, 'music will play after ad', 1, true)
    or string.find(lower, 'ad %d+ of %d+')
    or string.find(lower, 'ad ·', 1, true) then
    return true
  end

  local recentSkip = lastSkipAt > 0 and (sf.clock() - lastSkipAt) < 2500
  if adCurrentlyActive or recentSkip then
    if lower == 'lewati' or lower == 'skip' or lower == 'iklan' or lower == 'ad' then
      return true
    end
    if string.match(lower, '^%d+$')
      or string.match(lower, '^%d+%s*(detik|dtk|d|s|sec|secs|second|seconds)$')
      or string.match(lower, '^%d+:%d%d$') then
      return true
    end
  end

  return false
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
  if announceSkipCache then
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
  if not manual and not enabledCache then
    clearAllTimers()
    adCurrentlyActive = false
    noAdStreak = 0
    restoreMediaVolume()
    return false
  end

  local okApp, app = pcall(sf.app)
  if not okApp or not app or not ALLOWED_PACKAGES[app.package] then
    return false
  end

  if not manual and lastSkipAt > 0 and (sf.clock() - lastSkipAt) < SKIP_COOLDOWN_MS then
    return false
  end

  local target, adActive = findSkipCandidate()
  if target then
    adCurrentlyActive = false
    noAdStreak = 0
    clearPollTimer()
    if tryClick(target) then
      lastSkipAt = sf.clock()
      local skipMsg = 'Tombol lewati iklan diklik (' .. tostring(app.package) .. ')'
      recordEvent(skipMsg)
      sf.log.info(skipMsg)
      pcall(sf.sleep, 200)
      restoreMediaVolume()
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
    adCurrentlyActive = true
    noAdStreak = 0
    muteMediaForAd()
    schedulePoll()
  else
    if mutedByScript or adCurrentlyActive then
      noAdStreak = noAdStreak + 1
      if noAdStreak < 2 then
        schedulePoll()
      else
        adCurrentlyActive = false
        noAdStreak = 0
        clearPollTimer()
        restoreMediaVolume()
      end
    else
      clearPollTimer()
    end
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
    local warnMsg = 'Gagal memeriksa tombol lewati iklan: ' .. tostring(result)
    recordEvent(warnMsg)
    sf.log.warn(warnMsg)
    return false
  end
  return result
end

local function scheduleCheck(delayMs)
  if not enabledCache then
    return
  end
  clearDebounceTimer()
  debounceTimer = sf.setTimeout(function()
    debounceTimer = nil
    checkAndSkip(false)
  end, delayMs or DEBOUNCE_MS)
end

recoverSavedVolume()
syncSilenceRules()

sf.onAnnouncement(function(_, text)
  if not enabledCache then
    return nil
  end
  local lower = cleanLower(text)
  if isOwnScriptSpeech(lower) then
    return nil
  end
  if isAdCountdownOrStatusSpeech(lower) then
    if not isChecking then
      sf.run(function()
        checkAndSkip(false)
      end)
    end
    if not announceSkipCache then
      return false
    end
  end
  return nil
end)

sf.onSpeech(function(text)
  if not enabledCache or announceSkipCache then
    return nil
  end
  local lower = cleanLower(text)
  if isOwnScriptSpeech(lower) then
    return nil
  end
  if isAdCountdownOrStatusSpeech(lower) then
    return false
  end
  return nil
end)

local function getDeviceSummary()
  local okInfo, info = pcall(sf.device.info)
  local deviceText = 'Tidak diketahui'
  local androidText = '?'
  local karsaText = '?'
  if okInfo and info then
    deviceText = trim(tostring(info.manufacturer or '') .. ' ' .. tostring(info.model or ''))
    if deviceText == '' then
      deviceText = 'Tidak diketahui'
    end
    androidText = tostring(info.androidVersion or '?') .. ' (SDK ' .. tostring(info.sdk or '?') .. ')'
    karsaText = tostring(info.karsaVersion or '?')
  end
  return deviceText, androidText, karsaText
end

local function logDeviceContext(app)
  local deviceText, androidText, karsaText = getDeviceSummary()
  local pkg = (app and app.package) or '?'
  local msg = 'Perangkat: ' .. deviceText .. ' | Android ' .. androidText .. ' | Karsa ' .. karsaText .. ' | App: ' .. tostring(pkg)
  recordEvent(msg)
  sf.log.info(msg)
end

sf.onAppEnter(function(app)
  refreshSettingsCache()
  recoverSavedVolume()
  syncSilenceRules()
  clearAllTimers()
  adCurrentlyActive = false
  noAdStreak = 0
  logDeviceContext(app)
  scheduleCheck(150)
end)

sf.onWindowChange(function()
  scheduleCheck(DEBOUNCE_MS)
end)

sf.onContentChange(function()
  if enabledCache then
    scheduleCheck(DEBOUNCE_MS)
  end
end)

sf.onAppLeave(function()
  clearAllTimers()
  adCurrentlyActive = false
  noAdStreak = 0
  restoreMediaVolume()
end)

sf.onSettingChange(function(key, value)
  refreshSettingsCache()
  if key == 'enabled' then
    syncSilenceRules()
    if not value then
      clearAllTimers()
      adCurrentlyActive = false
      noAdStreak = 0
      restoreMediaVolume()
    end
  elseif key == 'muteDuringAd' then
    if not value then
      restoreMediaVolume()
    elseif adCurrentlyActive then
      muteMediaForAd()
    end
  elseif key == 'announceSkip' then
    syncSilenceRules()
  end
end)

sf.onCommand('toggleAnnounce', function()
  local nextValue = not announceSkipCache
  local ok = pcall(sf.settings.set, 'announceSkip', nextValue)
  if ok then
    announceSkipCache = nextValue
    syncSilenceRules()
    playDing()
    pcall(sf.sleep, 95)
    if nextValue then
      pcall(sf.speak, 'Ucapan lewati iklan aktif', { interrupt = true })
    else
      pcall(sf.speak, 'Ucapan lewati iklan nonaktif, detik iklan dibisukan, hanya bunyi ding', { interrupt = true })
    end
  end
end)

sf.onCommand('toggleMuteAd', function()
  local nextValue = not muteDuringAdCache
  local ok = pcall(sf.settings.set, 'muteDuringAd', nextValue)
  if ok then
    muteDuringAdCache = nextValue
    if not nextValue then
      restoreMediaVolume()
    elseif adCurrentlyActive then
      muteMediaForAd()
    end
    playDing()
    pcall(sf.sleep, 95)
    if nextValue then
      pcall(sf.speak, 'Bisukan audio saat iklan aktif', { interrupt = true })
    else
      pcall(sf.speak, 'Bisukan audio saat iklan nonaktif', { interrupt = true })
    end
  end
end)

sf.onCommand('skipNow', function()
  checkAndSkip(true)
end)

local function urlEncode(str)
  local normalized = string.gsub(tostring(str or ''), '\n', '\r\n')
  return string.gsub(normalized, '([^%w%-%._~])', function(ch)
    return string.format('%%%02X', string.byte(ch))
  end)
end

local function buildDiagnosticReport()
  local deviceText, androidText, karsaText = getDeviceSummary()
  local okApp, app = pcall(sf.app)
  local appPkg = (okApp and app and app.package) or '?'
  local lines = {
    'Laporan YouTube Skip Iklan v1.2.0',
    'Perangkat: ' .. deviceText,
    'Android: ' .. androidText,
    'Karsa: ' .. karsaText,
    'Aplikasi aktif: ' .. tostring(appPkg),
    'Setelan: enabled=' .. tostring(enabledCache)
      .. ', muteDuringAd=' .. tostring(muteDuringAdCache)
      .. ', announceSkip=' .. tostring(announceSkipCache),
    'Status: adActive=' .. tostring(adCurrentlyActive)
      .. ', mutedByScript=' .. tostring(mutedByScript),
  }

  if #recentEvents > 0 then
    lines[#lines + 1] = 'Kejadian terakhir:'
    for i = 1, #recentEvents do
      lines[#lines + 1] = '- ' .. recentEvents[i]
    end
  end

  lines[#lines + 1] = 'Keluhan: '
  return table.concat(lines, '\n')
end

sf.onCommand('reportTelegram', function()
  local report = buildDiagnosticReport()
  local url = TELEGRAM_REPORT_URL .. '?text=' .. urlEncode(report)
  local okOpen, opened = pcall(sf.system.openUrl, url)
  if okOpen and opened then
    pcall(sf.speak, 'Membuka Telegram untuk mengirim laporan', { interrupt = true })
    return
  end

  local okShare, shared = pcall(sf.system.share, report, {
    title = 'Kirim laporan ke @RajuLMiracle',
    subject = 'Laporan YouTube Skip Iklan v1.2.0',
  })
  if okShare and shared then
    pcall(sf.speak, 'Membuka menu berbagi untuk mengirim laporan', { interrupt = true })
  else
    pcall(sf.speak, 'Gagal membuka Telegram untuk mengirim laporan', { interrupt = true })
  end
end)
