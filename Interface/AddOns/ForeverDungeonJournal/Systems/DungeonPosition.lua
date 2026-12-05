















local FDJ = _G.ForeverDungeonJournal_NS
if not FDJ then return end

local ANCHORS = {
    { 26, 6341.4, 557.7, 16.3 },
    { 38, -1767.6, 3263.9, 4.9 },
    { 41, -4373.8, 3338.6, 12.3 },
    { 73, -6761.8, 772.0, 88.9 },
    { 30, -5407.7, -2414.3, 90.3 },
    { 32, -3825.4, -4516.6, 10.4 },
    { 67, 2271.1, -5340.8, 87.1 },
    { 65, 6205.9, -1949.6, 571.3 },
    { 559, 5283.2, -3306.7, 1658.9 },
}
local OLD = 10
local MAX_MISS = 15

local state = { readings = {}, index = 0 }
local view
local dot
local kept, keptAlpha








local giveBackLater, HookDetails = false, nil
local function QuestDetailsOpen()
    local f = _G.QuestMapFrame
    local d = f and f.DetailsFrame
    return d and d.IsShown and d:IsShown() and true or false
end
local last = {}

local function Available()
    return type(C_SuperTrack) == "table" and type(C_SuperTrack.SetSuperTrackedMapPin) == "function"
        and type(C_Navigation) == "table" and type(C_Navigation.GetDistance) == "function"
end

local function PinType()
    return (Enum and Enum.SuperTrackingMapPinType and Enum.SuperTrackingMapPinType.TaxiNode) or 2
end


