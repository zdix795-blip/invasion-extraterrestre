-- INVASION EXTRATERRESTRE pour GTA VI (VISE) - V1.2
--   il faut KIKI MENU (kiki_menu.luau) : F8 ouvre le menu
--   Entree ou Espace pendant l'animation : passer directement a la guerre
local SON = "sounds/ovni/"

type V3 = { number }
local sin, cos, abs, min, max, pi, sqrt = math.sin, math.cos, math.abs, math.min, math.max, math.pi, math.sqrt

local function call(n: string, s: string, ...): (boolean, ...any)
    return pcall(vise.native.call, n, s, ...)
end
local function signe(h: number): number -- certains appels veulent le nombre signe
    return if h >= 0x80000000 then h - 0x100000000 else h
end
local function alive(h: any): boolean
    if type(h) ~= "string" or not vise.native.handle_valid(h) then
        return false
    end
    local ok, yes = call("ENTITY::DOES_ENTITY_EXIST", "h->b", h)
    return ok and yes == true
end
local function joueur(): any
    local _, ped = call("PLAYER::PLAYER_PED_ID", "->h")
    return ped
end
local function pos(h: any): V3?
    local ok, x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
    return if ok and type(x) == "number" then { x, y, z } else nil
end
local function add(a: V3, b: V3, k: number): V3
    return { a[1] + b[1] * k, a[2] + b[2] * k, a[3] + b[3] * k }
end
local function long(a: V3): number
    return sqrt(a[1] * a[1] + a[2] * a[2] + a[3] * a[3])
end
local function unit(a: V3): V3
    local l = max(long(a), 1e-6)
    return { a[1] / l, a[2] / l, a[3] / l }
end
local function mel(a: V3, b: V3, u: number): V3
    return { a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u }
end
local function doux(u: number): number -- depart et arrivee en douceur
    u = math.clamp(u, 0, 1)
    return u * u * (3 - 2 * u)
end
local function frein(u: number): number -- arrive vite puis freine
    u = 1 - math.clamp(u, 0, 1)
    return 1 - u * u * u
end
local function hasard(a: number, b: number): number
    return a + math.random() * (b - a)
end

local ok_monde, Monde = pcall(function(): any
    return require("world_helpers")
end)

-- Reglages du menu (gardes d'une fois sur l'autre)
local R = { taille = 2, moment = 1, langue = 1 }
do
    local s = vise.storage.get("reglages")
    if type(s) == "table" then
        for k in R do
            if type(s[k]) == "number" and s[k] >= 1 and s[k] <= (if k == "langue" then 2 else 3) and s[k] % 1 == 0 then
                (R :: any)[k] = s[k]
            end
        end
    end
