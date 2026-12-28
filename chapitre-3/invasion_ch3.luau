--!nocheck
-- INVASION, chapitre 3 : l'enlevement (kiki et zdix). Se lance depuis KIKI MENU.
-- ==== moteur du chapitre 3 : pieces, lampes ====
local function call(n: string, s: string, ...): (boolean, ...any) return pcall(vise.native.call, n, s, ...) end
local function log(s: string) vise.log("C3 " .. s) end
local Monde = require("world_helpers") :: any
local pi, sin, cos = math.pi, math.sin, math.cos
local function temps(): number local _, t = call("MISC::GET_GAME_TIMER", "->i32") return t / 1000 end
local function doux(u: number): number u = math.clamp(u, 0, 1) return u * u * (3 - 2 * u) end
local function mettre(h: any, x: number, y: number, z: number) call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", h, x, y, z, false, false, false, 0.0) end
local function tourner(h: any, a: number, b: number, c: number) call("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", h, a, b, c, 2, false) end
local function voir(h: any, oui: boolean) call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, oui) end
local O = { -4580.0, -2715.0, 1800.0 } -- le vaisseau, tres haut au-dessus de la mer
local LOIN = -40.0
local pieces, file_, attente = {} :: any, {} :: any, {} :: any -- toutes ; a demander ; demandees
local function piece(nom: string, x: number, y: number, z: number, cap: number, montre: boolean, solide: boolean?): any
    local p = { nom = nom, x = x, y = y, z = z, a = 0, b = 0, c = cap, vis = montre, solide = solide == true }
    table.insert(pieces, p) table.insert(file_, p)
    return p
end
local function pose(p: any, x: number, y: number, z: number, a: number?, b: number?, c: number?)
    p.x, p.y, p.z, p.a, p.b, p.c = x, y, z, a or 0, b or 0, c or 0
    if p.h ~= nil then mettre(p.h, O[1] + x, O[2] + y, O[3] + z) tourner(p.h, p.a, p.b, p.c) end
end
local function montrer(p: any, oui: boolean)
    if p.vis == oui then return end
    p.vis = oui
    if p.h ~= nil then voir(p.h, oui) end
end
local function livrer() -- une etape de chargement
    for i = #attente, 1, -1 do
        local p = attente[i]
        local ok, st, h = call("VISE::_CREATE_RESULT", "u32->i32,h", p.dem)
        if ok and st == 2 then
            p.h = h call("VISE::_CREATE_RELEASE", "u32->", p.dem)
            call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, true) call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h, p.solide, p.solide, false)
            call("ENTITY::SET_ENTITY_LOD_DIST", "h,i32->", h, 6000)
            mettre(h, O[1] + p.x, O[2] + p.y, O[3] + p.z) tourner(h, p.a, p.b, p.c) voir(h, p.vis)
            table.remove(attente, i)
        elseif ok and st == 3 then table.insert(file_, p) table.remove(attente, i) end
    end
    while #attente < 8 and #file_ > 0 do
        local p = table.remove(file_, 1)
        local ok, r = call("VISE::_CREATE_OBJECT_TRACKED", "u64,v3,b->u32", vise.mm3_64("ovni_" .. p.nom), O[1] + p.x, O[2] + p.y, O[3] + p.z, false)
        if ok and type(r) == "number" and r > 0 then p.dem = r table.insert(attente, p) else p.rate = (p.rate or 0) + 1 if p.rate < 200 then table.insert(file_, p) end break end
    end
