-- Nateli night landscape for the ly login screen (animation = lua).
-- Stars twinkle, valley lights flicker on and off, now and then a shooting star.
-- Drawn fresh every frame; the scene itself is generated once at start.

local W, H = ly.width, ly.height
local FPS = 12                         -- state updates per second (drawing follows ly's frame rate)
local STEP = 1000000 / FPS

local SPACE, DOT, STAR, PLUS = string.byte(" "), string.byte("."), string.byte("*"), string.byte("+")
local SKY = 0x00000000
local FAR = 0x00121212                 -- far mountains
local NEAR = 0x00222222                -- near hills
local MOON = 0x00D0D0D0
local LIGHT = 0x00FFB347               -- warm window light
local LIGHT_DIM = 0x00805A24

local function gray(v)                 -- 0..255 -> 0x00vvvvvv
    v = math.floor(math.max(0, math.min(255, v)))
    return v * 65536 + v * 256 + v
end

math.randomseed(1337)                  -- same landscape every boot

-- Mountain ridges: a few sine waves per ridge, heights in rows from the top.
local function ridge(base, amp, waves)
    local r = {}
    for x = 0, W - 1 do
        local y = base
        for _, w in ipairs(waves) do
            y = y + math.sin(x / W * math.pi * 2 * w[1] + w[2]) * amp * w[3]
        end
        r[x] = math.floor(y)
    end
    return r
end
local far = ridge(H * 0.55, H * 0.10, { { 1.3, 0.4, 1.0 }, { 3.1, 1.7, 0.45 }, { 7.0, 2.2, 0.15 } })
local near = ridge(H * 0.74, H * 0.06, { { 0.9, 2.5, 1.0 }, { 2.6, 0.3, 0.5 }, { 9.0, 1.1, 0.12 } })

-- Stars only in the sky above the far ridge.
local stars = {}
for _ = 1, math.floor(W * H / 55) do
    local x = math.random(0, W - 1)
    local y = math.random(0, math.max(1, far[x] - 2))
    stars[#stars + 1] = { x = x, y = y, phase = math.random() * 6.28, speed = 0.5 + math.random() * 1.8,
                          ch = (math.random() < 0.12) and STAR or ((math.random() < 0.2) and PLUS or DOT) }
end

-- Valley lights: little clusters (villages) on the near hills.
local lights = {}
for _ = 1, math.max(3, math.floor(W / 28)) do
    local cx = math.random(2, W - 3)
    for _ = 1, math.random(3, 9) do
        local x = math.max(0, math.min(W - 1, cx + math.random(-5, 5)))
        local top = near[x] + 1
        if top < H - 1 then
            lights[#lights + 1] = { x = x, y = math.random(top, math.min(H - 1, top + 3)), on = math.random() < 0.7 }
        end
    end
end

local moonX, moonY, moonR = math.floor(W * 0.78), math.floor(H * 0.16), math.max(3, math.floor(H * 0.08))
local meteor = nil
local t, timer = 0, ly.clock()

local function update()
    t = t + 1 / FPS
    for _, l in ipairs(lights) do       -- a light switches every ~40 s on average
        if math.random() < 1 / (40 * FPS) then l.on = not l.on end
    end
    if not meteor and math.random() < 1 / (25 * FPS) then
        meteor = { x = math.random(0, math.floor(W * 0.6)), y = math.random(0, math.floor(H * 0.25)), life = 14 }
    elseif meteor then
        meteor.x, meteor.y, meteor.life = meteor.x + 2, meteor.y + 1, meteor.life - 1
        if meteor.life <= 0 then meteor = nil end
    end
end

function draw()
    local now = ly.clock()
    while now - timer >= STEP do
        update()
        timer = timer + STEP
    end

    ly.putRect(SPACE, 0, SKY, 0, 0, W, H)

    for _, s in ipairs(stars) do
        local b = 110 + 145 * (0.5 + 0.5 * math.sin(t * s.speed + s.phase))
        ly.putCell(s.ch, gray(b), SKY, s.x, s.y)
    end

    -- Moon: a filled circle (cells are about twice as tall as wide).
    for dy = -moonR, moonR do
        for dx = -moonR * 2, moonR * 2 do
            if (dx / 2) ^ 2 + dy ^ 2 <= (moonR - 0.4) ^ 2 + 0.6 then   -- no one-cell spikes at the poles
                local x, y = moonX + dx, moonY + dy
                if x >= 0 and x < W and y >= 0 and y < H then ly.putCell(SPACE, 0, MOON, x, y) end
            end
        end
    end

    if meteor then
        for i = 0, 3 do
            local x, y = meteor.x - i * 2, meteor.y - i
            if x >= 0 and x < W and y >= 0 and y < H then ly.putCell(i == 0 and STAR or DOT, gray(255 - i * 60), SKY, x, y) end
        end
    end

    for x = 0, W - 1 do
        if far[x] < H then ly.putRect(SPACE, 0, FAR, x, math.max(0, far[x]), 1, H - math.max(0, far[x])) end
        if near[x] < H then ly.putRect(SPACE, 0, NEAR, x, math.max(0, near[x]), 1, H - math.max(0, near[x])) end
    end

    for _, l in ipairs(lights) do
        ly.putCell(DOT, l.on and LIGHT or LIGHT_DIM, NEAR, l.x, l.y)
    end
end