end
---------------------------------------------------------------- lien avec KIKI MENU (kiki_menu.luau, obligatoire)
-- le menu demande sa fiche a chaque mod et lui renvoie les choix du joueur
local Kiki: any = { menu = false, ouvert = false, langue = 1, nom = "F8", lignes = function(): { any } return {} end, agir = {}, fiche = {} }
do
    local ID = "invasion"
    local TOUCHES: { any } = { -- origine 0 : aucune touche tant que le joueur n'en choisit pas
    }
    local par_id: { [string]: any } = {}
    for _, a in TOUCHES do
        a.vk = a.origine
        par_id[a.id] = a
    end
    pcall(function()
        local s = vise.storage.get("raccourcis")
        if type(s) == "table" then
            for id, vk in s do
                if par_id[id] ~= nil and type(vk) == "number" then
                    par_id[id].vk = vk
                end
            end
        end
    end)
    local function garder()
        pcall(function()
            local s = {}
            for _, a in TOUCHES do
                s[a.id] = a.vk
            end
            vise.storage.set("raccourcis", s)
        end)
    end
    function Kiki.T(fr: string, en: string): string
        return if Kiki.langue == 1 then fr else en
    end
    function Kiki.touche(id: string): boolean
        local vk = par_id[id].vk
        return Kiki.menu and not Kiki.ouvert and vk > 0 and vise.input.just_pressed(vk)
    end
    function Kiki.tenue(id: string): boolean
        local vk = par_id[id].vk
        return Kiki.menu and not Kiki.ouvert and vk > 0 and vise.input.is_down(vk)
    end
    local vu = 0
    -- vrai quand la partie est vraiment a l'ecran : ecran allume et camera de jeu sur le joueur depuis 2 s (avant, un message passerait inapercu). A appeler 2 fois par seconde.
    function Kiki.arrive(): boolean
        local n = vise.native
        local ok, moi = pcall(n.call, "PLAYER::PLAYER_PED_ID", "->h")
        if not ok or type(moi) ~= "string" or not n.handle_valid(moi) then
            vu = 0
            return false
        end
        local a, x, y, z = pcall(n.call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", moi, true)
        local b, cx, cy, cz = pcall(n.call, "CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
        local e1, allume = pcall(n.call, "CAMERA::IS_SCREEN_FADED_IN", "->b") -- ecran noir du chargement : non
        local e2, enjeu = pcall(n.call, "CAMERA::IS_GAMEPLAY_CAM_RENDERING", "->b") -- camera d'arrivee en ville : non
        local pres = a and b and type(x) == "number" and type(cx) == "number" and (x - cx) ^ 2 + (y - cy) ^ 2 + (z - cz) ^ 2 < 400 and not (e1 and allume == false) and not (e2 and enjeu == false)
        vu = if pres then vu + 1 else 0
        return vu >= 4
    end
    function Kiki.defaut(id: string): boolean
        return par_id[id].vk == par_id[id].origine
    end
    local file: { any } = {}
    local x: any = (vise :: any).exports
    if type(x) == "table" then
        x.provide("kiki." .. ID .. ".fiche", function(langue: number)
            Kiki.langue = if langue == 2 then 2 else 1
            local l = Kiki.lignes()
            for _, a in TOUCHES do
                table.insert(l, { id = "touche:" .. a.id, genre = "touche", texte = Kiki.T(a.fr, a.en), vk = a.vk, vide = a.origine == 0 })
            end
            local f = { v = 1, lignes = l }
            for k, v in Kiki.fiche do
                f[k] = if type(v) == "function" then v() else v
            end
            return f
        end)
        x.provide("kiki." .. ID .. ".agir", function(id: string, val: any)
            table.insert(file, { id, val })
        end)
    end
    local t = 0.0
    function Kiki.vivre(dt: number) -- appele en premier a chaque image
        t -= dt
        if t <= 0 then
            t = 0.05
            Kiki.menu, Kiki.ouvert = false, false
            if type(x) == "table" and x.has("kiki.menu") then
                local ok, m = pcall(x.call, "kiki.menu")
                if ok and type(m) == "table" then
                    Kiki.menu, Kiki.ouvert, Kiki.langue, Kiki.nom = true, m.ouvert, m.langue, m.touche
                end
            end
        end
        while #file > 0 do
            local q = table.remove(file, 1)
            local id, val = q[1], q[2]
            if string.sub(id, 1, 7) == "touche:" and par_id[string.sub(id, 8)] ~= nil and type(val) == "number" then
                par_id[string.sub(id, 8)].vk = val
                garder()
            elseif id == "origine" then
                for _, a in TOUCHES do
                    a.vk = a.origine
                end
                garder()
            elseif Kiki.agir[id] ~= nil then
                Kiki.agir[id](val)
            end
        end
    end
    Kiki.absent = "needs the KIKI MENU mod (gta6-mods.fr) / il te faut le mod KIKI MENU (gta6-mods.fr)"
end
local function T(fr: string, en: string): string
    return if R.langue == 1 then fr else en
end
local NOMBRE = { 8, 14, 22 }
local CADENCE = { 0.51, 0.25, 0.12 } -- secondes entre deux tirs, toute la flotte

local etat = "rien" -- rien, charge, film, guerre, depart
local t = 0.0 -- temps dans l'etat en cours
local C: V3 = { 0, 0, 0 } -- centre de l'invasion (le joueur)
local D: V3 = { 0, 1, 0 } -- d'ou arrivent les soucoupes
local L: V3 = { 1, 0, 0 } -- a droite de D
local info, info_t = "", 0.0 -- petit message du mod
local menu_ok = false -- le menu s'affiche bien (ui_kit present)
local function dire(s: string, duree: number?)
    info, info_t = s, duree or 5.0
    if not menu_ok then -- sans ui_kit, on passe par les sous-titres de VISE
        local v: any = vise
        if type(v.subtitle) == "table" and type(v.subtitle.show) == "function" then
            pcall(v.subtitle.show, s, info_t * 1000)
        end
    end
end

---------------------------------------------------------------- objets
type Objet = { nom: string, h: any, req: number, wait: number, alpha: boolean? }
local objets: { Objet } = {}
local modele: { [string]: any } = {}
for _, n in { "petit", "anneau", "mere_haut", "mere_bas", "tir", "rayon", "grand" } do
    modele[n] = vise.mm3_64("ovni_" .. n)
end
local function objet(nom: string): Objet
    local o: Objet = { nom = nom, h = nil, req = 0, wait = 0 }
    table.insert(objets, o)
    return o
end
local function effacer()
    for _, o in objets do
        if o.req > 0 then
            call("VISE::_CREATE_RELEASE", "u32->", o.req)
        end
        if o.h ~= nil and alive(o.h) then
            call("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(o.h))
        end
    end
    objets = {}
end
local refus = false
local function charger(dt: number): number
    local prets, demandes = 0, 0
    for i, o in objets do
        if o.h ~= nil then
            prets += 1
        elseif o.req > 0 then
            demandes += 1
            o.wait += dt
            local ok, st, h = call("VISE::_CREATE_RESULT", "u32->i32,h", o.req)
            if ok and st == 2 and alive(h) then
                o.h = h
                call("VISE::_CREATE_RELEASE", "u32->", o.req)
                o.req = 0
                call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, true)
                call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h, false, false, false)
                call("ENTITY::SET_ENTITY_LOD_DIST", "h,i32->", h, 6000)
                if o.nom == "tir" or o.nom == "rayon" or o.nom == "grand" then
                    call("OBJECT::SET_ENTITY_FLAG_SUPPRESS_SHADOW", "h,b->", h, true)
                end
            elseif not ok or st == 3 or st == 0 or o.wait > 8 then
                call("VISE::_CREATE_RELEASE", "u32->", o.req)
                o.req, o.wait = 0, 0
            end
        elseif demandes < 8 then
            local ok, r = call("VISE::_CREATE_OBJECT_TRACKED", "u64,v3,b->u32", modele[o.nom], C[1] + (i % 7) * 3, C[2], C[3] - 60, false)
            if ok and type(r) == "number" and r > 0 then
                o.req, o.wait = r, 0
                demandes += 1
            elseif not ok and not refus then
                refus = true
                vise.log("ovni: objet refuse " .. tostring(r))
            end
        end
    end
    return prets
end
local function placer(o: Objet, p: V3, a: number, b: number, c: number)
    call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", o.h, p[1], p[2], p[3], false, false, false, 0.0)
    call("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", o.h, a, b, c, 2, false)
end
local function ranger(o: Objet) -- hors de vue, sous la ville
    placer(o, { C[1], C[2], C[3] - 200 }, 0, 0, 0)
end
local function viser(o: Objet, p: V3, d: V3) -- objet couche le long de d (son axe est +Y)
    placer(o, p, math.asin(math.clamp(d[3], -1, 1)), 0, math.atan2(-d[1], d[2]))
end

---------------------------------------------------------------- lumieres, sons, effets
local cam_pos: V3 = { 0, 0, 0 }
local cam_dir: V3 = { 0, 1, 0 }
local cam_cap = 0.0
local lumieres = 0
local function lampe(p: V3, r: number, g: number, b: number, portee: number, force: number)
    if lumieres < 190 then
        lumieres += 1
        call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", p[1], p[2], p[3], r, g, b, portee, force)
    end
end
local suivis: { [number]: boolean } = {} -- sons qui restent devant la camera
local voix_jeu: { number } = {}
local function musique(nom: string, volume: number): number?
    local p = add(cam_pos, { -sin(cam_cap), cos(cam_cap), 0 }, 60)
    local id = vise.audio.play_at(SON .. nom .. ".wav", p[1], p[2], p[3], { volume = volume, near = 200, far = 400 })
    if id ~= nil then
        suivis[id] = true
    end
    return id
end
local function bruit(nom: string, p: V3, volume: number, pres: number, loin: number): number?
    local dx = add(p, cam_pos, -1)
    if long(dx) > loin or #voix_jeu >= 14 then
        return nil
    end
    local id = vise.audio.play_at(SON .. nom .. ".wav", p[1], p[2], p[3], { volume = volume, near = pres, far = loin })
    if id ~= nil then
        table.insert(voix_jeu, id)
    end
    return id
end
local function silence()
    for id in suivis do
        vise.audio.stop(id)
    end
    for _, id in voix_jeu do
        vise.audio.stop(id)
    end
    suivis, voix_jeu = {}, {}
end
local function secouer(f: number)
    call("CAMERA::SHAKE_GAMEPLAY_CAM", "i32,f32->", signe(vise.joaat("LARGE_EXPLOSION_SHAKE")), f)
end
local function cote(p: V3, d: number): V3 -- le meme point, decale vers la camera
    return add(p, unit(add(cam_pos, p, -1)), d)
end
local eclats: { any } = {} -- lueurs des explosions
local function explosion(p: V3, genre: number, force: number, son: boolean)
    call("FIRE::ADD_EXPLOSION", "v3,i32,f32,b,b,f32->", p[1], p[2], p[3], genre, force, true, false, 0.35)
    table.insert(eclats, { p = add(p, { 0, 0, 2 }, 1), t = 0.0 })
    if son then
        bruit("explo", p, 0.8, 30, 420)
    end
end
local function sol(x: number, y: number, z: number): number?
    local bz, bn = buffer.create(4), buffer.create(16)
    local ok, yes = call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", "v3,buf,buf->b", x, y, z, bz, bn)
    return if ok and yes == true then buffer.readf32(bz, 0) else nil
end
local function libre(a: V3, b: V3): boolean -- rien entre a et b ?
    local ok, id = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", a[1], a[2], a[3], b[1], b[2], b[3], 255, joueur(), 7)
    if not ok or type(id) ~= "number" then
        return true
    end
    local hit, p, n, e = buffer.create(16), buffer.create(32), buffer.create(32), buffer.create(32)
    local ok2 = call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32", id, hit, p, n, e, false)
    return not ok2 or buffer.readu32(hit, 0) == 0
end

---------------------------------------------------------------- flotte
type Ovni = { c: Objet, a: Objet, p: V3, v: V3, de: V3, chez: V3, t0: number, d: number, rot: number, tourne: number, ang: number, ray: number, haut: number, w: number, tir: number, dist: number }
local flotte: { Ovni } = {}
local mere = { h = nil :: Objet?, b = nil :: Objet?, p = { 0, 0, 0 } :: V3, de = { 0, 0, 0 } :: V3, chez = { 0, 0, 0 } :: V3, rot = 0.0, vu = nil :: boolean? }
local charge_mere = 0.0 -- lueur du canon du vaisseau mere, 0 a 1
local function pencher(o: Ovni, dt: number)
    -- la soucoupe se penche dans le sens de sa vitesse ; l'anneau garde la meme inclinaison et tourne
    local vh = sqrt(o.v[1] ^ 2 + o.v[2] ^ 2)
    local k = if vh > 0.01 then min(0.34, vh * 0.006) / vh else 0
    local a, b = -o.v[2] * k, o.v[1] * k
    placer(o.c, o.p, a, b, 0)
    o.rot = (o.rot + o.tourne * dt) % (2 * pi)
    if o.dist < 900 then
        local sa, ca, sb, cb, ss, cs = sin(a), cos(a), sin(b), cos(b), sin(o.rot), cos(o.rot)
        -- Rx(a) * Ry(b) * Rz(rot), remis en angles pour l'ordre du jeu (Z, X, Y)
        local r12, r22 = -cb * ss, ca * cs - sa * sb * ss
        local r31, r32, r33 = sa * ss - ca * sb * cs, sa * cs + ca * sb * ss, ca * cb
        placer(o.a, o.p, math.asin(math.clamp(r32, -1, 1)), math.atan2(-r31, r33), math.atan2(-r12, r22))
    end
end
local function creer_flotte()
    flotte = {}
    mere.h, mere.b = objet("mere_haut"), objet("mere_bas")
    mere.de = add(add(C, D, -760), { 0, 0, 300 }, 1)
    mere.chez = add(add(C, D, 210), { 0, 0, 220 }, 1)
    mere.p, mere.rot, mere.vu = mere.de, 0, nil
    local n = NOMBRE[R.taille]
    for i = 1, n do
        -- les premieres se posent devant le joueur, les autres encerclent la ville
        local ang = if i <= 5 then hasard(-0.55, 0.55) else (i / n) * 2 * pi + hasard(-0.25, 0.25)
        local ray = if i <= 5 then 70 + i * 32 else hasard(90, 420)
        local haut = if i <= 5 then 62 + i * 9 else hasard(70, 150)
        local s, c = sin(ang), cos(ang)
        local dir = { D[1] * c + L[1] * s, D[2] * c + L[2] * s, 0 }
        local ecart = hasard(-520, 520)
        table.insert(flotte, {
            c = objet("petit"),
            a = objet("anneau"),
            p = { 0, 0, 0 },
            v = { 0, 0, 0 },
            de = add(add(add(C, D, hasard(1500, 2100)), L, ecart), { 0, 0, 1 }, hasard(380, 700)),
            chez = add(add(C, dir, ray), { 0, 0, 1 }, haut),
            t0 = if i <= 5 then 0.6 + i * 0.35 else hasard(1.5, 5),
            d = if i <= 5 then 6 + i * 0.5 else hasard(6, 8),
            rot = 0,
            tourne = hasard(1.2, 2.2) * (if i % 2 == 0 then 1 else -1),
            ang = math.atan2(dir[1], dir[2]),
            ray = ray,
            haut = haut,
            w = hasard(0.03, 0.09) * (if math.random() < 0.5 then 1 else -1),
            tir = hasard(0, 2),
            dist = 0,
        })
    end
end
local function voler_film(dt: number)
    for _, o in flotte do
        local u = frein((t - o.t0) / o.d)
        local p = mel(o.de, o.chez, u)
        p[3] += sin(t * 0.9 + o.ray) * 1.6 * u
        if dt > 0 then
            for k = 1, 3 do -- vitesse adoucie, pour l'inclinaison
                o.v[k] += ((p[k] - o.p[k]) / dt - o.v[k]) * min(1, dt * 4)
            end
        end
        o.p = p
        pencher(o, dt)
    end
end
local function voler_guerre(dt: number)
    for i, o in flotte do
        o.ang += o.w * dt
        local r = o.ray * (1 + 0.18 * sin(t * 0.21 + i))
        local but = { C[1] + sin(o.ang) * r, C[2] + cos(o.ang) * r, C[3] + o.haut + sin(t * 0.7 + i * 1.7) * 5 }
        for k = 1, 3 do -- ressort amorti : elle rejoint sa place sans a-coup
            local acc = (but[k] - o.p[k]) * 0.55 - o.v[k] * 1.25
            o.v[k] = math.clamp(o.v[k] + acc * dt, -75, 75)
            o.p[k] += o.v[k] * dt
        end
        pencher(o, dt)
    end
end
local function voler_mere()
    local h, b = mere.h, mere.b
    if h ~= nil and b ~= nil then
        placer(h, mere.p, 0, 0, mere.rot)
        placer(b, mere.p, 0, 0, mere.rot)
    end
end
local function eclairer()
    for _, o in flotte do
        o.dist = long(add(o.p, cam_pos, -1))
    end
    local proches = table.clone(flotte)
    table.sort(proches, function(a, b)
        return a.dist < b.dist
    end)
    for i, o in proches do
        if o.dist > 1500 then
            break
        end
        lampe(add(o.p, { 0, 0, -5.5 }, 1), 120, 225, 255, 20, 5000) -- canon et anneau
        if i <= 7 then
            for k = 0, 2 do -- phares sous le bord, ils tournent
                local a = o.rot + k * 2 * pi / 3
                lampe({ o.p[1] + cos(a) * 16, o.p[2] + sin(a) * 16, o.p[3] - 3.2 }, 200, 240, 255, 12, 4000)
            end
        end
    end
    if mere.h ~= nil then
        local p = mere.p
        local c = charge_mere
        lampe({ p[1], p[2], p[3] - 24 }, 120 + 100 * c, 225, 255, 60 + 40 * c, 14000 + 90000 * c * c)
        for k = 0, 7 do
            local a = mere.rot + k * pi / 4
            lampe({ p[1] + cos(a) * 72, p[2] + sin(a) * 72, p[3] - 24 }, 150, 215, 255, 52, 15000)
            lampe({ p[1] + cos(a + 0.39) * 116, p[2] + sin(a + 0.39) * 116, p[3] - 7 }, 220, 240, 255, 30, 9000)
        end
    end
end

---------------------------------------------------------------- lasers
type Tir = { o: Objet, p: V3, d: V3, reste: number, v: number, but: V3, son: boolean }
local tirs: { Tir } = {}
local libres: { Objet } = {}
local rayons: { Objet } = {} -- morceaux de 120 m mis bout a bout
local grands: { Objet } = {} -- pareil, pour le vaisseau mere
local gros = nil :: any -- rayon continu en cours
local function creer_lasers()
    tirs, libres, rayons, grands, gros = {}, {}, {}, {}, nil
    for _ = 1, 26 do
        table.insert(libres, objet("tir"))
    end
    for _ = 1, 4 do
        table.insert(rayons, objet("rayon"))
        table.insert(grands, objet("grand"))
    end
end
local function canon(o: Ovni): V3
    return add(o.p, { 0, 0, -3.6 }, 1)
end
local n_tir = 0
local function tirer(de: V3, but: V3, son: boolean)
    local o = table.remove(libres)
    if o == nil then
        return
    end
    local d = add(but, de, -1)
    local dist = long(d)
    table.insert(tirs, { o = o, p = de, d = unit(d), reste = dist, v = 300, but = but, son = son })
    n_tir = n_tir % 3 + 1
    if son then
        bruit("tir" .. n_tir, mel(de, but, 0.3), 0.55, 35, 380)
    end
end
-- aucun impact ne vise le joueur : un point trop proche de lui est repousse, dans une direction au hasard s'il est dessus
local MARGE = 22
local function ecarter(b: V3, marge: number): V3
    local p = pos(joueur())
    if p == nil then
        return b
    end
    local x, y = b[1] - p[1], b[2] - p[2]
    local d = sqrt(x * x + y * y)
    if d >= marge then
        return b
    end
    if d < 0.5 then
        local a = hasard(0, 2 * pi)
        x, y, d = sin(a), cos(a), 1
    end
    return { p[1] + x / d * marge, p[2] + y / d * marge, b[3] }
end
local function avancer_tirs(dt: number)
    for i = #tirs, 1, -1 do
        local s = tirs[i]
        local but = ecarter(s.but, MARGE)
        if but ~= s.but then -- le joueur s'approche : le tir devie
            s.but = but
            local d = add(but, s.p, -1)
            s.d, s.reste = unit(d), long(d)
        end
        local pas = s.v * dt
        s.reste -= pas
        if s.reste <= 0 then
            explosion(s.but, if math.random() < 0.3 then 4 else 0, hasard(0.8, 1.2), true)
            ranger(s.o)
            table.insert(libres, s.o)
            table.remove(tirs, i)
        else
            s.p = add(s.p, s.d, pas)
            viser(s.o, add(s.p, s.d, -8), s.d)
            lampe(cote(s.p, 2.5), 255, 60, 35, 16, 9000)
            lampe(cote(add(s.p, s.d, -8), 2.5), 255, 60, 35, 14, 7000)
        end
    end
end
local function cacher_rayons()
    for _, o in rayons do
        ranger(o)
    end
    for _, o in grands do
        ranger(o)
    end
end
-- rayon continu : de (fonction), trajet au sol a -> b
local function gros_rayon(de: () -> V3, a: V3, b: V3, duree: number, attente: number, nb: number, force: number)
    if gros ~= nil then
        return
    end
    gros = { de = de, a = a, b = b, d = duree, w = attente, n = nb, t = 0.0, boum = 0.0, force = force }
    bruit("rayon", mel(de(), a, 0.6), 0.9 * force, 90, 700)
end
local function avancer_rayon(dt: number)
    local g = gros
    if g == nil then
        return
    end
    g.t += dt
    local de = g.de()
    if g.t < g.w then -- le canon se charge
        local c = g.t / g.w
        lampe(add(de, { 0, 0, -2 }, 1), 150, 240, 255, 14 + 26 * c, 800 + 14000 * c * c)
        return
    end
    local u = (g.t - g.w) / g.d
    if u >= 1 then
        cacher_rayons()
        gros = nil
        return
    end
    local but = ecarter(mel(g.a, g.b, u), MARGE + 6 * g.force)
    local z = sol(but[1], but[2], C[3] + 60)
    if z ~= nil then
        but[3] = z
    end
    local d = unit(add(but, de, -1))
    local dist = long(add(but, de, -1))
    for k, o in if g.force > 1.2 then grands else rayons do
        if k <= g.n and (k - 1) * 120 < dist then
            viser(o, add(de, d, (k - 1) * 119.5), d)
        else
            ranger(o)
        end
    end
    local epais = if g.force > 1.2 then 9 else 5
    for k = 0, 21 do
        lampe(cote(add(de, d, dist * (k + 0.5) / 22), epais), 150, 240, 255, epais * 3.2, 26000)
    end
    lampe(add(but, { 0, 0, 4 }, 1), 190, 245, 255, 60, 30000 * g.force)
    g.boum -= dt
    if g.boum <= 0 then
        g.boum = 0.22
        local e = { but[1] + hasard(-3, 3), but[2] + hasard(-3, 3), but[3] + 0.5 }
        explosion(e, 4, 1.4 * g.force, u < 0.15)
        secouer(0.10 * g.force)
    end
end

---------------------------------------------------------------- passants
local regard = nil :: Objet? -- point du ciel que tout le monde fixe (invisible)
type Passant = { h: any, fuit: number, vu: boolean }
local gens: { [string]: Passant } = {}
local gens_t = 0.0
local function pietons(rayon: number): { any }
    local out = {}
    if not ok_monde then
        return out
    end
    local good, tous = pcall(Monde.get_all_peds, 200)
    if not good then
        return out
    end
    local moi = joueur()
    for _, h in tous do
        if h ~= moi and alive(h) then
            local p = pos(h)
            if p ~= nil and long(add(p, C, -1)) < rayon then
                local a, mort = call("PED::IS_PED_DEAD_OR_DYING", "h,b->b", h, true)
                local b, humain = call("PED::IS_PED_HUMAN", "h->b", h)
                local c, dedans = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", h, true)
                local d, mission = call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h)
                if a and mort == false and b and humain == true and c and dedans == false and d and mission == false then
                    table.insert(out, { h = h, p = p })
                end
            end
        end
    end
    return out
