-- =====================================================================
--  Bremslicht - Lua-Quelle fuer FrSky Ethos (X20S, Ethos 26.x)
--
--  Ueberwacht einen Steuerknueppel (z. B. Gas). Faellt der Wert innerhalb
--  des Zeitfensters um mindestens die Triggerschwelle in Richtung 0 %
--  (vorwaerts ODER rueckwaerts), wird die Quelle fuer die Haltezeit
--  eingeschaltet.
--
--  Ausgang:  EIN = +100 %   AUS = -100 %   (intern +/-1024)
--  -> Direkt im Mischer nutzbar oder per Logikschalter "a > x" (x = 0).
--
--  Ablage auf der Funke:  /scripts/bremslicht/main.lua
-- =====================================================================

local KEY  = "BrkLt"
local NAME = "Bremslicht"

-- Ethos skaliert Lua-Quellen wie Kanaele: 1024 = 100 %
local ON_VALUE  = 1024
local OFF_VALUE = -1024

-- ---------------------------------------------------------------------
-- Einstellungen (werden pro Modell gespeichert)
-- ---------------------------------------------------------------------
local cfg = {
  stick      = nil,   -- Eingabequelle (Steuerknueppel)
  threshold  = 30,    -- Triggerschwelle in % (Abfall Richtung 0)
  intervalMs = 200,   -- Zeitfenster fuer die Schwelle in ms
  holdTenth  = 15,    -- Haltezeit in 0,1 s (15 = 1,5 s)
  reverse    = true,  -- auch bei Rueckwaertsfahrt ausloesen
}

-- ---------------------------------------------------------------------
-- Laufzeitdaten
-- ---------------------------------------------------------------------
local history  = {}   -- { {t = Sekunden, v = Prozent}, ... }
local offTime  = 0    -- Zeitpunkt, an dem das Licht wieder ausgeht

local function now()
  return os.clock()   -- Sekunden (Fliesskomma)
end

local function defaultStick()
  -- Erster Analogeingang als Vorgabe; bitte im Menue den richtigen waehlen
  return system.getSource({category = CATEGORY_ANALOG, member = 0})
end

-- Knueppelwert in Prozent (-100 ... +100)
local function readStickPercent()
  if cfg.stick == nil then return nil end
  local raw = cfg.stick:value()
  if raw == nil then return nil end
  return raw * 100 / 1024
end

local function sign(v)
  if v > 0 then return 1 elseif v < 0 then return -1 end
  return 0
end

-- Wie weit hat sich der Wert von "old" nach "new" auf 0 zubewegt? (in %)
local function dropTowardZero(old, new)
  if sign(old) == 0 then return 0 end
  if not cfg.reverse and old < 0 then return 0 end   -- Rueckwaerts ignorieren
  if sign(new) ~= sign(old) then
    -- Nulldurchgang (z. B. Vollgas -> Rueckwaerts): kompletter Weg bis 0 zaehlt
    return math.abs(old)
  end
  return math.abs(old) - math.abs(new)                -- positiv = Richtung 0
end

-- ---------------------------------------------------------------------
-- Quellen-Callbacks
-- ---------------------------------------------------------------------
local function sourceInit(source)
  if cfg.stick == nil then cfg.stick = defaultStick() end
  history = {}
  offTime = 0
  source:value(OFF_VALUE)
end

local function sourceWakeup(source)
  local t = now()
  local v = readStickPercent()

  if v ~= nil then
    -- Neuen Messwert anhaengen, alte (ausserhalb des Fensters) verwerfen
    history[#history + 1] = {t = t, v = v}
    local window = cfg.intervalMs / 1000
    while #history > 1 and (t - history[1].t) > window do
      table.remove(history, 1)
    end

    -- Groessten Abfall Richtung 0 innerhalb des Fensters suchen
    local maxDrop = 0
    for i = 1, #history - 1 do
      local d = dropTowardZero(history[i].v, v)
      if d > maxDrop then maxDrop = d end
    end

    if maxDrop >= cfg.threshold then
      -- (Neu-)Ausloesen bzw. Haltezeit verlaengern
      offTime = t + cfg.holdTenth / 10
      -- Historie leeren, damit derselbe Abfall nicht mehrfach zaehlt
      history = {{t = t, v = v}}
    end
  end

  if t < offTime then
    source:value(ON_VALUE)
  else
    source:value(OFF_VALUE)
  end
end

-- Einstellmenue (Modell -> Lua -> Bremslicht)
local function sourceConfigure(source)
  local line

  line = form.addLine("Eingabe (Knueppel)")
  form.addSourceField(line, nil,
    function() return cfg.stick end,
    function(value) cfg.stick = value; history = {} end)

  line = form.addLine("Triggerschwelle")
  local f = form.addNumberField(line, nil, 1, 200,
    function() return cfg.threshold end,
    function(value) cfg.threshold = value end)
  f:suffix("%")

  line = form.addLine("Zeitintervall")
  f = form.addNumberField(line, nil, 20, 2000,
    function() return cfg.intervalMs end,
    function(value) cfg.intervalMs = value; history = {} end)
  f:suffix("ms")

  line = form.addLine("Haltezeit")
  f = form.addNumberField(line, nil, 0, 300,
    function() return cfg.holdTenth end,
    function(value) cfg.holdTenth = value end)
  f:decimals(1)
  f:suffix("s")

  line = form.addLine("Auch rueckwaerts")
  form.addBooleanField(line, nil,
    function() return cfg.reverse end,
    function(value) cfg.reverse = value end)
end

-- Persistenz (pro Modell)
local function sourceRead(source)
  cfg.stick      = storage.read("stick")      or defaultStick()
  cfg.threshold  = storage.read("threshold")  or cfg.threshold
  cfg.intervalMs = storage.read("intervalMs") or cfg.intervalMs
  cfg.holdTenth  = storage.read("holdTenth")  or cfg.holdTenth
  local rev = storage.read("reverse")
  if rev ~= nil then cfg.reverse = rev end
end

local function sourceWrite(source)
  storage.write("stick",      cfg.stick)
  storage.write("threshold",  cfg.threshold)
  storage.write("intervalMs", cfg.intervalMs)
  storage.write("holdTenth",  cfg.holdTenth)
  storage.write("reverse",    cfg.reverse)
end

-- ---------------------------------------------------------------------
local function init()
  system.registerSource({
    key       = KEY,
    name      = NAME,
    init      = sourceInit,
    wakeup    = sourceWakeup,
    configure = sourceConfigure,
    read      = sourceRead,
    write     = sourceWrite,
  })
end

return { init = init }