local function Solve(points, x, y, z)
    if #points < 4 then return nil end
    local function Miss(px, py, pz)
        local sum = 0
        for _, p in ipairs(points) do
            local e = math.sqrt((px - p[1]) ^ 2 + (py - p[2]) ^ 2 + (pz - p[3]) ^ 2) - p[4]
            sum = sum + e * e
        end
        return sum
    end
    local miss = Miss(x, y, z)
    local damp = 0.001
    for _ = 1, 80 do

        local m = { 0, 0, 0, 0, 0, 0, 0, 0, 0 }
        local r = { 0, 0, 0 }
        for _, p in ipairs(points) do
            local dx, dy, dz = x - p[1], y - p[2], z - p[3]
            local len = math.sqrt(dx * dx + dy * dy + dz * dz)
            if len < 0.001 then len = 0.001 end
            local g = { dx / len, dy / len, dz / len }
            local e = len - p[4]
            for a = 1, 3 do
                r[a] = r[a] + g[a] * e
                for b = 1, 3 do m[(a - 1) * 3 + b] = m[(a - 1) * 3 + b] + g[a] * g[b] end
            end
        end
        m[1], m[5], m[9] = m[1] * (1 + damp) + 1e-9, m[5] * (1 + damp) + 1e-9, m[9] * (1 + damp) + 1e-6
        local det = m[1] * (m[5] * m[9] - m[6] * m[8]) - m[2] * (m[4] * m[9] - m[6] * m[7]) + m[3] * (m[4] * m[8] - m[5] * m[7])
        if math.abs(det) < 1e-18 then return nil end
        local sx = (r[1] * (m[5] * m[9] - m[6] * m[8]) - m[2] * (r[2] * m[9] - m[6] * r[3]) + m[3] * (r[2] * m[8] - m[5] * r[3])) / det
        local sy = (m[1] * (r[2] * m[9] - m[6] * r[3]) - r[1] * (m[4] * m[9] - m[6] * m[7]) + m[3] * (m[4] * r[3] - r[2] * m[7])) / det
        local sz = (m[1] * (m[5] * r[3] - r[2] * m[8]) - m[2] * (m[4] * r[3] - r[2] * m[7]) + r[1] * (m[4] * m[8] - m[5] * m[7])) / det
        local nx, ny, nz = x - sx, y - sy, z - sz
        local now = Miss(nx, ny, nz)
        if now < miss then
            x, y, z, miss = nx, ny, nz, now
            damp = math.max(damp / 3, 1e-7)
            if math.abs(sx) + math.abs(sy) + math.abs(sz) < 0.01 then break end
        else
            damp = damp * 4
            if damp > 1e6 then break end
        end
    end
    return x, y, z, math.sqrt(miss / #points)
end
FDJ.DungeonPosSolve = Solve












local GLIDE = 0.12
local function SolveMoving(points, x, y, z, now)
    if #points < 8 then return nil end
    local vx, vy = 0, 0
    for _ = 1, 10 do
        local m, r = {}, { 0, 0, 0, 0, 0 }
        for i = 1, 25 do m[i] = 0 end
        for _, p in ipairs(points) do
            local tau = (tonumber(p[5]) or now) - now
            local dx, dy, dz = x + vx * tau - p[1], y + vy * tau - p[2], z - p[3]
            local len = math.sqrt(dx * dx + dy * dy + dz * dz)
            if len < 0.001 then len = 0.001 end
            local g = { dx / len, dy / len, dz / len, dx / len * tau, dy / len * tau }
            local e = p[4] - len
            for a = 1, 5 do
                r[a] = r[a] + g[a] * e
                for b = 1, 5 do m[(a - 1) * 5 + b] = m[(a - 1) * 5 + b] + g[a] * g[b] end
            end
        end
        m[1], m[7], m[13], m[19], m[25] = m[1] + 1e-9, m[7] + 1e-9, m[13] + 1e-6, m[19] + 1e-9, m[25] + 1e-9

        for c = 1, 5 do
            local best = c
            for k = c + 1, 5 do
                if math.abs(m[(k - 1) * 5 + c]) > math.abs(m[(best - 1) * 5 + c]) then best = k end
            end
            if math.abs(m[(best - 1) * 5 + c]) < 1e-15 then return nil end
            if best ~= c then
                for b = 1, 5 do m[(c - 1) * 5 + b], m[(best - 1) * 5 + b] = m[(best - 1) * 5 + b], m[(c - 1) * 5 + b] end
                r[c], r[best] = r[best], r[c]
            end
            for k = c + 1, 5 do
                local f = m[(k - 1) * 5 + c] / m[(c - 1) * 5 + c]
                for b = c, 5 do m[(k - 1) * 5 + b] = m[(k - 1) * 5 + b] - f * m[(c - 1) * 5 + b] end
                r[k] = r[k] - f * r[c]
            end
        end
        local step = {}
        for c = 5, 1, -1 do
            local sum = r[c]
            for b = c + 1, 5 do sum = sum - m[(c - 1) * 5 + b] * step[b] end
            step[c] = sum / m[(c - 1) * 5 + c]
        end
        x, y, z, vx, vy = x + step[1], y + step[2], z + step[3], vx + step[4], vy + step[5]
        if math.abs(step[1]) + math.abs(step[2]) + math.abs(step[3]) + math.abs(step[4]) + math.abs(step[5]) < 0.001 then break end
    end
    if x ~= x or y ~= y or vx ~= vx or vy ~= vy or vx * vx + vy * vy > 3600 then return nil end
    return x, y
end
FDJ.DungeonPosSolveMoving = SolveMoving



local corners = {}
local function Corners(uiMapID)
    if corners[uiMapID] ~= nil then return corners[uiMapID] or nil end
    local out = false
    if C_Map and type(C_Map.GetWorldPosFromMapPos) == "function" and type(CreateVector2D) == "function" then
        local function At(u, v)
            local ok, _, pos = pcall(C_Map.GetWorldPosFromMapPos, uiMapID, CreateVector2D(u, v))
            if not ok or type(pos) ~= "table" then return nil end
            local x, y = pos.x, pos.y
            if (x == nil or y == nil) and pos.GetXY then x, y = pos:GetXY() end
            return tonumber(x), tonumber(y)
        end
        local x0, y0 = At(0, 0)
        local x1, y1 = At(1, 0)
        local x2, y2 = At(0, 1)
        if x0 and x1 and x2 then
            local ax, ay, bx, by = x1 - x0, y1 - y0, x2 - x0, y2 - y0
            local det = ax * by - ay * bx
            if math.abs(det) > 1e-6 then out = { x0, y0, ax, ay, bx, by, det } end
        end
    end
    corners[uiMapID] = out
    return out or nil
end









local MEASURED = {
    [213] = { 0.616315, -0.001246546, 0.078312, -0.002005860 },




    ["Hall of Thanes|1"] = { 0.512185, -0.001194136, 0.774060, -0.001747679 },











    ["City of Dalaran|1"] = { 1.284702, -0.000801526, -0.149176, -0.001203416, -0.002121127, 0.003184757 },








    ["City of Dalaran|2"] = { 0.717061, -0.000949088, 1.077767, -0.001424983, 0.000390159, -0.000585807 },











    ["Krol'dok Stronghold|1"] = { -1.847957, -0.000553031, -5.491856, -0.000829134 },
    ["Ruins of Lordaeron|1"] = { 0.762644, -0.000984826, 2.926303, -0.001509147 },





    ["Zul'Farrak|1"] = { 1.154404, -0.000710574, 2.160130, -0.001049833 },












    [235] = { 0.700051, -0.000789798, 1.233409, -0.001184532 },








    [236] = { 1.177554, -0.001751715, 0.564715, -0.002627554 },





    [238] = { 1.443031, -0.001346712, 0.499875, -0.002020137 },
    [237] = { 1.541263, -0.002175831, 0.563394, -0.003263879 },
    [239] = { -0.127848, -0.001258969, 0.478035, -0.001888473 },
    [240] = { 0.121488, -0.000988726, 0.685147, -0.001483170 },







    [280] = { 0.151214, -0.001018918, 1.834653, -0.001528446 },
    [281] = { 0.291050, -0.000608476, 0.810508, -0.000912775 },



















    [226] = { 0.636090, -0.001351477, -0.386906, -0.002027063 },
    [227] = { 0.925068, -0.001393683, -0.472835, -0.002090430 },













    [228] = { 0.872702, -0.001212097, -0.738601, -0.001818013 },








    [229] = { 1.106294, -0.001185629, -0.667236, -0.001778349 },






    [318] = { -3.082887, -0.001031211, 6.441311, -0.001546849 },






    [225] = { 0.498921, -0.002701747, 0.883551, -0.004052627 },












    [291] = { -0.416956, -0.001792928, 0.088020, -0.002689476 },
    [292] = { -1.081451, -0.002056849, 0.196206, -0.003085225 },







    [230] = { 0.724228, -0.001122364, 0.333675, -0.001683409 },





    [231] = { 1.153711, -0.002222040, 0.835233, -0.003333080 },














    [221] = { 0.570169, -0.001159807, -0.172379, -0.001739743 },
    [222] = { 0.348806, -0.001113531, -0.554957, -0.001670213 },




    [223] = { 0.034360, -0.003340449, -3.382443, -0.005010570 },






    [279] = { 0.595732, -0.001059320, 0.340089, -0.001589070 },









































    ["Shaper's Terrace|1"] = { -0.525626, -0.000783507, -5.810949, -0.001097499 },
    ["Excavation Site: Wetlands|1"] = { -1.663491, -0.001058842, -5.414404, -0.001523783 },






    [301] = { 2.837657, -0.001382538, 4.862548, -0.002073891 },








    [317] = { -4.105180, -0.001411056, 8.065143, -0.002116511 },








    [302] = { 2.517811, -0.001602642, 4.886605, -0.002403921 },









    [303] = { -0.504720, -0.003118601, 1.434904, -0.004677975 },







    ["The Drowned City|1"] = { 2.095837, -0.000568143, -10.813318, -0.000852161 },








    ["The Drowned City|2"] = { 27.699431, -0.001384057, -20.647235, -0.002075091, 0.001737389, -0.002604738 },















    [304] = { 0.094549, -0.001602860, 4.837451, -0.002404235 },






    [306] = { 0.799538, -0.003282652, 1.544097, -0.004923953 },




    [307] = { 0.705108, -0.002248385, 1.135527, -0.003372553 },







    [309] = { 0.727300, -0.002248385, 0.854348, -0.003372553 },











    ["Alcaz Prison|1"] = { -26.853731, -0.000035284, -13.549990, -0.000052871, -0.003103648, 0.004653216 },
    ["Alcaz Prison|2"] = { -26.841864, -0.000035284, -13.551649, -0.000052871, -0.003103648, 0.004653216 },








    ["Sunken Temple|1"] = { 0.639636, -0.001442548, -0.554423, -0.002163850 },
}



local BY_HEIGHT = {
    ["Dire Maul: East"] = { { floor = 1, zMin = -25 }, { floor = 2 } },
}











local PART_AREA = {
}
local STAY, CONFIRM = 4, 3
local shownPart, nextPart = {}, {}


local function ByHeight(key, list, x, y, z, areas, extra)
    extra = extra or 0
    local function Fits(i, give)
        local a = areas and areas[i]


        local ag = (list[i].areaStay or 0) * ((give > 0 and 1) or (give < 0 and -1) or 0)
        if a and (not x or x < a.x[1] - ag or x > a.x[2] + ag or y < a.y[1] - ag or y > a.y[2] + ag) then return false end


        if a and a.past and (x - a.past[1]) * a.past[3] + (y - a.past[2]) * a.past[4] < -ag then return false end

        if list[i].sub and (type(GetSubZoneText) ~= "function" or GetSubZoneText() ~= list[i].sub) then return false end
        local top = list[i].zMax or (list[i - 1] and list[i - 1].zMin)
        local bottom = list[i].zMin or (list[i - 1] and list[i - 1].zMax)
        if (top or bottom) and not z then return false end
        if top and z >= top + give then return false end
        if bottom and z < bottom - give then return false end
        return true
    end
    local now = shownPart[key]

    if now and list[now] and Fits(now, (list[now].stay or STAY) + extra) then






        local over
        for i = 1, now - 1 do
            if Fits(i, -((list[i].stay or STAY) + extra)) then over = i break end
        end
        if not over then
            nextPart[key] = nil
            return list[now]
        end
    end
    local want
    for i = 1, #list do
        if Fits(i, 0) then want = i break end
    end
    want = want or #list
    if now and list[now] and want ~= now then
        local ask = nextPart[key]
        if ask and ask.i == want then ask.n = ask.n + 1 else ask = { i = want, n = 1 } nextPart[key] = ask end
        if ask.n < (list[want].confirm or CONFIRM) then return list[now] end
    end
    nextPart[key] = nil
    shownPart[key] = want
    return list[want]
end













local LEVEL_BY_PLACE = {
    ["The Deadmines"] = { list = { { floor = 1, zMin = 35 }, { floor = 2 } }, areas = { { x = { -400, 100 }, y = { -640, -200 } } } },





    ["Uldaman"] = { list = { { floor = 2, zMax = -40 }, { floor = 1 } }, areas = { { x = { 40, 160 }, y = { 190, 315 } } } },





















    ["Blackfathom Deeps"] = {
        list = { { floor = 3 }, { floor = 3 }, { floor = 3, zMax = -50 }, { floor = 2, zMin = -1000, zMax = 1000 }, { floor = 2, zMin = -1000, zMax = 1000 }, { floor = 1 } },
        areas = { { x = { -766, -602 }, y = { -360, -131 } }, { x = { -801, -766 }, y = { -182, -130 } }, { x = { -880, -690 }, y = { -220, -90 } }, { x = { -720, -440 }, y = { -120, 0 } }, { x = { -900, -660 }, y = { -560, 80 } } },
    },












    ["Dire Maul: West"] = {
        list = { { floor = 3, zMin = -1000, zMax = -36 }, { floor = 3, zMin = -1000, zMax = -14 }, { floor = 3, zMin = -1000, zMax = 1000 }, { zMin = -1000, zMax = 1000 } },
        areas = { { x = { -2000, 2000 }, y = { -2000, 3000 } }, { x = { -2000, 2000 }, y = { 509, 3000 } }, { x = { -2000, 2000 }, y = { 615, 3000 } } },
    },




































    ["Gnomeregan"] = {
        list = { { floor = 4, zMin = -1000, zMax = -268, stay = 3 }, { floor = 4, zMin = -1000, zMax = -268, stay = 3 }, { floor = 4, zMin = -1000, zMax = -290, stay = 3 }, { floor = 3, zMin = -1000, zMax = -248, stay = 3 }, { floor = 2, zMin = -1000, zMax = 1000 }, { floor = 1, zMin = -1000, zMax = 1000 }, { floor = 2, zMin = -1000, zMax = -198, stay = 2 }, { floor = 2, zMin = -1000, zMax = -203 }, { floor = 1, zMin = -1000, zMax = 1000 } },
        areas = { { x = { -2000, -650 }, y = { 480, 2000 } }, { x = { -2000, 2000 }, y = { 580, 2000 } }, { x = { -2000, -740 }, y = { 260, 480 } }, { x = { -2000, 2000 }, y = { -2000, 2000 } }, { x = { -2000, 2000 }, y = { 260, 2000 } }, { x = { -2000, 2000 }, y = { -2000, -60 } }, { x = { -600, -490 }, y = { 80, 180 } }, { x = { -2000, 2000 }, y = { -2000, 2000 } } },
    },


















    ["City of Dalaran"] = {
        list = { { floor = 1, zMin = 70, zMax = 103, stay = 1, areaStay = 2, confirm = 1 }, { floor = 2, zMin = 80, zMax = 1000, stay = 1, areaStay = 2, confirm = 1 },
            { floor = 2, zMin = 80, zMax = 1000, stay = 2 }, { floor = 1, zMin = -1000, zMax = 1000 } },
        areas = { { x = { 110, 156.7 }, y = { 255, 305 } }, { x = { 156.7, 200 }, y = { 255, 305 } } },
    },


















    ["The Drowned City"] = {
        current = true,
        list = { { floor = 2, zMin = -1000, zMax = -45, stay = 1, areaStay = 1, confirm = 1 }, { floor = 1, zMin = -1000, zMax = 1000, stay = 1, areaStay = 1, confirm = 1 },
            { floor = 2, zMin = -1000, zMax = -45, stay = 1, areaStay = 1, confirm = 1 }, { floor = 1, zMin = -1000, zMax = 1000, stay = 1, areaStay = 1, confirm = 1 },
            { floor = 2, zMin = -1000, zMax = -40, stay = 3 }, { floor = 1, zMin = -1000, zMax = 1000 } },
        areas = {

            { x = { -13425, -13370 }, y = { 2670, 2730 }, past = { -13401.7, 2698.9, -0.63, -0.78 } },
            { x = { -13425, -13370 }, y = { 2670, 2730 }, past = { -13401.7, 2698.9, 0.63, 0.78 } },

            { x = { -13740, -13640 }, y = { 2630, 2700 }, past = { -13660.8, 2659.0, 0.925, -0.379 } },
            { x = { -13740, -13640 }, y = { 2630, 2700 }, past = { -13660.8, 2659.0, -0.925, 0.379 } },

            { x = { -13695, -13405 }, y = { 2565, 2720 } },
        },
    },
    ["Maraudon"] = {
        list = { { floor = 2, zMin = -1000, zMax = 1000 }, { floor = 2, zMin = -1000, zMax = 1000 }, { floor = 2, zMin = -1000, zMax = -72 }, { floor = 1, zMin = -1000, zMax = 1000 } },
        areas = { { x = { -2000, 546 }, y = { -2000, 2000 } }, { x = { 546, 900 }, y = { 30, 2000 } }, { x = { 546, 900 }, y = { -70, 30 } } },
    },



























    ["Scholomance"] = {
        list = { { floor = 4, zMin = -1000, zMax = 1000, confirm = 1 }, { floor = 4, zMin = -1000, zMax = 98.6 }, { floor = 2, zMin = 89.5, zMax = 112.5, stay = 1.5 }, { floor = 1, zMin = 112.5, zMax = 160, stay = 1.5 }, { floor = 2, zMin = 98.6, zMax = 112.5, stay = 1.5 }, { floor = 3, zMin = 92, zMax = 98.6, stay = 1.5 }, { zMin = -1000, zMax = 1000 } },
        areas = { { x = { 71.4, 79.4 }, y = { 132.1, 140.1 } }, { x = { 50, 82 }, y = { 128, 152 } }, { x = { 72, 288 }, y = { -107, 55 } } },
    },






    ["Alcaz Prison"] = { list = { { floor = 2, sub = "Maximum Security", confirm = 1 }, { floor = 1, confirm = 1 } } },
}
local levelNow = {}









local NEAR = {


    ["The Drowned City|2"] = {
        { x = -13401.7, y = 2698.9, du = 0.003067012, dv = -0.001285028, full = 0, r = 129 },
        { x = -13660.8, y = 2659.0, du = 0.006801082, dv = 0.004431065, full = 0, r = 64 },
        { x = -13601.8, y = 2634.8, du = -0.006700077, dv = -0.005674066, full = 0, r = 64 },
    },


    [304] = {
        { x = 1713.7, y = -363.1, du = -0.001389005, dv = 0.010642, full = 0, r = 114 },
        { x = 1815.4, y = -428.5, du = 0.000488045, dv = 0.005169094, full = 0, r = 35 },
        { x = 1850.7, y = -427.4, du = 0.001151041, dv = -0.004463002, full = 0, r = 8 },
        { x = 1856.9, y = -421.9, du = -0.000134057, dv = 0.004644053, full = 0, r = 8 },
        { x = 1925.6, y = -394.1, du = -0.001576055, dv = -0.007188029, full = 0, r = 74 },
    },


    ["The Drowned City|1"] = {
        { x = -13319.4, y = 2765.7, du = -0.002912029, dv = -0.004190029, full = 0, r = 98 },
        { x = -13323.7, y = 2864.1, du = 0.004888074, dv = -0.001354001, full = 0, r = 48 },
        { x = -13323.8, y = 2912.1, du = -0.002144049, dv = -0.005640088, full = 0, r = 48 },
    },


    [303] = {
        { x = 200.9, y = -232.9, du = 0.000847028, dv = -0.002100000, full = 0, r = 59 },
        { x = 174.4, y = -295.9, du = 0.000774089, dv = 0.000735065, full = 0, r = 50 },
        { x = 220.9, y = -315.2, du = -0.002115078, dv = 0.000358049, full = 0, r = 45 },
        { x = 265.3, y = -306.7, du = 0.001993016, dv = 0.003158010, full = 0, r = 45 },
    },


    [302] = {
        { x = 1758.8, y = 1103.1, du = -0.001400064, dv = -0.005374083, full = 0, r = 29 },
        { x = 1797.2, y = 1173.3, du = -0.001096028, dv = -0.005063000, full = 0, r = 56 },
    },


    ["City of Dalaran|2"] = {
        { x = 162.9, y = 276.5, du = -0.002536095, dv = -0.009122093, full = 0, r = 85 },
        { x = 324.8, y = 300.1, du = 0.002398007, dv = 0.006602029, full = 0, r = 84 },
    },


    ["Krol'dok Stronghold|1"] = {
        { x = -7537.9, y = -3832.0, du = -0.011825, dv = 0.010991, full = 0, r = 102 },
        { x = -7369.3, y = -3942.0, du = 0.003197011, dv = -0.006312081, full = 0, r = 184 },
        { x = -7478.5, y = -4089.9, du = 0.000204068, dv = 0.002146033, full = 0, r = 26 },
        { x = -7503.8, y = -4084.3, du = -0.000399009, dv = -0.000732035, full = 0, r = 26 },
        { x = -7548.1, y = -4199.3, du = 0.003002052, dv = -0.005163066, full = 0, r = 123 },
        { x = -7359.1, y = -4373.1, du = 0.000085086, dv = -0.005854086, full = 0, r = 165 },
        { x = -7260.6, y = -4505.4, du = 0.008418079, dv = -0.012129, full = 0, r = 165 },
        { x = -7047.2, y = -4369.9, du = -0.001746020, dv = -0.002344037, full = 0, r = 253 },
        { x = -6843.2, y = -4579.8, du = -0.000427067, dv = 0.022202, full = 0, r = 293 },
        { x = -7502.5, y = -3736.7, du = -0.000564083, dv = -0.002754049, full = 0, r = 102 },
    },


    ["City of Dalaran|1"] = {
        { x = 338.1, y = 419.7, du = -0.022006, dv = 0.027297, full = 0, r = 147 },
        { x = 243.5, y = 306.9, du = 0.024103, dv = -0.025617, full = 0, r = 97 },
        { x = 224.7, y = 175.8, du = 0.013479, dv = 0.037130, full = 0, r = 128 },
        { x = 133.8, y = 288.1, du = -0.014890, dv = -0.025514, full = 0, r = 19 },
        { x = 150.5, y = 279.9, du = -0.000792037, dv = -0.013388, full = 0, r = 19 },
    },




















    [226] = {
        { x = -497.8, y = 180.8, z = -193.8, dz = 15, du = -0.009455031, dv = 0.027060, full = 0, r = 56 },
        { x = -526.5, y = 204.6, z = -193.8, dz = 15, du = 0.001734021, dv = -0.037140, full = 0, r = 56 },
        { x = -487.3, y = 226.2, z = -172.9, dz = 15, du = 0.013233, dv = 0.019077, full = 0, r = 33 },
        { x = -508.0, y = 232.5, z = -175.6, dz = 15, du = 0.021151, dv = -0.008446007, full = 0, r = 33 },
        { x = -495.7, y = 196.4, z = -155.6, dz = 15, du = 0.011505, dv = -0.011962, full = 0, r = 53 },
    },


    [227] = {
        { x = -516.2, y = 133.6, du = 0.005701005, dv = 0.002100026, full = 0, r = 123 },
        { x = -494.9, y = 254.7, du = -0.009332008, dv = 0.003526043, full = 0, r = 123 },
        { x = -575.1, y = 370.2, du = 0.003631061, dv = -0.005626051, full = 0, r = 141 },
    },


    [228] = {
        { x = -646.0, y = 362.2, du = 0.013141, dv = -0.002828001, full = 0, r = 122 },
        { x = -751.4, y = 251.8, du = -0.000860068, dv = -0.004842080, full = 0, r = 46 },
        { x = -688.1, y = 521.9, du = -0.015890, dv = 0.008599051, full = 0, r = 111 },
        { x = -800.2, y = 315.1, du = 0.002058027, dv = -0.008659066, full = 0, r = 36 },
        { x = -753.3, y = 205.7, du = -0.009133022, dv = 0.015664, full = 0, r = 46 },
        { x = -764.9, y = 306.2, du = -0.000028017, dv = 0.001815065, full = 0, r = 36 },
        { x = -748.4, y = 428.8, du = 0.010756, dv = -0.009688, full = 0, r = 111 },
    },


    [229] = {
        { x = -693.9, y = 529.2, du = 0.000044071, dv = -0.007073021, full = 0, r = 143 },
        { x = -832.8, y = 494.3, du = -0.001832090, dv = 0.002115057, full = 0, r = 60 },
        { x = -842.4, y = 435.0, du = -0.003236006, dv = 0.008243074, full = 0, r = 60 },
        { x = -615.8, y = 691.3, du = 0.005023015, dv = -0.003285036, full = 0, r = 180 },
    },












    [291] = {
        { x = -17.7, y = -382.1, du = 0.007559006, dv = -0.005324058, full = 0, r = 25 },
        { x = -39.3, y = -378.5, du = -0.011643, dv = -0.005316098, full = 0, r = 25 },



        { x = -246.6, y = -493.4, du = -0.016241, dv = 0.000655001, full = 10, r = 40 },
    },
    [292] = {




        { x = -159.8, y = -579.8, du = 0.015664, dv = 0.001275069, full = 10, r = 40 },
        { x = -86.4, y = -942.9, du = -0.015507, dv = -0.030720, full = 25, r = 80 },
    },
    ["Zul'Farrak|1"] = {


        { x = 1750.9, y = 1144.0, du = 0.006148990, dv = 0, full = 40, r = 100 },
    },
    [240] = {









        { x = 75.5, y = -492.8, du = 0.014454, dv = 0.003858000, full = 10, r = 45 },
        { x = 36.0, y = -493.2, du = 0.012061, dv = 0.000221062, full = 10, r = 45 },
    },
    [221] = {






        { x = -632.6, y = 94.2, du = -0.000715033, dv = -0.005082063, full = 25, r = 80 },
        { x = -621.7, y = 206.8, du = -0.000621088, dv = -0.003919075, full = 25, r = 80 },
    },
    ["Shaper's Terrace|1"] = {







        { x = -5921.3, y = -975.5, du = 0.003794051, dv = 0.008555011, full = 0, r = 146 },
        { x = -5876.2, y = -873.0, du = -0.029270, dv = -0.009251003, full = 0, r = 146 },
        { x = -5680.4, y = -743.9, du = 0.029000, dv = -0.017657, full = 0, r = 305 },
        { x = -5443.7, y = -795.2, du = 0.007981061, dv = -0.022683, full = 0, r = 315 },
        { x = -5869.8, y = -1183.8, du = -0.036206, dv = -0.011962, full = 0, r = 79 },
        { x = -5926.1, y = -1222.7, du = -0.004416063, dv = 0.011177, full = 0, r = 89 },
        { x = -5953.1, y = -1473.9, du = -0.000561062, dv = 0.009971037, full = 0, r = 179 },
        { x = -5855.4, y = -1737.2, du = 0.010642, dv = -0.012683, full = 0, r = 187 },
        { x = -5528.2, y = -1327.5, du = -0.003920007, dv = 0.044832, full = 0, r = 359 },
        { x = -5841.3, y = -1594.1, du = 0.011240, dv = -0.008759011, full = 0, r = 187 },
        { x = -6033.3, y = -1585.9, du = -0.003588006, dv = 0.050883, full = 0, r = 179 },
        { x = -5821.3, y = -1116.0, du = -0.005278066, dv = 0.041672, full = 0, r = 108 },
        { x = -5811.1, y = -1199.5, du = -0.016045, dv = -0.023221, full = 0, r = 79 },
        { x = -5800.7, y = -1284.5, du = -0.008773086, dv = -0.055974, full = 0, r = 111 },
    },
    ["Excavation Site: Wetlands|1"] = {




        { x = -3698.4, y = -2355.7, du = 0.058020, dv = 0.037392, full = 10, r = 128 },
        { x = -3823.2, y = -2057.7, du = 0.045611, dv = -0.060707, full = 10, r = 86 },
        { x = -3886.6, y = -1856.2, du = -0.004161233, dv = -0.022955, full = 10, r = 82 },
        { x = -3862.1, y = -1639.6, du = 0.010642, dv = -0.004933926, full = 10, r = 283 },
        { x = -3998.7, y = -1905.9, du = -0.030123, dv = 0.008916902, full = 10, r = 159 },
        { x = -3862.5, y = -1914.2, du = 0.015030, dv = 0.013141, full = 10, r = 82 },
        { x = -3864.2, y = -2005.8, du = -0.028068, dv = 0.016170, full = 10, r = 86 },
        { x = -3764.1, y = -2140.6, du = -0.010386, dv = 0.015779, full = 10, r = 98 },
        { x = -3744.0, y = -2212.9, du = -0.025713, dv = 0.007423983, full = 10, r = 68 },
        { x = -3719.3, y = -2259.4, du = 0.004621767, dv = -0.034855, full = 10, r = 68 },
    },


    [306] = {
        { x = 201.2, y = 61.5, du = -0.000354413, dv = -0.014406, full = 0, r = 39 },
        { x = 238.2, y = 50.7, du = -0.001608132, dv = -0.001506173, full = 0, r = 39 },
    },


    [307] = {
        { x = 279.1, y = 154.6, du = 0.000592377, dv = 0.001752566, full = 0, r = 75 },
        { x = 262.1, y = 63.5, du = -0.000635651, dv = 0.000119101, full = 0, r = 67 },
    },


    ["Alcaz Prison|1"] = {
        { x = -8790.0, y = 2932.8, du = -0.007454093, dv = -0.006098024, full = 0, r = 94 },
    },
    ["Alcaz Prison|2"] = {
        { x = -8807.9, y = 2931.8, du = -0.000211685, dv = -0.000632233, full = 0, r = 35 },
    },


    ["Sunken Temple|1"] = {
        { x = -406.7, y = 131.5, du = 0.000859103, dv = -0.001814846, full = 0, r = 71 },
        { x = -405.4, y = 60.7, du = 0.000426735, dv = -0.001101832, full = 0, r = 70 },
        { x = -445.4, y = 3.7, du = -0.001198777, dv = 0.002644594, full = 0, r = 30 },
        { x = -509.1, y = 8.1, du = -0.001951443, dv = 0.002107042, full = 0, r = 45 },
        { x = -467.6, y = 24.3, du = -0.000081515, dv = -0.000394021, full = 0, r = 30 },
    },





    [318] = {
        { x = 3609.0, y = -3649.8, du = 0.004673175, dv = -0.020059, full = 0, r = 36 },
        { x = 3725.7, y = -3600.1, du = 0.007224312, dv = -0.009015756, full = 0, r = 122 },
        { x = 3847.9, y = -3596.6, du = 0.005133592, dv = -0.009590798, full = 0, r = 55 },


        { x = 3965.4, y = -3392.9, du = 0.012713, dv = 0.000064006, full = 0, r = 81 },
    },
}






local function Calibrated(name)
    if not name then return false end
    if BY_HEIGHT[name] then return true end
    local data = FDJ.DUNGEON_MAPS and FDJ.DUNGEON_MAPS[name]
    for i, fd in ipairs((data and data.floors) or {}) do
        if MEASURED[tostring(name) .. "|" .. i] or (tonumber(fd.uiMapID) and MEASURED[tonumber(fd.uiMapID)]) then return true end
    end
    return false
end
FDJ.DungeonPosHas = Calibrated
local function Nudge(key, x, y, u, v, z)
    local list = NEAR[key]
    if not list or not u then return u, v end
    local su, sv, sw = 0, 0, 0
    for _, n in ipairs(list) do
        local d = math.sqrt((x - n.x) ^ 2 + (y - n.y) ^ 2)
        local full = n.full or 0
        if d < n.r then
            local t = d <= full and 0 or (d - full) / (n.r - full)
            local w = 1 - t * t * (3 - 2 * t)

            if n.z and n.dz then
                local h = z and math.abs(z - n.z) / n.dz or 1
                w = h >= 1 and 0 or w * (1 - h * h * (3 - 2 * h))
            end
            su, sv, sw = su + w * n.du, sv + w * n.dv, sw + w
        end
    end
    if sw > 1 then su, sv = su / sw, sv / sw end
    return u + su, v + sv
end












local PATHS = {
    [226] = {
        world = { { -495.7, 196.4, -155.6 }, { -487.3, 226.2, -172.9 }, { -508.0, 232.5, -175.6 }, { -526.5, 204.6, -193.8 } },
        map = { { 0.3822, 0.6060 }, { 0.3452, 0.6144 }, { 0.3414, 0.6399 }, { 0.3590, 0.6565 } },
        near = 6, far = 12, zNear = 8, zFar = 16,
    },
}
local function PathSnap(key, x, y, z, u, v)
    local path = PATHS[key]
    if not (path and u and z) then return u, v end
    if not path.ws then
        local function Curve(P, dim)
            local n, Q, out = #P, {}, {}
            Q[1] = {}
            for d = 1, dim do Q[1][d] = 2 * P[1][d] - P[2][d] end
            for i = 1, n do Q[i + 1] = P[i] end
            Q[n + 2] = {}
            for d = 1, dim do Q[n + 2][d] = 2 * P[n][d] - P[n - 1][d] end
            for k = 2, n do
                local p0, p1, p2, p3 = Q[k - 1], Q[k], Q[k + 1], Q[k + 2]
                for i = 0, 23 do
                    local t = i / 24
                    local pt = {}
                    for d = 1, dim do
                        pt[d] = 0.5 * (2 * p1[d] + (p2[d] - p0[d]) * t + (2 * p0[d] - 5 * p1[d] + 4 * p2[d] - p3[d]) * t * t
                            + (3 * p1[d] - p0[d] - 3 * p2[d] + p3[d]) * t * t * t)
                    end
                    out[#out + 1] = pt
                end
            end
            out[#out + 1] = { unpack(P[n]) }
            return out
        end
        path.ws, path.ms = Curve(path.world, 3), Curve(path.map, 2)
    end
    local ws, ms = path.ws, path.ms
    local bd, bi, bt
    for i = 1, #ws - 1 do
        local a, b = ws[i], ws[i + 1]
        local ax, ay = b[1] - a[1], b[2] - a[2]
        local len = ax * ax + ay * ay
        local t = len > 0 and math.max(0, math.min(1, ((x - a[1]) * ax + (y - a[2]) * ay) / len)) or 0
        local dx, dy = x - (a[1] + t * ax), y - (a[2] + t * ay)
        local d = math.sqrt(dx * dx + dy * dy)
        if not bd or d < bd then bd, bi, bt = d, i, t end
    end
    local zexp = ws[bi][3] + bt * (ws[bi + 1][3] - ws[bi][3])
    local function Fade(lo, hi, q)
        if q <= lo then return 1 end
        if q >= hi then return 0 end
        local f = (q - lo) / (hi - lo)
        return 1 - f * f * (3 - 2 * f)
    end
    local w = Fade(path.near, path.far, bd) * Fade(path.zNear, path.zFar, math.abs(z - zexp))
    if w <= 0 then return u, v end
    local pu = ms[bi][1] + bt * (ms[bi + 1][1] - ms[bi][1])
    local pv = ms[bi][2] + bt * (ms[bi + 1][2] - ms[bi][2])
    return u + (pu - u) * w, v + (pv - v) * w
end
local function OnMap(uiMapID, x, y, z)
    local m = MEASURED[uiMapID]
    if m and m.parts then
        local part = ByHeight(uiMapID, m.parts, x, y, z, PART_AREA[uiMapID])
        m = part and part.m
    end
    if m then
        local u, v = Nudge(uiMapID, x, y, m[1] + m[2] * y + (m[5] or 0) * x, m[3] + m[4] * x + (m[6] or 0) * y, z)
        return PathSnap(uiMapID, x, y, z, u, v)
    end
    if type(uiMapID) ~= "number" then return nil end
    local c = Corners(uiMapID)
    if not c then return nil end
    local px, py = x - c[1], y - c[2]
    return Nudge(uiMapID, x, y, (px * c[6] - py * c[5]) / c[7], (c[3] * py - c[4] * px) / c[7], z)
end
FDJ.DungeonPosOnMap = OnMap

local function Keep()
    if kept then return end
    kept = {}
    local ST = C_SuperTrack
    if ST.GetSuperTrackedMapPin then
        local ok, kind, id = pcall(ST.GetSuperTrackedMapPin)
        if ok then kept.kind, kept.id = kind, id end
    end
    if ST.GetSuperTrackedQuestID then
        local ok, quest = pcall(ST.GetSuperTrackedQuestID)
        if ok then kept.quest = quest end
    end
    if ST.IsSuperTrackingUserWaypoint then
        local ok, on = pcall(ST.IsSuperTrackingUserWaypoint)
        if ok then kept.waypoint = on end
    end
    local marker = _G.SuperTrackedFrame
    if marker and marker.GetAlpha and marker.SetAlpha then
        keptAlpha = marker:GetAlpha() or 1
        marker:SetAlpha(0)
    end
end
local function GiveBack()
    if QuestDetailsOpen() then
        giveBackLater = true
        if HookDetails then HookDetails() end
        return
    end
    giveBackLater = false
    local ST = C_SuperTrack
    if kept and ST then
        if ST.ClearSuperTrackedMapPin then pcall(ST.ClearSuperTrackedMapPin) end
        if kept.kind and kept.id then pcall(ST.SetSuperTrackedMapPin, kept.kind, kept.id) end
        if kept.quest and kept.quest ~= 0 and ST.SetSuperTrackedQuestID then pcall(ST.SetSuperTrackedQuestID, kept.quest) end
        if kept.waypoint and ST.SetSuperTrackedUserWaypoint then pcall(ST.SetSuperTrackedUserWaypoint, true) end
    end
    kept = nil
    local marker = _G.SuperTrackedFrame
    if keptAlpha ~= nil and marker and marker.SetAlpha then marker:SetAlpha(keptAlpha) end
    keptAlpha = nil
end

local function Dot(holder)
    if not dot then
        dot = CreateFrame("Frame", nil, holder)
        dot:SetSize(16, 16)
        dot.edge = dot:CreateTexture(nil, "OVERLAY", nil, 1)
        dot.edge:SetAllPoints()
        dot.edge:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
        dot.edge:SetVertexColor(0, 0, 0, 1)
        dot.fill = dot:CreateTexture(nil, "OVERLAY", nil, 2)
        dot.fill:SetPoint("TOPLEFT", 2, -2)
        dot.fill:SetPoint("BOTTOMRIGHT", -2, 2)
        dot.fill:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
        local r, g, b = 1, 1, 1
        if type(UnitClass) == "function" and RAID_CLASS_COLORS then
            local ok, _, token = pcall(UnitClass, "player")
            local color = ok and token and RAID_CLASS_COLORS[token]
            if color then r, g, b = color.r, color.g, color.b end
        end
        dot.fill:SetVertexColor(r, g, b, 1)
    end
    if dot:GetParent() ~= holder then dot:SetParent(holder) end
    dot:SetFrameLevel(holder:GetFrameLevel() + 40)
    return dot
end











local function LevelHeight(now, z, miss, full)
    local h = state.zHist or {}
    state.zHist = h
    if full then h[#h + 1] = { at = now, z = z } end
    while h[1] and now - h[1].at > 4 do table.remove(h, 1) end
    local moving = miss > 0.6
    if not moving and type(GetUnitSpeed) == "function" then



        local ok, speed = pcall(GetUnitSpeed, "player")
        if ok and not (type(issecretvalue) == "function" and issecretvalue(speed)) then
            moving = (tonumber(speed) or 0) > 0
        end
    end
    if not moving then return z, 0 end
    if not h[1] or now - h[1].at < 2 then return nil end
    local sum = 0
    for _, e in ipairs(h) do sum = sum + e.z end
    return sum / #h, 2
end

local driver = CreateFrame("Frame")
driver:Hide()
local running = false


local detailsHooked = false
HookDetails = function()
    if detailsHooked then return end
    local f = _G.QuestMapFrame
    local d = f and f.DetailsFrame
    if not (d and d.HookScript) then return end
    detailsHooked = true
    d:HookScript("OnHide", function()

        local function later()
            if giveBackLater and not running and not QuestDetailsOpen() then GiveBack() end
        end
        if C_Timer and C_Timer.After then C_Timer.After(0, later) else later() end
    end)
end

local function Stop()
    if not running then return end
    running = false
    driver:Hide()
    GiveBack()
    if dot then dot:Hide() end
    state = { readings = {}, index = 0 }
    shownPart, nextPart = {}, {}
    levelNow = {}
end



local function Floor()
    if not view or not view.holder or not view.holder.IsVisible or not view.holder:IsVisible() then return nil end
    if type(IsInInstance) ~= "function" or not IsInInstance() then return nil end
    local here = FDJ.CurrentDungeon and FDJ.CurrentDungeon() or nil
    if not here or here ~= view.name then


        local id = type(GetInstanceInfo) == "function" and select(8, GetInstanceInfo()) or nil
        local wings = FDJ.RunLogWingGroups and FDJ.RunLogWingGroups[tonumber(id) or -1]
        local ours = false
        for _, wing in ipairs(type(wings) == "table" and wings or {}) do
            if wing == view.name then ours = true end
        end
        if not ours then return nil end
    end
    if not Calibrated(view.name) then return nil end

    if FDJ.dungeonMapBoth and FDJ.dungeonMapBoth.fdjName == view.name then
        return BY_HEIGHT[view.name] and "both" or nil
    end
    local key = tostring(view.name) .. "|" .. tostring(view.floor or 1)
    if MEASURED[key] then return key end
    local data = FDJ.DUNGEON_MAPS and FDJ.DUNGEON_MAPS[view.name]
    local floor = data and type(data.floors) == "table" and data.floors[view.floor or 1]
    return floor and tonumber(floor.uiMapID) or nil
end







local SETTLE, WAIT = 0.1, 0.8
local MIN_SHOWN = 6
local shownFor
driver:SetScript("OnUpdate", function(_, elapsed)
    local uiMapID = Floor()
    if not uiMapID and not state.probe then Stop() return end
    local now = (GetTime and GetTime()) or 0

    if dot and state.gu and state.du and view and view.holder and dot:IsShown() and dot:GetParent() == view.holder then
        local k = math.min(1, (tonumber(elapsed) or 0) / GLIDE)
        state.du = state.du + (state.gu - state.du) * k
        state.dv = state.dv + (state.gv - state.dv) * k
        dot:ClearAllPoints()
        dot:SetPoint("CENTER", view.holder, "TOPLEFT", state.du * view.w, -state.dv * view.h)
    end
    if QuestDetailsOpen() then return end
    local anchor = ANCHORS[state.index]
    local nextOne = anchor == nil
    if anchor then
        local waited = now - (state.switched or now)
        local ok, d = pcall(C_Navigation.GetDistance)
        d = ok and tonumber(d) or nil
        if type(issecretvalue) == "function" and issecretvalue(d) then d = nil end
        if waited >= SETTLE and d and d > 0 and d ~= state.lastValue then
            state.readings[state.index] = { d = d, at = now }
            nextOne = true
        elseif waited > WAIT then
            state.readings[state.index] = nil
            nextOne = true
        end
    end
    if not nextOne then return end
    if state.probe then state.probe.steps = state.probe.steps + 1 end







    do
        local okB, before = pcall(C_Navigation.GetDistance)
        before = okB and tonumber(before) or nil
        if type(issecretvalue) == "function" and issecretvalue(before) then before = nil end
        state.lastValue = before
    end
    state.index = (state.index % #ANCHORS) + 1
    state.switched = now
    pcall(C_SuperTrack.SetSuperTrackedMapPin, PinType(), ANCHORS[state.index][1])

    local points = {}
    for i, reading in pairs(state.readings) do
        if now - reading.at <= OLD then
            local a = ANCHORS[i]
            points[#points + 1] = { a[2], a[3], a[4], reading.d, reading.at }
        end
    end
    last = { points = #points, uiMapID = uiMapID, u = last.u, v = last.v }
    local x, y, z, miss
    if #points >= 4 then x, y, z, miss = Solve(points, state.x or 0, state.y or 0, state.z or 0) end
    last.x, last.y, last.z, last.miss = x, y, z, miss


    local probe = state.probe
    if probe and (probe.steps > #ANCHORS or now - probe.at > 15) then
        state.probe = nil
        local done = probe.done
        local result = { x = x, y = y, z = z, miss = miss, points = #points }
        if not uiMapID then Stop() end
        if done then pcall(done, result) end
        if not uiMapID then return end
    end
    if not uiMapID or not view then return end



    if not x or miss > MAX_MISS or #points < MIN_SHOWN then
        if dot and dot:IsShown() then dot:SetAlpha(0.45) end
        return
    end
    state.x, state.y, state.z = x, y, z
    local lz, extra = LevelHeight(now, z, miss, #points >= #ANCHORS)


    local px, py = x, y
    if miss > 0.6 then
        local mx, my = SolveMoving(points, x, y, z, now)
        if mx then px, py = mx, my end
    end
    local u, v
    if uiMapID == "both" then


        local both = FDJ.dungeonMapBoth
        local data = both and both.fdjSource
        local floor
        local list = BY_HEIGHT[view.name] or {}
        local level = lz and ByHeight(view.name, list, x, y, lz, nil, extra)
            or (shownPart[view.name] and list[shownPart[view.name]]) or ByHeight(view.name, list, x, y, z)
        floor = level and level.floor
        local fd = data and floor and data.floors[floor]
        local key = floor and MEASURED[tostring(view.name) .. "|" .. floor] and (tostring(view.name) .. "|" .. floor) or (fd and tonumber(fd.uiMapID))
        local lu, lv = nil, nil
        if key then lu, lv = OnMap(key, px, py, z) end
        if lu and FDJ.BothLevelsRemap then u, v = FDJ.BothLevelsRemap(both, floor, lu, lv) end
    else


        local lv = LEVEL_BY_PLACE[view.name]
        if lv then
            local lkey = tostring(view.name) .. "|level"
            local lx, ly = x, y
            if lv.current then lx, ly = px, py end
            local at = lz and ByHeight(lkey, lv.list, lx, ly, lz, lv.areas, extra)
                or (shownPart[lkey] and lv.list[shownPart[lkey]]) or ByHeight(lkey, lv.list, lx, ly, z, lv.areas)
            local level = at and at.floor
            if not level then levelNow[view.name] = nil end
            if level and level ~= levelNow[view.name] then
                levelNow[view.name] = level
                local data = FDJ.DUNGEON_MAPS and FDJ.DUNGEON_MAPS[view.name]
                if level ~= (view.floor or 1) and data and FDJ.RenderCustomDungeonMap then
                    if dot then dot:Hide() end
                    if FDJ.ResetDungeonMapView then pcall(FDJ.ResetDungeonMapView) end
                    pcall(FDJ.RenderCustomDungeonMap, data, level)
                    return
                end
            end
            if level and level ~= (view.floor or 1) then
                if dot then dot:Hide() end
                return
            end
        end
        u, v = OnMap(uiMapID, px, py, z)
    end
    last.u, last.v = u, v
    if not u or u < 0 or u > 1 or v < 0 or v > 1 then
        if dot then dot:Hide() end
        return
    end
    local d = Dot(view.holder)


    if not d:IsShown() or (d:GetAlpha() or 1) < 1 or shownFor ~= uiMapID or not state.du
        or math.abs(u - state.du) > 0.1 or math.abs(v - state.dv) > 0.1 then
        state.du, state.dv = u, v
    end
    state.gu, state.gv = u, v
    d:ClearAllPoints()
    d:SetPoint("CENTER", view.holder, "TOPLEFT", state.du * view.w, -state.dv * view.h)
    d:SetAlpha(1)
    d:Show()
    shownFor = uiMapID
end)

local function Start()
    if running or not Available() or not Floor() then return end
    running = true
    Keep()
    state = { readings = {}, index = 0 }
    driver:Show()
end



do
    local draw = FDJ.RenderMapQuestPins
    if type(draw) == "function" then
        FDJ.RenderMapQuestPins = function(name, floor, holder, baseW, baseH, ...)
            view = { holder = holder, name = name, floor = floor, w = baseW, h = baseH }
            if not running then
                Start()

                local floorNow = running and Floor() or nil
                if floorNow and shownFor == floorNow and last.u and last.v and last.u >= 0 and last.u <= 1 and last.v >= 0 and last.v <= 1 then
                    local d = Dot(holder)
                    d:ClearAllPoints()
                    d:SetPoint("CENTER", holder, "TOPLEFT", last.u * baseW, -last.v * baseH)
                    d:SetAlpha(0.45)
                    d:Show()
                end
            elseif dot and dot:IsShown() and last.u then
                if Floor() ~= shownFor then
                    dot:Hide()
                else
                    dot:ClearAllPoints()
                    dot:SetPoint("CENTER", holder, "TOPLEFT", last.u * baseW, -last.v * baseH)
                end
            end
            return draw(name, floor, holder, baseW, baseH, ...)
        end
    end
    local watch = CreateFrame("Frame")
    pcall(watch.RegisterEvent, watch, "PLAYER_ENTERING_WORLD")
    pcall(watch.RegisterEvent, watch, "PLAYER_LOGOUT")
    watch:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_LOGOUT" then Stop() return end
        if not running then Start() end
    end)
end