end
local function lever_la_tete(h: any)
    if regard == nil or regard.h == nil then
        return
    end
    call("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32,f32,f32,f32->", h, regard.h, -1, 0.0, 0.0, 0.0)
    call("TASK::TASK_LOOK_AT_ENTITY", "h,h,i32,b,i32,u64->", h, regard.h, 60000, false, 3, "0x0000000000000000")
end
local function gens_regardent(dt: number)
    gens_t -= dt
    if gens_t > 0 then
        return
    end
    gens_t = 1.0
    for _, q in pietons(75) do
        if gens[q.h] == nil then
            gens[q.h] = { h = q.h, fuit = 0, vu = true }
            call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", q.h, true)
            call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", q.h, false, false) -- il lache son telephone
            lever_la_tete(q.h)
        end
    end
end
local dernier: V3 = { 0, 0, 0 } -- dernier impact
local function gens_fuient(dt: number)
    gens_t -= dt
    if gens_t > 0 then
        return
    end
    gens_t = 0.8
    local n = 0
    for _, q in pietons(110) do
        local g = gens[q.h]
        if g == nil or g.vu or t - g.fuit > 14 then
            n += 1
            if n > 14 then
                break
            end
            if g ~= nil and g.vu then
                call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", q.h, false)
                call("TASK::TASK_CLEAR_LOOK_AT", "h->", q.h)
            end
            gens[q.h] = { h = q.h, fuit = t, vu = false }
            if math.random() < 0.12 then
                call("TASK::TASK_COWER", "h,i32,h,i32->", q.h, 12000, q.h, 0)
            else
                call("TASK::TASK_FLEE_COORD", "h,v3,i32,u64->", q.h, dernier[1], dernier[2], dernier[3], 0, "0x0000000000000000")
            end
        end
    end