end
local function oublier(p: any) if p.h ~= nil then call("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(p.h)) p.h = nil end end
local function tout_oublier() for _, p in pieces do oublier(p) end table.clear(pieces) table.clear(file_) end
local LAM = {} :: any
local GAIN = 1.0
local LUM = 1.0 -- force generale des lampes
local function lampe(x: number, y: number, z: number, r: number, g: number, b: number, portee: number, force: number)
    call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", O[1] + x, O[2] + y, O[3] + z, r, g, b, portee, force * LUM)
end
local alerte = 0.0 -- 0 calme, 1 alarme rouge
local function eclairer(cx: number, cy: number, t: number)
    local n = 0
    local bat = 0.35 + 0.65 * (0.5 + 0.5 * sin(t * 5.0))
    for _, l in LAM do
        local d = math.max(math.abs(l[1] - cx), math.abs(l[2] - cy))
        if d < 40 + l[7] and n < 120 then
            n += 1
            local r, g, b, f = l[4], l[5], l[6], l[8] * GAIN
            if alerte > 0 and not l[9] then local k = alerte * 0.6 r, g, b = r + (255 - r) * k, g * (1 - k), b * (1 - k) f *= (1 - alerte) + alerte * bat end
            lampe(l[1], l[2], l[3], math.floor(r), math.floor(g), math.floor(b), l[7], f)
        end
    end
end
local PLAN = {
    { "c_ens", 0, 12 },
    { "c_eos", 0, 20 },
    { "c_en_s", -8, 20 },
    { "c_os", -8, 28 },
    { "c_eno", -16, 28 },
    { "c_ns_ov", -16, 36 },
    { "c_eosv", -16, 44 },
    { "c_no", -8, 44 },
    { "c_ns", -8, 52 },
    { "c_eo_s", 8, 20 },
    { "c_no_es", 16, 20 },
    { "c_nos_ev", 16, 28 },
    { "c_esv", 16, 36 },
    { "c_env", 8, 28 },
    { "c_osv", 8, 36 },
    { "c_e_o", 0, 36 },
    { "c_es_o", -24, 28 },
    { "c_n_os", -24, 20 },
    { "c_en_o", -24, 44 },
    { "c_s_no", -24, 52 },
    { "c_no_esv", 24, 36 },
    { "c_os_en", 24, 44 },
    { "c_eo_n", 16, 44 },
    { "c_e_n", 8, 44 },
    { "s_bloc", 0, 0 },
    { "s_armu", 8, 12 },
    { "s_labo", -8, 64 },
    { "s_cite", -8, 104 },
    { "s_porta", -8, 144 },
    { "s_coeur", -8, 240 },
    { "s_hangar", -90, 240 },
    { "s_tours", -8, 104 },
} :: any
local LAMPES_DE = {
    c_ens = { { 0, 0, 3.15, 190, 235, 255, 7.5, 34 } },
    c_eos = { { 0, 0, 3.15, 190, 235, 255, 7.5, 34 } },
    c_en_s = { { 0, 0, 3.15, 190, 235, 255, 7.5, 34 } },
    c_os = { { 0, 0, 3.15, 190, 235, 255, 7.5, 34 } },
    c_eno = { { 0, 0, 3.15, 190, 235, 255, 7.5, 34 } },
    c_ns_ov = { { 0, 0, 3.15, 255, 120, 215, 7.5, 34 } },
    c_eosv = { { 0, 0, 3.15, 255, 120, 215, 7.5, 34 } },
    c_no = { { 0, 0, 3.15, 190, 235, 255, 7.5, 34 } },
    c_ns = { { 0, 0, 3.15, 190, 235, 255, 7.5, 34 } },
    c_eo_s = { { 0, 0, 3.15, 190, 235, 255, 7.5, 34 } },
    c_no_es = { { 0, 0, 3.15, 190, 235, 255, 7.5, 34 } },
    c_nos_ev = { { 0, 0, 3.15, 255, 120, 215, 7.5, 34 } },
    c_esv = { { 0, 0, 3.15, 255, 120, 215, 7.5, 34 } },
    c_env = { { 0, 0, 3.15, 255, 120, 215, 7.5, 34 } },
    c_osv = { { 0, 0, 3.15, 255, 120, 215, 7.5, 34 } },
    c_e_o = { { 0, 0, 3.15, 190, 235, 255, 7.5, 34 } },
    c_es_o = { { 0, 0, 3.15, 190, 235, 255, 7.5, 34 } },
    c_n_os = { { 0, 0, 3.15, 190, 235, 255, 7.5, 34 } },
    c_en_o = { { 0, 0, 3.15, 190, 235, 255, 7.5, 34 } },
    c_s_no = { { 0, 0, 3.15, 190, 235, 255, 7.5, 34 } },
    c_no_esv = { { 0, 0, 3.15, 255, 120, 215, 7.5, 34 } },
    c_os_en = { { 0, 0, 3.15, 190, 235, 255, 7.5, 34 } },
    c_eo_n = { { 0, 0, 3.15, 190, 235, 255, 7.5, 34 } },
    c_e_n = { { 0, 0, 3.15, 190, 235, 255, 7.5, 34 } },
    s_bloc = { { 0, 0.2, 2.9, 235, 250, 255, 6, 48 }, { -5.2, -5.5, 1.7, 110, 255, 170, 4.5, 26 }, { 5.2, -5.5, 1.7, 110, 255, 170, 4.5, 26 }, { -2.4, -6.6, 2.2, 120, 255, 215, 4, 14 }, { 2.4, -6.6, 2.2, 120, 255, 215, 4, 14 }, { -5.5, 4.5, 4.7, 150, 215, 255, 7, 26 }, { 5.5, 4.5, 4.7, 150, 215, 255, 7, 26 }, { -5.5, -2, 4.7, 150, 215, 255, 7, 26 }, { 5.5, -2, 4.7, 150, 215, 255, 7, 26 } },
    s_armu = { { 0, 0, 3.15, 190, 235, 255, 7, 32 } },
    n_casier = { { 0, -0.35, 1.55, 120, 255, 175, 3.2, 16 } },
    s_labo = { { -9.6, 5.7, 1.7, 110, 255, 170, 4.5, 26 }, { -6.8, 5.7, 1.7, 110, 255, 170, 4.5, 26 }, { -4, 5.7, 1.7, 110, 255, 170, 4.5, 26 }, { 4, 5.7, 1.7, 110, 255, 170, 4.5, 26 }, { 6.8, 5.7, 1.7, 110, 255, 170, 4.5, 26 }, { 9.6, 5.7, 1.7, 110, 255, 170, 4.5, 26 }, { -9.6, -5.7, 1.7, 110, 255, 170, 4.5, 26 }, { 9.6, -5.7, 1.7, 110, 255, 170, 4.5, 26 }, { -5, -2.2, 2.2, 120, 255, 215, 5, 18 }, { 5, -2.2, 2.2, 120, 255, 215, 5, 18 }, { -8, 0, 5.6, 160, 220, 255, 9, 34 }, { 0, 3, 5.6, 160, 220, 255, 9, 34 }, { 0, -4, 5.6, 160, 220, 255, 9, 34 }, { 8, 0, 5.6, 160, 220, 255, 9, 34 } },
    s_cite = { { 0, -28, 2.8, 140, 225, 255, 8, 24 }, { 0, -20, 2.8, 140, 225, 255, 8, 24 }, { 0, -12, 2.8, 140, 225, 255, 8, 24 }, { 0, 0, 4.5, 200, 150, 255, 14, 70 } },
    s_tours = { { 19.85, 0.55, -15.89, 255, 190, 120, 20, 260 }, { -14.44, 5.24, -0.9, 130, 235, 255, 20, 260 }, { 6.32, 21.15, -16.79, 235, 140, 255, 20, 260 }, { -20.52, 19.99, -3.03, 255, 190, 120, 20, 260 }, { -17.59, -5.19, -13.24, 130, 235, 255, 20, 260 }, { 19.48, 4.28, -14.75, 235, 140, 255, 20, 260 }, { 14, 15.49, -17.16, 255, 190, 120, 20, 260 }, { 12.13, -21.08, -18.98, 130, 235, 255, 20, 260 }, { 12.25, -5.81, -19.2, 235, 140, 255, 20, 260 } },
    s_porta = { { 0, 0, 5.2, 225, 170, 255, 10, 40 }, { 0, 0, 1.2, 170, 110, 255, 5, 20 } },
    n_portail = { { 0, -1.1, 1.9, 150, 150, 255, 6, 40 }, { 0, 1.1, 1.9, 150, 150, 255, 6, 40 } },
    s_coeur = { { 8.91, 8.91, 3.6, 235, 120, 255, 10, 60 }, { -8.91, 8.91, 3.6, 235, 120, 255, 10, 60 }, { -8.91, -8.91, 3.6, 235, 120, 255, 10, 60 }, { 8.91, -8.91, 3.6, 235, 120, 255, 10, 60 }, { 0, 0, 9, 255, 150, 200, 20, 150 }, { 0, -10, 6, 140, 200, 255, 14, 70 } },
    n_pupitre = { { 0, -0.9, 1.7, 150, 255, 240, 4, 26 } },
    n_autel = { { 0, 0, 2.1, 235, 170, 255, 7, 60 } },
    s_hangar = { { -12, -7, 9.8, 185, 230, 255, 15, 130 }, { -12, 7, 9.8, 185, 230, 255, 15, 130 }, { 0, -7, 9.8, 185, 230, 255, 15, 130 }, { 0, 7, 9.8, 185, 230, 255, 15, 130 }, { 12, -7, 9.8, 185, 230, 255, 15, 130 }, { 12, 7, 9.8, 185, 230, 255, 15, 130 }, { -4, 0, 1.6, 120, 235, 255, 9, 50 } },
} :: any
local PORTES = { -- x, y, axe (0 : passage nord-sud, 1 : est-ouest)
    { 0, 8, 0 },
    { 4, 12, 1 },
    { 0, 16, 0 },
    { -8, 24, 0 },
    { -16, 32, 0 },
    { -8, 48, 0 },
    { -8, 56, 0 },
    { 12, 20, 1 },
    { 8, 32, 0 },
    { 20, 36, 1 },
    { -20, 28, 1 },
    { -20, 44, 1 },
    { 20, 44, 1 },
} :: any
local LIENS = { { 0, 0, 0, 1 }, { 0, 1, -1, 1 }, { -1, 1, -1, 2 }, { -1, 2, -2, 2 }, { -2, 2, -2, 3 }, { -2, 3, -2, 4 }, { -2, 4, -1, 4 }, { -1, 4, -1, 5 }, { 0, 1, 1, 1 }, { 1, 1, 2, 1 }, { 2, 1, 2, 2 }, { 2, 2, 2, 3 }, { 2, 2, 1, 2 }, { 1, 2, 1, 3 }, { 1, 3, 0, 3 }, { -2, 2, -3, 2 }, { -3, 2, -3, 1 }, { -2, 4, -3, 4 }, { -3, 4, -3, 5 }, { 2, 3, 3, 3 }, { 3, 3, 3, 4 }, { 3, 4, 2, 4 }, { 2, 4, 1, 4 } } :: any
local RUBAN = { { -1.2, -55.1, 25.7 }, { 43.9, -53.2, 69.7 }, { 96.0, -48.7, 103.0 }, { 156.3, -41.7, 113.2 }, { 213.5, -32.9, 90.9 }, { 250.2, -23.4, 41.3 }, { 256.0, -13.8, -20.3 }, { 229.6, -5.1, -76.2 }, { 178.3, 2.5, -109.4 }, { 118.4, 8.6, -110.7 }, { 64.5, 13.3, -85.8 }, { 18.4, 16.2, -46.0 }, { -24.4, 15.6, -2.6 }, { -66.9, 9.0, 33.6 }, { -106.3, -0.3, 56.2 }, { -140.6, -11.2, 63.0 }, { -170.4, -22.6, 55.3 }, { -193.0, -33.6, 32.7 }, { -201.6, -43.4, -0.0 }, { -192.5, -51.3, -33.0 }, { -167.7, -56.8, -56.1 }, { -131.6, -59.6, -62.3 }, { -89.5, -59.8, -48.2 }, { -45.4, -57.7, -16.4 }, { 25.2, -16.7, -3.4 }, { 70.7, -14.9, 28.9 }, { 111.2, -11.0, 45.4 }, { 140.9, -5.5, 45.3 }, { 159.7, 1.4, 35.1 }, { 171.2, 9.6, 18.6 }, { 175.0, 18.9, -2.0 }, { 170.3, 28.5, -22.3 }, { 156.9, 37.8, -39.0 }, { 131.6, 45.7, -47.7 }, { 93.2, 51.4, -40.3 }, { 47.5, 54.5, -13.8 }, { 0.4, 56.2, 24.9 }, { -47.7, 59.0, 64.9 }, { -101.0, 60.0, 92.2 }, { -156.6, 58.4, 95.4 }, { -202.9, 54.2, 70.7 }, { -228.4, 47.4, 27.1 }, { -229.5, 38.4, -22.3 }, { -207.4, 27.8, -65.6 }, { -167.5, 16.5, -92.2 }, { -118.4, 5.3, -96.1 }, { -68.1, -4.9, -77.9 }, { -20.5, -13.0, -43.5 }, { -16.2, -39.8, 41.7 }, { 29.5, -32.0, 87.8 }, { 85.5, -20.8, 124.6 }, { 154.0, -7.6, 137.7 }, { 222.0, 5.9, 114.3 }, { 268.3, 18.4, 58.3 }, { 280.1, 28.5, -14.0 }, { 253.5, 35.4, -83.3 }, { 193.6, 39.0, -128.9 }, { 119.5, 39.5, -135.1 }, { 54.7, 37.6, -107.3 }, { 4.2, 34.1, -63.4 }, { -4.5, 8.6, 18.8 }, { -45.3, 6.9, 63.5 }, { -92.3, 4.0, 98.9 }, { -149.5, 0.0, 114.2 }, { -208.6, -5.5, 97.5 }, { -250.2, -12.8, 49.9 }, { -260.4, -21.9, -12.8 }, { -236.6, -32.1, -71.4 }, { -185.7, -42.6, -107.6 }, { -124.4, -52.0, -110.2 }, { -69.7, -59.0, -83.7 }, { -24.4, -62.6, -41.2 } } :: any
-- ==== outils : camera, sons, textes, poses du joueur ====
local U = { bandes = 0, bandes_but = 0, noir = 1.0, noir_but = 1, noir_v = 1.5, blanc = 0.0, sous = "", titre = "", petit = "", titre_t = 0, info = "", info_t = 0, but = "", touche = "", langue = 1, dt = 0.016, cam = nil, cap = 0, p = { 0, 0, 0 }, vie = nil, rouge = 0.0, paupiere = 0.0, sons = {}, cont = {}, secousse = 0.0 } :: any
local function T(fr: string, en: string): string return if U.langue == 1 then fr else en end
local function signe(h: number): number return if h >= 0x80000000 then h - 0x100000000 else h end
local function moi(): any local _, p = call("PLAYER::PLAYER_PED_ID", "->h") return p end
local function ou(h: any): (number, number, number) local ok, x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true) if ok and type(x) == "number" then return x, y, z end return 0, 0, 0 end
local function image(): number vise.wait(0) return U.dt end
local function dist(ax: number, ay: number, bx: number, by: number): number return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end
local function mel(a: number, b: number, u: number): number return a + (b - a) * u end
local POSE = require("ovni_pose") :: any
function U.qui(ped: any)
    local function g(a: number, b: number): number
        local _, x, y, z = call("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, a)
        local _, u, v, w = call("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, b)
        return if type(x) == "number" and type(u) == "number" then math.sqrt((x - u) ^ 2 + (y - v) ^ 2 + (z - w) ^ 2) else 0
    end
    local c, t = g(38, 39), g(39, 40)
    POSE.who = if c > 0.3 and c < 0.5 and t > 0.3 and t < 0.5 then "lucia" else "jason"
    U.main_d = if POSE.who == "lucia" then 342 else 327
    U.main_g = if POSE.who == "lucia" then 117 else 119
    U.crane = if POSE.who == "lucia" then 220 else 218
    log("joueur " .. POSE.who)
end
function U.os(ped: any, i: number): (number, number, number)
    local ok, x, y, z = call("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, i)
    if ok and type(x) == "number" then return x, y, z end
    return ou(ped)
end
-- camera : position, point vise, champ ; coordonnees du monde
function U.camera(on: boolean)
    if on and U.cam == nil then
        local x, y, z = ou(moi())
        local _, id = call("CAMERA::CREATE_CAMERA_WITH_PARAMS", "u32,v3,v3,f32,b,i32->i32", vise.joaat("DEFAULT_SCRIPTED_CAMERA"), x, y, z + 2, 0.0, 0.0, 0.0, 50.0, true, 2)
        U.cam = id
        call("CAMERA::SET_CAM_ACTIVE", "i32,b->", id, true)
        call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", true, false, 0, true, false, 0)
    elseif not on and U.cam ~= nil then
        call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, false, 0, true, false, 0)
        call("CAMERA::DESTROY_CAM", "i32,b->", U.cam, false)
        U.cam = nil
    end
end
function U.vue(p: any, v: any, f: number, roulis: number?)
    if U.cam == nil then return end
    local k, h = U.secousse, temps()
    local px, py, pz = p[1] + k * 0.05 * sin(h * 31), p[2] + k * 0.05 * sin(h * 37 + 1), p[3] + k * 0.05 * sin(h * 43 + 2)
    local dx, dy, dz = v[1] - px, v[2] - py, v[3] - pz
    U.cap = math.atan2(-dx, dy) U.p = { px, py, pz }
    call("CAMERA::SET_CAM_COORD", "i32,v3,b->", U.cam, px, py, pz, false)
    call("CAMERA::SET_CAM_ROT", "i32,v3,i32,b->", U.cam, math.atan2(dz, math.sqrt(dx * dx + dy * dy)) + k * 0.004 * sin(h * 29), roulis or 0.0, U.cap + k * 0.004 * sin(h * 33), 2, true)
    call("CAMERA::SET_CAM_FOV", "i32,f32->", U.cam, f + 0.0)
end
function U.ici(p: any): any return { O[1] + p[1], O[2] + p[2], O[3] + p[3] } end
function U.hud(on: boolean) call("0xE51744387071BD00", "b->", on) end
function U.controle(on: boolean)
    local ok, id = call("PLAYER::PLAYER_ID", "->i32")
    call("PLAYER::SET_PLAYER_CONTROL", "i32,i32,i32->", if ok and type(id) == "number" then id else 0, if on then 1 else 0, 0)
end
-- sons : « suivis » restent devant la camera ; « poses » sont a un endroit
function U.son(nom: string, vol: number?): any
    local k = string.match(nom, "^cri(%d)$") if k then nom = "cri_" .. (if POSE.who == "lucia" then "f" else "h") .. k end -- la voix du personnage joue
    local q = { U.p[1] - sin(U.cap) * 30, U.p[2] + cos(U.cap) * 30, U.p[3] }
    local id = vise.audio.play_at("sounds/ovni/" .. nom .. ".wav", q[1], q[2], q[3], { volume = vol or 1, near = 200, far = 400 })
    if id then U.sons[id] = true end
    return id
end
function U.bruit(nom: string, x: number, y: number, z: number, vol: number?, pres: number?, loin: number?): any
    return vise.audio.play_at("sounds/ovni/" .. nom .. ".wav", x, y, z, { volume = vol or 1, near = pres or 3, far = loin or 45 })
end
function U.boucle(nom: string?, vol: number?, cle: string?) -- un fond sonore qui se repete ; nil : silence
    local c = cle or "fond"
    local a = U.cont[c]
    if a and a.id and (nom == nil or a.nom ~= nom) then vise.audio.stop(a.id) U.sons[a.id] = nil end
    U.cont[c] = if nom then (if a and a.nom == nom then a else { nom = nom, vol = vol or 1 }) else nil
end
function U.silence() for id in U.sons do vise.audio.stop(id) end table.clear(U.sons) table.clear(U.cont) end
function U.dire(s: string, d: number?) U.info, U.info_t = s, d or 5 end
function U.fondu(but: number, v: number?, attendre: boolean?)
    U.noir_but, U.noir_v = but, v or 1.5
    if attendre then while math.abs(U.noir - but) > 0.01 do image() end end
end
-- une suite de plans { duree, fonction(u, t, dt) -> camera, cible, champ, roulis }, chaque : appele a chaque image avec le temps total
function U.film(plans: any, chaque: ((number, number) -> ())?): boolean
    local t, i, deb = 0.0, 1, 0.0
    U.en_film, U.passer = true, false
    if plans[1].debut then plans[1].debut() end
    while i <= #plans do
        local pl = plans[i]
        if chaque then chaque(t, i) end
        local p, v, f, r = pl.f(math.clamp((t - deb) / pl.d, 0, 1), t - deb)
        U.vue(p, v, f, r)
        t += image()
        if U.passer then U.en_film = false for k = i + 1, #plans do if plans[k].debut and plans[k].toujours then plans[k].debut() end end return false end
        while i <= #plans and t - deb >= plans[i].d do
            deb += plans[i].d i += 1
            if i <= #plans and plans[i].debut then plans[i].debut() end
        end
    end
    U.en_film = false
    return true
end
-- le corps du joueur
function U.corps(p: any, vit: number?) POSE.apply(moi(), p, U.dt, vit or 7) end
function U.libre() POSE.off(moi()) end
function U.jouer(piecs: any, k: number) -- montre l'image k (1..n) d'une suite
    if piecs.k == k then return end
    if piecs[k] then montrer(piecs[k], true) end
    if piecs.k and piecs[piecs.k] then montrer(piecs[piecs.k], false) end
    piecs.k = k
end
function U.suite(nom: string, n: number, x: number, y: number, z: number, c: number): any
    local s = { n = n } :: any
    for i = 0, n - 1 do s[i + 1] = piece(string.format("%s%02d", nom, i), x, y, z, c, false) end
    return s
end
function U.place(s: any, x: number, y: number, z: number, c: number, a: number?) for i = 1, s.n do local p = s[i] if i == s.k then pose(p, x, y, z, a or 0, 0, c) else p.x, p.y, p.z, p.a, p.c = x, y, z, a or 0, c end end end
function U.chute(s: any) for i = 1, s.n do local p = s[i] if p.h ~= nil and i == s.k then mettre(p.h, O[1] + p.x, O[2] + p.y, O[3] + p.z) tourner(p.h, p.a, p.b, p.c) end end end
function U.attendre(max: number) -- que toutes les pieces soient la
    local t = 0.0
    while (#file_ > 0 or #attente > 0) and t < max do t += image() end
    local n = 0 for _, p in pieces do if p.h then n += 1 end end
    log(string.format("pieces %d/%d en %.1f", n, #pieces, t))
    return n == #pieces
end
do -- affichage
    local ok_ui, UI = pcall(function(): any return require("ui_kit") end)
    if ok_ui then
        local D = (UI :: any).draw
        local ACC = { ["ê"] = "e^", ["ô"] = "o^", ["î"] = "i^", ["û"] = "u^", ["â"] = "a^", ["Ê"] = "E^", ["Ô"] = "O^", ["Î"] = "I^", ["Û"] = "U^", ["Â"] = "A^", ["ç"] = "ç", ["«"] = '"', ["»"] = '"', ["’"] = "'", ["œ"] = "oe" } :: any
        local SANS = { ["ù"] = "u", ["Ù"] = "U", ["À"] = "A", ["É"] = "E", ["È"] = "E", ["é"] = "e", ["è"] = "e", ["à"] = "a", ["ç"] = "c", ["ï"] = "i", ["ë"] = "e" } :: any
        local function ecrire(s: string, x: number, y: number, o: any)
            local sur, chap = "", {} :: any
            for c in string.gmatch(s, "[\0-\127\194-\244][\128-\191]*") do
                local r = if #c == 1 then c elseif c ~= "ç" and ACC[c] then ACC[c] elseif D.text_ready(c) then c else (SANS[c] or "?")
                if #r == 2 and string.sub(r, 2) == "^" then r = string.sub(r, 1, 1) table.insert(chap, { sur, r }) end
                sur ..= r
            end
            D.text(sur, x, y, o)
            local w = D.measure(sur, o.size, o.bold)
            local x0 = if o.align == "center" then x - w / 2 else x
            for _, q in chap do
                D.text("^", x0 + D.measure(q[1], o.size, o.bold) + D.measure(q[2], o.size, o.bold) / 2, y + o.size * (if string.upper(q[2]) == q[2] then -0.2 else 0.02), { size = o.size * 0.8, bold = o.bold, align = "center", color = o.color })
            end
        end
        local function centre(s: string, y: number, px: number, a: number, c: any?)
            local x, k = D.width() / 2, c or { 225, 245, 255 }
            ecrire(s, x + 2, y + 2, { size = px, align = "center", color = { 0, 0, 0, a * 0.8 } })
            ecrire(s, x, y, { size = px, align = "center", color = { k[1], k[2], k[3], a } })
        end;
        (UI :: any).hud(function(_dt: number)
            local w, h = D.width(), D.height()
            if U.paupiere > 0 then local e = h * 0.5 * U.paupiere D.rect(0, 0, w, e, { 0, 0, 0, 1 }) D.rect(0, h - e, w, e + 1, { 0, 0, 0, 1 }) end
            if U.rouge > 0 then D.rect(0, 0, w, h, { 170, 0, 0, U.rouge * 0.35 }) end
            if U.blanc > 0 then D.rect(0, 0, w, h, { 255, 255, 255, U.blanc }) end
            if U.noir > 0 then D.rect(0, 0, w, h, { 0, 0, 0, doux(U.noir) }) end
            if U.bandes > 0 then
                local e = h * 0.105 * doux(U.bandes)
                D.rect(0, 0, w, e, { 0, 0, 0, 1 }) D.rect(0, h - e, w, e + 1, { 0, 0, 0, 1 })
            end
            if U.sous ~= "" then centre(U.sous, h * 0.895 - 66, 38, 1) end
            if U.titre_t > 0 then
                local a = math.min(1, U.titre_t * 1.2, (U.titre_d - U.titre_t) * 1.2)
                centre(U.titre, h * 0.40, 84, a) centre(U.petit, h * 0.40 + 96, 40, a)
            end
            if U.info_t > 0 then centre(U.info, h * 0.79, 40, math.min(1, U.info_t)) end
            if U.touche ~= "" and not U.question then centre(U.touche, h * 0.72, 40, 1, { 140, 255, 235 }) end
            if U.but ~= "" then D.rect(w * 0.035 - 14, h * 0.06 - 8, D.measure(U.but, 38) + 28, 58, { 0, 0, 0, 0.45 }) ecrire(U.but, w * 0.035 + 2, h * 0.06 + 2, { size = 38, color = { 0, 0, 0, 0.8 } }) ecrire(U.but, w * 0.035, h * 0.06, { size = 38, color = { 140, 255, 235, 1 } }) end
            if U.code then -- le code revele, en haut de l'ecran
                local c, g = 118, 14
                local l = #U.code * (c + g) - g
                local x, y = w / 2 - l / 2, h * 0.20
                local f = math.max(l + 48, 640)
                D.rect(w / 2 - f / 2, y - 60, f, c + (if #U.code > 1 then 118 else 76), { 4, 10, 14, 0.82 })
                centre(U.code_titre, y - 48, 30, 1, { 140, 255, 235 })
                local p = D.picture("sounds/kiki/chapitre3_symboles.png")
                for i, n in U.code do
                    local xx = x + (i - 1) * (c + g)
                    if p then D.image(p, xx, y, c, c, { 255, 255, 255, 1 }, { (n - 1) / 8, 0, n / 8, 1 }) end
                    if #U.code > 1 then ecrire(tostring(i), xx + c / 2, y + c + 8, { size = 34, align = "center", color = { 225, 245, 255, 1 } }) end
                end
            end
            if U.cristaux then -- les cristaux a toucher, de gauche a droite en entrant
                local c, g = 84, 18
                local l = 5 * (c + g) - g
                local x, y = w / 2 - l / 2, h * 0.20
                D.rect(w / 2 - 370, y - 60, 740, c + 84, { 4, 10, 14, 0.82 })
                centre(T("De gauche à droite, vus depuis l'entrée", "From left to right, as seen from the entrance"), y - 48, 30, 1, { 140, 255, 235 })
                for i = 1, 5 do
                    local xx = x + (i - 1) * (c + g)
                    D.rect(xx, y, c, c, if U.cristaux[i] then { 255, 205, 60, 1 } else { 30, 44, 50, 1 })
                    ecrire(tostring(i), xx + c / 2, y + 20, { size = 40, bold = true, align = "center", color = if U.cristaux[i] then { 4, 10, 14, 1 } else { 120, 140, 145, 1 } })
                end
            end
            if U.question then -- oui ou non
                local l, e = math.max(760, D.measure(U.question.titre, 44) + 100), 250
                local x, y = w / 2 - l / 2, h * 0.36
                D.rect(x - 3, y - 3, l + 6, e + 6, { 140, 255, 235, 0.9 }) D.rect(x, y, l, e, { 4, 10, 14, 0.96 })
                centre(U.question.titre, y + 30, 44, 1)
                for i, m in { T("Oui", "Yes"), T("Non", "No") } do
                    local bx, choisi = w / 2 - 320 + (i - 1) * 340, U.question.choix == i
                    D.rect(bx, y + 108, 300, 70, if choisi then { 140, 255, 235, 1 } else { 30, 44, 50, 1 })
                    ecrire(m, bx + 150, y + 122, { size = 40, bold = choisi, align = "center", color = if choisi then { 4, 10, 14, 1 } else { 225, 245, 255, 1 } })
                end
                centre(T("Flèches : choisir     Entrée ou clic : valider", "Arrows: choose     Enter or click: confirm"), y + 200, 26, 0.85)
            end
            if U.vie then
                local x, y, l = w * 0.035, h * 0.915, w * 0.16
                D.rect(x - 2, y - 2, l + 4, 16, { 0, 0, 0, 0.6 }) D.rect(x, y, l * math.clamp(U.vie, 0, 1), 12, if U.vie < 0.35 then { 255, 70, 60, 1 } else { 90, 235, 215, 1 })
            end
        end)
        vise.on_tick(function(dt: number) pcall((UI :: any).tick, dt) end)
    end
end
function U.grand(a: string, b: string, d: number) U.titre, U.petit, U.titre_t, U.titre_d = a, b, d, d end
vise.on_tick(function(dt: number)
    U.dt = math.clamp(dt, 0.001, 0.1)
    if U.repos and U.noir <= 0 and U.info_t <= 0 then return end
    livrer()
    U.bandes += math.clamp(U.bandes_but - U.bandes, -dt * 1.4, dt * 1.4)
    U.noir += math.clamp(U.noir_but - U.noir, -dt * U.noir_v, dt * U.noir_v)
    U.titre_t = math.max(0, U.titre_t - dt) U.info_t = math.max(0, U.info_t - dt) U.rouge = math.max(0, U.rouge - dt * 1.5)
    if U.cam == nil then
        local _, x, y, z = call("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
        local _, _, _, c = call("CAMERA::GET_FINAL_RENDERED_CAM_ROT", "i32->v3", 2)
        if type(x) == "number" and type(c) == "number" then U.p, U.cap = { x, y, z }, c end
    end
    vise.audio.listener(U.p[1], U.p[2], U.p[3], U.cap)
    local q = { U.p[1] - sin(U.cap) * 30, U.p[2] + cos(U.cap) * 30, U.p[3] }
    for id in U.sons do if vise.audio.playing(id) then vise.audio.move(id, q[1], q[2], q[3]) else U.sons[id] = nil end end
    for _, c in U.cont do if c.id == nil or not vise.audio.playing(c.id) then c.id = U.son(c.nom, c.vol) end end
end)
function U.expo(x: number?) -- clarte de l'image ; nil : celle du jeu
    U.expo_on = x ~= nil LUM = 1
    if x then call("VISE::_SET_TIMECYCLE_VAR_OVERRIDE", "u32,f32->b", vise.joaat("postfx_exposure_tweak"), x) else call("VISE::_CLEAR_TIMECYCLE_VAR_OVERRIDE", "u32->b", vise.joaat("postfx_exposure_tweak")) end
    for _, n in { "wind_speed_mult", "wind_boundary_contribution_max", "wind_boundary_contribution_min" } do -- pas de vent dans le vaisseau
        if x then call("VISE::_SET_TIMECYCLE_VAR_OVERRIDE", "u32,f32->b", vise.joaat(n), 0) else call("VISE::_CLEAR_TIMECYCLE_VAR_OVERRIDE", "u32->b", vise.joaat(n)) end
    end
end
vise.on_unload(function(why: string)
    if why == "shutdown" then return end
    if U.expo_on then U.expo(nil) end
    if #pieces > 0 then tout_oublier() end
    for id in U.sons do vise.audio.stop(id) end
    if U.cam then U.camera(false) U.hud(true) end
    if U.maison then local p = moi() mettre(p, U.maison[1], U.maison[2], U.maison[3]) call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", p, false) voir(p, true) tourner(p, 0, 0, 0) U.controle(true) end
end)
-- ==== l'interieur : salles, lampes, portes ====
local N = { portes = {} } :: any
GAIN = 6
function N.salles()
    table.clear(LAM)
    for _, q in PLAN do
        piece(q[1], q[2], q[3], 0, 0, true, true)
        for _, l in LAMPES_DE[q[1]] or {} do table.insert(LAM, { q[2] + l[1], q[3] + l[2], l[3], l[4], l[5], l[6], l[7] * 1.25, l[8] }) end
    end
    N.terre = piece("n_terre", -230, 84, -4, 0, true) N.etoiles = piece("n_etoiles", 0, 100, 0, 0, true)
    table.clear(N.portes)
    for i = 1, #PORTES + 2 do
        local q = PORTES[i] or (if i == #PORTES + 1 then { -8, 72, 0 } else { -8, 136, 0 })
        local c = if q[3] == 1 then pi / 2 else 0
        local d = { x = q[1], y = q[2], c = c, u = 0.0, ferme = false, i = i } :: any
        d.cadre = piece("n_cadre", q[1], q[2], 0, c, true, true)
        d.a = piece("n_vantail", q[1], q[2], 0, c, true, true) d.b = piece("n_vantail", q[1], q[2], 0, c + pi, true, true)
        N.portes[i] = d
    end
end
function N.porte(d: any, u: number)
    if math.abs(u - d.u) < 0.001 then return end
    d.u = u
    local k = 1.34 * doux(u)
    local x, y = cos(d.c) * k, sin(d.c) * k
    pose(d.a, d.x + x, d.y + y, 0, 0, 0, d.c) pose(d.b, d.x - x, d.y - y, 0, 0, 0, d.c + pi)
end
-- ==== le film : le rayon, la montee, la table ====
local F = {} :: any
local function freine_(u: number): number return 1 - (1 - math.clamp(u, 0, 1)) ^ 2.2 end
F.J = { -2000.0, -1185.0, 5.0 }
F.D = { 0.86, 0.51 }
F.face = math.atan2(-F.D[1], F.D[2])
local S_ = POSE.sym
local P = {
    debout = nil,
    regarde = { nod = 0.55, arch = 0.05 },
    protege = { nod = 0.45, arch = 0.10, upper_l = { -0.30, 0.55, 0.35 }, fore_l = { 0.55, 0.25, 0.75 }, upper_r = { 0.45, 0.05, -0.90 }, fore_r = { 0.35, 0.35, -0.85 } },
    flotte = { arch = 0.28, nod = 0.42, upper_l = { -0.80, -0.20, -0.35 }, fore_l = { -0.75, 0.15, 0.10 }, upper_r = { 0.85, -0.10, -0.10 }, fore_r = { 0.70, 0.20, 0.45 }, thigh_l = { -0.14, 0.18, -1 }, calf_l = { -0.10, -0.55, -0.9 }, foot_l = { -0.06, 0.1, -1 }, thigh_r = { 0.16, -0.12, -1 }, calf_r = { 0.10, -0.30, -1 }, foot_r = { 0.06, 0.05, -1 } },
    allonge = S_({ arch = 0.0, nod = 0.0, upper_l = { -0.36, 0.0, -0.93 }, fore_l = { -0.25, 0.05, -0.96 }, hand_l = { { -0.1, 0.05, -1 }, { 0, -1, 0 } }, thigh_l = { -0.10, 0.0, -1 }, calf_l = { -0.08, 0, -1 }, foot_l = { -0.25, 0.75, -0.6 } }),
    lutte = { arch = 0.16, nod = -0.45, upper_l = { -0.45, 0.02, -0.88 }, fore_l = { -0.45, 0.35, -0.80 }, upper_r = { 0.55, 0.02, -0.80 }, fore_r = { 0.40, 0.35, -0.80 }, thigh_l = { -0.12, 0.22, -0.97 }, calf_l = { -0.08, -0.12, -0.98 }, thigh_r = { 0.12, 0.05, -1 }, calf_r = { 0.10, 0.0, -1 } },
    prend = { arch = 0.05, nod = -0.35, upper_l = { -0.36, 0.0, -0.93 }, fore_l = { -0.25, 0.05, -0.96 }, upper_r = { 0.93, -0.12, -0.32 }, fore_r = { 0.90, -0.14, -0.40 }, hand_r = { { 0.8, -0.1, -0.5 }, { 0, -1, 0 } }, thigh_l = { -0.10, 0.0, -1 }, calf_l = { -0.08, 0, -1 }, thigh_r = { 0.10, 0.0, -1 }, calf_r = { 0.08, 0, -1 } },
    arme = { arch = -0.35, nod = -0.2, upper_l = { -0.60, -0.45, -0.60 }, fore_l = { -0.35, -0.10, -0.90 }, upper_r = { 0.90, 0.25, 0.25 }, fore_r = { 0.55, 0.55, 0.65 }, thigh_l = { -0.12, 1, 0.05 }, calf_l = { -0.08, 1, -0.06 }, thigh_r = { 0.14, 0.95, 0.30 }, calf_r = { 0.10, 0.75, -0.65 } },
    frappe = { arch = -0.45, nod = -0.1, upper_l = { -0.60, -0.55, -0.60 }, fore_l = { -0.35, -0.20, -0.90 }, upper_r = { -0.35, 0.90, 0.20 }, fore_r = { -0.75, 0.65, 0.10 }, thigh_l = { -0.12, 1, 0.05 }, calf_l = { -0.08, 1, -0.06 }, thigh_r = { 0.14, 0.95, 0.30 }, calf_r = { 0.10, 0.75, -0.65 } },
} :: any
F.P = P
function F.lampe(x: number, y: number, z: number, r: number, g: number, b: number, po: number, f: number) lampe(x - O[1], y - O[2], z - O[3], r, g, b, po, f) end
function F.vaisseau(t: number, x: number, y: number, z: number, a: number, b: number, c: number, force: number?)
    U.jouer(F.nef, math.floor(t * 26) % F.nef.n + 1)
    local p = F.nef[F.nef.k]
    pose(p, x - O[1], y - O[2], z - O[3], a, b, c)
    local sa, ca, sb, cb, sc, cc = sin(a), cos(a), sin(b), cos(b), sin(c), cos(c)
    for k, l in RUBAN do
        local X, Y, Z = l[1] * cb + l[3] * sb, l[2], -l[1] * sb + l[3] * cb
        Y, Z = Y * ca - Z * sa, Y * sa + Z * ca
        X, Y = X * cc - Y * sc, X * sc + Y * cc
        F.lampe(x + X, y + Y, z + Z, 255, 205, 140, 62, (force or 26000) * (0.35 + 0.65 * (0.5 + 0.5 * sin((k - 1) % 24 / 24 * 2 * pi * 3 - t * 2.2)) ^ 2))
    end
end
function F.charger_enlevement()
    local j = { F.J[1] - O[1], F.J[2] - O[2], F.J[3] - O[3] }
    F.nef = U.suite("i_f", 44, j[1], j[2], j[3] - 60, 0)
    F.rai = piece("n_faisceau", j[1], j[2], j[3], 0, false)
    F.hal = {} :: any
    for i = 1, 5 do F.hal[i] = piece("n_halo", j[1], j[2], j[3], 0, false) end
    F.terre = piece("n_terre", -230, 60, -45, 0, false) F.ciel = piece("n_etoiles", 0, 100, 0, 0, false)
end
function F.enlevement(): boolean
    local ped, J, D = moi(), F.J, F.D
    local z0 = J[3]
    local h = 0.0
    local rayon = 0.0
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", ped, true)
    call("ENTITY::SET_ENTITY_HEADING", "h,f32->", ped, F.face)
    local sx, sy, sz = J[1], J[2], 262.0 -- le vaisseau, au-dessus du joueur
    local function chaque(t: number, i: number)
        if i <= 5 then
            local u = doux(t / 4.2)
            local x, y = mel(J[1] + D[1] * 330, sx, u), mel(J[2] + D[2] * 330, sy, u)
            F.vaisseau(t, x, y, sz, 0.10 * sin(t * 0.4), 0.08 * sin(t * 0.3), F.face + t * 0.05)
            rayon = math.clamp((t - 4.6) * 3, 0, 1)
            if rayon > 0 and not F.on then F.on = true montrer(F.rai, true) U.son("c3_portail", 1.3) U.boucle("c3_faisceau", 0.9) end
            if rayon > 0 then
                pose(F.rai, J[1] - O[1], J[2] - O[2], z0 - 1 - O[3], 0, 0, t * 0.35)
                local px, py, pz = J[1], J[2], z0 + h
                F.lampe(px, py, pz + 5.5, 150, 235, 255, 13, 900 * rayon) F.lampe(px + 2.2, py - 2.2, pz + 1.2, 120, 225, 255, 8, 60 * rayon) F.lampe(px - 2.2, py + 2.2, pz + 0.6, 150, 235, 255, 8, 60 * rayon)
                F.lampe(px, py, z0 + 9, 130, 225, 255, 30, 2600 * rayon)
                for k = 1, 5 do
                    montrer(F.hal[k], true)
                    pose(F.hal[k], px - O[1], py - O[2], z0 - 1 + ((t * 7 + k * 4) % 20) - O[3], 0, 0, t)
                end
            end
            F.lampe(J[1] + D[1] * 2.6 - 1.6, J[2] + D[2] * 2.6 + 1.6, z0 + 2.2 + h, 255, 214, 165, 9, 60) F.lampe(J[1] - D[1] * 2.4 + 1.2, J[2] - D[2] * 2.4 - 1.2, z0 + 2.6 + h, 130, 180, 255, 9, 50)
        end
        -- le corps : il regarde, se protege, puis decolle
        if t < 4.6 then U.corps(P.regarde) elseif t < 8.4 then U.corps(P.protege, 5) else U.corps(P.flotte, 2.2) end
        if t > 8.4 and i <= 5 then
            local k = t - 8.4
            h = if i <= 3 then 1.9 * doux(k / 4.2) + 0.10 * k elseif i == 4 then 2.4 + 0.9 * (k - 4.2) ^ 2 * 1.4 else 12 + (k - 8) * 16
            mettre(ped, J[1], J[2], z0 + h)
            tourner(ped, 0.10 * sin(k * 0.9), 0.08 * sin(k * 0.7), F.face + k * 0.16)
        end
        U.secousse = if rayon > 0 and i <= 5 then 0.35 else 0
    end
    local ok = U.film({
        { d = 5.6, f = function(u) return { J[1] - D[1] * 3.1 + 0.55, J[2] - D[2] * 3.1 - 0.75, z0 - 0.72 }, { J[1] + D[1] * 20, J[2] + D[2] * 20, z0 + mel(12.5, 17, doux(u)) }, 72 end },
        { d = 2.8, f = function(u) local x, y, z = U.os(ped, U.crane) return { x + D[1] * (1.25 - 0.15 * u) + 0.35, y + D[2] * (1.25 - 0.15 * u) - 0.45, z - 0.10 }, { x, y, z + 0.03 }, 38 end },
        { d = 4.2, f = function(u) return { J[1] - D[2] * 4.6 + D[1] * 2.4, J[2] + D[1] * 4.6 + D[2] * 2.4, z0 - 0.55 }, { J[1], J[2], z0 + 0.2 + h * 0.9 }, 52 end },
        { d = 3.6, f = function(u, t) return { J[1] - D[1] * 2.2, J[2] - D[2] * 2.2, z0 + h + 3.0 }, { J[1] + D[1] * 0.3, J[2] + D[2] * 0.3, z0 + h - 0.4 }, 70, 0.10 * u end },
        { d = 5.0, f = function(u, t) return { J[1] + D[2] * 60 - D[1] * 62, J[2] - D[1] * 60 - D[2] * 62, z0 + 22 + 10 * u }, { J[1], J[2], z0 + 62 + 40 * u }, 72 end },
        { d = 6.4, debut = function()
            U.blanc = 1 U.boucle(nil) U.son("c3_plane", 1.2) U.son("fin", 0.9)
            montrer(F.rai, false) for k = 1, 5 do montrer(F.hal[k], false) end
            mettre(ped, J[1], J[2], z0) voir(ped, false) h = 0
          end, f = function(u, t) -- le depart, vu de loin
            U.blanc = math.max(0, 1 - t * 1.6)
            local k = math.max(0, t - 1.0)
            local z = sz + 9 * k ^ 3.6
            F.vaisseau(t, sx, sy, z, 0.12, 0, F.face + t * 0.4 + 0.12 * k ^ 2.5, 26000)
            return { J[1] - D[1] * 560 + D[2] * 260, J[2] - D[2] * 560 - D[1] * 260, 38 }, { sx, sy, math.min(z, 262 + 900 * u) * 0.92 }, 66
          end },
        { d = 7.5, debut = function() U.expo(2.8) LUM = 0.36 montrer(F.terre, true) montrer(F.ciel, true) mettre(ped, O[1], O[2], O[3] - 30) pcall(function() Monde.set_weather("clear", true) Monde.set_clock(1, 0, 0, true) end) end, f = function(u, t) -- l'espace : la Terre et le vaisseau
            local w = O
            pose(F.terre, -60, 150, -20, 0, 0, t * 0.03)
            lampe(-190, 20, 60, 255, 250, 240, 330, 2.2e6) lampe(-170, 60, -60, 255, 250, 240, 300, 8e5)
            local e = freine_(u)
            F.vaisseau(t, w[1] + mel(-40, 330, e), w[2] + mel(260, 700, e), w[3] + mel(-60, 110, e), 0.35, 0.2, t * 0.25, 30000)
            return { w[1] - 10, w[2] - 95 + 6 * u, w[3] - 40 }, { w[1] + mel(-20, 40, u), w[2] + 200, w[3] + mel(18, 48, u) }, 62
          end },
    }, chaque)
    U.expo(nil) voir(ped, true) montrer(F.terre, false) montrer(F.ciel, false) montrer(F.rai, false) for k = 1, 5 do montrer(F.hal[k], false) end
    U.secousse, U.blanc, F.on = 0, 0, false U.boucle(nil)
    return ok
end

-- la table d'operation
function F.operation(): boolean
    local ped = moi()
    local function lit(b: number) mettre(ped, O[1], O[2] - 0.02, O[3] + 1.16 + b) tourner(ped, pi / 2, 0, 0) end
    local A, B = F.ca, F.cb
    local t_, coup, tombe = 0.0, false, 0.0
    local outil = F.outil
    local function dans_la_main()
        local x, y, z = U.os(ped, U.main_d)
        pose(outil, x - O[1], y - O[2], z - O[3], 0.4, 0, -0.6)
    end
    local function chaque(t: number, i: number)
        t_ = t
        eclairer(0, 0, t)
        lampe(-150, 20, 20, 255, 250, 240, 105, 6e5) lampe(-160, 60, 45, 255, 250, 240, 105, 6e5) lampe(-150, -20, 20, 255, 250, 240, 105, 6e5)
        lampe(-0.2, 0.7, 2.7, 235, 245, 255, 5, 110) lampe(-2.6, -2.2, 2.6, 120, 255, 200, 6, 120) lampe(2.6, 1.9, 2.7, 160, 215, 255, 7, 130) lampe(-2.9, 2.6, 2.4, 150, 200, 255, 7, 130) lampe(0.4, 7.4, 2.8, 190, 225, 255, 7, 160)
        if i <= 5 then
            if not coup then U.jouer(A, math.floor(t * 9) % A.n + 1) end U.jouer(B, math.floor(t * 6) % B.n + 1)
            local k = if i == 1 then -0.30 * doux((t - 2.5) / 3) elseif i == 5 then 0 else -0.10
            U.place(A, -1.42, -0.12, 0.12, -pi / 2, k) U.place(B, 1.05, -1.75, 0.12, 0.80, k * 1.2)
        end
        if i <= 4 then lit(0) end
        if i <= 2 then U.corps(P.allonge, 4) elseif i == 3 then U.corps(P.lutte, 5) elseif i == 4 then U.corps(P.prend, 6) end
    end
    local function visage() return U.os(ped, U.crane) end
    U.paupiere = 1 U.boucle("c3_ambiance", 0.8) U.boucle("c3_battement", 1.0, "coeur")
    local tete = U.ici({ 0, -0.80, 1.22 })
    local ok = U.film({
        { d = 7.0, debut = function() voir(ped, false) end, f = function(u, t) -- par ses yeux
            U.paupiere = 1 - (if t < 1.2 then 0.35 * sin(t / 1.2 * pi) elseif t < 2.0 then 0 else doux((t - 2.0) / 1.6))
            local k = sin(t * 0.8) * 0.5
            return tete, U.ici({ 0.05 - 0.75 * doux((t - 3.4) / 1.8) + 0.05 * k, 0.15 - 0.2 * doux((t - 3.4) / 1.8), 3.2 }), 80, 0.12 * sin(t * 0.7) * (1 - u)
          end },
        { d = 5.5, debut = function() voir(ped, true) U.paupiere = 0 end, f = function(u) return U.ici({ 5.6 - 1.0 * u, 5.4 - 0.8 * u, 3.3 }), U.ici({ -0.6, -0.4, 1.2 }), 56 end },
        { d = 4.5, debut = function() U.son("grogne2", 0.9) end, f = function(u) return U.ici({ 0.95, 0.75, 1.62 }), U.ici({ -0.15, -0.65 + 0.05 * u, 1.35 }), 50 end },
        { d = 2.6, debut = function() montrer(outil, true) end, f = function(u, t) -- la main trouve l'instrument
            if t < 1.5 then pose(outil, 1.02, -0.06, 0.93, 0, 0, 0.3) else dans_la_main() if not F.pris then F.pris = true U.son("c3_lame", 0.7) end end
            return U.ici({ 1.75, 0.75, 1.65 }), U.ici({ 0.75, -0.15, 0.98 }), 44
          end },
        { d = 1.5, debut = function() U.boucle(nil, nil, "coeur") end, f = function(u, t) -- le coup
            local k = doux(t / 0.32)
            tourner(ped, mel(pi / 2, 0.30, k), 0, 0) mettre(ped, O[1], O[2] + 0.05, O[3] + mel(1.16, 1.10, k))
            U.corps(if t < 0.34 then P.arme else P.frappe, if t < 0.34 then 14 else 20) dans_la_main()
            if t > 0.50 and not coup then coup = true U.son("c3_coup", 1.5) U.son("c3_lame", 1.0) U.secousse = 2.2 U.rouge = 0.25 U.son("cri2", 1.4) U.jouer(A, 0) A.k = nil end
            if coup then U.secousse = math.max(0, U.secousse - U.dt * 5) U.jouer(F.cc, math.clamp(math.floor((t - 0.5) * 9) + 1, 1, F.cc.n)) lampe(-0.8, 0.1, 1.9, 120, 255, 190, 4, 120 * math.max(0, 1 - (t - 0.5) * 4)) end
            return U.ici({ 1.9 - 0.2 * u, 2.3, 1.75 }), U.ici({ -0.55, -0.1, 1.45 }), 52
          end },
        { d = 2.6, f = function(u, t) -- l'alien s'effondre
            tombe = t + 1.0
            U.jouer(F.cc, math.clamp(math.floor(tombe * 9) + 1, 1, F.cc.n)) U.secousse = 0
            U.jouer(B, 1)
            if t < 1.1 then tourner(ped, mel(0.30, 0, doux(t)), 0, mel(0, -pi / 2, doux(t))) mettre(ped, O[1] + 0.9 * doux(t), O[2] + 0.2 * doux(t), O[3] + mel(1.10, 1.15, doux(t))) U.corps(P.arme, 6) dans_la_main()
            else U.corps(nil) mettre(ped, O[1] + 0.95, O[2] + 1.3, O[3] + 1.12) tourner(ped, 0, 0, 0) montrer(outil, false) end
            return U.ici({ -3.9, 2.6, 0.75 }), U.ici({ -1.6 + 0.4 * u, -0.1, 0.85 }), 58
          end },
        { d = 2.3, debut = function() N.porte(N.portes[1], 0.3) tourner(ped, 0, 0, 0) mettre(ped, O[1] + 0.6, O[2] + 2.3, O[3] + 1.05) F.court = true U.son("cri3", 1.2) end, f = function(u, t) -- la fuite
            U.jouer(F.cc, F.cc.n) U.jouer(B, math.floor(t * 12) % B.n + 1) N.porte(N.portes[1], (t - 0.4) * 1.6)
            local k = t * 0.95 * 2 * pi / 0.72 -- foulee
            local g, d = sin(k), sin(k + pi)
            local function jambe(s: number, x: number) return { x, 0.15 + 0.85 * s, -0.85 }, { x * 0.8, 0.15 + 0.85 * s - 0.75 * (1 - s) * 0.7, -0.85 } end
            local tl, cl = jambe(g, -0.10) local tr, cr = jambe(d, 0.10)
            U.corps({ arch = -0.16, nod = 0.1, thigh_l = tl, calf_l = cl, thigh_r = tr, calf_r = cr, upper_l = { -0.35, 0.75 * d, -0.80 }, fore_l = { -0.10, 0.75 + 0.5 * d, 0.15 + 0.3 * d }, upper_r = { 0.35, 0.75 * g, -0.80 }, fore_r = { 0.10, 0.75 + 0.5 * g, 0.15 + 0.3 * g } }, 22)
            mettre(ped, O[1] + mel(0.95, 0, doux(t / 1.2)), O[2] + 2.2 + 4.0 * math.max(0, t - 0.15), O[3] + 1.03 + 0.05 * math.abs(cos(k)))
            return U.ici({ 1.75, 10.6, 1.45 }), U.ici({ 0.1, 3.5 + 2.2 * u, 1.25 }), 54
          end },
    }, chaque)
    U.paupiere, U.secousse, F.pris = 0, 0, false montrer(outil, false) U.boucle(nil, nil, "coeur")
    return ok
end
function F.charger_operation()
    F.ca = U.suite("aco", 14, -1.42, -0.12, 0.12, -pi / 2) F.cb = U.suite("aci", 12, 0.95, -1.75, 0.12, 0.50) F.cc = U.suite("acf", 12, -1.42, -0.12, 0.12, -pi / 2)
    F.outil = piece("n_outil", 1.02, -0.06, 0.93, 0.3, false)
end
-- ==== le mini-jeu : casier, labyrinthe, enigmes, la reine, le cube ====
local J = { etape = "", t = 0.0, monstres = {}, traits = {}, mort = false, cp = { 0, 20, 0 }, bot = false } :: any
local function cel(x: number, y: number): (number, number) return math.floor(x / 8 + 0.5), math.floor((y - 12) / 8 + 0.5) end
local VOIS = {} :: any
for _, l in LIENS do
    local a, b = l[1] * 100 + l[2], l[3] * 100 + l[4]
    VOIS[a] = VOIS[a] or {} VOIS[b] = VOIS[b] or {}
    table.insert(VOIS[a], b) table.insert(VOIS[b], a)
end
local function centre_cel(k: number): (number, number) local j = k % 100 local i = (k - j) / 100 return 8 * i, 12 + 8 * j end
local function chemin(a: number, b: number): (number?, number) -- prochaine case vers b, et la distance
    if a == b then return a, 0 end
    if not VOIS[a] or not VOIS[b] then return nil, 99 end
    local d, f, i = { [b] = 0 } :: any, { b }, 1
    while f[i] do
        for _, v in VOIS[f[i]] do if d[v] == nil then d[v] = d[f[i]] + 1 table.insert(f, v) if v == a then for _, w in VOIS[a] do if d[w] == d[a] - 1 then return w, d[a] end end end end end
        i += 1
    end
    return nil, 99
end
function J.presse(): boolean -- la touche d'action
    if U.question then return false end
    if J.bot_e then J.bot_e = false return true end
    return vise.input.just_pressed("E") or vise.input.pad_just_pressed("X")
end
function J.autre(): boolean
    if U.question then return false end
    if J.bot_f then J.bot_f = false return true end
    return vise.input.just_pressed("F") or vise.input.just_pressed("RIGHT") or vise.input.pad_just_pressed("Y") or vise.input.pad_just_pressed("DPAD_RIGHT")
end
function J.moi(): (number, number, number) local x, y, z = ou(moi()) return x - O[1], y - O[2], z - O[3] end
function J.placer(x: number, y: number, z: number, c: number)
    local p = moi()
    mettre(p, O[1] + x, O[2] + y, O[3] + z + 1.02) tourner(p, 0, 0, c) call("ENTITY::SET_ENTITY_HEADING", "h,f32->", p, c)
    J.recadre, J.vers = 1.2, c
end
function J.regard(cap: number) -- tourne la camera du jeu vers un cap, par les commandes de regard
    local _, rx, _, rz = call("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
    if type(rz) ~= "number" then return 0 end
    local e, a = (cap - rz + pi) % (2 * pi) - pi, -0.06 - rx
    call("PAD::SET_CONTROL_VALUE_NEXT_FRAME", "i32,u32,f32->b", 0, vise.joaat("INPUT_LOOK_LR"), math.clamp(-e * 3, -1, 1))
    call("PAD::SET_CONTROL_VALUE_NEXT_FRAME", "i32,u32,f32->b", 0, vise.joaat("INPUT_LOOK_UD"), math.clamp(-a * 3, -1, 1))
    return e
end
function J.blesser(k: number)
    if J.mort or (J.abri or 0) > 0 or U.question then return end
    U.vie = (U.vie or 1) - k U.rouge = 1 J.repos = 0
    call("CAMERA::SHAKE_GAMEPLAY_CAM", "i32,f32->", signe(vise.joaat("LARGE_EXPLOSION_SHAKE")), 0.10)
    if U.vie <= 0 then J.mort = true end
end
function J.retour(msg: string?) -- revenir au dernier passage
    U.fondu(1, 4, true)
    J.placer(J.cp[1], J.cp[2], 0, J.cp[3]) U.vie, J.mort, J.abri = 1, false, 2.0
    for _, m in J.monstres do if m.vie > 0 and m.x0 then m.x, m.y = m.x0, m.y0 end end
    image() image()
    U.fondu(0, 2) if msg then U.dire(msg, 4) end
end
-- ------------------------------------------------------------ armes
local K17 = 0x5875B5DC -- le pistolet du jeu qui sert de support au pistolet laser
function J.degainer()
    local p = moi()
    local _, a = call("WEAPON::HAS_PED_GOT_WEAPON", "h,u32,i32,b->b", p, K17, 0, false)
    if a == true then call("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", p, K17, true, 0, false, false, 0) end
end
function J.armer()
    local p = moi()
    local _, a = call("WEAPON::HAS_PED_GOT_WEAPON", "h,u32,i32,b->b", p, K17, 0, false)
    if a ~= true then call("VISE::_GIVE_ITEM_TO_PED", "h,u32,i32->i32", p, K17, 1) end
    for i = 1, 40 do
        vise.wait(50) _, a = call("WEAPON::HAS_PED_GOT_WEAPON", "h,u32,i32,b->b", p, K17, 0, false)
        if a == true then break end
    end
    J.degainer() call("WEAPON::_SET_PED_INFINITE_AMMO_ALL", "h,b->", p, true)
    J.arme, J.k17 = true, true
end
local function axe(h: any, x: number, y: number, z: number): (number, number, number) local _, a, b, c = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", h, x, y, z) return a or 0, b or 0, c or 0 end
function J.pistolet(dt: number)
    local p = moi()
    local ok, w = call("WEAPON::GET_CURRENT_PED_WEAPON_ENTITY_INDEX", "h,i32->h", p, 0)
    if not J.arme or not ok or type(w) ~= "string" or not vise.native.handle_valid(w) then montrer(J.pis, false) return end
    local ax, ay, az = axe(w, 0, 0, 0) local bx, by, bz = axe(w, 1, 0, 0)
    local dx, dy, dz = bx - ax, by - ay, bz - az
    voir(w, false)
    local zx, zy, zz = axe(w, 0, 0, 1) zx, zy, zz = zx - ax, zy - ay, zz - az
    pose(J.pis, ax - O[1], ay - O[2], az - O[3], math.asin(math.clamp(dz, -1, 1)), math.atan2(-(dx * zy - dy * zx), zz), math.atan2(-dx, dy)) montrer(J.pis, true)
    local ok2, tir = call("PED::IS_PED_SHOOTING", "h->b", p)
    J.delai = math.max(0, (J.delai or 0) - dt)
    if (ok2 and tir == true or J.bot_tir) and J.delai <= 0 then J.delai = 0.16 J.tirer(ax + dx * 0.3, ay + dy * 0.3, az + dz * 0.3) end
end
local function rayon_mur(a: any, b: any): boolean
    local ok, id = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", a[1], a[2], a[3], b[1], b[2], b[3], 19, moi(), 7)
    if not ok or type(id) ~= "number" then return false end
    local hit, p, n, e = buffer.create(16), buffer.create(32), buffer.create(32), buffer.create(32)
    local ok2 = call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32", id, hit, p, n, e, false)
    return ok2 and buffer.readu32(hit, 0) ~= 0
end
function J.tirer(gx: number, gy: number, gz: number)
    local _, cx, cy, cz = call("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
    local _, rx, _, rz = call("CAMERA::GET_FINAL_RENDERED_CAM_ROT", "i32->v3", 2)
    local d = { -sin(rz) * cos(rx), cos(rz) * cos(rx), sin(rx) }
    if J.bot_tir then local v = J.bot_tir local l = math.sqrt((v[1] - cx) ^ 2 + (v[2] - cy) ^ 2 + (v[3] - cz) ^ 2) d = { (v[1] - cx) / l, (v[2] - cy) / l, (v[3] - cz) / l } J.bot_tir = nil end
    local best, qui = 60.0, nil :: any
    for _, c in J.cibles() do -- { x, y, z bas, z haut, rayon, quand touche }
        local px, py = c[1] + O[1] - cx, c[2] + O[2] - cy
        local l = math.sqrt(d[1] ^ 2 + d[2] ^ 2)
        local s = (px * d[1] + py * d[2]) / (l * l)
        if s > 0.5 and s < best then
            local ex, ey, z = d[1] * s - px, d[2] * s - py, cz + d[3] * s - O[3]
            if math.sqrt(ex * ex + ey * ey) < c[5] and z > c[3] and z < c[4] then best, qui = s, c end
        end
    end
    local fin = { cx + d[1] * best, cy + d[2] * best, cz + d[3] * best }
    U.bruit("c3_laser", gx, gy, gz, 1.1, 4, 60)
    local tr = nil
    for _, t in J.traits do if t.u == nil then tr = t break end end
    if tr then
        local vx, vy, vz = fin[1] - gx, fin[2] - gy, fin[3] - gz
        local l = math.sqrt(vx * vx + vy * vy + vz * vz)
        tr.u, tr.a, tr.d, tr.l = 0, { gx - O[1], gy - O[2], gz - O[3] }, { vx / l, vy / l, vz / l }, math.min(l, 45)
        tr.rx, tr.rz = math.asin(math.clamp(vz / l, -1, 1)), math.atan2(-vx, vy)
    end
    if qui and not rayon_mur({ cx + d[1] * 1.2, cy + d[2] * 1.2, cz + d[3] * 1.2 }, { fin[1] - d[1] * (qui[7] or 0.7), fin[2] - d[2] * (qui[7] or 0.7), fin[3] - d[3] * (qui[7] or 0.7) }) then
        U.bruit("c3_impact", fin[1], fin[2], fin[3], 0.9, 4, 50)
        J.eclat = { x = fin[1] - O[1], y = fin[2] - O[2], z = fin[3] - O[3], t = 0.25 }
        qui[6]()
    end
end
function J.voler_traits(dt: number)
    for _, t in J.traits do
        if t.u then
            t.u += dt * 95
            if t.u > t.l then t.u = nil montrer(t.p, false) else
                local x, y, z = t.a[1] + t.d[1] * t.u, t.a[2] + t.d[2] * t.u, t.a[3] + t.d[3] * t.u
                pose(t.p, x, y, z, t.rx, 0, t.rz) montrer(t.p, true) lampe(x, y, z, 255, 70, 50, 6, 60)
            end
        end
    end
    local e = J.eclat if e then e.t -= dt if e.t <= 0 then J.eclat = nil else lampe(e.x, e.y, e.z, 255, 120, 80, 6, 700 * e.t) end end
end
-- ------------------------------------------------------------ monstres
function J.monstre(genre: string, x: number, y: number): any
    local m = { g = genre, x = x, y = y, x0 = x, y0 = y, c = 0.0, k = math.random() * 5, vie = 2, coup = 0, z = 0.0 } :: any
    if genre == "chir" then m.s, m.v, m.fps = U.suite("acm", 16, x, y, 0, 0), 1.7, 13 m.vie = 3
    elseif genre == "fauch" then m.s, m.v, m.fps, m.dort = U.suite("afr", 14, x, y, 0, 0), 4.0, 20, true
    else m.s, m.v, m.fps, m.z = U.suite("amf", 14, x, y, 2.0, 0), 1.5, 9, 1.4 end
    table.insert(J.monstres, m)
    return m
end
function J.toucher(m: any)
    if m.vie <= 0 then return end
    m.vie -= 1 m.recul = 0.25 m.vu = true m.dort = false
    if m.vie <= 0 then
        U.bruit(if m.g == "chir" then "agonie" else "hurle2", O[1] + m.x, O[2] + m.y, O[3] + 1.5, 1, 4, 50)
        U.jouer(m.s, 0) m.s.k = nil m.f = 0.0
        if J.at and J.at.m == m then J.at.m = nil U.jouer(J.at, 0) J.at.k = nil end
        m.fin = if m.g == "chir" then J.cf elseif m.g == "fauch" then J.fd else nil
        if m.fin then for i = 1, m.fin.n do if m.fin[i] then montrer(m.fin[i], false) end end m.fin.k = nil m.fin.m = m U.place(m.fin, m.x, m.y, 0, m.c) end
    else U.bruit("grogne" .. math.random(1, 3), O[1] + m.x, O[2] + m.y, O[3] + 1.5, 0.9, 4, 40) end
end
J.boites = { { -13, 62.8, 2.9, 1.2 }, { -3, 62.8, 2.9, 1.2 } } :: any -- consoles du labo : on les contourne
function J.vivre(dt: number, px: number, py: number)
    local pk = (function() local i, j = cel(px, py) return i * 100 + j end)()
    for _, m in J.monstres do
        if m.vie <= 0 then
            if m.f then
                m.f += dt * 10
                if m.fin and m.fin.m == m then U.jouer(m.fin, math.clamp(math.floor(m.f) + 1, 1, m.fin.n)) if m.f > 70 then U.jouer(m.fin, 0) m.fin.k = nil m.f = nil end end
            end
            continue
        end
        local d = dist(m.x, m.y, px, py)
        m.coup = math.max(0, m.coup - dt) m.recul = math.max(0, (m.recul or 0) - dt)
        local tx, ty, va = px, py, false
        if m.g == "chir" then
            local i, j = cel(m.x, m.y) local k = i * 100 + j
            local n, l = chemin(k, pk)
            for _, o in J.monstres do if o ~= m and o.vie > 0 and o.vu and m.vu and dist(m.x, m.y, o.x, o.y) < 1.9 and dist(o.x, o.y, px, py) < d then l = 99 m.but = nil m.file = true end end
            if n and l <= (if m.vu then 6 else 3) then
                if not m.vu then m.vu = true U.bruit("hurle" .. math.random(1, 3), O[1] + m.x, O[2] + m.y, O[3] + 1.8, 0.8, 5, 45) end
                va = true
                if l > 0 then
                    local ax, ay = centre_cel(k) local bx, by = centre_cel(n)
                    local cote = if bx ~= ax then math.abs(m.y - ay) else math.abs(m.x - ax)
                    if cote > 0.7 then tx, ty = ax, ay else tx, ty = bx, by end
                end
            elseif m.file then m.file = false -- il attend son tour derriere l'autre
            else -- il fait sa ronde
                if not m.but or dist(m.x, m.y, m.bx, m.by) < 0.4 then
                    local v = VOIS[k] if v then local q = v[math.random(1, #v)] m.but = q m.bx, m.by = centre_cel(q) end
                end
                if m.but then tx, ty, va = m.bx, m.by, true end
            end
        elseif m.g == "fauch" then
            if m.dort and d < 7 then m.dort = false U.bruit("bondit", O[1] + m.x, O[2] + m.y, O[3] + 1, 1.2, 5, 50) end
            va = not m.dort
        else va = d < 20 end
        if m.recul > 0 then va = false end
        local portee = if m.g == "med" then 1.5 elseif m.g == "fauch" then 1.9 else 1.7
        if va and not (d < portee * 0.8) then
            local l = math.max(0.01, dist(m.x, m.y, tx, ty))
            local ux, uy = (tx - m.x) / l, (ty - m.y) / l
            local v = m.v * (if m.g == "chir" and not m.vu then 0.6 else 1)
            m.x += ux * math.min(l, v * dt) m.y += uy * math.min(l, v * dt)
            local vis = math.atan2(-ux, uy)
            local e = (vis - m.c + pi) % (2 * pi) - pi m.c += math.clamp(e, -5 * dt, 5 * dt)
            m.k += dt * m.fps * (v / m.v)
        elseif m.g == "med" then m.k += dt * m.fps end
        if m.g == "fauch" then for _, b in J.boites do -- il contourne les consoles
            local ex, ey = m.x - b[1], m.y - b[2]
            if math.abs(ex) < b[3] + 0.5 and math.abs(ey) < b[4] + 0.5 then if (b[3] + 0.5 - math.abs(ex)) < (b[4] + 0.5 - math.abs(ey)) then m.x = b[1] + (b[3] + 0.5) * (if ex > 0 then 1 else -1) else m.y = b[2] + (b[4] + 0.5) * (if ey > 0 then 1 else -1) end end
        end end
        for _, o in J.monstres do if o ~= m and o.vie > 0 then local e = dist(m.x, m.y, o.x, o.y) if e < 1.1 and e > 0.01 and m.g ~= "chir" then m.x += (m.x - o.x) / e * dt * 2 m.y += (m.y - o.y) / e * dt * 2 end end end
        if d < portee and m.coup <= 0 and m.recul <= 0 and not m.dort then
            m.coup = if m.g == "fauch" then 1.1 else 1.4
            U.bruit(if m.g == "med" then "c3_faux" else "dechire", O[1] + m.x, O[2] + m.y, O[3] + 1.4, 1, 4, 40)
            J.blesser(if m.g == "fauch" then 0.20 else 0.24)
            if m.g == "med" then m.x -= (px - m.x) / d * 3 m.y -= (py - m.y) / d * 3 end
        end
        local z = if m.g == "med" then m.z + 0.25 * sin(J.t * 1.6 + m.x0) else 0
        for i = 1, m.s.n do local p = m.s[i] p.x, p.y, p.z, p.c = m.x, m.y, z, m.c end
        local frappe = m.g == "chir" and d < portee and (J.at.m == nil or J.at.m == m)
        if frappe then -- il se penche et tranche
            J.at.m = m m.k += dt * 15 U.jouer(m.s, 0) m.s.k = nil
            for i = 1, J.at.n do local p = J.at[i] p.x, p.y, p.z, p.a, p.c = m.x, m.y, 0, -0.18, m.c end
            U.jouer(J.at, math.floor(m.k) % J.at.n + 1) U.chute(J.at)
        else
            if J.at and J.at.m == m then J.at.m = nil U.jouer(J.at, 0) J.at.k = nil end
            U.jouer(m.s, (if m.dort then 0 else math.floor(m.k)) % m.s.n + 1) U.chute(m.s)
        end
        if d < 14 then lampe(m.x, m.y, 2.6, if m.g == "med" then 120 else 190, 235, 255, 4, if m.g == "med" then 60 else 22) end
    end
end
function J.cibles(): any
    local l = {} :: any
    for _, m in J.monstres do if m.vie > 0 then table.insert(l, { m.x, m.y, if m.g == "med" then 0.8 else 0.1, if m.g == "med" then 3.6 elseif m.g == "chir" then 2.7 else 2.2, 0.7, function() J.toucher(m) end }) end end
    for _, c in J.plus or {} do table.insert(l, c) end
    return l
end
function J.oublier_monstres()
    for _, m in J.monstres do for i = 1, m.s.n do oublier(m.s[i]) end end
    table.clear(J.monstres)
end
-- ------------------------------------------------------------ portes et portails
function J.portes(dt: number, px: number, py: number)
    for _, d in N.portes do
        local pres = dist(d.x, d.y, px, py) < 3.4
        for _, m in J.monstres do if m.vie > 0 and dist(d.x, d.y, m.x, m.y) < 2.6 then pres = true end end
        local but = if pres and not d.ferme then 1 else 0
        if d.ferme and dist(d.x, d.y, px, py) < 2.6 then
            U.dire(d.dit or "", 0.6)
            if not d.annonce then d.annonce = true U.bruit("c3_verrou", O[1] + d.x, O[2] + d.y, O[3] + 1.5, 1, 4, 40) end
        elseif d.ferme then d.annonce = false end
        if but == 1 and d.u < 0.02 then U.bruit("c3_porte", O[1] + d.x, O[2] + d.y, O[3] + 1.5, 0.9, 4, 40) end
        if d.u ~= but then N.porte(d, math.clamp(d.u + math.clamp(but - d.u, -dt * 1.5, dt * 1.9), 0, 1)) end
        if d.ferme and dist(d.x, d.y, px, py) < 14 then lampe(d.x + sin(d.c) * 0.7, d.y - cos(d.c) * 0.7, 3.3, 255, 40, 30, 4, 40) end
    end
end
local DIR = { N = { 0, 1 }, S = { 0, -1 }, E = { 1, 0 }, O = { -1, 0 } } :: any
function J.portail(x: number, y: number, c: number, cache: boolean?): any
    return { x = x, y = y, c = c, a = piece("n_portail", x, y, 0, c, not cache, not cache), v = piece("n_vortex", x, y, 1.85, c, not cache), on = not cache }
end
function J.tourner_portails(px: number, py: number, liste: any): any -- rend le portail traverse
    J.gele = math.max(0, (J.gele or 0) - U.dt)
    local r = nil
    for _, q in liste do
        if q.on and dist(q.x, q.y, px, py) < 30 then
            pose(q.v, q.x, q.y, 1.85, 0, J.t * 0.9, q.c)
            for _, s in { -1, 1 } do lampe(q.x + sin(q.c) * 1.2 * s, q.y - cos(q.c) * 1.2 * s, 1.9, 160, 130, 255, 6, 90 + 30 * sin(J.t * 5)) end
            local ex, ey = px - q.x, py - q.y
            local le, de = ex * cos(q.c) + ey * sin(q.c), -ex * sin(q.c) + ey * cos(q.c)
            if J.gele <= 0 and math.abs(le) < 1.4 and math.abs(de) < 0.62 then r = q end
        end
    end
    return r
end
function J.sauter(x: number, y: number, c: number) -- passage par un portail
    U.son("c3_portail", 1.1) U.blanc = 1 J.gele = 1.6
    J.placer(x, y, 0, c)
    for i = 1, 24 do U.blanc = 1 - i / 24 image() end
    U.blanc = 0
end
-- ==== les etapes et les enigmes ====
local SOL_X, SOL_Y = {}, {} :: any
local PYL = { { -17.3, 66.0 }, { -12.6, 67.4 }, { -8.0, 61.6 }, { -3.4, 67.4 }, { 1.3, 66.0 } } :: any
local COEUR = { -8.0, 240.0 }
local PIL = {} :: any
for k = 1, 4 do local a = (2 * k - 1) * pi / 4 PIL[k] = { COEUR[1] + 14 * cos(a), COEUR[2] + 14 * sin(a) } end
local function melange(n: number): any local l = {} for i = 1, n do l[i] = i end for i = n, 2, -1 do local j = math.random(1, i) l[i], l[j] = l[j], l[i] end return l end
function J.charger_a()
    J.casier = piece("n_casier", 8.4, 15.1, 0, 0, true, true) J.casier_p = piece("n_casier_p", 7.93, 14.72, 0, 0, true)
    J.pis = piece("n_pistolet", 8.4, 14.95, 1.24, pi / 2, true)
    J.traits = {} for i = 1, 3 do J.traits[i] = { p = piece("n_trait", 0, 0, -8, 0, false) } end
    local m = melange(8)
    J.code, J.reste = { m[1], m[2], m[3], m[4] }, { m[5], m[6], m[7], m[8] }
    local ou_ = { { -1, 2 }, { 1, 3 }, { -3, 1 }, { -3, 5 } } local ordre = melange(4)
    J.plaques = {}
    for i = 1, 4 do
        local c = ou_[i] local x, y = 8 * c[1] + 2.12, 12 + 8 * c[2]
        J.plaques[i] = { x = x, y = y, n = ordre[i], g = J.code[ordre[i]], a = piece("n_g" .. (J.code[ordre[i]] - 1), x, y, 1.80, -pi / 2, true), b = piece("n_p" .. ordre[i], x, y, 1.28, -pi / 2, true) }
    end
    J.pup = piece("n_pupitre", -6.1, 52, 0, -pi / 2, true, true) J.choix = piece("n_choix", -5.97, 52, 1.5, -pi / 2, true)
    J.cases, J.mis, J.curseur = {}, {}, 1
    for i = 1, 4 do
        J.cases[i] = {} J.mis[i] = math.random(1, 8)
        for g = 1, 8 do J.cases[i][g] = piece("n_g" .. (g - 1), -5.97, 52 - (i - 2.5) * 0.76, 1.5, -pi / 2, g == J.mis[i]) end
    end
    J.pa = { J.portail(0, 37.55, 0), J.portail(-24, 18.45, 0), J.portail(6.45, 44, pi / 2), J.portail(-24, 53.55, 0) }
    J.cf = U.suite("acf", 12, 0, 0, 0, 0) J.at = U.suite("aco", 14, 0, 0, 0, 0)
    J.monstre("chir", -16, 36) J.monstre("chir", 16, 36) J.monstre("chir", -16, 44)
end
function J.charger_b()
    J.lum, J.pyl = { true, true, true, true, true }, {}
    repeat
        for i = 1, 5 do J.lum[i] = true end
        local n = 0
        for i = 1, 5 do if math.random() < 0.55 then n += 1 for _, k in { i, i % 5 + 1, (i - 2) % 5 + 1 } do J.lum[k] = not J.lum[k] end end end
    until n >= 2 and not (J.lum[1] and J.lum[2] and J.lum[3] and J.lum[4] and J.lum[5])
    for i, q in PYL do J.pyl[i] = { x = q[1], y = q[2], s = piece("n_pylone", q[1], q[2], 0, 0, true, true), on = piece("n_cr_on", q[1], q[2], 1.9, 0, J.lum[i]), off = piece("n_cr_off", q[1], q[2], 1.9, 0, not J.lum[i]) } end
    for i, x in { -17.6, -14.8, -1.2, 1.6 } do piece(if i % 2 == 0 then "aci03" else "afi02", x, 70.35, 0.12, pi, true) end
    J.fd = U.suite("afd", 9, 0, 0, 0, 0)
    J.monstre("fauch", -18.5, 60.2).c = -0.8 J.monstre("fauch", 2.4, 60.0).c = 0.8
    J.dalles, J.route = {}, {}
    local c = math.random(1, 3)
    for k = 1, 6 do
        J.route[k] = c J.dalles[k] = {}
        for j = 1, 3 do local x, y = -8 + (j - 2) * 2.2, 104 + 9.35 + (k - 1) * 3.9 J.dalles[k][j] = { x = x, y = y, a = piece("n_dalle", x, y, 0, 0, true, true), l = piece("n_dalle_l", x, y, 0.004, 0, false) } end
        local n repeat n = math.clamp(c + math.random(-1, 1), 1, 3) until n ~= c or math.random() < 0.25 c = n
    end
    J.rouge_d = piece("n_dalle_r", 0, 0, -30, 0, false)
    local ordre = melange(3) -- lequel des trois portails est le bon
    J.pc = { J.portail(-13.6, 144, pi / 2), J.portail(-8, 150.2, 0), J.portail(-2.4, 144, pi / 2) }
    J.pc_bon = ordre[1]
    local h = melange(4)
    for i, q in J.pc do
        local g = if i == J.pc_bon then J.reste[1] else J.code[h[i]]
        local c = ({ pi / 2, 0, -pi / 2 })[i]
        piece("n_g" .. (g - 1), q.x + 0.32 * sin(c), q.y - 0.32 * cos(c), 4.45, c, true)
    end
    J.monstre("med", -14, 108) J.monstre("med", -2, 118) J.monstre("med", -10, 126)
end
function J.vider(l: any) for _, p in l do if type(p) == "table" then if p.nom then oublier(p) p.mort = true elseif p.n then for i = 1, p.n do oublier(p[i]) p[i].mort = true end end end end for i = #pieces, 1, -1 do if pieces[i].mort then table.remove(pieces, i) end end end
function J.oter_a() -- le labyrinthe est resolu : on libere la place
    J.oublier_monstres() J.vider({ J.cf, J.at, J.casier_p }) J.cf, J.at = nil, nil
    for i = 1, 4 do J.vider({ J.plaques[i].a, J.plaques[i].b, J.pa[i].a, J.pa[i].v }) for g = 1, 8 do if g ~= J.mis[i] then J.vider({ J.cases[i][g] }) end end end
end
function J.oter_b()
    J.oublier_monstres() J.vider({ J.fd, J.rouge_d }) J.fd = nil
    for _, q in J.pyl do J.vider({ q.s, q.on, q.off }) end
    for k = 1, 6 do for j = 1, 3 do J.vider({ J.dalles[k][j].l }) end end
end
function J.charger_c()
    J.autel = piece("n_autel", COEUR[1], COEUR[2], 0, 0, true, true) J.bouclier = piece("n_bouclier", COEUR[1], COEUR[2], 0, 0, true)
    J.cube = piece("n_cube", COEUR[1], COEUR[2], 1.55, 0, true)
    J.ri, J.ra, J.rd = U.suite("ari", 14, COEUR[1], COEUR[2] + 11, 0, pi), U.suite("ara", 12, COEUR[1], COEUR[2] + 11, 0, pi), U.suite("ard", 10, COEUR[1], COEUR[2] + 11, 0, pi)
    J.halo = { piece("n_halo", 0, 0, 0.05, 0, false), piece("n_halo", 0, 0, 0.05, 0, false) }
    J.eclair = {} for k = 1, 4 do J.eclair[k] = piece("n_cr_on", PIL[k][1], PIL[k][2], 4.9, 0, false) end
    J.pd = J.portail(COEUR[1], COEUR[2] - 16.5, 0, true)
    J.nef = piece("n_chasse", -94, 240, 1.17, pi / 2, true, true)
end
-- ------------------------------------------------------------ une image de jeu, commune a toutes les etapes
function J.pas(): (number, number, number)
    local dt = image() J.t += dt
    local x, y, z = J.moi()
    J.abri = math.max(0, (J.abri or 0) - dt) J.repos = (J.repos or 0) + dt
    if (J.repos or 0) > 6 and U.vie then U.vie = math.min(1, U.vie + dt * 0.08) end
    U.touche = ""
    if (J.recadre or 0) > 0 then J.recadre -= dt if math.abs(J.regard(J.vers)) < 0.08 then J.recadre = math.min(J.recadre, 0.1) end end
    if y > 200 and x > -50 then lampe(COEUR[1], COEUR[2] - 4, 11, 255, 170, 220, 34, 2600) lampe(COEUR[1] - 12, COEUR[2] + 6, 6, 170, 140, 255, 26, 1300) lampe(COEUR[1] + 12, COEUR[2] + 6, 6, 170, 140, 255, 26, 1300) end
    if x < -60 and y > 200 then lampe(-90, 240, 11, 190, 225, 255, 34, 2600) lampe(-76, 240, 5, 255, 200, 150, 20, 500) end
    eclairer(x, y, J.t)
    lampe(-150, 20, 20, 255, 250, 240, 105, 6e5) lampe(-160, 60, 45, 255, 250, 240, 105, 6e5) lampe(-150, 95, 10, 255, 250, 240, 105, 6e5)
    lampe(x + 1.2, y + 1.2, z + 1.6, 200, 230, 255, 5, 9) -- on distingue toujours le joueur
    if y > 66 and y < 140 then -- la cite, eclairee par ses tours
        lampe(-8, 92, 15, 170, 150, 255, 44, 3200) lampe(-8, 122, 15, 150, 190, 255, 44, 3200) lampe(-30, 104, 4, 90, 200, 255, 38, 2200) lampe(14, 104, -2, 255, 150, 90, 38, 2200) lampe(-8, 104, -16, 220, 90, 255, 36, 2600)
    end
    lampe(U.p[1] - O[1], U.p[2] - O[2], U.p[3] - O[3] + 0.5, 215, 228, 255, 7, 42) -- le personnage reste lisible
    J.pistolet(dt) J.voler_traits(dt) J.vivre(dt, x, y) J.portes(dt, x, y)
    if z < -5 and not J.tombe then J.mort = true J.chute = true end
    if U.question or (J.calme or 0) > 0 then
        J.calme = math.max(0, (J.calme or 0) - dt)
        for _, n in J.tirs do pcall(vise.native.call, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, n, false) end
    end
    if J.mort then U.question = nil local c = J.chute J.chute = false J.retour(if c then T("Tu es tombé... Mémorise bien le chemin.", "You fell... Memorize the path.") else nil) J.rejouer = true return J.moi() end
    return x, y, z
end
function J.reussi(s: string) U.son("c3_juste", 0.9) U.dire(s, 5) end
-- ------------------------------------------------------------ l'aide : "Voulez-vous reveler ... ?" apres 30 s sur une enigme
J.tirs = {} for _, n in { "INPUT_ATTACK", "INPUT_ATTACK2", "INPUT_JUMP", "INPUT_MELEE_ATTACK_LIGHT", "INPUT_ENTER" } do table.insert(J.tirs, vise.joaat(n)) end
J.attente, J.relance = 30, 60 -- secondes sur l'enigme avant la question, puis apres un "non"
function J.demander(titre: string): number? -- la question a l'ecran ; rend 1 (oui) ou 2 (non) une fois choisi
    local I, q = vise.input, U.question
    if not q then q = { choix = 1, t = 0.0, titre = titre } U.question = q U.son("c3_note3", 0.6) end
    q.t += U.dt
    if I.just_pressed("LEFT") or I.pad_just_pressed("DPAD_LEFT") then q.choix = 1 U.son("c3_note1", 0.4) end
    if I.just_pressed("RIGHT") or I.pad_just_pressed("DPAD_RIGHT") then q.choix = 2 U.son("c3_note1", 0.4) end
    if q.t > 0.5 and (I.just_pressed("ENTER") or I.just_pressed(0x01) or I.pad_just_pressed("A")) then U.question = nil J.calme, J.abri = 0.4, math.max(J.abri or 0, 1.5) return q.choix end
    return nil
end
function J.aide(titre: string): any return { reste = J.attente, vue = false, titre = titre } end
function J.proposer(a: any, actif: boolean): boolean -- a chaque image ; rend vrai une fois la solution demandee
    if a.vue then return true end
    if not actif then U.question = nil return false end
    a.reste -= U.dt
    if a.reste <= 0 then
        local r = J.demander(a.titre)
        if r == 1 then a.vue = true U.son("c3_juste", 0.9) elseif r == 2 then a.reste = J.relance end
    end
    return a.vue
end
function J.sans_aide() U.code, U.cristaux, U.question = nil, nil, nil end
local SOLUTION_FR, SOLUTION_EN = "Voulez-vous que je vous résolve l'énigme ?", "Do you want me to solve the puzzle for you?"
-- ------------------------------------------------------------ etape 1 : le casier, le labyrinthe, le code
function J.labyrinthe()
    local d3, d7 = N.portes[3], N.portes[7]
    N.portes[1].ferme, N.portes[1].dit = true, T("Les chirurgiens sont derrière. Pas question d'y retourner.", "The surgeons are behind it. No going back.")
    d3.ferme, d3.dit = true, T("Il me faut une arme avant d'aller plus loin.", "I need a weapon before going further.")
    d7.ferme, d7.dit = true, T("Verrouillée. Quatre symboles, dans le bon ordre...", "Locked. Four symbols, in the right order...")
    J.cp = { 0, 12.3, -pi / 2 }
    U.but = T("Trouve une arme", "Find a weapon")
    local ouvert, prise = 0.0, false
    while not prise do -- l'armurerie
        local x, y = J.pas()
        if y < 8.6 and math.abs(x) < 4 then J.placer(0, 12, 0, -pi / 2) y = 12 end -- jamais enferme dans le bloc
        if ouvert <= 0 and dist(x, y, 8.4, 14.2) < 1.7 then
            U.touche = T("E : ouvrir le casier", "E: open the locker")
            if J.presse() then ouvert = 0.001 U.bruit("c3_porte", O[1] + 8.4, O[2] + 15, O[3] + 1.3, 0.9) end
        elseif ouvert > 0 and ouvert < 1 then
            ouvert = math.min(1, ouvert + U.dt * 1.3) pose(J.casier_p, 7.93, 14.72, 0, 0, 0, -1.9 * doux(ouvert))
        elseif ouvert >= 1 and dist(x, y, 8.4, 14.2) < 1.8 then
            U.touche = T("E : prendre le pistolet laser", "E: take the laser pistol")
            if J.presse() then prise = true end
        end
        if not J.arme then montrer(J.pis, true) pose(J.pis, 8.4, 14.95, 1.24, 0, 0, pi / 2) end
    end
    J.armer() U.son("c3_lame", 0.7) d3.ferme = false
    J.reussi(T("Pistolet laser. Vise et tire.", "Laser pistol. Aim and shoot."))
    U.but = T("Trouve les 4 symboles et leur ordre", "Find the 4 symbols and their order")
    J.cp = { 0, 19, 0 }
    local vus, n = {} :: any, 0
    local aide = J.aide(T(SOLUTION_FR, SOLUTION_EN))
    U.code_titre = T("Le code, de gauche à droite", "The code, from left to right")
    while true do
        local x, y = J.pas()
        local devant = dist(x, y, -7.4, 52) < 2.0
        U.code = if J.proposer(aide, devant) and devant then J.code else nil
        for i, p in J.plaques do
            local d = dist(x, y, p.x - 1.2, p.y)
            if d < 9 then lampe(p.x - 0.9, p.y, 1.9, 110, 255, 235, 3.5, 24) end
            if d < 1.9 and not vus[i] then vus[i] = true n += 1 J.reussi(T("Symbole numéro ", "Symbol number ") .. p.n .. T(" sur 4. Retiens-le bien.", " of 4. Remember it.")) J.cp = { p.x - 2.1, p.y, 0 } end
        end
        U.but = T("Symboles trouvés : ", "Symbols found: ") .. n .. " / 4" .. (if n == 4 then T("   Va au pupitre, tout au nord", "   Go to the console, far north") else "")
        local q = J.tourner_portails(x, y, J.pa)
        if q == J.pa[1] then J.sauter(-24, 20.6, 0) elseif q == J.pa[2] then J.sauter(0, 35.2, pi) elseif q == J.pa[3] then J.sauter(-24, 51.3, pi) elseif q == J.pa[4] then J.sauter(8.9, 44, -pi / 2) end
        if dist(x, y, -7.4, 52) < 2.0 then
            U.touche = T("E : changer le symbole     F : case suivante", "E: change symbol     F: next slot")
            if J.autre() then J.curseur = J.curseur % 4 + 1 U.son("c3_note1", 0.5) end
            if J.presse() then
                local c = J.curseur
                montrer(J.cases[c][J.mis[c]], false) J.mis[c] = J.mis[c] % 8 + 1 montrer(J.cases[c][J.mis[c]], true)
                U.son("c3_note" .. math.random(2, 5), 0.5)
                if J.mis[1] == J.code[1] and J.mis[2] == J.code[2] and J.mis[3] == J.code[3] and J.mis[4] == J.code[4] then break end
            end
        end
        pose(J.choix, -5.97, 52 - (J.curseur - 2.5) * 0.76, 1.5, 0, 0, -pi / 2)
    end
    J.sans_aide()
    montrer(J.choix, false) J.oter_a() J.charger_b() d7.ferme = false
    J.reussi(T("Le code est bon. La porte s'ouvre.", "The code is right. The door opens."))
end
-- ------------------------------------------------------------ etape 2 : le laboratoire, les cinq cristaux
function J.solution(): any -- les cristaux a toucher, d'apres ceux qui brillent maintenant
    for m = 0, 31 do
        local l, s = { J.lum[1], J.lum[2], J.lum[3], J.lum[4], J.lum[5] }, {}
        for i = 1, 5 do
            s[i] = math.floor(m / 2 ^ (i - 1)) % 2 == 1
            if s[i] then for _, k in { i, i % 5 + 1, (i - 2) % 5 + 1 } do l[k] = not l[k] end end
        end
        if l[1] and l[2] and l[3] and l[4] and l[5] then return s end
    end
    return nil
end
function J.laboratoire()
    local d = N.portes[14]
    d.ferme, d.dit = true, T("Pas d'énergie. Les cinq cristaux doivent briller ensemble.", "No power. All five crystals must glow together.")
    J.cp = { -8, 57.6, 0 }
    U.but = T("Rejoins le laboratoire", "Reach the laboratory")
    local aide = J.aide(T(SOLUTION_FR, SOLUTION_EN))
    while true do
        local x, y = J.pas()
        local sol = nil :: any
        if J.proposer(aide, y > 57.5) then sol = J.solution() end
        U.cristaux = if y > 57.5 then sol else nil
        if y > 57.5 then U.but = T("Allume les 5 cristaux. Chacun agit aussi sur ses voisins.", "Light all 5 crystals. Each one also flips its neighbours.") end
        if U.cristaux then U.but = T("Touche les cristaux jaunes", "Touch the yellow crystals") end
        for i, p in J.pyl do
            if sol and sol[i] then lampe(p.x, p.y, 3.4, 255, 190, 40, 7, 500 + 350 * sin(J.t * 6)) elseif J.lum[i] then lampe(p.x, p.y, 2.6, 110, 250, 255, 5, 60) end
            if dist(x, y, p.x, p.y) < 1.7 then
                U.touche = if sol and not sol[i] then T("Pas ce cristal", "Not this crystal") else T("E : toucher le cristal", "E: touch the crystal")
                if J.presse() then
                    for _, k in { i, i % 5 + 1, (i - 2) % 5 + 1 } do J.lum[k] = not J.lum[k] montrer(J.pyl[k].on, J.lum[k]) montrer(J.pyl[k].off, not J.lum[k]) end
                    U.son("c3_note" .. i, 0.9)
                    for _, m in J.monstres do if m.dort then m.dort = false U.bruit("bondit", O[1] + m.x, O[2] + m.y, O[3] + 1, 1.2, 5, 50) break end end
                end
            end
        end
        if J.lum[1] and J.lum[2] and J.lum[3] and J.lum[4] and J.lum[5] then break end
    end
    J.sans_aide()
    d.ferme = false J.reussi(T("L'énergie revient. La cité est ouverte.", "Power restored. The city is open."))
end
-- ------------------------------------------------------------ etape 3 : le pont a retenir
function J.cite()
    U.but = T("Traverse la cité des monstres", "Cross the monsters' city")
    local montre, i0, vu, fini, casse = 0.0, 0, false, false, nil :: any
    J.rejouer = false
    local surl = nil :: any
    local aide = J.aide(T(SOLUTION_FR, SOLUTION_EN))
    while true do
        local x, y = J.pas()
        local revele = J.proposer(aide, y > 106.5 and y < 111.4)
        if y > 74 and y < 90 then J.cp = { -8, 75, 0 } elseif y > 98 and y < 111 then J.cp = { -8, 103, 0 } end
        if J.rejouer then J.rejouer = false vu = false montre = 0
            if casse then pose(casse.a, casse.x, casse.y, 0) if casse.a.h then call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", casse.a.h, true, true, false) end montrer(casse.a, true) montrer(J.rouge_d, false) casse = nil end
        end
        if y > 106.5 and y < 111.6 then
            U.but = T("Une seule route tient. Mémorise les dalles qui s'allument.", "Only one path holds. Memorize the tiles that light up.")
            if not vu then vu = true montre = 0.001 i0 = 0 elseif revele then U.but = T("Suis les dalles allumées", "Follow the lit tiles") elseif montre <= 0 and not U.question then U.touche = T("E : revoir le chemin", "E: see the path again") if J.presse() then montre = 0.001 i0 = 0 end end
        end
        if montre > 0 then
            montre += U.dt
            local k = math.floor(montre / 0.55) + 1
            if k ~= i0 then
                if i0 >= 1 and i0 <= 6 then montrer(J.dalles[i0][J.route[i0]].l, false) end
                if k <= 6 then montrer(J.dalles[k][J.route[k]].l, true) U.son("c3_note" .. (J.route[k] * 2 - 1), 0.8) else montre = 0 end
                i0 = k
            end
            if montre > 0 and k <= 6 then local d = J.dalles[k][J.route[k]] lampe(d.x, d.y, 1.6, 110, 250, 255, 6, 90) end
        end
        if y > 111.45 and y < 134.8 and not casse and montre <= 0 then -- sur les dalles
            local k = math.clamp(math.floor((y - 111.4) / 3.9) + 1, 1, 6)
            local j = math.clamp(math.floor((x + 8) / 2.2 + 0.5) + 2, 1, 3)
            local d = J.dalles[k][j]
            if J.route[k] ~= j then
                casse = d casse.t = 0 U.bruit("c3_faux", O[1] + d.x, O[2] + d.y, O[3], 1.3, 6, 60)
                montrer(d.a, false) montrer(J.rouge_d, true)
            elseif surl ~= d then
                if surl then montrer(surl.l, false) end
                surl = d montrer(d.l, true) U.son("c3_note" .. (j * 2 - 1), 0.5)
            end
        end
        if casse then
            casse.t += U.dt
            local q = if casse.t < 0.35 then 0.03 * sin(casse.t * 60) else -9 * (casse.t - 0.35) ^ 2
            pose(J.rouge_d, casse.x, casse.y, math.max(q, -25))
            if casse.t > 0.35 and casse.a.h and not casse.lache then casse.lache = true call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", casse.a.h, false, false, false) end
            if casse.t < 0.1 then casse.lache = false end
        end
        if revele and montre <= 0 then for k = 1, 6 do local d = J.dalles[k][J.route[k]] montrer(d.l, true) end end -- la route reste allumee
        if y > 135.2 then break end
    end
    J.sans_aide() for k = 1, 6 do montrer(J.dalles[k][J.route[k]].l, false) end
    if surl then montrer(surl.l, false) end
    J.reussi(T("Tu as franchi le gouffre.", "You crossed the chasm."))
end
-- ------------------------------------------------------------ etape 4 : les trois portails
function J.portails()
    J.cp = { -8, 134, 0 } J.oter_b() J.charger_c()
    U.but = T("Un seul symbole n'était pas dans ton code : c'est la sortie", "Only one symbol was not in your code: that is the way out")
    local aide = J.aide(T(SOLUTION_FR, SOLUTION_EN))
    U.code_titre = T("Prends le portail qui porte ce symbole", "Take the portal with this symbol")
    while true do
        local x, y = J.pas()
        if J.proposer(aide, true) then
            U.code = { J.reste[1] } U.but = T("Prends le portail éclairé en vert", "Take the portal lit in green")
            local b = J.pc[J.pc_bon] lampe(b.x, b.y, 3.6, 90, 255, 110, 8, 700 + 400 * sin(J.t * 6))
        end
        local q = J.tourner_portails(x, y, J.pc)
        if q then
            if q == J.pc[J.pc_bon] then break end
            J.sauter(-8, 133.4, 0) U.son("c3_faux", 1.0) J.blesser(0.25)
            U.dire(T("Mauvais portail. Réfléchis encore.", "Wrong portal. Think again."), 5)
        end
    end
    J.sans_aide()
    J.sauter(COEUR[1], COEUR[2] - 18, 0)
    J.reussi(T("Le coeur du vaisseau...", "The heart of the ship..."))
end
-- ------------------------------------------------------------ etape 5 : la reine et le cube
function J.reine()
    J.cp = { COEUR[1], COEUR[2] - 18, 0 }
    local ordre = melange(4)
    J.ordre = ordre
    local fait, flash, prochain, attaque, cible, bat = 0, 0.0, 3.0, 5.0, {} :: any, 0.0
    U.but = T("Tire sur les 4 piliers, dans l'ordre où ils s'allument", "Shoot the 4 pillars in the order they light up")
    U.boucle("c3_battement", 1.0, "coeur") U.son("rugir", 1.4)
    local anim = 0.0
    J.plus = {}
    local touche = nil :: any
    for k = 1, 4 do J.plus[k] = { PIL[k][1], PIL[k][2], 2.4, 5.6, 1.1, function() touche = k end, 1.5 } end
    local aide = J.aide(T(SOLUTION_FR, SOLUTION_EN))
    while fait < 4 do
        local x, y = J.pas()
        local revele = J.proposer(aide, true)
        local pause = U.question ~= nil -- la reine attend la reponse
        if revele then flash = 0 prochain = 99 U.but = T("Tire sur le pilier qui clignote", "Shoot the flashing pillar") end
        if J.rejouer then J.rejouer = false fait = 0 flash = 0 prochain = 2.5 for k = 1, 4 do montrer(J.eclair[k], false) end for _, h in J.halo do montrer(h, false) end table.clear(cible) attaque = 6 end
        bat += U.dt
        if flash > 0 then -- la suite lumineuse
            flash += U.dt
            local k = math.floor(flash / 0.75) + 1
            for j = 1, 4 do local on = j == k and flash % 0.75 < 0.6 if on and not J.eclair[ordre[j]].vis then U.son("c3_note" .. j, 1.0) end montrer(J.eclair[ordre[j]], on) end
            if k <= 4 and flash % 0.75 < 0.6 then local p = PIL[ordre[k]] lampe(p[1] * 0.97 + COEUR[1] * 0.03, p[2] * 0.97 + COEUR[2] * 0.03, 4.9, 110, 250, 255, 16, 900) end
            if k > 4 then flash = 0 prochain = 14 end
            touche = nil
        else
            if fait == 0 then prochain -= U.dt if prochain <= 0 then flash = 0.001 end end
            for j = 1, fait do montrer(J.eclair[ordre[j]], true) lampe(PIL[ordre[j]][1], PIL[ordre[j]][2], 5.2, 110, 250, 255, 9, 120) end
            if revele then
                local k, on = ordre[fait + 1], J.t % 0.5 < 0.3
                for j = 1, 4 do if j > fait + 1 then montrer(J.eclair[ordre[j]], false) end end
                montrer(J.eclair[k], on)
                if on then lampe(PIL[k][1] * 0.97 + COEUR[1] * 0.03, PIL[k][2] * 0.97 + COEUR[2] * 0.03, 4.9, 255, 200, 60, 16, 900) end
            end
            if touche then
                if ordre[fait + 1] == touche then fait += 1 U.son("c3_note" .. fait, 1.2) else
                    fait = 0 prochain = 1.2 U.son("c3_faux", 1.1) U.dire(T("Mauvais ordre. Regarde encore.", "Wrong order. Watch again."), 3) for k = 1, 4 do montrer(J.eclair[k], false) end
                end
                touche = nil
            end
        end
        -- la reine
        if not pause then attaque -= U.dt end
        if attaque <= 0 then
            attaque = 4.6 - 0.4 * fait anim = 0.001
            U.bruit("grogne" .. math.random(1, 3), O[1] + COEUR[1], O[2] + COEUR[2] + 10, O[3] + 5, 1.6, 12, 90)
            cible = { { x = x, y = y, t = 1.35 } }
            if fait >= 2 then cible[2] = { x = x + math.random(-45, 45) / 10, y = y + math.random(-45, 45) / 10, t = 1.75 } end
        end
        for i, c in cible do
            if c.t > 0 then
                if not pause then c.t -= U.dt end
                pose(J.halo[i], c.x, c.y, 0.06, 0, 0, J.t * 3) montrer(J.halo[i], true)
                lampe(c.x, c.y, 1.4, 255, 40, 60, 5, 40 + 160 * (1.4 - c.t))
                if c.t <= 0 then
                    montrer(J.halo[i], false) U.bruit("explo", O[1] + c.x, O[2] + c.y, O[3] + 1, 0.7, 8, 80) J.eclat = { x = c.x, y = c.y, z = 1.0, t = 0.4 }
                    if dist(x, y, c.x, c.y) < 2.6 then J.blesser(0.34) else call("CAMERA::SHAKE_GAMEPLAY_CAM", "i32,f32->", signe(vise.joaat("LARGE_EXPLOSION_SHAKE")), 0.05) end
                end
            end
        end
        if anim > 0 then anim += U.dt local k = math.floor(anim * 8) + 1 U.jouer(J.ri, 0) J.ri.k = nil if k > J.ra.n then anim = 0 U.jouer(J.ra, 0) J.ra.k = nil else U.jouer(J.ra, k) end end
        if anim <= 0 then U.jouer(J.ri, math.floor(J.t * 7) % J.ri.n + 1) end
        lampe(COEUR[1], COEUR[2] + 6.5, 4.5, 255, 120, 190, 14, 420 + 160 * sin(bat * 3.9)) lampe(COEUR[1] - 6, COEUR[2] + 9, 7, 150, 190, 255, 12, 260)
        pose(J.cube, COEUR[1], COEUR[2], 1.58 + 0.05 * sin(J.t * 2), 0.3 * sin(J.t * 0.7), 0.3 * cos(J.t * 0.6), J.t * 0.8)
        pose(J.bouclier, COEUR[1], COEUR[2], 0, 0, 0, J.t * 0.5)
        lampe(COEUR[1], COEUR[2] - 0.9, 2.2, 235, 190, 255, 6, 60)
    end
    J.sans_aide()
    J.plus = nil
    U.jouer(J.ri, 0) U.jouer(J.ra, 0) for _, h in J.halo do montrer(h, false) end
    montrer(J.bouclier, false) U.son("c3_juste", 1) U.son("agonie", 1.5) U.boucle(nil, nil, "coeur")
    U.dire(T("La reine s'effondre. Le bouclier est tombé !", "The queen collapses. The shield is down!"), 5)
    U.but = T("Vole le cube", "Steal the cube")
    local t = 0.0
    local function decor()
        t += U.dt
        U.jouer(J.rd, math.clamp(math.floor(t * 6) + 1, 1, J.rd.n))
        lampe(COEUR[1], COEUR[2] + 6.5, 4.5, 255, 120, 190, 14, 200) lampe(COEUR[1], COEUR[2] - 0.9, 2.2, 235, 215, 255, 7, 90)
        for k = 1, 4 do lampe(PIL[k][1], PIL[k][2], 5.2, 110, 250, 255, 9, 120) end
        pose(J.cube, COEUR[1], COEUR[2], 1.58 + 0.05 * sin(J.t * 2), 0, 0, J.t * 0.8)
    end
    while true do
        local x, y = J.pas() decor()
        if dist(x, y, COEUR[1], COEUR[2]) < 2.2 then U.touche = T("E : voler le cube", "E: steal the cube") if J.presse() then break end end
    end
    return decor
end
-- petit film : la main se pose sur le cube, l'alarme se declenche
function J.voler_cube(decor: any)
    local p = moi() local x, y = J.moi()
    local a = math.atan2(-(COEUR[1] - x), COEUR[2] - y) -- vers le cube
    U.controle(false) U.camera(true) U.bandes_but = 1 U.but = "" U.touche = "" U.vie = nil
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", p, true)
    call("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", p, vise.joaat("WEAPON_UNARMED"), true, 0, false, false, 0)
    local px, py = COEUR[1] + sin(a) * 0.98, COEUR[2] - cos(a) * 0.98
    J.placer(px, py, 0.18, a)
    local tend = { twist = 0, lean = 0.15, nod = -0.1, upper_l = { -0.12, 0.80, -0.35 }, fore_l = { 0.05, 0.95, 0.12 }, upper_r = { 0.12, 0.80, -0.35 }, fore_r = { -0.05, 0.95, 0.12 } }
    local serre = { twist = 0, lean = 0.0, nod = -0.25, upper_l = { -0.30, 0.30, -0.90 }, fore_l = { 0.15, 0.95, 0.10 }, upper_r = { 0.30, 0.30, -0.90 }, fore_r = { -0.15, 0.95, 0.10 } }
    J.serre = serre
    local fx, fy = -sin(a), cos(a)
    local cx, cy, cz = COEUR[1], COEUR[2], 1.58
    U.son("c3_cube", 1.2) local al = false
    U.film({
        { d = 3.2, f = function(u, t) U.corps(tend, 4) return U.ici({ cx + fx * 0.9 - fy * 1.9, cy + fy * 0.9 + fx * 1.9, 1.95 }), U.ici({ cx - fx * 0.42, cy - fy * 0.42, 1.58 }), mel(54, 44, doux(u)) end },
        { d = 2.6, f = function(u, t) U.corps(serre, 5) cx, cy, cz = mel(COEUR[1], px + fx * 0.42, doux(t / 0.9)), mel(COEUR[2], py + fy * 0.42, doux(t / 0.9)), mel(1.58, 1.34, doux(t / 0.9))
            if t > 1.0 and not al then al = true U.son("c3_verrou", 1.5) U.boucle("c3_alarme", 0.55, "alarme") U.son("hurle1", 1.0) end
            if al then alerte = math.min(1, alerte + U.dt * 3) end
            return U.ici({ px + fx * 2.0 + fy * 1.0, py + fy * 2.0 - fx * 1.0, 1.75 }), U.ici({ px, py, 1.45 }), 44 end },
        { d = 2.4, f = function(u, t) U.corps(serre, 5) return U.ici({ px - fy * 6, py + fx * 6, 1.3 + u }), U.ici({ px + (J.pd.x - px) * doux(u * 1.4) * 0.4, py + (J.pd.y - py) * doux(u * 1.4) * 0.4, 1.7 }), 62 end },
    }, function(t)
        J.t += U.dt eclairer(COEUR[1], COEUR[2], J.t) decor() pose(J.cube, cx, cy, cz, 0, 0, if t < 3.2 then t * 0.8 else a)
        lampe(cx + fx * 0.5, cy + fy * 0.5, cz + 0.5, 235, 215, 255, 5, 60) lampe(px + fx * 2, py + fy * 2, 2.6, 255, 235, 225, 6, 70)
        if t > 5.4 and not J.pd.on then J.pd.on = true montrer(J.pd.a, true) montrer(J.pd.v, true) if J.pd.a.h then call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", J.pd.a.h, true, true, false) end U.son("c3_portail", 1.2) end
        if J.pd.on then J.tourner_portails(px, py, { J.pd }) end
    end)
    if not al then U.boucle("c3_alarme", 0.55, "alarme") end
    if not J.pd.on then J.pd.on = true montrer(J.pd.a, true) montrer(J.pd.v, true) if J.pd.a.h then call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", J.pd.a.h, true, true, false) end end
    U.libre() U.bandes_but = 0 U.camera(false) U.controle(true) call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", p, false)
    alerte, U.vie = 1, 1
end
function J.porter_cube() -- sur le dos pendant la fuite
    local p = moi()
    local x, y, z = U.os(p, if POSE.who == "lucia" then 111 else 113)
    local ax, ay, az = axe(p, 0, 0, 0) local bx, by, bz = axe(p, 0, 1, 0)
    local fx, fy = bx - ax, by - ay
    pose(J.cube, x - fx * 0.32 - O[1], y - fy * 0.32 - O[2], z - 0.12 - O[3], 0, 0, math.atan2(-fx, fy))
    lampe(x - fx * 0.9 - O[1], y - fy * 0.9 - O[2], z - O[3], 235, 215, 255, 4, 22)
end
-- ------------------------------------------------------------ etape 6 : l'alarme, le hangar
function J.fuite(decor: any)
    U.but = T("ALARME ! Fuis par le portail", "ALARM! Escape through the portal")
    J.cp = { COEUR[1], COEUR[2] - 4, pi }
    J.placer(COEUR[1], COEUR[2] - 2.6, 0, pi)
    J.cf = U.suite("acf", 12, 0, 0, 0, 0) J.at = U.suite("aco", 14, 0, 0, 0, 0)
    J.monstre("chir", -80, 247) J.monstre("chir", -80, 233)
    while true do local x, y = J.pas() decor() J.porter_cube() if J.tourner_portails(x, y, { J.pd }) then break end end
    U.jouer(J.rd, 0)
    J.sauter(-74, 240, pi / 2)
    J.cp = { -74, 240, pi / 2 }
    U.but = T("Un vaisseau ! Monte à bord", "A ship! Get on board")
    while true do
        local x, y = J.pas() J.porter_cube()
        lampe(-94, 240, 5, 190, 235, 255, 14, 300)
        for _, m in J.monstres do m.vu = true if m.vie > 0 then local d = dist(m.x, m.y, x, y) if d > 1.4 then m.x += (x - m.x) / d * U.dt * 1.6 m.y += (y - m.y) / d * U.dt * 1.6 m.c = math.atan2(-(x - m.x), y - m.y) m.k += U.dt * 13 end end end
        if dist(x, y, -93.5, 240) < 3.4 then U.touche = T("E : monter dans le vaisseau", "E: board the ship") if J.presse() then break end end
    end
end
-- ==== le vol vers la Terre, le crash, l'epilogue ====
local W = { ox = 0.0, oz = 0.0, vx = 0.0, vz = 0.0 } :: any
W.B = { 2135.0, -1560.0, 0.5 } -- l'endroit du crash, devant la plage
W.PLAGE = { 2036.0, -1500.0, 1.5, -pi / 2 - 0.25 }
W.assis = S_({ arch = -0.05, nod = 0.05, thigh_l = { -0.14, 0.97, 0.10 }, calf_l = { -0.10, 0.75, -0.62 }, foot_l = { 0, 0.9, 0.2 }, upper_l = { -0.22, 0.45, -0.80 }, fore_l = { 0.0, 0.92, 0.18 }, hand_l = { 0, 1, 0 } })
local function monde(px: number, py: number, pz: number, a: number, b: number, c: number, x: number, y: number, z: number): (number, number, number) -- repere du vaisseau vers le monde
    local cb, sb, ca, sa, cc, sc = cos(b), sin(b), cos(a), sin(a), cos(c), sin(c)
    x, z = x * cb + z * sb, -x * sb + z * cb
    y, z = y * ca - z * sa, y * sa + z * ca
    x, y = x * cc - y * sc, x * sc + y * cc
    return px + x, py + y, pz + z
end
function W.charger()
    if not J.nef or not J.nef.h then J.nef = piece("n_chasse", -94, 240, 1.17, pi / 2, true) end
    F.nef = U.suite("i_f", 1, 0, 0, -900, 0)
    W.fl = { piece("n_flamme", 0, 0, -30, 0, false), piece("n_flamme", 0, 0, -30, 0, false) }
    W.an, W.fle, W.roc = {}, {}, {}
    for i = 1, 5 do W.an[i] = piece("n_anneau", 0, 0, -60, 0, false) end
    for i = 1, 10 do W.fle[i] = piece("n_fleche", 0, 0, -60, 0, false) end
    for i = 1, 15 do W.roc[i] = piece("n_roc" .. i % 3, 0, 0, -60, 0, false) end
    if not J.cube or not J.cube.h then J.cube = piece("n_cube", 0, 0, -60, 0, false) end
end
function W.nef(x: number, y: number, z: number, a: number, b: number, c: number, feu: number) -- le vaisseau, son pilote, ses flammes
    pose(J.nef, x - O[1], y - O[2], z - O[3], a, b, c)
    local p = moi()
    local px, py, pz = monde(x, y, z, a, b, c, 0, 0.10, 0.36)
    mettre(p, px, py, pz) tourner(p, a, b, c) U.corps(W.assis, 12)
    local qx, qy, qz = monde(x, y, z, a, b, c, 0, -0.95, 0.72) pose(J.cube, qx - O[1], qy - O[2], qz - O[3], a, b, c) montrer(J.cube, true)
    for i, s in { 1, -1 } do
        local fx, fy, fz = monde(x, y, z, a, b, c, 1.25 * s, -3.4, 0.02)
        montrer(W.fl[i], feu > 0.05 and math.random() < 0.55 + feu * 0.5) pose(W.fl[i], fx - O[1], fy - O[2], fz - O[3], a, b, c)
        if feu > 0.05 then local lx, ly, lz = monde(x, y, z, a, b, c, 1.6 * s, -5.2, 0.4) F.lampe(lx, ly, lz, 110, 230, 255, 16, 500 * feu * (0.8 + 0.3 * math.random())) end
    end
    local lx, ly, lz = monde(x, y, z, a, b, c, 0, -5, 4) F.lampe(lx, ly, lz, 200, 225, 255, 16, 420)
    lx, ly, lz = monde(x, y, z, a, b, c, 0, 1.6, 0.9) F.lampe(lx, ly, lz, 120, 255, 235, 3, 14)
end
local function manette(): (number, number)
    if W.bot then return W.bot() end
    local I = vise.input
    local _, h = call("PAD::GET_CONTROL_NORMAL", "i32,u32->f32", 0, vise.joaat("INPUT_MOVE_LR")) local _, v = call("PAD::GET_CONTROL_NORMAL", "i32,u32->f32", 0, vise.joaat("INPUT_MOVE_UD"))
    local x, y = if type(h) == "number" then h else 0, if type(v) == "number" then -v else 0
    if math.abs(x) + math.abs(y) < 0.1 then
        x = (if I.is_down("RIGHT") then 1 else 0) - (if I.is_down("LEFT") then 1 else 0)
        y = (if I.is_down("UP") then 1 else 0) - (if I.is_down("DOWN") then 1 else 0)
    end
    return x, y
end
-- une course : chemin(s) -> x, y, z ; la ligne impose la route, le joueur se decale autour
function W.course(o: any): boolean
    local s, t = 0.0, 0.0
    W.ox, W.oz, W.vx, W.vz = 0, 0, 0, 0
    local prets, touche = 0, 0.0
    local rs = {} :: any
    for i = 1, #W.roc do rs[i] = { s = -99 } end
    local prochain = 260.0
    local anneaux = {} :: any
    for i = 1, #W.an do anneaux[i] = { s = i * o.pas, x = 0, z = 0 } end
    local cxx, cyy, czz = nil :: any, 0, 0
    local passes = 0
    U.vie = 1
    while s < o.long do
        local dt = U.dt t += dt s += o.vit(s, t) * dt
        local x, y, z = o.chemin(s) local x2, y2, z2 = o.chemin(s + 8)
        local dx, dy, dz = x2 - x, y2 - y, z2 - z
        local c, a = math.atan2(-dx, dy), math.atan2(dz, math.sqrt(dx * dx + dy * dy))
        local rx, ry = cos(c), sin(c) -- la droite
        local h, v = manette()
        if o.gene then local gx, gz = o.gene(s, t) h += gx v += gz end
        W.vx += (h * 21 - W.vx) * math.min(1, dt * 3.2) W.vz += (v * 17 - W.vz) * math.min(1, dt * 3.2)
        W.ox += W.vx * dt W.oz += W.vz * dt
        local e = math.sqrt(W.ox ^ 2 + W.oz ^ 2)
        if e > 13 then W.ox *= 13 / e W.oz *= 13 / e U.dire(T("Reste sur la ligne !", "Stay on the line!"), 0.5) end -- impossible de quitter la route
        if math.abs(h) + math.abs(v) < 0.1 then W.ox -= W.ox * dt * 0.35 W.oz -= W.oz * dt * 0.35 end
        local px, py, pz = x + rx * W.ox, y + ry * W.ox, math.max(o.sol or -9999, z + W.oz)
        W.nef(px, py, pz, a + W.vz * 0.018, W.vx * 0.034 + (o.tremble or 0) * 0.05 * sin(t * 23), c - W.vx * 0.012, o.feu(s))
        -- la ligne : fleches et anneaux
        for i, f in W.fle do
            local ss = (math.floor(s / 26) + i) * 26 + 6
            local ax, ay, az = o.chemin(ss) local bx, by, bz = o.chemin(ss + 4)
            pose(f, ax - O[1], ay - O[2], az - 3.2 - O[3], math.atan2(bz - az, dist(ax, ay, bx, by)), 0, math.atan2(-(bx - ax), by - ay)) montrer(f, ss < o.long + 30)
        end
        for i, n in anneaux do
            if n.s < s - 4 then
                local ax, az = W.ox - n.x, W.oz - n.z
                if n.s > 0 then if ax * ax + az * az < 46 then passes += 1 U.son("c3_note" .. math.min(5, 1 + passes % 5), 0.8) U.vie = math.min(1, U.vie + 0.06) else U.dire(T("Anneau manqué", "Ring missed"), 1.2) end end
                n.s += #W.an * o.pas n.x, n.z = math.random(-60, 60) / 10, math.random(-45, 45) / 10
            end
            local ax, ay, az = o.chemin(n.s) local bx, by, bz = o.chemin(n.s + 4) local cc = math.atan2(-(bx - ax), by - ay)
            ax, ay, az = ax + cos(cc) * n.x, ay + sin(cc) * n.x, az + n.z
            pose(W.an[i], ax - O[1], ay - O[2], az - O[3], math.atan2(bz - az + n.z, dist(ax, ay, bx, by)) * 0, 0, cc) montrer(W.an[i], n.s < o.long and n.s - s < 900)
            if n.s - s < 260 then F.lampe(ax, ay, az, 120, 255, 170, 15, 260) end
        end
        -- les rochers
        touche = math.max(0, touche - dt)
        if o.rochers then
            for i, r in rs do
                if r.s < s - 6 and prochain < o.long - 60 and prochain < s + 420 then
                    r.s = prochain prochain += o.rochers(s) r.x, r.z = math.random(-120, 120) / 10, math.random(-100, 100) / 10 r.k = math.random() * 6 r.vx = math.random(-20, 20) / 10
                    montrer(W.roc[i], true)
                end
                if r.s > s - 6 then
                    local ax, ay, az = o.chemin(r.s) local ex = r.x + 2.5 * sin(t * 0.7 + r.k)
                    pose(W.roc[i], ax + rx * ex - O[1], ay + ry * ex - O[2], az + r.z - O[3], t * 0.7 + r.k, t * 0.5, r.k)
                    if math.abs(r.s - s) < 3.2 and touche <= 0 and (ex - W.ox) ^ 2 + (r.z - W.oz) ^ 2 < 12 then
                        touche = 0.8 U.vie -= 0.16 U.rouge = 1 U.secousse = 6 U.son("c3_coup", 1.5) U.son("c3_impact", 1) montrer(W.roc[i], false) r.s = -99
                    elseif math.abs(r.s - s) < 3 and not r.pas then r.pas = true U.son("c3_passe", 0.7) end
                    if r.s - s > 6 then r.pas = false end
                else montrer(W.roc[i], false) end
            end
            local lx, ly, lz = o.chemin(s + 70) F.lampe(lx - dx * 3, ly - dy * 3, lz + 22, 255, 240, 220, 130, 26000)
        end
        U.secousse = math.max(o.tremble or 0, U.secousse - dt * 9)
        if o.chaque then o.chaque(s, t, px, py, pz) end
        -- la camera suit, un peu en retard
        local kx, ky, kz = px - dx / 8 * 12.5, py - dy / 8 * 12.5, pz - dz / 8 * 12.5 + 3.6
        if cxx == nil then cxx, cyy, czz = kx, ky, kz end
        local vv = o.vit(s, t) -- on compense l'avance pour ne pas decrocher
        cxx += dx / 8 * vv * dt cyy += dy / 8 * vv * dt czz += dz / 8 * vv * dt
        local q = math.min(1, dt * 4.5) cxx += (kx - cxx) * q cyy += (ky - cyy) * q czz += (kz - czz) * q
        U.vue({ cxx, cyy, czz }, { px + dx / 8 * 22, py + dy / 8 * 22, pz + dz / 8 * 22 + 0.6 }, 66 + (o.champ or 0), -W.vx * 0.006)
        if U.vie <= 0 then return false end
        image()
        if U.passer then return true end
    end
    return true
end
function W.cacher() for _, l in { W.an, W.fle, W.roc, W.fl } do for _, p in l do montrer(p, false) end end end
-- premiere partie : l'espace
function W.espace()
    local x0, y0, z0 = O[1] - 1100, O[2] + 240, O[3] + 1600
    local LONG = 1850.0
    local function chemin(s: number): (number, number, number)
        local k = doux(s / 260)
        return x0 - s, y0 + k * 46 * sin(s / 210), z0 + k * (26 * sin(s / 270) + 10)
    end
    local tx0, ty0, tz0 = chemin(LONG + 215)
    local V0 = { O[1] + 150, O[2] + 260, O[3] + 6 }
    montrer(N.terre, true)
    local tour = 0.0
    local function decor(_: number, _2: any, px: number?, py: number?, pz: number?)
        tour += U.dt
        local ax, ay, az = px or x0, py or y0, pz or z0
        local ex, ey, ez = tx0 - ax, ty0 - ay, tz0 - az local d = math.sqrt(ex * ex + ey * ey + ez * ez)
        local k = mel(215, 900, math.clamp((d - 215) / LONG, 0, 1)) / d
        local tx, ty, tz = ax + ex * k, ay + ey * k, az + ez * k
        pose(N.etoiles, ax - O[1], ay - O[2], az - O[3], 0, 0, 0)
        pose(N.terre, tx - O[1], ty - O[2], tz - O[3], 0, 0, tour * 0.02)
        F.lampe(tx + 165, ty - 70, tz + 95, 255, 250, 240, 330, 4.5e5) F.lampe(tx + 120, ty + 120, tz - 40, 200, 220, 255, 300, 9e4)
    end
    U.expo(2.0) LUM = 0.7
    U.film({ -- le decollage
        { d = 3.4, debut = function() U.son("c3_plane", 1.0) U.vie = nil end, f = function(u, t)
            local z = O[3] + mel(1.17, 3.4, doux(u))
            W.nef(O[1] - 94, O[2] + 240, z, 0, 0.03 * sin(t * 2), pi / 2, 0.3 + u) eclairer(-94, 240, t)
            return U.ici({ -101.5 - u, 235.2, 3.6 }), U.ici({ -94, 240, 2.2 + 1.6 * u }), 58 end },
        { d = 4.2, debut = function() U.expo(3.0) LUM = 0.32 if not F.nef or not F.nef[1] or F.nef[1].mort then F.nef = U.suite("i_f", 1, 0, 0, -900, 0) end end, f = function(u, t) -- il jaillit du vaisseau mere
            local d = 30 + 130 * u ^ 2.2
            local x, y, z = chemin(d - 30) W.nef(x, y, z, 0, 0.5 * sin(u * 5), pi / 2, 1.4)
            F.vaisseau(t, x0 + 330, y0 + 40, z0 + 30, 0.25, 0.15, 0.6 + t * 0.12, 60000)
            return { x0 - 105, y0 - 14, z0 - 3 }, { x, y, z + 6 }, 68 end },
    }, decor)
    U.expo(3.0) LUM = 0.32
    U.boucle("c3_moteur", 0.9)
    U.vie = 1 U.but = T("Suis la ligne jusqu'à la Terre", "Follow the line to Earth")
    U.dire(T("Pilote avec les touches de déplacement. Passe dans les anneaux, évite les débris.", "Steer with the movement keys. Fly through the rings, avoid debris."), 7)
    U.bandes_but = 0
    while not W.course({ long = LONG, pas = 150, chemin = chemin, vit = function(s) return mel(38, 58, doux(s / 500)) end, feu = function() return 1.0 end, rochers = function(s) return mel(34, 17, s / LONG) end, chaque = decor }) do
        U.fondu(1, 4, true) W.cacher() U.dire(T("Vaisseau détruit. On recommence.", "Ship destroyed. Try again."), 4) U.secousse = 0 U.fondu(0, 2)
    end
    U.vie = nil U.but = "" U.bandes_but = 1 W.cacher()
    local feu = nil
    U.son("c3_arrivee", 1.2)
    U.film({ { d = 4.6, f = function(u, t) -- l'entree dans l'atmosphere
        local x, y, z = chemin(LONG + 60 * u) local a = -0.18
        W.nef(x, y, z, a, 0.12 * sin(t * 9), pi / 2 + 0.05, 0.6)
        U.secousse = 1 + 7 * u decor(t, 0, x, y, z)
        for k = 1, 5 do F.lampe(x - 4.5 + math.random() * 1.5, y + math.random(-30, 30) / 10, z - 1.5 + math.random() * 2, 255, 110 + math.random(0, 60), 30, 13, 260 + 5200 * u * u) end
        U.blanc = math.max(0, (u - 0.72) / 0.28)
        return { x + 13 - 3 * u, y - 5.5, z + 3.4 }, { x - 6, y, z + 0.6 }, 56 end } })
    U.blanc = 1 U.secousse = 0
end
-- deuxieme partie : la vraie Terre, jusqu'a la mer
function W.descente()
    local A, B = { 5300.0, -2900.0, 980.0 }, W.B
    local LX, LY = B[1] - A[1], B[2] - A[2] local L = math.sqrt(LX * LX + LY * LY) + 60
    local function chemin(s: number): (number, number, number)
        local u = s / L
        local e = sin(math.clamp(u, 0, 1) * pi) ^ 2
        return A[1] + LX * u - LY / L * 150 * e * sin(u * 9), A[2] + LY * u + LX / L * 150 * e * sin(u * 9), B[3] + 3 + (A[3] - B[3]) * math.max(0, 1 - u) ^ 2.1
    end
    U.expo(nil) montrer(N.terre, false)
    pcall(function() Monde.set_weather("clear", true) Monde.set_clock(6, 50, 0, true) end)
    local x, y, z = chemin(0) mettre(moi(), x, y, z)
    U.camera(true) U.vue({ x, y, z }, { B[1], B[2], 200 }, 66)
    local t = 0 while t < 2.6 do t += image() W.nef(x, y, z, -0.3, 0, math.atan2(-LX, LY), 0.5) U.vue({ x - LX / L * 13, y - LY / L * 13, z + 5 }, { x + LX / L * 20, y + LY / L * 20, z - 4 }, 66) end
    U.bandes_but = 0 U.but = T("Suis la ligne jusqu'à la plage", "Follow the line to the beach")
    U.dire(T("Le vaisseau a souffert. Tiens bon !", "The ship is damaged. Hold on!"), 5)
    U.boucle("c3_moteur", 0.9)
    local pan, alarme_ = false, false
    local function chaque(s: number, t2: number, px: number, py: number, pz: number)
        U.blanc = math.max(0, 1 - t2 / 1.2)
        if s / L > 0.45 and not alarme_ then alarme_ = true U.boucle("c3_alarme", 0.35, "alarme") end
        if s / L > 0.62 and not pan then pan = true U.son("explo", 1.2) U.secousse = 8 U.boucle(nil) U.dire(T("Moteurs perdus ! Accroche-toi !", "Engines lost! Brace yourself!"), 6) U.but = T("Crash imminent", "Crash imminent") end
        if pan then for k = 1, 3 do F.lampe(px + math.random(-15, 15) / 10, py + math.random(-15, 15) / 10, pz + 1 + math.random(), 255, 120, 30, 12, 900 * math.random()) end end
    end
    W.course({ long = L - 190, pas = 300, chemin = chemin, sol = B[3] + 4, vit = function(s) return mel(105, 88, s / L) end, feu = function(s) return if s / L > 0.62 then (if math.random() < 0.15 then 0.5 else 0) else 1 end, tremble = 0.9, champ = 4,
        gene = function(s, t2) local k = if s / L > 0.62 then 0.75 else 0.35 return k * sin(t2 * 1.7) * sin(t2 * 0.6), k * sin(t2 * 1.3 + 1) * sin(t2 * 0.45) end, chaque = chaque })
    U.vie = nil U.but = "" U.touche = "" U.blanc = 0 W.cacher() U.bandes_but = 1
    -- le crash
    local cap = math.atan2(-LX, LY) local ux, uy = LX / L, LY / L
    local boum, boum2 = false, false
    U.boucle(nil, nil, "alarme")
    U.film({
        { d = 2.3, f = function(u, t2)
            local d = mel(-250, 0, u) local h = 4 + 34 * (1 - u) ^ 1.6
            local x3, y3 = B[1] + ux * d, B[2] + uy * d
            W.nef(x3, y3, B[3] + h - 3.4, -0.12 + 0.05 * u, 0.25 * sin(t2 * 6), cap, 0) U.secousse = 1 + u
            F.lampe(x3, y3, B[3] + h, 255, 130, 40, 30, 9000)
            return { B[1] + ux * 34 - uy * 13, B[2] + uy * 34 + ux * 13, B[3] + 3.2 }, { x3, y3, B[3] + h - 2 }, 48 end },
        { d = 4.2, debut = function() U.son("c3_crash", 1.8) U.secousse = 14 U.blanc = 0.85
            for k = 0, 5 do call("FIRE::ADD_EXPLOSION", "v3,i32,f32,b,b,f32->", B[1] + ux * k * 5, B[2] + uy * k * 5, B[3], if k == 0 then 2 else 13, 1.0, k == 0, false, 0.0) end end, f = function(u, t2)
            local d = 30 * (1 - (1 - math.min(1, t2 / 2)) ^ 2.4)
            W.pf = { B[1] + ux * d, B[2] + uy * d, B[3] + 0.3 - 0.5 * doux(t2 / 3) }
            W.nef(W.pf[1], W.pf[2], W.pf[3] + 0.3 * sin(t2 * 2.2), 0.22 * doux(t2 / 1.5), 0.30 * doux(t2 / 1.5), cap + 0.5 * doux(t2 / 2), 0)
            U.secousse = math.max(0, U.secousse - U.dt * 9) U.blanc = math.max(0, U.blanc - U.dt * 1.8)
            if t2 < 2 then F.lampe(W.pf[1], W.pf[2], W.pf[3] + 3, 255, 140, 50, 24, 5000 * (1 - t2 / 2)) end
            F.lampe(W.pf[1] + ux * 8 - uy * 6, W.pf[2] + uy * 8 + ux * 6, W.pf[3] + 7, 255, 225, 190, 26, 1500)
            return { B[1] + ux * 47 - uy * 12, B[2] + uy * 47 + ux * 12, B[3] + 3.0 }, { W.pf[1], W.pf[2], B[3] + 1 }, 50 end },
    })
    U.secousse, U.blanc = 0, 0
    U.fondu(1, 1.4, true)
end
-- la plage au petit matin
function W.plage()
    local p, P_ = moi(), W.PLAGE
    local function sol(x: number, y: number, z: number): number
        local bz, bn = buffer.create(4), buffer.create(16)
        local ok, oui = call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", "v3,buf,buf->b", x, y, z, bz, bn)
        return if ok and oui == true then buffer.readf32(bz, 0) else P_[3]
    end
    mettre(p, P_[1], P_[2], P_[3] + 1) call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", p, true) montrer(J.cube, false) U.libre()
    U.vue({ P_[1] + 3, P_[2] - 3, P_[3] + 3 }, { P_[1], P_[2], P_[3] }, 50)
    local t = 0 while t < 1.8 do t += image() end
    local z = sol(P_[1], P_[2], P_[3] + 8) log(string.format("plage sol %.2f", z)) W.sol_plage = z
    local c = P_[4] local fx, fy = -sin(c), cos(c) -- vers la mer
    local couche = S_({ arch = 0.0, nod = 0.35, upper_l = { -0.55, 0.05, 0.80 }, fore_l = { 0.15, 0.10, 0.98 }, thigh_l = { -0.12, 0.02, -1 }, calf_l = { -0.08, -0.05, -1 }, foot_l = { 0, -0.2, -1 } })
    local genou = { arch = -0.30, nod = 0.15, thigh_l = { -0.16, 0.95, 0.05 }, calf_l = { -0.05, 0.10, -1 }, foot_l = { 0, 1, 0 }, thigh_r = { 0.14, 0.05, -1 }, calf_r = { 0.05, -0.98, -0.1 }, upper_l = { -0.30, 0.55, -0.7 }, fore_l = { 0.1, 0.8, -0.2 }, upper_r = { 0.40, 0.35, -0.85 }, fore_r = { 0.2, 0.5, -0.8 } }
    U.fondu(0, 0.8)
    U.film({
        { d = 5.0, f = function(u, t2)
            mettre(p, P_[1], P_[2], z + 0.24) tourner(p, -pi / 2, 0, c + pi) U.corps(couche, 9)
            pose(J.cube, P_[1] + fx * 0.2 + fy * 1.25 - O[1], P_[2] + fy * 0.2 - fx * 1.25 - O[2], z + 0.17 - O[3], 0, 0, 0.6) montrer(J.cube, true)
            F.lampe(P_[1] + fx * 0.2 + fy * 1.25, P_[2] + fy * 0.2 - fx * 1.25, z + 0.7, 220, 200, 255, 5, 420 + 160 * sin(t2 * 3))
            return { P_[1] - fx * (3.6 - 0.5 * u) + fy * 1.2, P_[2] - fy * (3.6 - 0.5 * u) - fx * 1.2, z + 0.55 }, { P_[1] + fx * 0.6, P_[2] + fy * 0.6, z + 0.45 }, 52 end },
        { d = 4.2, debut = function() tourner(p, 0, 0, c) end, f = function(u, t2)
            mettre(p, P_[1], P_[2], z + 0.62) tourner(p, 0, 0, c) U.corps(genou, 6) F.lampe(P_[1] + fx * 3 - fy * 2, P_[2] + fy * 3 + fx * 2, z + 2.2, 255, 190, 130, 9, 1600)
            return { P_[1] + fx * 2.6 + fy * 1.0, P_[2] + fy * 2.6 - fx * 1.0, z + 1.0 }, { P_[1], P_[2], z + 0.85 }, 48 end },
        { d = 6.5, debut = function() U.son("c3_cube", 1.0) end, f = function(u, t2) -- debout, le cube dans les mains, face a la mer
            mettre(p, P_[1], P_[2], z + 1.0) tourner(p, 0, 0, c) U.corps(J.serre, 5)
            pose(J.cube, P_[1] + fx * 0.44 - O[1], P_[2] + fy * 0.44 - O[2], z + 1.18 + 0.02 * sin(t2 * 2) - O[3], 0, 0, c + 0.2) montrer(J.cube, true)
            F.lampe(P_[1] + fx * 0.9, P_[2] + fy * 0.9, z + 1.5, 225, 205, 255, 5, 420 + 160 * sin(t2 * 3)) F.lampe(P_[1] + fx * 2.5 - fy * 2, P_[2] + fy * 2.5 + fx * 2, z + 2.6, 255, 190, 130, 9, 1600)
            if t2 < 3.2 then local k = t2 / 3.2 return { P_[1] + fx * (2.3 - 0.4 * k) + fy * 1.0, P_[2] + fy * (2.3 - 0.4 * k) - fx * 1.0, z + 1.5 }, { P_[1] + fx * 0.2, P_[2] + fy * 0.2, z + 1.35 }, 46 end
            local k = (t2 - 3.2) / 3.3 return { P_[1] - fx * (2.2 + 1.2 * k) + fy * 1.5, P_[2] - fy * (2.2 + 1.2 * k) - fx * 1.5, z + 1.7 }, { P_[1] + fx * 3, P_[2] + fy * 3, z + 1.25 }, 52 end },
    }, function() if W.pf then pose(J.nef, W.pf[1] - O[1], W.pf[2] - O[2], W.pf[3] - O[3], 0.22, 0.3, math.atan2(-(W.B[1] - 5300), W.B[2] + 2900) + 0.5) end end)
    U.fondu(1, 1.2, true)
end
-- la derniere image : le geant du vaisseau mere
function W.epilogue()
    local p = moi()
    if J.cube then montrer(J.cube, false) end U.libre()
    mettre(p, O[1] - 8, O[2] + 80, O[3] + 1.1) voir(p, false)
    pcall(function() Monde.set_weather("clear", true) Monde.set_clock(1, 0, 0, true) end)
    tout_oublier() N.salles()
    local g = U.suite("agr", 12, -27, 106, -13, -pi / 2)
    U.attendre(25) alerte = 1
    U.expo(1.5) LUM = 0.75 U.boucle("c3_alarme", 0.25, "alarme") U.boucle("c3_battement", 1.0, "coeur")
    local dit = false
    U.fondu(0, 0.8)
    U.film({
        { d = 4.0, f = function(u, t) return U.ici({ 1.5, 88, 3.4 + 0.8 * u }), U.ici({ -24, 106, -8 + 10 * doux(u) }), 60 end },
        { d = 4.8, debut = function() if not dit then dit = true U.son(T("c3_geant_fr", "c3_geant_en"), 2.0) end end, f = function(u, t) if t > 0.8 then U.sous = T("OÙ EST MON CUBE ?", "WHERE IS MY CUBE?") end return U.ici({ -10.5 - 1.6 * u, 101.4, 2.4 }), U.ici({ -26, 106, 7.6 }), 60 end },
        { d = 5.6, f = function(u, t) U.sous = if t > 0.9 and t < 4.6 then T("MON CUBE !", "MY CUBE!") else "" return U.ici({ 6 + 4 * u, 88, 6 }), U.ici({ -25, 106, 3.5 }), 52 end },
    }, function(t, i)
        eclairer(-8, 104, t)
        lampe(-150, 95, 10, 255, 250, 240, 105, 1.4e5)
        local monte = doux(t / 4.0)
        for k = 1, g.n do local q = g[k] q.x, q.y, q.z, q.c = -27, 106, -24 + 11 * monte, -pi / 2 - 0.25 end
        local RAGE = if i == 1 then { 10, 11, 12, 11 } elseif i == 2 then { 9, 10, 11, 12, 12, 1, 2, 3, 4, 3, 4, 3, 2, 3, 4, 4, 3, 4 } else { 5, 6, 7, 8, 9, 10, 11, 12, 1, 2, 3, 4, 3, 4, 3, 4, 4, 3 }
        local k0 = if i == 1 then t * 3 elseif i == 2 then (t - 4.0) * 4.2 else (t - 8.8) * 4.2
        U.jouer(g, RAGE[math.floor(k0) % #RAGE + 1]) U.chute(g)
        lampe(-17, 101, 4, 255, 90, 150, 26, 1300) lampe(-17, 114, 14, 120, 200, 255, 26, 1600) lampe(-14, 98, -6, 90, 255, 200, 22, 1500) lampe(-13, 104, 7, 255, 200, 190, 24, 1500)
        U.secousse = if t > 4.6 and t < 8 or t > 10 and t < 13 then 5 else 0.6
    end)
    U.sous = "" U.secousse = 0
    U.fondu(1, 1.6, true) U.boucle(nil, nil, "alarme") U.boucle(nil, nil, "coeur")
    alerte = 0
    U.grand(T("À SUIVRE...", "TO BE CONTINUED..."), T("CHAPITRE 4", "CHAPTER 4"), 6)
    local t = 0 while t < 6.2 do t += image() end
    U.expo(nil) voir(p, true)
end
-- ==== l'arrivee du vaisseau, de nuit (l'animation deja validee, mot pour mot) ====
local AR = { esc = {} } :: any
do
    local G, V = F.J, F.D
    local C = { G[1] + V[1] * 430, G[2] + V[2] * 430, 235.0 }
    local FACE = math.atan2(-V[1], V[2])
    local function freine(u: number): number u = math.clamp(u, 0, 1) return 1 - (1 - u) ^ 3 end
    local function vol(t: number): (number, number, number, number, number, number)
        local u = freine((t - 3.2) / 13)
        return C[1] + V[1] * 900 * (1 - u) - V[2] * 260 * (1 - u), C[2] + V[2] * 900 * (1 - u) + V[1] * 260 * (1 - u), C[3] + 820 * (1 - u) + 7 * sin(t * 0.55),
            0.36 + 0.10 * sin(t * 0.37), 0.10 * sin(t * 0.29) + 0.5 * (1 - u), FACE + 3.6 * (1 - u) + 0.30 * sin((t - 16) * 0.30)
    end
    local tq = { G[1], G[2], G[3] + 0.6 }
    local function tete(): any local a, b, c = U.os(moi(), U.crane) if math.abs(a - G[1]) < 4 then tq = { a, b, c } end return tq end
    for i = 1, 24 do
        local h, j = i % 3, (i - 1) // 3
        AR.esc[i] = { a = j * pi / 4 + h * 0.4, r = ({ 215, 400, 350 })[h + 1] + (j % 3) * 22, z = ({ 215, 105, -15 })[h + 1] + (j % 2) * 28, w = ({ 0.12, -0.13, 0.10 })[h + 1], k = i * 1.7 }
    end
    function AR.charger() for _, e in AR.esc do e.c = piece("petit", G[1] - O[1], G[2] - O[2], -1700, 0, false) e.n = piece("anneau", G[1] - O[1], G[2] - O[2], -1700, 0, false) end end
    function AR.escorte(t: number)
        local x, y, z = vol(t)
        for _, e in AR.esc do
            local a = e.a + e.w * t
            local large = e.r * (1 + 0.5 * (1 - freine((t - 4) / 13)))
            local px, py, pz = x + cos(a) * large, y + sin(a) * large, z + e.z + 6 * sin(t * 0.8 + e.k)
            local s = if e.w > 0 then 1 else -1
            local ia, ib = -cos(a) * s * 0.16, -sin(a) * s * 0.16
            for _, p in { e.c, e.n } do pose(p, px - O[1], py - O[2], pz - O[3], ia, ib, 0) montrer(p, true) end
            F.lampe(px, py, pz - 5.5, 120, 225, 255, 24, 9000)
            local q = t * 1.6 * s + e.k
            for k = 0, 1 do F.lampe(px + cos(q + k * pi) * 16, py + sin(q + k * pi) * 16, pz - 3.2, 255, 225, 170, 14, 6000) end
        end
    end
    function AR.jouer(): boolean
        local ped = moi()
        call("TASK::TASK_LOOK_AT_ENTITY", "h,h,i32,b,i32,u64->", ped, F.nef[1].h, 60000, false, 3, "0x0000000000000000")
        local s1, s2 = false, false
        local ok = U.film({
            { d = 3.4, f = function(u) local q = tete() return { q[1] + V[1] * (2.3 - 0.4 * u) - 0.6, q[2] + V[2] * (2.3 - 0.4 * u) + 0.6, q[3] - 0.15 }, { q[1], q[2], q[3] - 0.08 }, 38 end },
            { d = 5.0, f = function(u) return { G[1] - V[1] * 3.4 + 0.8, G[2] - V[2] * 3.4 - 0.9, 4.75 }, { G[1] + V[1] * 100, G[2] + V[2] * 100, 62 - 8 * u }, 66 end },
            { d = 2.6, f = function(u) local q = tete() return { q[1] + V[1] * (1.3 - 0.25 * u) + 0.3, q[2] + V[2] * (1.3 - 0.25 * u) - 0.4, q[3] - 0.22 }, { q[1], q[2], q[3] + 0.04 }, 36 end },
            { d = 6.0, f = function(u) return { G[1] + 60 + 60 * u, G[2] - 300, 60 + 20 * u }, { C[1] - 30, C[2], 250 }, 62 end },
            { d = 5.5, f = function(u) return { G[1] - V[1] * (9 - 3 * u), G[2] - V[2] * (9 - 3 * u), 4.6 }, { C[1], C[2], 200 }, 60 end },
            { d = 5.5, f = function(u) return { C[1] - V[1] * 230 - V[2] * (190 - 200 * u), C[2] - V[2] * 230 + V[1] * (190 - 200 * u), 215 }, { C[1] - V[2] * (100 - 160 * u), C[2] + V[1] * (100 - 160 * u), 238 }, 62 end },
            { d = 6.0, f = function(u) return { C[1] - V[1] * (520 + 60 * u), C[2] - V[2] * (500 + 60 * u) - 60, 150 }, { C[1], C[2], 215 }, 62 end },
        }, function(t)
            local x, y, z, a, b, c = vol(t)
            F.vaisseau(t, x, y, z, a, b, c)
            AR.escorte(t)
            F.lampe(G[1] + V[1] * 2.6 - 1.6, G[2] + V[2] * 2.6 + 1.6, G[3] + 2.2, 255, 214, 165, 9, if t < 3.4 then 26 else 26 + 40 * doux((t - 4) / 7))
            F.lampe(G[1] - V[1] * 2.4 + 1.2, G[2] - V[2] * 2.4 - 1.2, G[3] + 2.6, 130, 180, 255, 9, 30)
            if not s1 and t > 3.3 then s1 = true U.son("c3_arrivee", 1.6) end
            if not s2 and t > 13.6 then s2 = true U.son("c3_plane", 0.55) end
        end)
        call("TASK::TASK_CLEAR_LOOK_AT", "h->", ped)
        return ok
    end
    function AR.cacher() for _, e in AR.esc do J.vider({ e.c, e.n }) end end
end
-- ==== le chapitre 3, d'un bout a l'autre ====
local C3 = { etat = "rien", but_etat = nil, partie = 0 } :: any
local FIN = "chapitre arrete"
local attendre_sans_arret: any = nil
do
    local attente = image
    attendre_sans_arret = attente
    image = function(): number -- luau : toutes les boucles passent ici ; c'est la qu'on arrete proprement
        local dt = attente()
        if C3.stop then C3.stop = false error(FIN, 0) end
        return dt
    end
end
function C3.partir(depuis: number)
    local ped = moi() U.repos = false
    local x0, y0, z0 = ou(ped)
    U.qui(ped) U.maison = { x0, y0, z0 } C3.etat = "charge" C3.stop = false U.passer = false
    local _, cap0 = call("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
    local fini = false
    local ok, e = pcall(function()
        U.controle(false)
        local _, assis = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", ped, false)
        if assis == true then call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, false, false) image() x0, y0, z0 = ou(ped) end
        call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", ped, true)
        U.fondu(1, 2, true) U.hud(false)
        call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", ped, true)
        U.dire(T("Chargement du chapitre 3...", "Loading chapter 3..."), 6)
        if depuis <= 1 then
            pcall(function() Monde.transition_weather("clouds", 0, true) Monde.set_weather("clouds", true) Monde.set_clock(22, 30, 0, true) end)
            mettre(ped, F.J[1], F.J[2], F.J[3]) call("ENTITY::SET_ENTITY_HEADING", "h,f32->", ped, F.face)
            F.charger_enlevement() AR.charger() U.attendre(40)
            U.camera(true) U.bandes = 1 U.bandes_but = 1 C3.etat = "film" U.info_t = 0
            U.fondu(0, 1.2) U.grand(T("L'ENLÈVEMENT", "THE ABDUCTION"), T("CHAPITRE 3", "CHAPTER 3"), 5)
            AR.jouer() U.passer = false AR.cacher()
            F.enlevement() U.passer = false
            U.fondu(1, 2, true)
            J.vider({ F.nef, F.rai, F.terre, F.ciel }) J.vider(F.hal)
        end
        pcall(function() Monde.set_weather("clear", true) Monde.set_clock(1, 0, 0, true) end)
        local function en_haut(x: number, y: number) mettre(ped, O[1] + x, O[2] + y, O[3] + 1.1) end
        en_haut(0, 3) N.salles()
        if depuis <= 1 then
            F.charger_operation() U.attendre(40)
            U.camera(true) U.expo(2.2) U.bandes = 1 U.bandes_but = 1 C3.etat = "film" U.fondu(0, 3)
            F.operation() U.passer = false
            U.fondu(1, 3, true) U.libre() J.vider({ F.ca, F.cb, F.cc, F.outil }) U.paupiere = 0
        end
        voir(ped, true) U.expo(2.2) U.boucle("c3_ambiance", 0.8)
        local function jouable(x: number, y: number, c: number) -- rend la main dans le vaisseau
            U.camera(false) U.bandes_but = 0 C3.etat = "jeu" U.vie = 1 U.info_t = 0 U.hud(true) J.placer(x, y, 0, c)
            call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", ped, false) U.controle(true) J.t = 0 J.mort = false J.abri = 2 J.cp = { x, y, c } U.fondu(0, 1.5)
        end
        local decor = nil
        if depuis >= 5 then -- droit au vaisseau
        elseif depuis <= 3 then
            en_haut(0, 12) J.charger_a() U.attendre(40)
            if depuis >= 2 then J.armer() end
            if depuis >= 3 then J.oter_a() J.charger_b() U.attendre(40) end
            if depuis <= 2 then N.porte(N.portes[1], 0) jouable(0, 12, -pi / 2) C3.partie = 1 J.labyrinthe() else N.portes[7].ferme = false jouable(-8, 53, 0) end
            C3.partie = 2 J.laboratoire() J.cite() J.portails()
        else
            J.charger_a() U.attendre(40) J.oter_a() J.charger_b() U.attendre(40) J.oter_b() J.charger_c() U.attendre(40) J.armer() jouable(COEUR[1], COEUR[2] - 18, 0)
        end
        if depuis <= 4 then C3.partie = 3 decor = J.reine() J.voler_cube(decor) C3.etat = "jeu" J.fuite(decor) end
        C3.etat = "film" C3.partie = 4 U.hud(false) U.vie = nil
        call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", ped, true) U.controle(true)
        U.fondu(1, 3, true) U.silence() J.oublier_monstres() alerte = 0
        J.vider({ J.cf, J.at }) J.arme = false if J.pis then montrer(J.pis, false) end
        C3.ranger() W.charger() U.attendre(40) U.camera(true) U.bandes = 1 U.bandes_but = 1 U.but = "" U.touche = ""
        U.fondu(0, 2) W.espace() U.passer = false
        W.descente() U.passer = false W.plage() U.passer = false
        U.silence()
        W.epilogue()
        fini = true
    end)
    if not ok and e ~= FIN then log("PANNE " .. tostring(e)) end
    pcall(function()
        U.noir_but, U.noir_v = 1, 3
        local t = 0 while U.noir < 0.99 and t < 1.5 do t += attendre_sans_arret() end
    end)
    alerte = 0
    C3.ranger() U.expo(nil) U.camera(false) U.hud(true) U.libre() U.silence()
    J.oublier_monstres() tout_oublier()
    U.bandes_but, U.bandes, U.secousse, U.blanc, U.paupiere, U.rouge, U.vie = 0, 0, 0, 0, 0, 0, nil
    U.but, U.touche, U.sous, U.titre_t = "", "", "", 0
    J.sans_aide() J.calme = 0
    J.arme = false
    U.maison = nil
    -- fin du chapitre : le joueur se retrouve sur la plage ; arret : la ou il etait
    if fini then mettre(ped, W.PLAGE[1], W.PLAGE[2], (W.sol_plage or 1) + 1.05) else mettre(ped, x0, y0, z0) end
    tourner(ped, 0, 0, 0) call("ENTITY::SET_ENTITY_HEADING", "h,f32->", ped, if fini then W.PLAGE[4] else (cap0 or 0))
    voir(ped, true) call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", ped, false) U.controle(true)
    pcall(function() Monde.reset_weather() if fini then Monde.set_clock(7, 10, 0, true) end end)
    local t = 0 while t < 1.6 do t += attendre_sans_arret() end
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", ped, false)
    U.fondu(0, 1.2) C3.etat = "rien" C3.partie = 0 U.repos = true
    if fini then C3.finis = (C3.finis or 0) + 1 end
    log("fini " .. tostring(fini))
    if not ok and e ~= FIN then U.dire(T("Un problème a arrêté le chapitre 3.", "Something stopped chapter 3."), 6) end
    return fini
end
function C3.ranger() -- rendre l'arme de support et les munitions normales
    if not J.k17 then return end
    J.k17 = false
    local p = moi()
    call("WEAPON::_SET_PED_INFINITE_AMMO_ALL", "h,b->", p, false)
    call("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", p, vise.joaat("WEAPON_UNARMED"), true, 0, false, false, 0)
end
vise.on_tick(function()
    if C3.demande then local d = C3.demande C3.demande = nil C3.partir(d) end
end)
vise.on_tick(function() -- passer une scene
    local I = vise.input
    local menu = false
    pcall(function() local X: any = (vise :: any).exports if X.has("kiki.menu") then menu = X.call("kiki.menu").ouvert end end)
    if U.en_film and not menu and (I.just_pressed("ENTER") or I.just_pressed("SPACE") or I.pad_just_pressed("A")) and U.noir < 0.5 then U.passer = true end
end)
-- ==== branchement : KIKI MENU -> Invasion -> chapitre 3 ====
U.noir, U.noir_but, U.repos = 0, 0, true
do
    local X: any = (vise :: any).exports
    if type(X) == "table" then
        X.provide("ovni3.etat", function(langue: number) U.langue = if langue == 2 then 2 else 1 return { etat = if C3.etat == "jeu" then "guerre" else C3.etat, finis = C3.finis or 0 } end)
        X.provide("ovni3.agir", function(id: string)
            if id == "lancer" then if C3.etat == "rien" and not C3.demande then C3.demande = 1 C3.etat = "charge" end
            elseif id == "passer" then if U.en_film then U.passer = true end
            elseif id == "arreter" then if C3.etat ~= "rien" then C3.stop = true end end
        end)
    end
end
-- prevenir le joueur si le chapitre 1 (le script commun) n'est pas installe
do
    local X: any = (vise :: any).exports
    local n = vise.native
    local att, vu, dit = 0.0, 0, false
    vise.on_tick(function(dt: number)
        att += dt
        if dit or att < 0.5 or not n.available() then return end
        att = 0
        local ok, p = pcall(n.call, "PLAYER::PLAYER_PED_ID", "->h")
        if not ok or type(p) ~= "string" or not n.handle_valid(p) then vu = 0 return end
        local _, ecran = pcall(n.call, "CAMERA::IS_SCREEN_FADED_IN", "->b")
        local _, jeu = pcall(n.call, "CAMERA::IS_GAMEPLAY_CAM_RENDERING", "->b")
        vu = if ecran == false or jeu == false then 0 else vu + 1
        if vu < 6 then return end
        dit = true
        if not (type(X) == "table" and X.has("ovni.base")) then
            vise.log("C3: il manque Invasion extraterrestre V1.3")
            pcall((vise :: any).subtitle.show, "Invasion - chapitre 3: install \"Invasion extraterrestre\" V1.3 (gta6-mods.fr) / installe « Invasion extraterrestre » V1.3 (gta6-mods.fr)", 15000)
        end
    end)
end