end
local function rendre_les_gens()
    for _, g in gens do
        if alive(g.h) then
            call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", g.h, false)
            if g.vu then
                call("TASK::TASK_CLEAR_LOOK_AT", "h->", g.h)
                call("TASK::CLEAR_PED_TASKS", "h,b->", g.h, true)
            end
        end
    end
    gens = {}
end

---------------------------------------------------------------- ciel
local ciel_change, heure_avant, minute_avant, ciel_t = false, 12, 0, 0.0
local function ciel()
    if R.moment == 3 or not ok_monde then
        return
    end
    local ok, h, m = Monde.get_clock()
    if ok then
        heure_avant, minute_avant = h, m
    end
    ciel_change, ciel_t = true, 0
    if R.moment == 1 then
        Monde.set_clock(19, 15, 0, true)
    else
        Monde.set_clock(22, 30, 0, true)
    end
    Monde.set_weather("cloudy", true)
end
local function ciel_retour()
    if ciel_change then
        ciel_change = false
        local m = minute_avant + math.floor(ciel_t / 2)
        Monde.set_clock((heure_avant + m // 60) % 24, m % 60, 0, true)
        Monde.reset_weather()
    end
end

---------------------------------------------------------------- film
local cam, vieux = nil :: number?, {} :: { number }
local plan_i, bandes = 0, 0.0
local soustitre = ""
local t_feu, t_fin = 0.0, 0.0
local G: V3 = { 0, 0, 0 } -- premier endroit frappe
local fait: { [string]: boolean } = {}
local function une_fois(nom: string, quand: number): boolean
    if t >= quand and not fait[nom] then
        fait[nom] = true
        return true
    end
    return false
end
local ECRAN = "0xE51744387071BD00"
local function controle(on: boolean)
    local ok, id = call("PLAYER::PLAYER_ID", "->i32")
    call("PLAYER::SET_PLAYER_CONTROL", "i32,i32,i32->", if ok and type(id) == "number" then id else 0, if on then 1 else 0, 0)
end
local T_VOIX = 6.6 -- debut du discours
local VOIX = {
    { 6.8, 9.0, "Habitants de la Terre.", "People of Earth." },
    { 9.0, 12.6, "Nous vous déclarons la guerre.", "We declare war on you." },
}
type Plan = { fin: number, f: (number) -> (V3, V3, number), secousse: number, base: (() -> V3)?, k: number?, visage: boolean? }
local plans: { Plan } = {}
local abri: V3 = { 0, 0, 0 } -- ou le joueur court se cacher
local course = -1.0 -- temps de course ecoule, -1 = il ne court pas
local figurant: any = nil -- un passant filme de pres
local function preparer_plans(moi: any)
    local function tete(): V3
        return add(pos(moi) or C, { 0, 0, 0.62 }, 1)
    end
    local function pt(d: number, l: number, h: number): V3
        return { C[1] + D[1] * d + L[1] * l, C[2] + D[2] * d + L[2] * l, C[3] + h }
    end
    local function fig(): V3
        local q = if figurant ~= nil and alive(figurant) then pos(figurant) else nil
        return if q ~= nil then add(q, { 0, 0, 0.62 }, 1) else tete()
    end
    -- vue aerienne : un cote d'ou l'on voit vraiment le vaisseau mere
    local vol: V3 = add(add(mere.chez, D, -330), { 0, 0, 25 }, 1)
    for _, c in { { -190, 210, 60 }, { -190, -210, 60 }, { -300, 60, 20 }, { -300, -60, 20 }, { 60, 300, 40 }, { 60, -300, 40 } } do
        local q = add(add(add(mere.chez, D, c[1]), L, c[2]), { 0, 0, c[3] - 40 }, 1)
        if libre(q, add(mere.chez, { 0, 0, -30 }, 1)) then
            vol = q
            break
        end
    end
    plans = {
        -- le joueur leve la tete
        { fin = 2.5, secousse = 0.15, base = tete, visage = true, f = function(u)
            local q = tete()
            local p = add(add(q, D, 2.3 - 0.9 * u), L, 0.75 - 0.25 * u)
            p[3] -= 0.30
            return p, add(q, { 0, 0, 0.05 }, 1), 40 - 6 * u
        end },
        -- par-dessus son epaule : des points dans le ciel
        { fin = 5.0, secousse = 0.2, base = tete, f = function(u)
            local q = tete()
            local p = add(add(q, D, -1.9 - 0.5 * u), L, 0.6)
            p[3] -= 0.05
            return p, add(add(q, D, 30), { 0, 0, 11 + 5 * u }, 1), 52
        end },
        -- les passants
        { fin = 6.6, secousse = 0.2, base = fig, visage = true, f = function(u)
            local q = fig()
            local p = add(add(q, D, 2.2), L, -1.0 + 1.1 * u)
            p[3] -= 0.35
            return p, q, 46
        end },
        -- le vaisseau mere passe au-dessus
        { fin = 9.8, secousse = 0.55, base = tete, f = function(u)
            local e = 1.02 - 0.42 * doux(u)
            local p = pt(-5.5, -1.4, 0.2)
            return p, add(add(p, D, 30 * cos(e)), { 0, 0, 30 * sin(e) }, 1), 80
        end },
        -- la flotte au-dessus de la ville, pendant le discours
        { fin = 11.6, secousse = 0.25, f = function(u)
            return add(vol, { L[1], L[2], 0.25 }, 30 * u - 15), add(mere.p, { 0, 0, -45 }, 1), 62
        end },
        -- le canon se charge
        { fin = t_feu + 1.4, secousse = 0.45, base = tete, f = function(u)
            return pt(-3.6 + 1.2 * u, 1.5, 0.35), add(mere.p, { 0, 0, -45 - 35 * u }, 1), 74
        end },
        -- la frappe
        { fin = t_feu + 3.3, secousse = 1.0, base = tete, f = function(u)
            return pt(-5 - 3 * u, -2.2, 0.9 + 1.0 * u), pt(60, 4, 27 - 8 * u), 78
        end },
        -- le joueur court se mettre a l'abri, la camera recule devant lui
        { fin = t_fin, secousse = 1.2, base = tete, visage = true, f = function(u)
            local q = tete()
            local v = unit({ abri[1] - q[1], abri[2] - q[2], 0 })
            local w = { v[2], -v[1], 0 }
            local p = add(add(q, v, 3.6 + 0.6 * u), w, 1.3)
            p[3] += 0.1
            return p, add(q, { 0, 0, 0.1 }, 1), 58
        end },
    }
end
local function camera(dt: number)
    while plan_i < #plans and (plan_i == 0 or t >= plans[plan_i].fin) do
        if plan_i == #plans then
            break
        end
        plan_i += 1
        if t < plans[plan_i].fin then
            break
        end
    end
    local p = plans[plan_i]
    local t0 = if plan_i > 1 then plans[plan_i - 1].fin else 0
    local a, b, fov = p.f(math.clamp((t - t0) / (p.fin - t0), 0, 1))
    local base = p.base
    if base ~= nil then -- jamais dans un mur : la camera se rapproche tant que la vue est bouchee
        local q = base()
        if p.k == nil then
            p.k = 0.3
            for _, k in { 1.0, 0.8, 0.6, 0.45 } do
                if libre(q, mel(q, a, k * 1.12)) then
                    p.k = k
                    break
                end
            end
        end
        a = mel(q, a, p.k :: number)
        if p.visage then -- lueur du ciel sur les visages
            lampe(add(add(q, D, 2.4), { L[1] * 1.2, L[2] * 1.2, 2.0 }, 1), 170, 215, 255, 7, 45)
        end
    end
    local z = sol(a[1], a[2], a[3] + 1.2) -- jamais sous le trottoir
    if z ~= nil and a[3] < z + 0.25 then
        a[3] = z + 0.25
    end
    if fait["plan" .. plan_i] == nil then
        fait["plan" .. plan_i] = true
        local _, id = call("CAMERA::CREATE_CAMERA_WITH_PARAMS", "u32,v3,v3,f32,b,i32->i32", vise.joaat("DEFAULT_SCRIPTED_CAMERA"), a[1], a[2], a[3], 0.0, 0.0, 0.0, fov, true, 2)
        if type(id) ~= "number" then
            return
        end
        if cam ~= nil then
            table.insert(vieux, cam)
        end
        cam = id
        call("CAMERA::SHAKE_CAM", "i32,i32,f32->", id, signe(vise.joaat("HAND_SHAKE")), p.secousse)
        call("CAMERA::SET_CAM_ACTIVE", "i32,b->", id, true)
        call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", true, false, 0, true, false, 0)
    elseif #vieux > 0 then
        for _, id in vieux do
            call("CAMERA::SET_CAM_ACTIVE", "i32,b->", id, false)
            call("CAMERA::DESTROY_CAM", "i32,b->", id, false)
        end
        vieux = {}
    end
    call("CAMERA::SET_CAM_COORD", "i32,v3,b->", cam, a[1], a[2], a[3], false)
    call("CAMERA::POINT_CAM_AT_COORD", "i32,v3->", cam, b[1], b[2], b[3])
    call("CAMERA::SET_CAM_FOV", "i32,f32->", cam, fov + 0.0)
end
local function rendre_la_main()
    call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, false, 0, true, false, 0)
    if cam ~= nil then
        table.insert(vieux, cam)
        cam = nil
    end
    for _, id in vieux do
        call("CAMERA::DESTROY_CAM", "i32,b->", id, false)
    end
    vieux = {}
    controle(true)
    call(ECRAN, "b->", true)
    local moi = joueur()
    call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", moi, false)
    if course < 0 then
        call("TASK::TASK_CLEAR_LOOK_AT", "h->", moi)
        call("TASK::CLEAR_PED_TASKS", "h,b->", moi, true)
    end
    soustitre = ""
end

---------------------------------------------------------------- deroulement
local sirene_t, moteur_t, tir_t, rayon_t, mort_t = 0.0, 0.0, 0.0, 0.0, 0.0
local function tout_arreter(pourquoi: string)
    if etat == "rien" then
        return
    end
    if etat == "film" then
        rendre_la_main()
    end
    etat, t = "rien", 0
    rendre_les_gens()
    silence()
    effacer()
    ciel_retour()
    flotte, regard, mere.h, mere.b, gros, charge_mere = {}, nil, nil, nil, nil, 0
    tirs, libres, rayons, grands, eclats = {}, {}, {}, {}, {}
    vise.log("ovni: fini, " .. pourquoi)
end
vise.on_unload(function()
    tout_arreter("mod arrete")
end)
local function pret(): boolean -- tout est la ? sinon dire clairement quoi faire
    local n, total, manque = 0, 0, ""
    for nom, m in modele do
        total += 1
        local ok, yes = call("STREAMING::IS_MODEL_VALID", "u64->b", m)
        if not ok or yes == true then
            n += 1
        else
            manque = nom
        end
    end
    local neuf, tc = pcall(function(): any
        return (vise :: any).timecycle
    end)
    vise.log(string.format("ovni: %d pieces 3D sur %d%s, VISE %s", n, total, if manque ~= "" then ", manque ovni_" .. manque else "", if neuf and tc ~= nil then "1.1.0 ou plus" else "ancien"))
    if n < total then
        if not (neuf and tc ~= nil) then
            dire(T("Ton VISE est trop ancien. Installe VISE 1.1.0 ou plus récent, puis relance le jeu.", "Your VISE is too old. Install VISE 1.1.0 or newer, then restart the game."), 12)
        elseif n == 0 then
            dire(T("Ferme complètement le jeu et relance-le. Toujours pareil ? Copie le dossier « mods » dans le dossier VODKA.", "Close the game completely and restart it. Still here? Copy the 'mods' folder into your VODKA folder."), 12)
        else
            dire(T("Il manque des fichiers. Réinstalle le mod puis relance le jeu.", "Some files are missing. Reinstall the mod, then restart the game."), 12)
        end
        return false
    end
    if not ok_monde then
        dire(T("Ton VISE est incomplet. Réinstalle VISE 1.1.0 en entier.", "Your VISE is incomplete. Reinstall the full VISE 1.1.0."), 12)
        return false
    end
    local a, mission = call("VISE::_IS_MISSION_ACTIVE", "->b")
    if a and mission == true then
        dire(T("Finis d'abord ta mission, puis lance l'invasion.", "Finish your mission first, then start the invasion."))
        return false
    end
    return true
end
local function lancer()
    if etat ~= "rien" or not pret() then
        return
    end
    local moi = joueur()
    local p = pos(moi)
    if p == nil then
        return
    end
    local ok, dedans = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", moi, true)
    if ok and dedans == true then
        dire(T("Descends du véhicule pour lancer l'invasion.", "Get out of the vehicle to start the invasion."))
        return
    end
    local tete = add(p, { 0, 0, 0.8 }, 1)
    if not libre(tete, add(tete, { 0, 0, 1 }, 120)) then
        dire(T("Va dehors, à ciel ouvert, pour lancer l'invasion.", "Go outside, under the open sky, to start the invasion."))
        return
    end
    -- la direction la plus degagee, de preference celle ou l'on regarde
    local best, note = 0, -1
    for k = 0, 15 do
        local a = cam_cap + k * pi / 8
        local n = if k == 0 then 1.4 elseif k == 1 or k == 15 then 0.8 else 0
        for i, e in { 0.10, 0.22, 0.36, 0.55 } do
            if libre(tete, { tete[1] - sin(a) * cos(e) * 160, tete[2] + cos(a) * cos(e) * 160, tete[3] + sin(e) * 160 }) then
                n += ({ 1.2, 1.6, 1.6, 1 })[i]
            end
        end
        if n > note then
            best, note = a, n
        end
    end
    C, D = p, { -sin(best), cos(best), 0 }
    L = { cos(best), sin(best), 0 }
    refus, fait, gens, gens_t, plan_i, figurant = false, {}, {}, 0, 0, nil
    creer_flotte()
    creer_lasers()
    regard = objet("tir")
    etat, t = "charge", 0
    vise.log(string.format("ovni: lancement, %d soucoupes, vue %.1f", #flotte, note))
end
local function chercher_abri() -- un endroit couvert, tout pres, loin de la frappe
    local q = add(C, { 0, 0, 0.7 }, 1)
    abri = add(C, D, -28)
    abri[3] = sol(abri[1], abri[2], C[3] + 3) or C[3]
    local note = 1e9
    for i = 0, 23 do
        for _, d in { 9, 14, 20, 27 } do
            local a = i / 24 * 2 * pi
            local x, y = C[1] + sin(a) * d, C[2] + cos(a) * d
            local z = sol(x, y, C[3] + 2)
            if z ~= nil and abs(z - C[3] + 1) < 1.6 then
                local p = { x, y, z + 1.6 }
                local n = (sin(a) * D[1] + cos(a) * D[2]) * 14 + abs(d - 16)
                if n < note and not libre(p, { x, y, z + 14 }) and libre(q, p) then
                    abri, note = { x, y, z + 1 }, n
                end
            end
        end
    end
    vise.log(string.format("ovni: abri a %.0f m, %s", long(add(abri, C, -1)), if note < 1e9 then "couvert" else "pas de toit"))
end
local function commencer_film()
    etat, t = "film", 0
    info_t = 0 -- aucun vieux message par-dessus le film
    local moi = joueur()
    C = pos(moi) or C
    for _, o in objets do
        ranger(o)
    end
    local r = regard :: Objet
    local q = { C[1] + D[1] * 30, C[2] + D[2] * 30, C[3] + 34 }
    call("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", r.h, 0, false)
    call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", r.h, false)
    placer(r, q, 0, 0, 0)
    for _, o in flotte do
        o.p = o.de
    end
    t_feu = 10.9
    t_fin = t_feu + 5.6
    G = { C[1] + D[1] * 75 + L[1] * 6, C[2] + D[2] * 75 + L[2] * 6, C[3] }
    G[3] = sol(G[1], G[2], C[3] + 60) or C[3]
    dernier = G
    chercher_abri()
    course = -1
    ciel()
    controle(false)
    call(ECRAN, "b->", false)
    call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", moi, true)
    call("TASK::CLEAR_PED_TASKS", "h,b->", moi, true)
    lever_la_tete(moi)
    preparer_plans(moi)
    musique("arrivee", 1.0)
end
local function commencer_guerre()
    local t0_film = t
    rendre_la_main()
    etat, t = "guerre", 0
    if t0_film < t_fin then -- animation passee : tout le monde est deja en place
        for _, o in flotte do
            o.p = table.clone(o.chez)
            o.v = { 0, 0, 0 }
        end
    end
    mere.p = mere.chez
    if mere.h ~= nil and mere.b ~= nil then
        call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", mere.h.h, true)
        call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", mere.b.h, true)
    end
    charge_mere, gens_t, sirene_t, moteur_t, tir_t, rayon_t, mort_t = 0, 0, 0.5, 0, 0.3, 9, 0
    dire(T("Survis ! Touche " .. Kiki.nom .. " : menu, pour arrêter l'invasion.", "Survive! Key " .. Kiki.nom .. ": menu, to stop the invasion."))
end
local function cible(): V3 -- un point au hasard tout autour du joueur, jamais sur lui
    for _ = 1, 6 do
        local a = hasard(0, 2 * pi)
        local r = 28 + math.random() * 120
        local x, y = C[1] + sin(a) * r, C[2] + cos(a) * r
        local z = sol(x, y, C[3] + 70)
        if z ~= nil and abs(z - C[3]) < 60 then
            return { x, y, z + 0.4 }
        end
    end
    return { C[1] + hasard(-90, 90), C[2] + hasard(30, 90), C[3] }
end
local function plus_proche(p: V3): Ovni
    local best, d = flotte[1], 1e9
    for _, o in flotte do
        local e = long(add(o.p, p, -1)) * hasard(0.6, 1.6)
        if e < d then
            best, d = o, e
        end
    end
    return best
end
local function arreter() -- les soucoupes repartent
    if etat == "film" then
        commencer_guerre()
    end
    if etat == "guerre" then
        etat, t = "depart", 0
        cacher_rayons()
        gros = nil
        silence()
        musique("fin", 0.8)
        rendre_les_gens()
    elseif etat == "charge" then
        tout_arreter("annule")
    end
end

local function vivre(dt: number)
    if not vise.native.available() then
        return
    end
    info_t = max(0, info_t - dt)
    lumieres = 0
    local _, x, y, z = call("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
    local _, rx, _, rz = call("CAMERA::GET_FINAL_RENDERED_CAM_ROT", "i32->v3", 2)
    if type(x) == "number" and type(rz) == "number" then
        cam_pos, cam_cap = { x, y, z }, rz
        cam_dir = { -sin(rz) * cos(rx), cos(rz) * cos(rx), sin(rx) }
    end
    if etat == "rien" then
        return
    end
    t += dt
    ciel_t += dt
    vise.audio.listener(cam_pos[1], cam_pos[2], cam_pos[3], cam_cap)
    local dv = add(cam_pos, { -sin(cam_cap), cos(cam_cap), 0 }, 60)
    for id in suivis do
        if not vise.audio.move(id, dv[1], dv[2], dv[3]) then
            suivis[id] = nil
        end
    end
    for i = #voix_jeu, 1, -1 do
        if not vise.audio.playing(voix_jeu[i]) then
            table.remove(voix_jeu, i)
        end
    end
    for i = #eclats, 1, -1 do
        local e = eclats[i]
        e.t += dt
        if e.t > 0.5 then
            table.remove(eclats, i)
        else
            lampe(e.p, 255, 170, 90, 32, 3500 * (1 - e.t * 2))
        end
    end

    if etat == "charge" then
        local n = charger(dt)
        if n == #objets then
            vise.log(string.format("ovni: %d objets en %.1f s", n, t))
            commencer_film()
        elseif t > 45 then
            vise.log(string.format("ovni: %d objets sur %d, trop long", n, #objets))
            dire(T("Chargement trop long. Relance le jeu puis réessaie.", "Loading took too long. Restart the game and try again."))
            tout_arreter("chargement")
        end
        return
    end

    if etat == "film" then
        voler_film(dt)
        mere.p = mel(mere.de, mere.chez, doux((t - 2.8) / 7.4))
        local vu = t > 5
        if vu ~= mere.vu and mere.h ~= nil and mere.b ~= nil then -- cache tant qu'il n'est pas attendu
            mere.vu = vu
            call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", mere.h.h, vu)
            call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", mere.b.h, vu)
        end
        mere.rot += dt * 0.012
        voler_mere()
        gens_regardent(dt)
        if une_fois("figurant", 4.3) then
            local d = 1e9
            for _, q in pietons(45) do
                local e = long(add(q.p, C, -1))
                if gens[q.h] ~= nil and e < d and e > 2 and libre(add(q.p, { 0, 0, 0.6 }, 1), add(add(q.p, { 0, 0, 0.4 }, 1), D, 2.6)) then
                    figurant, d = q.h, e
                end
            end
        end
        if une_fois("eclair1", 1.3) or une_fois("eclair2", 6.6) then
            call("MISC::FORCE_LIGHTNING_FLASH", "->")
        end
        if une_fois("voix", T_VOIX) then
            musique(if R.langue == 1 then "voix_fr" else "voix_en", 1.5)
        end
        soustitre = ""
        for i, v in VOIX do
            local a, b = v[1], v[2]
            if t >= a and t < b then
                soustitre = if R.langue == 1 then v[3] else v[4]
            end
        end
        charge_mere = math.clamp((t - t_feu + 1) / 2.5, 0, 1)
        if une_fois("feu", t_feu) then
            local b = add(add(G, D, 30), L, -26)
            gros_rayon(function()
                return add(mere.p, { 0, 0, -17 }, 1)
            end, G, b, 3.4, 1.5, 3, 1.6)
        end
        if une_fois("course", t_feu + 2.9) then -- a l'abri !
            local moi = joueur()
            call("TASK::TASK_CLEAR_LOOK_AT", "h->", moi)
            call("TASK::CLEAR_PED_TASKS", "h,b->", moi, true)
            call("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", moi, abri[1], abri[2], abri[3], 3.0, "\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0", false, 0, 0.0)
            course = 0
        end
        if course >= 0 then
            course += dt
        end
        if t > t_feu + 2.2 then
            tir_t -= dt
            if tir_t <= 0 then
                tir_t = 0.16
                local a = hasard(-1, 1)
                local r = hasard(35, 130)
                local bx, by = C[1] + D[1] * r + L[1] * r * a * 0.7, C[2] + D[2] * r + L[2] * r * a * 0.7
                local but = { bx, by, sol(bx, by, C[3] + 70) or C[3] }
                tirer(canon(plus_proche(but)), but, true)
            end
            gens_fuient(dt)
        end
        avancer_rayon(dt)
        avancer_tirs(dt)
        eclairer()
        if t >= t_fin then
            commencer_guerre()
        else
            camera(dt)
        end
        return
    end

    if etat == "guerre" then
        local moi = joueur()
        local p = pos(moi)
        if p ~= nil then -- la flotte suit le joueur
            for k = 1, 3 do
                C[k] += (p[k] - C[k]) * min(1, dt * 0.8)
            end
        end
        if course >= 0 then -- la course continue jusqu'a l'abri, sauf si le joueur reprend la main
            course += dt
            local bouge = abs(vise.input.pad_axis("LX")) + abs(vise.input.pad_axis("LY")) > 0.3
            for _, n in { "W", "A", "S", "D", "Z", "Q", "UP", "DOWN", "LEFT", "RIGHT", "SPACE" } do
                bouge = bouge or vise.input.is_down(n)
            end
            if (bouge and t > 0.4) or course > 11 or (p ~= nil and long(add(p, abri, -1)) < 2) then
                course = -1
                call("TASK::CLEAR_PED_TASKS", "h,b->", moi, false)
            end
        end
        local a, mort = call("PED::IS_PED_DEAD_OR_DYING", "h,b->b", moi, true)
        if a and mort == true then
            mort_t += dt
            if mort_t > 5 then
                tout_arreter("joueur mort")
                return
            end
        end
        voler_guerre(dt)
        local but = add(add(C, D, 210), { 0, 0, 220 }, 1)
        mere.p = mel(mere.p, but, min(1, dt * 0.15))
        mere.rot += dt * 0.012
        voler_mere()
        tir_t -= dt
        if tir_t <= 0 then
            tir_t = CADENCE[R.taille] * hasard(0.4, 1.6)
            local c = cible()
            dernier = c
            local o = plus_proche(c)
            tirer(canon(o), c, true)
            if math.random() < 0.35 then -- rafale
                tirer(add(canon(o), { 3, 0, 0 }, 1), add(c, { hasard(-6, 6), hasard(-6, 6), 0 }, 1), false)
            end
        end
        rayon_t -= dt
        if rayon_t <= 0 and gros == nil then
            rayon_t = hasard(9, 16)
            local c = cible()
            local e = hasard(0, 2 * pi)
            local b = add(c, { sin(e) * 45, cos(e) * 45, 0 }, 1)
            if long(add(b, C, -1)) < 16 then
                b = add(c, { -sin(e) * 45, -cos(e) * 45, 0 }, 1)
            end
            if math.random() < 0.35 then
                gros_rayon(function()
                    return add(mere.p, { 0, 0, -17 }, 1)
                end, c, b, 3.0, 1.5, 4, 1.5)
            else
                local o = plus_proche(c)
                gros_rayon(function()
                    return canon(o)
                end, c, b, 3.0, 1.5, 4, 1.0)
            end
        end
        charge_mere = 0
        avancer_rayon(dt)
        avancer_tirs(dt)
        gens_fuient(dt)
        eclairer()
        sirene_t -= dt
        if sirene_t <= 0 then
            sirene_t = 15.9
            local q = add(C, L, 130)
            bruit("sirene", q, 0.45, 80, 600)
        end
        moteur_t -= dt
        if moteur_t <= 0 then
            moteur_t = 7.9
            local o = plus_proche(C)
            bruit("moteur", o.p, 0.5, 60, 320)
        end
        return
    end

    if etat == "depart" then
        for i, o in flotte do
            local k = max(0, t - i * 0.12)
            o.v[3] += k * k * 14 * dt
            o.v[1] += D[1] * k * 10 * dt
            o.v[2] += D[2] * k * 10 * dt
            o.p = add(o.p, o.v, dt)
            pencher(o, dt)
        end
        mere.p = add(mere.p, { D[1] * 0.6, D[2] * 0.6, 1 }, t * t * 6 * dt)
        voler_mere()
        avancer_tirs(dt)
        eclairer()
        if t > 9 then
            tout_arreter("invasion repoussee")
            Kiki.fin(1)
        end
    end
end
vise.on_tick(function(dt: number)
    local ok, e = pcall(vivre, dt)
    if not ok then -- une panne : on nettoie et on rend la main, jamais de joueur bloque
        vise.log("ovni: PANNE pendant " .. etat .. " : " .. tostring(e))
        if etat ~= "rien" then
            pcall(tout_arreter, "panne")
            if etat ~= "rien" then
                pcall(rendre_la_main)
                pcall(effacer)
                etat = "rien"
            end
            dire(T("Problème pendant l'invasion, elle a été arrêtée.", "Something went wrong, the invasion was stopped."))
        end
    end
end)

---------------------------------------------------------------- menu
do
    local fini, dernier = 0, 0 -- chapitres termines : le menu montre le suivant
    pcall(function()
        local f = vise.storage.get("fini")
        if type(f) == "number" and f >= 1 and f <= 1 and f % 1 == 0 then
            dernier, fini = f, 1
        end
    end)
    Kiki.fiche = {
        rubrique = "chapitres", titre = "Invasion", chapitres = 1,
        etat = function() return if etat == "voyage" or etat == "retour" then "charge" else etat end,
        en_cours = function() return 1 end,
        fini = function() return fini end,
        dernier = function() return dernier end,
    }
    Kiki.fin = function(n: number)
        fini, dernier = fini + 1, n
        pcall(vise.storage.set, "fini", n)
        dire(if n < 1 then T("Chapitre " .. n .. " terminé. Le chapitre " .. (n + 1) .. " t'attend : touche " .. Kiki.nom .. ".", "Chapter " .. n .. " complete. Chapter " .. (n + 1) .. " awaits: key " .. Kiki.nom .. ".")
            else T("Chapitre " .. n .. " terminé. Chapitre " .. (n + 1) .. " bientôt disponible.", "Chapter " .. n .. " complete. Chapter " .. (n + 1) .. " coming soon."), 8)
    end
    Kiki.lignes = function(): { any }
        return {
            { id = "taille", genre = "choix", gris = etat ~= "rien", texte = T("puissance", "strength"), valeur = ({ T("Légère", "Light"), T("Forte", "Strong"), "Apocalypse" })[R.taille] },
            { id = "moment", genre = "choix", gris = etat ~= "rien", texte = T("moment", "time of day"), valeur = ({ T("Crépuscule", "Dusk"), T("Nuit", "Night"), T("Ne rien changer", "Keep current") })[R.moment] },
            { id = "effacer", ferme = true, texte = T("tout effacer", "clear everything"), aide = T("Si quelque chose reste bloqué dans le jeu", "If something is stuck in the game") },
        }
    end
    local function changer(n: string, k: number)
        if etat == "rien" then
            local r = R :: any
            r[n] = (r[n] - 1 + (if k == -1 then -1 else 1)) % 3 + 1
            vise.storage.set("reglages", R)
        end
    end
    Kiki.agir.taille = function(k)
        changer("taille", k)
    end
    Kiki.agir.moment = function(k)
        changer("moment", k)
    end
    Kiki.agir.lancer = function(n)
        if etat == "rien" then
            
            lancer()
        end
    end
    Kiki.agir.passer = function()
        if etat == "film" then
            commencer_guerre()
        end
    end
    Kiki.agir.arreter = arreter
    Kiki.agir.effacer = function()
        tout_arreter("menu")
    end
    local attente, accueil = 0.0, false
    vise.on_tick(function(dt: number)
        local I = vise.input
        Kiki.vivre(dt)
        R.langue = Kiki.langue
        attente += dt
        if not accueil and attente > 0.5 and vise.native.available() then
            attente = 0
            accueil = Kiki.arrive()
            if accueil and not Kiki.menu then
                pcall((vise :: any).subtitle.show, "Invasion " .. Kiki.absent, 15000)
            end
        end
        if etat == "film" and not Kiki.ouvert and t > 1 and (I.just_pressed("ENTER") or I.just_pressed("SPACE") or I.pad_just_pressed("A")) then
            commencer_guerre()
        end
        bandes = math.clamp(bandes + (if etat == "film" then dt else -dt) * 1.4, 0, 1)
    end)
    local ok_ui, UI = pcall(function(): any
        return require("ui_kit")
    end)
    if not ok_ui then
        vise.log("ovni: menu indisponible " .. tostring(UI))
        local attente = 0.0
        vise.on_tick(function(dt: number) -- pas au chargement : le jeu doit etre pret a afficher
            local avant = attente
            attente += dt
            if avant < 4 and attente >= 4 then
                dire("Invasion: install the full VISE 1.1.0, then restart the game / Installe VISE 1.1.0 en entier, puis relance le jeu", 15)
            end
        end)
        return
    end
    menu_ok = true
    local D2 = UI.draw
    local panne_ui = false
-- Certaines lettres (e, o, i, u, a avec accent circonflexe, majuscules accentuees, guillemets) manquent dans la police du jeu.
-- Les demander fait refabriquer la police en pleine partie, et le jeu peut planter : on ecrit la lettre simple et on pose l'accent nous-memes.
local LETTRES: { [string]: string } = {
    ["À"] = "A", ["Â"] = "A^", ["Ä"] = "A", ["Ç"] = "C", ["É"] = "E", ["È"] = "E", ["Ê"] = "E^", ["Ë"] = "E", ["Î"] = "I^", ["Ï"] = "I",
    ["Ô"] = "O^", ["Ö"] = "O", ["Ù"] = "U", ["Û"] = "U^", ["Ü"] = "U", ["â"] = "a^", ["ê"] = "e^", ["ë"] = "e", ["î"] = "i^", ["ï"] = "i",
    ["ô"] = "o^", ["ù"] = "u", ["û"] = "u^", ["Œ"] = "OE", ["œ"] = "oe", ["«"] = '"', ["»"] = '"',
}
local function ecrire(D: any, s: string, x: number, y: number, o: any)
    local sur, chapeaux = "", {}
    for c in string.gmatch(s, "[\0-\127\194-\244][\128-\191]*") do
        local r = if #c == 1 or D.text_ready(c) then c else (LETTRES[c] or "?")
        if #r == 2 and string.sub(r, 2) == "^" then
            r = string.sub(r, 1, 1)
            table.insert(chapeaux, { sur, r })
        end
        sur ..= r
    end
    D.text(sur, x, y, o)
    if #chapeaux > 0 then
        local px = o.size
        local w = D.measure(sur, px, o.bold)
        local x0 = if o.align == "center" then x - w / 2 elseif o.align == "right" then x - w else x
        for _, q in chapeaux do
            local haut = string.upper(q[2]) == q[2]
            local cx = x0 + D.measure(q[1], px, o.bold) + D.measure(q[2], px, o.bold) / 2
            D.text("^", cx, y + px * (if haut then -0.2 else 0.02), { size = px * 0.8, bold = o.bold, align = "center", color = o.color })
        end
    end
end
    local function centre(s: string, y: number, px: number, a: number)
        local x = D2.width() / 2
        ecrire(D2, s, x + 2, y + 2, { size = px, align = "center", color = { 0, 0, 0, a * 0.8 } })
        ecrire(D2, s, x, y, { size = px, align = "center", color = { 225, 245, 255, a } })
    end
    UI.hud(function(_dt: number)
        local w, h = D2.width(), D2.height()
        if bandes > 0 then -- bandes de cinema
            local e = h * 0.105 * doux(bandes)
            D2.rect(0, 0, w, e, { 0, 0, 0, 1 })
            D2.rect(0, h - e, w, e + 1, { 0, 0, 0, 1 })
            if soustitre ~= "" then
                centre(soustitre, h - e - 66, 38, 1)
            end
        end
        if info_t > 0 then
            centre(info, h * 0.86, 28, min(1, info_t))
        end
    end)
    vise.on_tick(function(dt: number)
        local ok, pourquoi = pcall(UI.tick, dt)
        if not ok and not panne_ui then
            panne_ui = true
            vise.log("ovni: affichage du menu " .. tostring(pourquoi))
        end
    end)
end
vise.log("ovni: V1.2 prete")
