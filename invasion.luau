-- INVASION EXTRATERRESTRE pour GTA VI (VISE) - V1.3 : le script commun. Chapitre 1 complet ; les pieces 3D du chapitre 2 et le chapitre 3 sont des mods a part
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
local R = { taille = 2, moment = 1, langue = 1, chapitre = 1 }
do
    local s = vise.storage.get("reglages")
    if type(s) == "table" then
        for k in R do
            if type(s[k]) == "number" and s[k] >= 1 and s[k] <= (if k == "langue" or k == "chapitre" then 2 else 3) and s[k] % 1 == 0 then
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
local NOMBRE2 = { 5, 6, 6 } -- soucoupes du chapitre 2
local chap = 1 -- chapitre en cours
local Ch2: any = {}
local CADENCE = { 0.51, 0.25, 0.12 } -- secondes entre deux tirs, toute la flotte

local LIEU = { -2000, -1185, 4.0, -pi / 2 } -- chapitre 2 : grand terrain degage (x, y, z, regard)
local noir, noir_but = 0.0, 0 -- fondu au noir du voyage
local etat = "rien" -- rien, voyage, charge, film, retour, guerre, depart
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
for _, n in {
    "petit", "anneau", "mere_haut", "mere_bas", "tir", "rayon", "grand",
    "plasma", "gbras", "gjambe", "gtripes", "gmoignon",
    "m_tete", "m_machoire", "m_torse", "m_bassin", "m_cuisse", "m_tibia", "m_pied", "m_bras_g", "m_bras_d", "m_avant", "m_main_g", "m_main_d",
} do
    modele[n] = vise.mm3_64("ovni_" .. n)
end
for q, nb in { g = 16, r = 24, h = 24, a = 20, m = 32, d = 10, s = 8 } do
    for k = 0, nb - 1 do
        local n = if q == "s" then "gs" .. k else string.format("b%s%02d", q, k)
        modele[n] = vise.mm3_64("ovni_" .. n)
    end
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
                if o.nom == "tir" or o.nom == "rayon" or o.nom == "grand" or o.nom == "plasma" then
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
local secoue_a = -10.0 -- heure de la derniere secousse
local function secouer(f: number) -- legere et espacee : on doit pouvoir se deplacer
    local ok, ms = call("MISC::GET_GAME_TIMER", "->i32")
    local h = if ok and type(ms) == "number" then ms / 1000 else secoue_a + 3
    if f < 0.08 or h - secoue_a < 2.5 then
        return
    end
    secoue_a = h
    call("CAMERA::SHAKE_GAMEPLAY_CAM", "i32,f32->", signe(vise.joaat("LARGE_EXPLOSION_SHAKE")), math.min(0.12, f * 0.2))
end
local function cote(p: V3, d: number): V3 -- le meme point, decale vers la camera
    return add(p, unit(add(cam_pos, p, -1)), d)
end
local eclats: { any } = {} -- lueurs des explosions
local function explosion(p: V3, genre: number, force: number, son: boolean)
    call("FIRE::ADD_EXPLOSION", "v3,i32,f32,b,b,f32->", p[1], p[2], p[3], genre, force, true, false, if etat == "guerre" then 0.0 else 0.35)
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

local function mur(a: V3, b: V3): boolean -- du dur entre a et b ? (decor, voitures et objets ; pas les gens)
    local ok, id = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", a[1], a[2], a[3], b[1], b[2], b[3], 19, joueur(), 7)
    if not ok or type(id) ~= "number" then
        return false
    end
    local hit, p, n, e = buffer.create(16), buffer.create(32), buffer.create(32), buffer.create(32)
    local ok2 = call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32", id, hit, p, n, e, false)
    return ok2 and buffer.readu32(hit, 0) ~= 0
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
    local n = if chap == 2 then NOMBRE2[R.taille] else NOMBRE[R.taille]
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
    for _ = 1, if chap == 2 then 16 else 26 do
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
local vus: { any }, vus_t = {}, -9.0 -- chapitre 2 : la meme liste sert a tous pendant une seconde
local function pietons(rayon: number): { any }
    if chap == 2 and etat == "guerre" and t >= vus_t and t - vus_t < 1.3 then
        return vus
    end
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
    vus, vus_t = out, t
    return out
end
local function lever_la_tete(h: any)
    if regard == nil or regard.h == nil then
        return
    end
    call("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32,f32,f32,f32->", h, regard.h, -1, 0.0, 0.0, 0.0)
    call("TASK::TASK_LOOK_AT_ENTITY", "h,h,i32,b,i32,u64->", h, regard.h, 60000, false, 3, "0x0000000000000000")
end
Ch2.lever = lever_la_tete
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
        Monde.set_clock(if R.chapitre == 2 then 18 else 19, if R.chapitre == 2 then 35 else 15, 0, true)
    else
        Monde.set_clock(22, 30, 0, true)
    end
    if R.chapitre == 2 then -- un vrai coucher de soleil, quel que soit le temps qu'il fait
        Monde.transition_weather("clouds", 0, true)
        Monde.set_weather("clouds", true)
    else
        Monde.set_weather("cloudy", true)
    end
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
local VOIX2 = {
    { 40.9, 43.5, "Votre monde est tombé.", "Your world has fallen." },
    { 44.0, 48.3, "Maintenant, nous marchons parmi vous.", "Now, we walk among you." },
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

---------------------------------------------------------------- chapitre 2 : la traque
(function() -- a part : le script a droit a 200 noms par bloc
    -- le jeu s'arrete vers 350 pieces, tous mods confondus : on reste sous 260
    local NB_BETES, NB_ROBOTS = { 8, 10, 12 }, 4
    local troncons: { any } = {} -- le rayon rouge : sept troncons de 10 m, partages
    local betes: { any } = {}
    local robots: { any } = {}
    local proies: { any } = {}
    local proies_t, tir_joueur, blesse_t = 0.0, 0.0, 0.0
    local Z: V3 = { 0, 0, 1 }

    ------------------------------------------------ geometrie
    local function pose(o: any, p: V3, X: V3, Y: V3, W: V3) -- axes droite, avant, haut
        placer(o, p, math.asin(math.clamp(Y[3], -1, 1)), math.atan2(-X[3], W[3]), math.atan2(-Y[1], Y[2]))
    end
    local function vec(a: V3, b: V3): V3
        return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] }
    end
    local function sca(a: V3, b: V3): number
        return a[1] * b[1] + a[2] * b[2] + a[3] * b[3]
    end
    local function loc(p: V3, X: V3, Y: V3, W: V3, x: number, y: number, z: number): V3
        return { p[1] + X[1] * x + Y[1] * y + W[1] * z, p[2] + X[2] * x + Y[2] * y + W[2] * z, p[3] + X[3] * x + Y[3] * y + W[3] * z }
    end
    local function comb(a: V3, i: number, b: V3, j: number): V3
        return { a[1] * i + b[1] * j, a[2] * i + b[2] * j, a[3] * i + b[3] * j }
    end
    local function tangage(Y: V3, W: V3, a: number): (V3, V3) -- tourne autour de la droite
        return comb(Y, cos(a), W, sin(a)), comb(Y, -sin(a), W, cos(a))
    end
    local function lacet(X: V3, Y: V3, a: number): (V3, V3)
        return comb(X, cos(a), Y, sin(a)), comb(X, -sin(a), Y, cos(a))
    end
    local function os_(o: any, p: V3, d: V3, av: V3) -- un os : part de p le long de d, face vers av
        local W = { -d[1], -d[2], -d[3] }
        local Y = add(av, W, -sca(av, W))
        Y = unit(Y)
        pose(o, p, vec(Y, W), Y, W)
    end
    local function membre(o1: any, o2: any, h: V3, c: V3, l1: number, l2: number, pli: V3, av: V3): V3
        -- deux os articules de h vers c ; rend le bout vraiment atteint
        local d = add(c, h, -1)
        local D0 = max(long(d), 0.01)
        d = { d[1] / D0, d[2] / D0, d[3] / D0 }
        local D1 = math.clamp(D0, abs(l1 - l2) + 0.05, l1 + l2 - 0.02)
        local a = math.acos(math.clamp((l1 * l1 + D1 * D1 - l2 * l2) / (2 * l1 * D1), -1, 1))
        local n = unit(add(pli, d, -sca(pli, d)))
        local k = add(add(h, d, l1 * cos(a)), n, l1 * sin(a))
        local bout = add(h, d, D1)
        os_(o1, h, unit(add(k, h, -1)), av)
        os_(o2, k, unit(add(bout, k, -1)), av)
        return bout
    end
    local function cap_vers(a: V3, b: V3): number
        return math.atan2(-(b[1] - a[1]), b[2] - a[2])
    end
    local function ecart(a: number, b: number): number
        return (b - a + pi) % (2 * pi) - pi
    end
    local function plat(a: V3, b: V3): number
        return sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2)
    end
    local mourants: { any } = {}
    local tenaces: { [any]: boolean } = {} -- passants que rien n'atteint : on les laisse tranquilles
    local function tuer(h: any)
        if not alive(h) or h == joueur() or tenaces[h] or Ch2.prise[h] ~= nil then
            return
        end
        local ok, mort = call("PED::IS_PED_DEAD_OR_DYING", "h,b->b", h, true)
        if not ok or mort == true then
            return
        end
        if Ch2.est_acteur(h) then -- nos figurants : la mort directe est sure
            call("ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", h, 0, h, false, false)
            Ch2.morts = (Ch2.morts or 0) + 1
            return
        end
        for _, m in mourants do
            if m.h == h then
                return
            end
        end
        -- passants de la rue : regler leur vie ferme parfois le jeu ; un souffle invisible et muet les tue sans risque
        call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", h, false)
        table.insert(mourants, { h = h, n = 0, w = 0.0 })
    end
    local function faire_mourir(dt: number)
        for i = #mourants, 1, -1 do
            local m = mourants[i]
            m.w -= dt
            if m.w <= 0 then
                m.w = 0.15
                local p = if alive(m.h) and Ch2.prise[m.h] == nil then pos(m.h) else nil
                local ok, mort = call("PED::IS_PED_DEAD_OR_DYING", "h,b->b", m.h, true)
                if p == nil or not ok or mort == true or m.n >= 8 then
                    if p ~= nil and ok and mort == true then
                        Ch2.morts = (Ch2.morts or 0) + 1
                    elseif p ~= nil then
                        tenaces[m.h] = true
                    end
                    table.remove(mourants, i)
                else
                    m.n += 1
                    local j = pos(joueur())
                    local pres = j ~= nil and plat(p, j) < 7
                    call("FIRE::ADD_EXPLOSION", "v3,i32,f32,b,b,f32->", p[1], p[2], p[3], 0, if pres then 0.3 else 0.7, false, true, 0.0)
                end
            end
        end
    end
    local function blesser(n: number) -- le joueur
        if etat == "guerre" and blesse_t <= 0 then
            blesse_t = 0.8
            local moi = joueur()
            local ok, v = call("ENTITY::GET_ENTITY_HEALTH", "h->i32", moi)
            if ok and type(v) == "number" and v > 0 then
                call("ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", moi, max(0, v - n), moi, false, false)
            end
            secouer(0.25)
        end
    end
    local function chercher_proies(dt: number)
        proies_t -= dt
        if proies_t <= 0 then
            proies_t = 0.7
            proies = pietons(120)
            Ch2.gens_du_film(proies)
            for i = #proies, 1, -1 do
                if tenaces[proies[i].h] or Ch2.prise[proies[i].h] ~= nil then
                    table.remove(proies, i)
                end
            end
        end
        faire_mourir(dt)
    end

    -- bouche (x, y, z) et sens du regard, pour chaque pose
    local GUEULE: { [string]: { any } } = {
        g = { { -0, 0.624, 1.087, 0, 0.865, -0.503 }, { -0, 0.632, 1.069, 0, 0.871, -0.491 }, { -0, 0.642, 1.085, 0, 0.881, -0.472 }, { -0, 0.652, 1.132, 0, 0.894, -0.449 }, { -0, 0.66, 1.184, 0, 0.905, -0.424 }, { -0, 0.666, 1.215, 0, 0.915, -0.403 }, { -0, 0.669, 1.209, 0, 0.922, -0.387 }, { 0, 0.668, 1.171, 0, 0.925, -0.38 }, { 0, 0.663, 1.121, 0, 0.924, -0.383 }, { 0, 0.655, 1.088, 0, 0.918, -0.396 }, { 0, 0.645, 1.087, 0, 0.91, -0.415 }, { 0, 0.635, 1.116, 0, 0.898, -0.439 }, { 0, 0.626, 1.153, 0, 0.886, -0.463 }, { 0, 0.62, 1.173, 0, 0.875, -0.484 }, { 0, 0.617, 1.163, 0, 0.867, -0.499 }, { -0, 0.619, 1.127, 0, 0.863, -0.505 } },
        r = { { -0.009, 0.79, 0.924, -0.075, 0.981, -0.178 }, { 0.01, 0.787, 0.93, -0.09, 0.984, -0.154 }, { 0.028, 0.785, 0.929, -0.099, 0.986, -0.136 }, { 0.044, 0.785, 0.923, -0.104, 0.986, -0.13 }, { 0.057, 0.787, 0.913, -0.101, 0.985, -0.136 }, { 0.067, 0.791, 0.901, -0.091, 0.984, -0.154 }, { 0.071, 0.796, 0.892, -0.074, 0.981, -0.179 }, { 0.071, 0.801, 0.889, -0.051, 0.978, -0.203 }, { 0.066, 0.805, 0.892, -0.023, 0.975, -0.221 }, { 0.056, 0.808, 0.902, 0.005, 0.974, -0.227 }, { 0.042, 0.809, 0.917, 0.032, 0.975, -0.22 }, { 0.025, 0.809, 0.933, 0.055, 0.978, -0.203 }, { 0.007, 0.807, 0.947, 0.075, 0.981, -0.178 }, { -0.011, 0.804, 0.954, 0.09, 0.984, -0.154 }, { -0.028, 0.801, 0.954, 0.099, 0.986, -0.136 }, { -0.044, 0.799, 0.945, 0.104, 0.986, -0.13 }, { -0.057, 0.799, 0.931, 0.101, 0.985, -0.136 }, { -0.066, 0.8, 0.915, 0.091, 0.984, -0.154 }, { -0.071, 0.801, 0.9, 0.074, 0.981, -0.179 }, { -0.071, 0.801, 0.89, 0.051, 0.978, -0.203 }, { -0.067, 0.801, 0.887, 0.023, 0.975, -0.221 }, { -0.057, 0.799, 0.892, -0.005, 0.974, -0.227 }, { -0.044, 0.797, 0.902, -0.032, 0.975, -0.22 }, { -0.027, 0.794, 0.914, -0.055, 0.978, -0.203 } },
        h = { { -0.024, 0.622, 1.166, -0.072, 0.978, -0.196 }, { -0.023, 0.616, 1.162, -0.105, 0.975, -0.193 }, { -0.02, 0.606, 1.156, -0.126, 0.974, -0.188 }, { -0.016, 0.597, 1.153, -0.141, 0.974, -0.179 }, { -0.01, 0.591, 1.15, -0.141, 0.975, -0.173 }, { -0.003, 0.592, 1.15, -0.133, 0.976, -0.172 }, { 0.001, 0.607, 1.144, -0.117, 0.983, -0.141 }, { 0.015, 0.635, 1.104, -0.036, 0.997, -0.07 }, { 0.017, 0.66, 1.064, -0.008, 1, 0.02 }, { 0.012, 0.676, 1.055, -0.029, 0.998, 0.054 }, { 0.035, 0.674, 1.051, 0.033, 0.999, 0.017 }, { 0.015, 0.678, 1.059, -0.03, 0.998, 0.048 }, { 0.023, 0.674, 1.059, -0.003, 1, 0.029 }, { 0.028, 0.669, 1.06, 0.026, 1, 0.011 }, { 0.005, 0.671, 1.066, -0.031, 0.999, 0.041 }, { 0.019, 0.663, 1.062, 0.032, 0.999, 0.007 }, { 0.006, 0.659, 1.077, 0.028, 1, -0.008 }, { -0.003, 0.651, 1.105, 0.051, 0.997, -0.055 }, { -0, 0.641, 1.13, 0.105, 0.986, -0.126 }, { -0.01, 0.639, 1.148, 0.088, 0.985, -0.147 }, { -0.014, 0.637, 1.152, 0.07, 0.985, -0.155 }, { -0.017, 0.635, 1.158, 0.045, 0.985, -0.168 }, { -0.021, 0.631, 1.165, 0.005, 0.984, -0.178 }, { -0.023, 0.626, 1.168, -0.032, 0.981, -0.192 } },
        a = { { 0, 0.723, 1.098, 0, 0.969, -0.247 }, { 0, 0.705, 0.977, 0, 0.98, -0.201 }, { 0, 0.666, 0.769, 0, 0.992, -0.123 }, { 0, 0.657, 0.742, 0, 0.995, -0.097 }, { 0, 0.688, 1.123, 0, 0.998, -0.064 }, { 0, 0.661, 1.497, 0, 1, -0.008 }, { 0, 0.63, 1.581, 0, 0.999, 0.051 }, { 0, 0.664, 1.656, 0, 0.996, 0.092 }, { 0, 0.715, 1.71, 0, 0.995, 0.101 }, { 0, 0.757, 1.679, 0, 0.994, 0.109 }, { 0, 0.841, 1.448, 0, 0.993, 0.117 }, { 0, 0.864, 1.274, 0, 0.997, 0.076 }, { 0.006, 0.843, 1.005, 0, 0.946, -0.324 }, { 0.002, 0.837, 0.591, 0, 0.752, -0.659 }, { -0.004, 0.823, 0.468, 0, 0.726, -0.688 }, { -0.009, 0.809, 0.437, 0, 0.702, -0.712 }, { -0.012, 0.795, 0.41, 0, 0.666, -0.746 }, { -0.013, 0.782, 0.404, 0, 0.627, -0.779 }, { -0.01, 0.772, 0.393, 0, 0.595, -0.804 }, { -0.006, 0.767, 0.387, 0, 0.582, -0.813 } },
        m = { { 0, 0.725, 0.195, 0, 0.523, -0.852 }, { 0, 0.749, 0.194, 0, 0.523, -0.852 }, { 0, 0.779, 0.197, 0, 0.523, -0.852 }, { 0, 0.781, 0.197, 0, 0.523, -0.852 }, { 0, 0.781, 0.198, 0, 0.523, -0.852 }, { 0.012, 0.781, 0.198, 0.015, 0.523, -0.852 }, { -0.076, 0.771, 0.2, -0.136, 0.505, -0.852 }, { -0.128, 0.756, 0.204, -0.198, 0.484, -0.852 }, { -0.013, 0.784, 0.201, -0, 0.523, -0.852 }, { 0.118, 0.758, 0.205, 0.198, 0.484, -0.852 }, { 0.104, 0.769, 0.206, 0.153, 0.5, -0.852 }, { -0.04, 0.783, 0.205, -0.084, 0.517, -0.852 }, { -0.133, 0.756, 0.21, -0.213, 0.478, -0.852 }, { -0.064, 0.782, 0.212, -0.084, 0.519, -0.851 }, { 0.079, 0.764, 0.299, 0.155, 0.564, -0.811 }, { 0.06, 0.732, 0.459, 0.125, 0.674, -0.728 }, { -0.006, 0.682, 0.622, 0, 0.776, -0.631 }, { -0.031, 0.64, 0.719, -0.049, 0.821, -0.569 }, { -0.019, 0.632, 0.739, -0.016, 0.832, -0.555 }, { -0.013, 0.61, 0.799, 0, 0.851, -0.525 }, { -0.014, 0.6, 0.847, -0.001, 0.863, -0.506 }, { -0.019, 0.623, 0.96, -0.041, 0.962, -0.271 }, { -0.027, 0.647, 1.039, -0.093, 0.996, 0.005 }, { -0.024, 0.698, 1.002, -0.1, 0.995, -0.01 }, { -0.023, 0.718, 0.997, -0.1, 0.995, -0.026 }, { -0.022, 0.741, 0.935, -0.1, 0.993, -0.066 }, { -0.019, 0.774, 0.865, -0.099, 0.988, -0.119 }, { -0.017, 0.824, 0.816, -0.098, 0.98, -0.174 }, { -0.008, 0.856, 0.598, -0.059, 0.886, -0.46 }, { -0.001, 0.805, 0.311, -0.011, 0.635, -0.772 }, { 0, 0.766, 0.209, 0, 0.523, -0.852 }, { 0, 0.744, 0.202, 0, 0.523, -0.852 } },
        d = { { 0, 0.622, 1.122, 0, 0.9, -0.435 }, { 0.063, 0.671, 1.084, -0.045, 0.992, -0.121 }, { 0.204, 0.706, 0.9, -0.103, 0.994, 0.032 }, { 0.342, 0.727, 0.654, -0.196, 0.978, 0.071 }, { 0.441, 0.739, 0.464, -0.248, 0.957, 0.151 }, { 0.481, 0.746, 0.397, -0.23, 0.951, 0.208 }, { 0.458, 0.741, 0.433, -0.249, 0.953, 0.171 }, { 0.454, 0.74, 0.439, -0.252, 0.954, 0.165 }, { 0.471, 0.744, 0.413, -0.239, 0.952, 0.192 }, { 0.481, 0.746, 0.397, -0.23, 0.951, 0.208 } },
    }
    ------------------------------------------------ les poses : un corps entier par image, partagees par toute la meute
    local SEQ = { g = 16, r = 24, h = 24, a = 20, m = 32, d = 10 }
    local poses: { [string]: { any } } = {}
    local corps: { any } = {} -- depouilles
    local image = 0
    local function creer_seq(q: string)
        poses[q] = {}
        for k = 0, SEQ[q] - 1 do
            poses[q][k] = objet(string.format("b%s%02d", q, k))
        end
    end
    local function voir(o: any, oui: boolean)
        if o.vu ~= oui then
            o.vu = oui
            call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", o.h, oui)
        end
    end
    -- une piece ne sert qu'a une bete par image : la voisine prend la pose d'a cote
    local function montrer(q: string, k: number, p: V3, cap: number, pente: number): number
        local l, n = poses[q], SEQ[q]
        if l == nil then
            return k
        end
        for j = 0, n - 1 do
            local e = if j % 2 == 0 then j // 2 else -((j + 1) // 2)
            local i = if q == "a" or q == "d" then math.clamp(k + e, 0, n - 1) else (k + e) % n
            local o = l[i]
            if o.h ~= nil and o.img ~= image then
                o.img = image
                placer(o, p, pente, 0, cap)
                voir(o, true)
                return i
            end
        end
        return k
    end
    local function balayer()
        for _, l in poses do
            for _, o in l do
                if o.h ~= nil and o.img ~= image then
                    voir(o, false)
                end
            end
        end
    end

    ------------------------------------------------ foudre : c'est elle qui depose les betes
    local foudre_t = 0.0
    local eclairs: { any } = {}
    local function foudre(p: V3, forcer: boolean?)
        if foudre_t > 0 and not forcer then
            return
        end
        foudre_t = 0.35
        call("MISC::_FORCE_LIGHTNING_STRIKE_AT_COORDS", "v3->", p[1], p[2], p[3])
        table.insert(eclairs, { p = p, t = 0.0 })
        bruit("explo", p, 0.7, 40, 420)
        local d = plat(p, cam_pos)
        if d < 60 then
            secouer(0.5 * (1 - d / 60))
        end
    end
    local function vivre_eclairs(dt: number)
        foudre_t -= dt
        for i = #eclairs, 1, -1 do
            local e = eclairs[i]
            e.t += dt
            if e.t > 0.55 then
                table.remove(eclairs, i)
            else
                local f = (1 - e.t / 0.55) ^ 2 * (if math.random() < 0.3 then 0.35 else 1)
                lampe(add(e.p, Z, 2.2), 190, 215, 255, 26, 26000 * f)
                lampe(add(e.p, Z, 9), 190, 215, 255, 30, 22000 * f)
            end
        end
    end

    ------------------------------------------------ sang et membres
    local gore: { [string]: { any } } = {}
    local gore_n = 0
    local function creer_gore()
        gore = {}
        for nom, n in { gbras = 3, gjambe = 2, gtripes = 2, gmoignon = 5 } do
            gore[nom] = {}
            for _ = 1, n do
                table.insert(gore[nom], objet(nom))
            end
        end
        gore.jets = {}
        for i = 1, 2 do
            local j: any = { l = {} }
            for k = 0, 7 do
                j.l[k] = objet("gs" .. k)
            end
            gore.jets[i] = j
        end
    end
    local function prendre(nom: string): any -- la piece libre, sinon la plus ancienne
        local o = nil
        for _, q in gore[nom] or {} do
            if o == nil or (q.tour or 0) < (o.tour or 0) then
                o = q
            end
        end
        if o ~= nil then
            gore_n += 1
            o.tour, o.maitre, o.vol = gore_n, nil, nil
        end
        return o
    end
    local function flaque(p: V3, z: number, taille: number)
        call("GRAPHICS::_ADD_BLOOD_POOL_AT_COORDS_WITH_PARAMS", "v3,f32,f32,f32,b,f32,b->", p[1], p[2], z, taille * 0.7, taille, 1.0, true, 1.0, true)
    end
    local function jet(v: any, quoi: string) -- le sang gicle de la plaie
        local j = gore.jets[1]
        if gore.jets[2].t ~= nil and (j.t == nil or gore.jets[2].t > j.t) then
            j = gore.jets[1]
        elseif gore.jets[2].t == nil then
            j = gore.jets[2]
        end
        j.t, j.v, j.quoi = 0.0, v, quoi
    end
    local PLAIE = { bd = { "SKEL_R_UPPERARM", 0.03 }, bg = { "SKEL_L_UPPERARM", 0.03 }, gg = { "SKEL_L_THIGH", 0.24 }, gd = { "SKEL_R_THIGH", 0.24 } }
    local function os_point(h: any, nom: string, x: number): V3?
        if not alive(h) then
            return nil
        end
        local a_, dessin = call("ENTITY::DOES_ENTITY_HAVE_DRAWABLE", "h->b", h)
        if a_ and dessin == false then
            return nil
        end
        local ok, a, b, c = call("PED::GET_PED_BONE_COORDS", "h,i32,v3->v3", h, signe(vise.joaat(nom)), x, 0.0, 0.0)
        return if ok and type(a) == "number" then { a, b, c } else nil
    end
    local function plaie(v: any, quoi: string): (V3?, V3?) -- ou, et vers ou
        local q = PLAIE[quoi]
        local a, b = os_point(v.h, q[1], q[2]), os_point(v.h, q[1], q[2] + 0.5)
        if a == nil or b == nil then
            return nil, nil
        end
        return a, unit(add(b, a, -1))
    end
    local function vivre_gore(dt: number)
        for _, j in gore.jets or {} do
            if j.t ~= nil then
                j.t += dt
                local k = math.floor(j.t * 14)
                local p, d = nil, nil
                if j.t < 3.2 and alive(j.v.h) then
                    p, d = plaie(j.v, j.quoi)
                end
                -- le coeur bat : une giclee, un temps mort
                k = if p ~= nil and k % 10 < 8 then k % 10 else -1
                for i, o in j.l do
                    if o.h ~= nil then
                        if i == k then
                            viser(o, p :: V3, d :: V3)
                        end
                        voir(o, i == k)
                    end
                end
                if j.t >= 3.2 then
                    j.t = nil
                end
            end
        end
        for _, nom in { "gbras", "gjambe", "gtripes" } do -- membres lances : ils retombent
            for _, o in gore[nom] or {} do
                local f = o.vol
                if f ~= nil then
                    f.v[3] -= 9.8 * dt
                    f.p = add(f.p, f.v, dt)
                    f.a += f.w * dt
                    if f.p[3] <= f.z + 0.09 then
                        f.p[3] = f.z + 0.09
                        placer(o, f.p, 0, f.a, f.c)
                        flaque(f.p, f.z, 0.7)
                        o.vol = nil
                    else
                        placer(o, f.p, f.a, 0, f.c)
                    end
                end
            end
        end
    end
    local function lancer_membre(o: any, p: V3, v: V3, z: number)
        o.maitre = nil
        o.vol = { p = p, v = v, z = z, a = hasard(0, 3), w = hasard(-7, 7), c = hasard(0, 6) }
    end

    ------------------------------------------------ la victime, tenue os par os
    -- angles de repos releves en jeu : { x, y, z } en degres
    local OS = {
        d1 = { 110, 0, 0, -10 }, d2 = { 111, 0, 0, -5 }, d3 = { 112, 0, -1, 0 }, d4 = { 113, 0, 0, 5 },
        c0 = { 215, 11, -6, 39 }, c1 = { 216, 0, 0, -9 }, c2 = { 217, 0, 0, -9 }, te = { 218, 0, 0, -15 },
        kg = { 116, 128, -79, -118 }, kd = { 324, -124, 79, -113 },
        bg = { 117, 22, -69, 15 }, ag = { 118, 0, 0, 27 }, mg = { 119, 0, 5, -8 },
        bd = { 325, -27, 71, 11 }, ad = { 326, 0, 0, 27 }, md = { 327, 0, -5, -8 },
        hg = { 2, -19, 5, -1 }, gg = { 3, 0, 0, -5 }, pg = { 4, 0, 0, 74 },
        hd = { 39, 23, -5, -1 }, gd = { 40, 0, 0, -5 }, pd = { 41, 0, 0, 74 },
    }
    local COUPE = { bd = { 325, 326, 327 }, bg = { 117, 118, 119 }, gd = { 40, 41 }, gg = { 3, 4 } }
    local function os_rot(h: any, n: string, x: number, y: number, z: number)
        local o = OS[n]
        call("VISE::_PED_BONE_SET_ROTATION", "h,i32,f32,f32,f32,f32->b", h, o[1], o[2] + x, o[3] + y, o[4] + z, 1.0)
    end
    local function couper(v: any, quoi: string) -- ce membre n'est plus la
        for _, i in COUPE[quoi] do
            call("VISE::_PED_BONE_SET_OFFSET", "h,i32,f32,f32,f32,f32->b", v.h, i, 0.0, 0.0, 0.0, 1.0)
        end
        v.coupe = v.coupe or {}
        v.coupe[quoi] = true
    end
    -- q : dos, cou, tourne, et par cote bras avant / leve, coude, hanche, ecart, genou
    local function pantin(v: any, q: any)
        local h = v.h
        for _, n in { "d1", "d2", "d3", "d4" } do
            os_rot(h, n, 0, (q.cote or 0) / 4, q.dos / 4)
        end
        os_rot(h, "c0", 0, 0, q.cou / 3)
        os_rot(h, "c1", 0, 0, q.cou / 3)
        os_rot(h, "c2", (q.tourne or 0) / 2, 0, q.cou / 3)
        os_rot(h, "te", (q.tourne or 0) / 2, (q.penche or 0), 0)
        os_rot(h, "bg", 0, q.lg, q.ag)
        os_rot(h, "bd", 0, -q.ld, q.ad)
        os_rot(h, "ag", 0, 0, q.eg)
        os_rot(h, "ad", 0, 0, q.ed)
        os_rot(h, "hg", 0, q.sg, q.hg)
        os_rot(h, "hd", 0, -q.sd, q.hd)
        local c = v.coupe or {}
        -- jambe arrachee : ce qui reste du pantalon est replie dans le ventre, on ne voit que la chair
        os_rot(h, "gg", 0, 0, if c.gg then -(180 + q.hg) else -q.gg)
        os_rot(h, "gd", 0, 0, if c.gd then -(180 + q.hd) else -q.gd)
        os_rot(h, "pg", 0, 0, if c.gg then -74 else -35)
        os_rot(h, "pd", 0, 0, if c.gd then -74 else -35)
    end
    local function saisir(v: any) -- il ne tient plus debout : c'est nous qui le bougeons
        v.tenu = true
        call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", v.h, false, false)
        call("PED::SET_PED_CAN_RAGDOLL", "h,b->", v.h, false)
        call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", v.h, true)
        call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", v.h, false, false, false)
        call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", v.h, true)
    end
    ------------------------------------------------ les victimes
    local victimes: { any } = {}
    local function liberer(v: any) -- le corps s'en va
        for _, nom in { "gmoignon", "gbras", "gjambe" } do
            for _, o in gore[nom] or {} do
                if o.maitre == v then
                    o.maitre = nil
                    if o.h ~= nil then
                        ranger(o)
                    end
                end
            end
        end
        for _, j in gore.jets or {} do
            if j.v == v then
                j.t = 9
            end
        end
        if v.h ~= nil and alive(v.h) then
            call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", v.h, true, true)
            call("PED::DELETE_PED", "buf->", buffer.fromstring(v.h))
        end
        v.h = nil
    end
    local function attraper(b: any, h: any)
        local ok, z = call("ENTITY::GET_ENTITY_HEADING", "h->f32", h)
        local p = pos(h) or b.p
        local v: any = { h = h, b = b, t = 0.0, p = p, off = nil, dec = { 0, 0, -0.25 }, x = 0.0, vx = 0.0, vz = 0.0, cap = if ok and type(z) == "number" then z else b.cap, tient = true, sang = 0.0, cote = if math.random() < 0.5 then 1 else -1 }
        Ch2.prise[h] = v
        saisir(v)
        table.insert(victimes, v)
        b.victime = v
        Ch2.morts = (Ch2.morts or 0) + 1
        while #victimes > 7 do
            local vieux_ = table.remove(victimes, 1)
            liberer(vieux_)
        end
    end
    local function arracher(v: any, quoi: string)
        if v.h == nil or not alive(v.h) then
            return
        end
        local b = v.b
        couper(v, quoi)
        jet(v, quoi)
        local o = prendre("gmoignon")
        if o ~= nil then
            o.maitre, o.quoi = v, quoi
        end
        bruit("croque1", v.p, 1.0, 7, 70)
        bruit("dechire", v.p, 1.0, 7, 70)
        local m = prendre(if quoi == "gg" or quoi == "gd" then "gjambe" else "gbras")
        if m ~= nil and b ~= nil then
            m.maitre, m.gueule = v, b -- il pend dans la gueule
            b.membre, b.membre_t = m, 0.0
        end
        flaque(v.p, b and b.p[3] or v.p[3], 1.3)
        v.tient, v.vz, v.off = false, 0.0, nil -- le corps retombe
    end
    local function vivre_victime(v: any, dt: number)
        if v.h == nil or v.fini or not alive(v.h) then
            return
        end
        v.t += dt
        local b = v.b
        local lie = b ~= nil and b.victime == v
        local bas = if lie then b.p[3] else (v.z or v.p[3] - 0.2)
        v.z = bas
        local g = if lie then b.gueule else v.p
        -- ballant : les membres suivent avec retard
        local mz = if v.tient and lie then g[3] else v.p[3]
        local vit = if dt > 0 then (mz - (v.mz or mz)) / dt else 0
        v.mz = mz
        v.vx += (vit * 55 - v.x * 90 - v.vx * 9) * min(dt, 0.05)
        v.x += v.vx * min(dt, 0.05)
        local haut = math.clamp((v.p[3] - bas - 0.2) / 0.7, 0, 1)
        local w = math.clamp(v.x * 22, -45, 45)
        local vie = math.clamp(1 - (v.t - 3.2) / 2.5, 0, 1) -- il se debat, puis plus rien
        local n1, n2, n3 = sin(v.t * 11.3) * vie, sin(v.t * 7.1 + 1) * vie, sin(v.t * 9.1 + 2) * vie
        local couche = doux(v.t / 0.4)
        pantin(v, {
            dos = -8 - 26 * haut + w * 0.2, cou = (-20 - 30 * haut - w * 0.4) * couche + 8 * n3, tourne = 25 * n2 * (1 - haut) + 14,
            lg = 40 + 30 * n1 * (1 - haut) - w * 0.4, ag = -30 * haut - w * 0.5 + 30 * vie * (1 - haut), eg = 10 + 30 * (1 - haut) * (1 + n2) * vie,
            ld = 40 + 30 * n2, ad = -30 * haut - w * 0.5 + 20 * vie * (1 - haut), ed = 12 + 25 * vie * (1 + n3),
            hg = 30 * (1 - haut) * vie - 12 * haut - w * 0.5 + 16 * n1 * (1 - haut), sg = 12, gg = 12 + 20 * vie + 35 * haut + 22 * n2,
            hd = 12 * (1 - haut) * vie - 12 * haut - w * 0.4 + 14 * n3 * (1 - haut), sd = 14, gd = 14 + 12 * vie + 40 * haut - 20 * n1,
        })
        if v.tient and lie then
            local os = os_point(v.h, "SKEL_SPINE3", 0.05)
            if os ~= nil and v.t > 0.08 then
                for i = 1, 3 do
                    v.dec[i] += ((v.p[i] - os[i]) - v.dec[i]) * min(1, dt * 12)
                end
            end
            if v.off == nil then
                v.off = add(v.p, g, -1)
            end
            for i = 1, 3 do -- la prise se resserre
                v.off[i] += (v.dec[i] - v.off[i]) * min(1, dt * 9)
            end
            v.p = add(g, v.off, 1)
        else
            v.vz -= 9.8 * dt
            v.p = add(v.p, Z, v.vz * dt)
        end
        if v.p[3] < bas + 0.13 then
            v.p[3], v.vz = bas + 0.13, 0
        end
        if lie then
            local but = b.cap + v.cote * pi / 2 + 0.12 * sin(v.t * 13) * vie
            v.cap += ecart(v.cap, but) * min(1, dt * 7)
        end
        placer({ h = v.h } :: any, v.p, 1.45 * couche, 0, v.cap)
        v.sang -= dt
        if v.sang <= 0 and v.p[3] < bas + 0.35 and v.t > 0.4 and v.t < 9 then
            v.sang = hasard(1.1, 1.8)
            flaque(add(g, { hasard(-0.3, 0.3), hasard(-0.3, 0.3), 0 }, 1), bas, hasard(0.8, 1.5))
        end
        for _, o in gore.gmoignon do
            if o.maitre == v and o.h ~= nil then
                local p, d = plaie(v, o.quoi)
                if p ~= nil and d ~= nil then
                    viser(o, p, d)
                end
            end
        end
        if not lie and v.vz == 0 then -- plus personne ne le touche : il ne bouge plus jamais
            v.repos = (v.repos or 0) + dt
            if v.repos > 2.5 then
                v.fini = true
            end
        end
    end

    ------------------------------------------------ la bete
    local function nouvelle_bete(i: number): any
        return { n = i, p = { 0, 0, -500 }, cap = 0.0, v = 0.0, ph = math.random(), pente = 0.0, etat = "attente", t = 0.0, pv = 100, cri = hasard(1, 5), sonde = 0.0, dev = 0.0, haut = 0.0, zf = 0.0, zb = 0.0 }
    end
    local function cacher_bete(b: any) end
    local function dessiner_bete(b: any, dt: number)
        local q, k = "r", 0
        local e = b.etat
        if e == "mort" then
            q, k = "d", math.floor(b.t / 0.95 * 10)
            k = min(9, k)
        elseif e == "attaque" then
            q, k = "a", min(19, math.floor(b.t * 20))
        elseif e == "mange" then
            q, k = "m", math.floor(b.pm * 32) % 32
        elseif e == "descend" then
            q, k = "a", if b.haut > 0 then 9 else min(19, 13 + math.floor((b.t - 0.45) * 16))
        elseif e == "sortie" then
            q, k = "a", 8
        elseif b.hurle_t ~= nil and poses.h ~= nil then
            local h, d = b.hurle_t, b.hurle_d or 2.1
            local u = 0.84
            if h < 0.38 then
                u = 0.06 + 0.32 * h / 0.38
            elseif h < d - 0.5 then -- gueule grande ouverte tant que le cri dure
                local x = ((h - 0.38) / 0.62) % 2
                u = 0.38 + 0.22 * (if x < 1 then x else 2 - x)
            else
                u = 0.62 + 0.22 * min(1, (h - d + 0.5) / 0.5)
            end
            q, k = "h", math.floor(u * 24) % 24
        elseif b.v < 0.3 and poses.h ~= nil and etat == "film" then -- a l'arret : pattes au sol, elle respire
            q, k = "h", math.floor(4.5 * sin(b.ph * 2 * pi + b.n)) % 24
        elseif b.v > 3 then
            q, k = "g", math.floor(b.ph * 16) % 16
        else
            q, k = "r", math.floor(b.ph * 24) % 24
        end
        local p: V3 = { b.p[1], b.p[2], b.p[3] + b.haut }
        k = montrer(q, k, p, b.cap, b.pente)
        local m = GUEULE[q][k + 1]
        local s, c = sin(b.cap), cos(b.cap)
        local X: V3, Y: V3, W: V3 = { c, s, 0 }, { -s, c, 0 }, Z
        Y, W = tangage(Y, W, b.pente)
        b.gueule, b.face = loc(p, X, Y, W, m[1], m[2], m[3]), loc({ 0, 0, 0 }, X, Y, W, m[4], m[5], m[6])
        local o = b.membre -- un bras, une jambe entre les dents
        if o ~= nil then
            b.membre_t += dt
            if o.gueule ~= b or b.membre_t > 1.35 then
                if o.gueule == b then
                    o.gueule = nil
                    lancer_membre(o, add(b.gueule, b.face, 0.1), { X[1] * 1.8 + Y[1], X[2] * 1.8 + Y[2], 1.2 }, b.p[3])
                end
                b.membre = nil
            elseif o.h ~= nil then
                placer(o, add(b.gueule, b.face, 0.12), 0.25 * sin(t * 19), -0.5, b.cap + pi / 2 + 0.3 * sin(t * 13))
            end
        end
    end
    -- la voix d'une bete sort de sa gueule et la suit
    local VOIX = { hurle1 = 3.4, hurle2 = 2.6, hurle3 = 2.1, bondit = 1.0, grogne1 = 0.9, grogne2 = 0.8, grogne3 = 1.1, rale1 = 1.9, rale2 = 1.6, agonie = 1.3 }
    local function cri_de(b: any, nom: string, fort: number)
        local p = b.gueule or add(b.p, Z, 1)
        if #voix_jeu >= 26 or long(add(p, cam_pos, -1)) > 130 then
            return
        end
        if b.son ~= nil then
            vise.audio.stop(b.son) -- une seule voix par gorge
        end
        b.son = vise.audio.play_at(SON .. nom .. ".wav", p[1], p[2], p[3], { volume = fort, near = 12, far = 130 })
        if b.son ~= nil then
            table.insert(voix_jeu, b.son)
        end
        b.cri = VOIX[nom] + hasard(0.05, 0.4)
    end
    local function hurler(b: any, nom: string, fort: number) -- la machoire et le cri partent ensemble et finissent ensemble
        b.hurle_t, b.hurle_d = 0, VOIX[nom]
        cri_de(b, nom, fort)
    end
    local function crier(b: any, fort: number, long_: boolean)
        cri_de(b, if long_ then "hurle" .. math.random(2, 3) else "bondit", fort)
    end
    local function au_sol(b: any, dt: number)
        b.sz = (b.sz or 0) + 1 -- une sonde devant, une derriere, a tour de role
        local s, c = sin(b.cap), cos(b.cap)
        local k = if b.sz % 2 == 0 then 0.6 else -0.7
        local z = sol(b.p[1] - s * k, b.p[2] + c * k, b.p[3] + 1.3)
        if z ~= nil and abs(z - b.p[3]) < 2.4 then
            if k > 0 then
                b.zf = z
            else
                b.zb = z
            end
        end
        local but = (b.zf + b.zb) / 2
        b.p[3] += (but - b.p[3]) * min(1, dt * 14)
        b.pente += (math.clamp(math.atan2(b.zf - b.zb, 1.3), -0.7, 0.7) - b.pente) * min(1, dt * 8)
    end
    local function faire_tomber(b: any, x: number, y: number, z: number, cap_: number)
        b.p, b.cap, b.etat, b.t, b.pv, b.v, b.pente = { x, y, z }, cap_, "descend", 0, 100, 0, 0
        b.zf, b.zb, b.cible, b.dev, b.hurle_t, b.haut = z, z, nil, 0, nil, 24
        b.victime, b.pose = nil, false
    end
    local function endroit(r0: number, r1: number, vers: number?): V3?
        for _ = 1, 8 do
            local a, r = if vers ~= nil then vers + hasard(-0.5, 0.5) else hasard(0, 2 * pi), hasard(r0, r1)
            local x, y = C[1] + sin(a) * r, C[2] + cos(a) * r
            local z = sol(x, y, C[3] + 4)
            if z ~= nil and abs(z - C[3] + 1) < 5 and libre({ x, y, z + 1 }, { x, y, z + 40 }) then
                local h, l, ok = if r0 > 30 then 7 else 1, if r0 > 30 then 9 else 3.2, true
                for i = 0, 5 do -- de la place tout autour
                    local w = i / 6 * 2 * pi
                    ok = ok and not mur({ x, y, z + h }, { x + sin(w) * l, y + cos(w) * l, z + h })
                end
                if ok then
                    return { x, y, z }
                end
            end
        end
        return nil
    end
    function Ch2.loin_des_autres(b: any): V3? -- jamais deux au meme endroit, jamais sur le joueur
        local best, note = nil, -1
        for _ = 1, 3 do
            local q = endroit(24, 72, if math.random() < 0.45 then -cam_cap else nil) -- souvent dans son champ de vision
            if q ~= nil then
                local n = 60
                for _, a in betes do
                    if a ~= b and a.etat ~= "attente" and a.etat ~= "parti" then
                        n = min(n, plat(a.p, q))
                    end
                end
                if n > note then
                    best, note = q, n
                end
            end
        end
        if best ~= nil then
            b.quartier = math.atan2(best[1] - C[1], best[2] - C[2])
        end
        return best
    end
    local function choisir(b: any)
        b.choix = hasard(1.5, 3)
        local moi = joueur()
        local pj = pos(moi)
        local best, note = nil, 1e9
        for _, q in proies do
            if alive(q.h) and Ch2.prise[q.h] == nil then
                local n = plat(q.p, b.p) * hasard(0.8, 1.3)
                for _, a in betes do
                    if a ~= b and a.cible == q.h then
                        n += 40
                    elseif a ~= b and (a.etat == "chasse" or a.etat == "mange" or a.etat == "attaque") and plat(a.p, q.p) < 14 then
                        n += 18 -- deja quelqu'un la-bas
                    end
                end
                if pj ~= nil and plat(q.p, pj) < 10 then
                    n += 45 -- pas dans les jambes du joueur
                end
                if n < note and n < 95 then
                    best, note = q.h, n
                end
            end
        end
        if pj ~= nil and etat == "guerre" and (b.repos or 0) <= 0 and (t > (Ch2.assaut or 0) or t < (b.fache or 0)) then
            local n, sur_lui = plat(pj, b.p) * 1.4 + 6, 0
            for _, a in betes do -- une seule a la fois sur le joueur, deux s'il leur tire dessus
                if a ~= b and a.cible == moi then
                    sur_lui += 1
                end
            end
            if (n < note or t < (b.fache or 0)) and sur_lui < (if t < (b.fache or 0) then 2 else 1) then
                best = moi
            end
        end
        b.cible = best
    end
    local function avancer(b: any, dt: number, loin: number) -- jamais a travers un mur
        local s, c = sin(b.cap), cos(b.cap)
        b.flanc = if b.flanc == 1 then 2 else 1 -- une epaule, puis l'autre
        b.bute = b.bute or { false, false }
        local k = if b.flanc == 1 then 0.55 else -0.55
        local o: V3 = { b.p[1] + c * k, b.p[2] + s * k, b.p[3] + 0.95 }
        local l = loin + b.v * dt * 3
        b.bute[b.flanc] = mur(o, { o[1] - s * l, o[2] + c * l, o[3] + sin(b.pente or 0) * l })
        local d, g = b.bute[1], b.bute[2]
        if d or g then
            b.v = 0
            b.coince = (b.coince or 0) + dt
            if b.etat == "chasse" then
                b.cap += (if d and g then (if b.n % 2 == 0 then 1 else -1) elseif d then 1 else -1) * dt * 3.5
            end
            return
        end
        b.coince = max(0, (b.coince or 0) - dt * 0.5)
        local pas = b.v * dt
        if pas > 0.005 and mur(add(b.p, Z, 1), { b.p[1] - s * (pas + 0.35), b.p[2] + c * (pas + 0.35), b.p[3] + 1 }) then
            b.v = 0
            b.coince += dt * 2
            return
        end
        b.p[1] -= s * pas
        b.p[2] += c * pas
    end
    local function chasser(b: any, dt: number)
        if (b.coince or 0) > 1.6 then -- impasse : elle laisse tomber et repart ailleurs
            b.coince, b.perdu, b.rode, b.but = 0, 3.5, 0, nil
        end
        b.perdu = max(0, (b.perdu or 0) - dt)
        b.choix = (b.choix or 0) - dt
        b.repos = max(0, (b.repos or 0) - dt)
        if b.perdu > 0 then
            b.cible = nil
        elseif b.choix <= 0 or b.cible == nil or not alive(b.cible) or Ch2.prise[b.cible] ~= nil then
            choisir(b)
        end
        local but = if b.cible ~= nil then pos(b.cible) else nil
        local d = 99
        if but ~= nil then
            d = plat(but, b.p)
            local ok, mort = call("PED::IS_PED_DEAD_OR_DYING", "h,b->b", b.cible, true)
            if ok and mort == true and d > 2 then
                b.cible, but = nil, nil
            end
        end
        if but == nil then -- rien a chasser : elle rode dans son quartier
            b.rode = (b.rode or 0) - dt
            if b.rode <= 0 or b.but == nil then
                b.rode = hasard(5, 9)
                local a = (b.quartier or b.n * 2.4) + hasard(-0.6, 0.6) -- chacune son quartier
                local r = hasard(28, 80)
                b.but = { C[1] + sin(a) * r, C[2] + cos(a) * r, C[3] }
            end
            but = b.but :: V3
            d = plat(but, b.p)
        end
        local loin_ = false
        if etat == "guerre" and b.cible ~= joueur() then -- celle qui n'en a pas apres le joueur passe au large
            local pj = pos(joueur())
            local dj = if pj ~= nil then plat(pj, b.p) else 99
            if pj ~= nil and dj < 11 and dj > 0.1 then
                but = add(b.p, { (b.p[1] - pj[1]) / dj, (b.p[2] - pj[2]) / dj, 0 }, 9)
                d, loin_ = 9, true
                if b.cible ~= nil and plat(pos(b.cible) or b.p, pj) < 9 then
                    b.cible = nil
                end
            end
        end
        local but3 = but :: V3
        b.sonde -= dt
        if b.sonde <= 0 then -- contourne murs et voitures
            b.sonde = 0.16
            b.dev = 0
            local a0 = cap_vers(b.p, but3)
            local o = add(b.p, Z, 0.75)
            local l = math.clamp(d - 1.4, 0, 4.5)
            if l > 0.6 then
                for _, e in { 0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4, 3.1 } do
                    local e2 = if b.n % 2 == 0 then e else -e
                    local a = a0 + e2
                    local w: V3 = { cos(a) * 0.6, sin(a) * 0.6, 0 }
                    local v: V3 = { o[1] - sin(a) * l, o[2] + cos(a) * l, o[3] + 0.1 }
                    if not mur(add(o, w, 1), add(v, w, 1)) and not mur(add(o, w, -1), add(v, w, -1)) then
                        b.dev = e2
                        break
                    end
                end
            end
        end
        local e = ecart(b.cap, cap_vers(b.p, but3) + b.dev)
        b.cap += math.clamp(e, -1, 1) * min(1, dt * 6)
        local vmax = if loin_ then 6 elseif b.cible == nil then (if d > 16 then 5.5 else 1.4) else (if d > 12 then 10.5 else 8.5) + (b.n % 3) * 0.5
        if abs(e) > 1.2 then
            vmax *= 0.45
        end
        if d < 1.9 and b.cible ~= nil then
            vmax = 0
        end
        b.v += (vmax - b.v) * min(1, dt * 3.5)
        for _, a in betes do -- elles ne se rentrent pas dedans
            if a ~= b and a.etat ~= "attente" and a.etat ~= "mort" and a.etat ~= "parti" then
                local q = plat(a.p, b.p)
                if q < 1.9 and q > 0.01 then
                    local u: V3 = { (b.p[1] - a.p[1]) / q, (b.p[2] - a.p[2]) / q, 0 }
                    local o = add(b.p, Z, 0.95)
                    if not mur(o, add(o, u, 1.3)) and not mur(add(b.p, Z, 1), add(add(b.p, Z, 1), u, 0.5)) then
                        b.p = add(b.p, u, dt * 3)
                    end
                end
            end
        end
        avancer(b, dt, 1.9)
        au_sol(b, dt)
        if b.cible ~= nil and not loin_ and d < 4.6 and abs(e) < 0.9 and abs(but3[3] - b.p[3] - 1) < 2 and not mur(add(b.p, Z, 0.95), { but3[1], but3[2], b.p[3] + 1.1 }) then
            b.etat, b.t, b.frappe = "attaque", 0, false
            crier(b, 0.9, false)
        end
        if plat(b.p, C) > 150 then
            b.etat, b.t = "attente", 1
            cacher_bete(b)
        end
    end
    local function lacher(b: any)
        b.victime = nil
        b.etat, b.t, b.choix, b.cible, b.repos = "chasse", 0, 0, nil, 1
    end
    local ARRACHE = { "bd", "gg", "bg" }
    local function vivre_bete(b: any, dt: number)
        b.t += dt
        local pas_ = if b.v > 3 then b.v / 5.6 else max(b.v / 1.1, 0.35)
        b.ph = (b.ph + dt * pas_) % 1
        if b.hurle_t ~= nil then
            b.hurle_t += dt
            if b.hurle_t > (b.hurle_d or 1.8) then
                b.hurle_t = nil
            end
        end
        if b.etat == "attente" then
            if etat == "guerre" and b.t > 0 and foudre_t <= 0 then
                b.quartier = hasard(0, 2 * pi) -- un nouvel endroit a chaque fois
                local q = Ch2.loin_des_autres(b)
                if q ~= nil then
                    faire_tomber(b, q[1], q[2], q[3], hasard(0, 2 * pi))
                else
                    b.t = -1
                end
            end
            return
        elseif b.etat == "descend" then -- l'eclair frappe, elle est dedans
            if not b.eclair then
                b.eclair = true
                foudre(b.p, true)
            end
            b.haut = 24 * max(0, 1 - b.t / 0.45) ^ 1.3
            if b.haut <= 0 and not b.pose then
                b.pose = true
                bruit("pas2", b.p, 0.6, 9, 100)
                cri_de(b, "grogne" .. math.random(1, 3), 1.3)
            end
            if b.t > 1.15 then
                b.pose, b.eclair, b.etat, b.t, b.haut = false, nil, "chasse", 0, 0
            end
        elseif b.etat == "chasse" then
            chasser(b, dt)
        elseif b.etat == "attaque" then -- elle se tasse, bondit, et sa gueule se referme
            local u = b.t
            local but = if b.cible ~= nil and alive(b.cible) then pos(b.cible) else nil
            if but ~= nil and u < 0.57 then
                b.cap += ecart(b.cap, cap_vers(b.p, but)) * min(1, dt * 12)
                local d = plat(but, b.p)
                b.v = if u > 0.14 then math.clamp((d - 0.82) / max(0.05, 0.57 - u), 0, 16) else b.v * max(0, 1 - dt * 3)
            else
                b.v *= max(0, 1 - dt * 12)
            end
            avancer(b, dt, 1.2)
            au_sol(b, dt)
            if u >= 0.55 and not b.frappe then
                b.frappe = true
                if but ~= nil and plat(but, b.gueule) < 1.35 then
                    bruit("croque2", b.gueule, 1.0, 7, 70)
                    if b.cible == joueur() then
                        blesser(16)
                        b.repos = hasard(12, 20)
                        b.perdu = 3
                        b.but, b.rode = nil, 0
                        Ch2.assaut = t + hasard(8, 16) -- il souffle avant la prochaine
                    elseif Ch2.prise[b.cible] == nil then
                        attraper(b, b.cible)
                        dernier = table.clone(b.p)
                    end
                end
            end
            if u >= 1 then
                if b.victime ~= nil then
                    b.etat, b.t, b.pm, b.cible, b.repas = "mange", 0, 0.02, nil, b.repas or math.random(3, 4)
                else
                    b.cible, b.etat, b.choix, b.repas = nil, "chasse", 0, nil
                end
            end
        elseif b.etat == "mange" then
            b.v = 0
            local avant = b.pm
            b.pm += dt / 1.9
            local n, f = math.floor(b.pm), b.pm % 1
            local v = b.victime
            if math.floor(avant) ~= n or avant == 0.02 then -- la gueule se referme sur lui
                bruit("croque" .. math.random(1, 2), b.gueule, 1.0, 6, 70)
                cri_de(b, "grogne" .. math.random(1, 3), 0.8) -- les dents serrees, elle gronde
                if v ~= nil and not v.tient then
                    v.tient, v.off = true, nil
                end
            end
            if v ~= nil and v.tient and f > 0.53 and f < 0.75 and v.dernier ~= n then
                v.dernier = n
                local quoi = ARRACHE[n + 1]
                if quoi ~= nil then
                    arracher(v, quoi)
                end
            end
            au_sol(b, dt)
            if v == nil or v.h == nil or (n >= b.repas and f > 0.3) then
                b.repas = nil
                lacher(b)
            end
        elseif b.etat == "mort" then
            b.v = 0
            if b.t > 1.0 then
                local o = nil
                for _, q in corps do
                    if q.h ~= nil and (o == nil or (q.tour or 0) < (o.tour or 0)) then
                        o = q
                    end
                end
                if o ~= nil then
                    gore_n += 1
                    o.tour = gore_n
                    placer(o, b.p, b.pente, 0, b.cap)
                    voir(o, true)
                end
                flaque(add(b.p, { hasard(-0.5, 0.5), hasard(-0.5, 0.5), 0 }, 1), b.p[3], 1.4)
                b.etat, b.t = "attente", -hasard(2, 7)
                return
            end
        elseif b.etat == "sortie" then
            b.v = 0
            if not b.eclair and b.t > b.n * 0.13 then
                b.eclair = true
                foudre(b.p, true)
            end
            b.haut = max(0, b.t - b.n * 0.13) ^ 2 * 60
            if b.haut > 60 then
                b.etat, b.eclair = "parti", nil
                return
            end
        elseif b.etat == "parti" then
            return
        end
        b.cri -= dt
        if b.cri <= 0 and (b.etat == "chasse" or b.etat == "film") and b.hurle_t == nil then
            if b.v > 3 then -- elle gronde a chaque foulee
                cri_de(b, "grogne" .. math.random(1, 3), if etat == "film" then 0.8 else 0.8)
                if etat ~= "film" then
                    b.cri += hasard(0.8, 3)
                    if math.random() < 0.15 then
                        crier(b, 1.0, true)
                    end
                end
            else
                cri_de(b, "rale" .. math.random(1, 2), 0.9)
                b.cri += hasard(0.6, 2)
            end
        end
        dessiner_bete(b, dt)
        if b.son ~= nil then
            if vise.audio.playing(b.son) then
                vise.audio.move(b.son, b.gueule[1], b.gueule[2], b.gueule[3])
            else
                b.son = nil
            end
        end
        if b.etat ~= "mort" then
            lampe(add(b.gueule, b.face, 0.16), 255, 25, 10, 1.4, if b.etat == "mange" then 2 else 16) -- ses yeux
        end
    end
    local function toucher_bete(b: any, n: number, discret: boolean?)
        b.pv -= n
        if b.pv <= 0 then
            if b.victime ~= nil then
                b.victime.tient = false
                b.victime = nil
            end
            b.membre = nil
            b.etat, b.t, b.haut, b.repas, b.hurle_t, b.eclair = "mort", 0, 0, nil, nil, nil
            cri_de(b, "agonie", 1.4)
        elseif not discret then
            b.v *= 0.5
            b.fache, b.choix, b.repos = t + 9, 0, 0 -- on lui tire dessus : elle vient
            crier(b, 0.8, false)
        end
    end

    ------------------------------------------------ le robot
    local BASSIN = 7.55
    local function nouveau_robot(i: number): any
        local r: any = { n = i, p = { 0, 0, -500 }, cap = 0.0, ph = hasard(0, 1), v = 0.0, etat = "attente", t = 0.0, pv = 110, gueule = 0.0, regard = 0.0, vis = 0.2, arme = 0.0, z = 0.0, ray = nil, ray_t = hasard(4, 8), raf = 0, raf_t = hasard(2, 5), sonde = 0.0, dev = 0.0, pas = { 0, 0 } }
        local o: any = { tete = objet("m_tete"), machoire = objet("m_machoire"), torse = objet("m_torse"), bassin = objet("m_bassin") }
        o.rayon = troncons
        o.j, o.b = {}, {}
        for k = 1, 2 do
            o.j[k] = { objet("m_cuisse"), objet("m_tibia"), objet("m_pied") }
            o.b[k] = { objet(if k == 1 then "m_bras_g" else "m_bras_d"), objet("m_avant"), objet(if k == 1 then "m_main_g" else "m_main_d") }
        end
        r.o = o
        r.pied = { { z = 0.0 }, { z = 0.0 } }
        return r
    end
    local function cacher_robot(r: any)
        for _, o in { r.o.tete, r.o.machoire, r.o.torse, r.o.bassin } do
            ranger(o)
        end
        for _, g in { r.o.j, r.o.b, if r.ray ~= nil then { r.o.rayon } else {} } do
            for _, l in g do
                for _, o in l do
                    ranger(o)
                end
            end
        end
    end
    local function dessiner_robot(r: any, dt: number)
        local s, c = sin(r.cap), cos(r.cap)
        local X: V3, Y: V3 = { c, s, 0 }, { -s, c, 0 }
        local w = 2 * pi * r.ph
        local m = math.clamp(r.v / 2.2, 0, 1) -- marche
        local chute = r.chute or 0
        local P = r.p
        local sol_moy = (r.pied[1].z + r.pied[2].z) / 2
        r.z += (sol_moy - r.z) * min(1, dt * 2.5)
        local B = loc({ P[1], P[2], r.z }, X, Y, Z, 0.45 * m * sin(w), -0.6 * chute, (BASSIN + 0.22 * m * cos(2 * w) + 0.05 * sin(t * 1.3)) * (1 - 0.52 * chute) + (r.haut or 0))
        local Xp, Yp = lacet(X, Y, 0.16 * m * cos(w))
        local Xr, Wr = comb(Xp, cos(0.05 * m * sin(w)), Z, sin(0.05 * m * sin(w))), comb(Xp, -sin(0.05 * m * sin(w)), Z, cos(0.05 * m * sin(w)))
        pose(r.o.bassin, B, Xr, Yp, Wr)
        for i = 1, 2 do
            local sg = if i == 1 then -1 else 1
            local f = (r.ph + 0.5 * (i - 1)) % 1
            local y, h, tp = 0.0, 0.0, 0.0
            local pi_ = r.pied[i]
            if f < 0.62 then
                y = 5 * (0.31 - f) * 2
                tp = max(0, (f - 0.48) / 0.14) * 0.5
                if pi_.leve then -- le pied vient de se poser
                    pi_.leve = false
                    local q = pi_.p or P
                    bruit("pas" .. i, q, 1.0, 26, 260)
                    local dj = plat(q, cam_pos)
                    if dj < 90 then
                        secouer(0.42 * (1 - dj / 90))
                    end
                    table.insert(eclats, { p = add(q, Z, 0.5), t = 0.35 })
                    for _, g in proies do
                        if plat(g.p, q) < 2.3 then
                            tuer(g.h)
                        end
                    end
                    local pj = pos(joueur())
                    if pj ~= nil and plat(pj, q) < 1.9 and abs(pj[3] - q[3]) < 3 then
                        blesser(45)
                    end
                end
            else
                local u = (f - 0.62) / 0.38
                y = -3.1 + 6.2 * doux(u)
                h = 1.5 * sin(pi * u)
                tp = if u < 0.5 then 0.5 * (1 - u * 2) else -0.25 * sin((u - 0.5) * 2 * pi)
                if not pi_.leve and m > 0.3 then
                    pi_.leve = true
                    bruit("servo", add(P, Z, 6), 0.35, 14, 110)
                end
            end
            y, h, tp = y * m, h * m, tp * m
            local a = loc({ P[1], P[2], 0 }, X, Y, Z, sg * (1.0 + 0.35 * chute), y - 0.6 + (if m < 0.1 then sg * 0.5 else 0), 0)
            pi_.n = (pi_.n or i * 3) + 1
            if pi_.n >= 6 then
                pi_.n = 0
                local z = sol(a[1], a[2], P[3] + 5)
                if z ~= nil and abs(z - P[3]) < 5 then
                    pi_.zb = z
                end
            end
            pi_.z += ((pi_.zb or P[3]) - pi_.z) * min(1, dt * 6)
            a[3] = pi_.z + 0.88 + h + tp * 1.3 + (r.haut or 0)
            pi_.p = { a[1], a[2], pi_.z }
            local H = loc(B, Xr, Yp, Wr, sg * 1.0, 0, -0.3)
            local bout = membre(r.o.j[i][1], r.o.j[i][2], H, a, 3.92, 3.92, add(Y, X, sg * 0.15), Y)
            local Yq, Wq = tangage(Y, Z, -tp)
            pose(r.o.j[i][3], bout, X, Yq, Wq)
        end
        -- buste penche, tete qui suit sa proie
        local Xt, Yt = lacet(X, Y, -0.20 * m * cos(w) + r.regard * 0.55)
        local Yb, Wb = tangage(Yt, Z, -0.30 - 0.55 * chute)
        local T0 = loc(B, X, Y, Z, 0, -0.1, 0.5)
        pose(r.o.torse, T0, Xt, Yb, Wb)
        local N = loc(T0, Xt, Yb, Wb, 0, 0.55, 4.95)
        local tic = if sin(t * 0.9 + r.n * 2) > 0.93 then 0.10 * sin(t * 40) else 0 -- secousse mecanique
        local Xh, Yh0 = lacet(X, Y, r.regard + tic)
        local Yh, Wh = tangage(Yh0, Z, -r.vis - 0.7 * chute)
        pose(r.o.tete, N, Xh, Yh, Wh)
        local Ym, Wm = tangage(Yh, Wh, -0.10 - 0.85 * r.gueule)
        pose(r.o.machoire, loc(N, Xh, Yh, Wh, 0, 0.15, 0.62), Xh, Ym, Wm)
        r.bouche, r.face = loc(N, Xh, Yh, Wh, 0, 1.1, 0.42), Yh
        r.coeur = loc(T0, Xt, Yb, Wb, 0, 1.9, 2.8)
        for i = 1, 2 do
            local sg = if i == 1 then -1 else 1
            local e = loc(T0, Xt, Yb, Wb, sg * 1.95, -0.1, 4.0)
            local b = cos(2 * pi * (r.ph + 0.5 * (i - 1))) * m
            local main = loc(e, X, Y, Z, sg * 1.1, 1.2 + 1.7 * b, -6.0 + 0.5 * abs(b))
            local d: V3 = { 0, 0, -1 }
            d = unit(add(d, Y, 0.25))
            if i == 2 and r.arme > 0 and r.vise ~= nil then -- le canon se leve vers la cible
                local v = unit(add(r.vise, e, -1))
                main = mel(main, loc(e, v, X, Z, 5.4, 0.6, -0.9), doux(r.arme))
                d = unit(mel(d, v, doux(r.arme)))
            elseif i == 1 then
                d = unit(add(d, X, 0.15 * sin(t * 1.1)))
            end
            local bout = membre(r.o.b[i][1], r.o.b[i][2], e, main, 3.44, 3.6, add(Y, X, -sg * 0.6 * 0) and add({ -Y[1], -Y[2], -0.25 }, X, sg * 0.7), if abs(d[3]) > 0.8 then Y else Z)
            os_(r.o.b[i][3], bout, d, if abs(d[3]) > 0.8 then Y else Z)
            if i == 2 then
                r.bout = add(bout, d, 3.6)
            end
        end
    end
    local function rayon_robot(r: any, dt: number)
        local g = r.ray
        if g == nil then
            return
        end
        g.t += dt
        r.gueule = if g.t < 0.9 then doux(g.t / 0.9) elseif g.t < 3.9 then 1 else max(0, 1 - (g.t - 3.9) / 0.5)
        local de = r.bouche
        if g.t < 1.1 then
            lampe(add(de, r.face, 0.6), 255, 50 + 90 * g.t, 20 + 70 * g.t, 6 + 9 * g.t, 11000 * g.t * g.t * hasard(0.6, 1.2))
        elseif g.t < 3.9 then
            local u = (g.t - 1.1) / 2.8
            local but = mel(g.a, g.b, u)
            local z = sol(but[1], but[2], r.p[3] + 9)
            if z ~= nil then
                but[3] = z
            end
            g.but = but
            local d = unit(add(but, de, -1))
            local dist = long(add(but, de, -1))
            for k, o in r.o.rayon do
                local a_ = (k - 1) * 9.7
                if a_ < dist then -- le plasma tourbillonne : un angle au hasard a chaque image
                    placer(o, add(de, d, a_), math.asin(math.clamp(d[3], -1, 1)), hasard(0, 6.28), math.atan2(-d[1], d[2]))
                else
                    ranger(o)
                end
            end
            for k = 0, 13 do
                lampe(cote(add(de, d, dist * ((k + 0.4) / 14) ^ 1.4), 0.9), 255, 60, 28, 8, 7000 * hasard(0.6, 1.3))
            end
            lampe(add(but, Z, 1.5), 255, 110, 55, 24, 20000 * hasard(0.6, 1.2))
            lampe(add(de, r.face, 0.8), 255, 150, 110, 12, 9000 * hasard(0.7, 1.2))
            g.boum = (g.boum or 0) - dt
            if g.boum <= 0 then
                g.boum = 0.24
                dernier = but
                g.nb = (g.nb or 0) + 1
                explosion({ but[1] + hasard(-1, 1), but[2] + hasard(-1, 1), but[3] + 0.4 }, 4, 1.0, u < 0.15)
                if g.nb % 2 == 0 then -- la trainee reste en feu
                    explosion({ but[1], but[2], but[3] + 0.3 }, 2, 0.8, false)
                end
                if plat(but, cam_pos) < 70 then
                    secouer(0.25)
                end
                for _, q in proies do
                    if plat(q.p, but) < 3.2 then
                        tuer(q.h)
                    end
                end
            end
        else
            for _, o in r.o.rayon do
                ranger(o)
            end
            if g.t > 4.4 then
                r.ray, r.gueule = nil, 0
            end
        end
    end
    local function tirer_rayon(r: any, a: V3, b: V3)
        r.ray = { t = 0.0, a = a, b = b }
        bruit("rugir", r.bouche or r.p, 1.0, 40, 340)
        bruit("rayon", r.bouche or r.p, 0.7, 40, 340)
    end
    local function route(r: any): V3
        for _ = 1, 10 do -- un point degage vers lequel marcher
            local a, d = hasard(0, 2 * pi), hasard(22, 75)
            local x, y = C[1] + sin(a) * d, C[2] + cos(a) * d
            local z = sol(x, y, C[3] + 25)
            if z ~= nil and abs(z - C[3] + 1) < 4 then
                return { x, y, z }
            end
        end
        return { C[1] + hasard(-40, 40), C[2] + hasard(-40, 40), C[3] }
    end
    local function vivre_robot(r: any, dt: number)
        r.t += dt
        if r.etat == "attente" then
            if etat == "guerre" and r.t > 0 and r.o.tete.h ~= nil and r.o.b[2][3].h ~= nil and r.o.b[1][3].h ~= nil and r.o.j[2][3].h ~= nil then
                local q = endroit(38, 75)
                if q ~= nil then
                    r.p, r.cap, r.etat, r.t, r.pv, r.chute, r.z = q, cap_vers(q, C), "descend", 0, 110, 0, q[3]
                    r.pied[1].z, r.pied[2].z, r.pied[1].zb, r.pied[2].zb = q[3], q[3], q[3], q[3]
                else
                    r.t = -2
                end
            end
            return
        elseif r.etat == "descend" then
            local u = min(1, r.t / 2.2)
            r.haut = 70 * (1 - u) ^ 2
            r.v = 0
            r.ecl = (r.ecl or 0) - dt
            if r.ecl <= 0 and u < 1 then -- la foudre le porte jusqu'au sol
                r.ecl = 0.55
                foudre(add(r.p, { hasard(-3, 3), hasard(-3, 3), 0 }, 1), true)
            end
            if u >= 1 then
                r.haut, r.etat, r.t = 0, "marche", 0
                bruit("pas1", r.p, 1.0, 30, 300)
                explosion(add(r.p, Z, 0.3), 0, 1.2, true)
                bruit("klaxon", add(r.p, Z, 12), 0.9, 60, 500)
                secouer(0.5)
            end
        elseif r.etat == "marche" then
            if r.but == nil or plat(r.but, r.p) < 9 or r.t > 30 then
                r.but, r.t = route(r), 0
            end
            r.sonde -= dt
            if r.sonde <= 0 then
                r.sonde, r.bloque = 0.35, true
                local a0 = cap_vers(r.p, r.but)
                local o = add(r.p, Z, 7)
                for _, e in { 0, 0.45, -0.45, 0.9, -0.9, 1.4, -1.4, 2.0, -2.0, 2.8 } do
                    local a = a0 + e
                    local q = { o[1] - sin(a) * 15, o[2] + cos(a) * 15, o[3] }
                    local au_large = true -- il ne pietine pas le joueur
                    if etat == "guerre" then
                        local vx, vy = C[1] - r.p[1], C[2] - r.p[2]
                        local k = math.clamp(-sin(a) * vx + cos(a) * vy, 0, 26)
                        au_large = k <= 0 or sqrt((vx + sin(a) * k) ^ 2 + (vy - cos(a) * k) ^ 2) > 15
                    end
                    if au_large and libre(o, q) and libre(add(o, { cos(a), sin(a), 0 }, 2.4), add(q, { cos(a), sin(a), 0 }, 2.4)) and libre(add(o, { cos(a), sin(a), 0 }, -2.4), add(q, { cos(a), sin(a), 0 }, -2.4)) then
                        r.dev, r.bloque = e, false
                        break
                    end
                end
                if r.bloque then
                    r.but = nil
                end
            end
            if r.but ~= nil then
                local e = ecart(r.cap, cap_vers(r.p, r.but) + r.dev)
                r.cap += math.clamp(e, -0.5, 0.5) * min(1, dt * 1.1)
                local but = if r.bloque or abs(e) > 1.5 then 0 else 3.2
                r.v += (but - r.v) * min(1, dt * 0.9)
            else
                r.v *= max(0, 1 - dt)
            end
            r.p[1] -= sin(r.cap) * r.v * dt
            r.p[2] += cos(r.cap) * r.v * dt
            r.ph = (r.ph + dt * r.v / 10) % 1
            r.p[3] += ((r.pied[1].z + r.pied[2].z) / 2 - r.p[3]) * min(1, dt * 2)
            -- sa proie : la tete la suit, puis rayon ou rafale
            local vise_: V3? = nil
            local nt = 1e9
            for _, q in proies do
                local d = plat(q.p, r.p)
                local e = abs(ecart(r.cap, cap_vers(r.p, q.p)))
                if d > 9 and d < 75 and e < 1.2 and d + e * 20 < nt then
                    vise_, nt = q.p, d + e * 20
                end
            end
            if vise_ == nil then
                vise_ = add(C, { sin(t * 0.3) * 20, cos(t * 0.3) * 20, 0 }, 1)
            end
            local v = vise_ :: V3
            r.vise = if r.vise == nil then v else mel(r.vise, v, min(1, dt * 3))
            local e = math.clamp(ecart(r.cap, cap_vers(r.p, r.vise)), -1.1, 1.1)
            r.regard += (e - r.regard) * min(1, dt * 2.2)
            r.vis += (math.clamp(math.atan2(12, plat(r.vise, r.p)), 0.05, 0.9) - r.vis) * min(1, dt * 2.2)
            r.ray_t -= dt
            r.raf_t -= dt
            if r.ray_t <= 0 and r.ray == nil and r.raf <= 0 then
                r.ray_t = hasard(8, 13)
                local a = hasard(0, 2 * pi)
                local b = add(v, { sin(a) * 9, cos(a) * 9, 0 }, 1)
                local libre_ = true -- un seul rayon a la fois
                for _, a2 in robots do
                    libre_ = libre_ and a2.ray == nil
                end
                if libre_ and plat(v, C) > 8 and plat(b, C) > 8 then
                    tirer_rayon(r, add(v, { -sin(a) * 4, -cos(a) * 4, 0 }, 1), b)
                end
            end
            if r.raf_t <= 0 and r.ray == nil then
                r.raf_t, r.raf, r.cad = hasard(5, 9), 9, 0.8
            end
            r.arme = math.clamp(r.arme + (if r.raf > 0 then dt * 1.6 else -dt * 0.9), 0, 1)
            if r.raf > 0 then
                r.cad -= dt
                if r.cad <= 0 and r.bout ~= nil then
                    r.cad = 0.13
                    r.raf -= 1
                    local b = add(r.vise, { hasard(-3.5, 3.5), hasard(-3.5, 3.5), -0.8 }, 1)
                    if plat(b, C) > 6 then
                        tirer(r.bout, b, r.raf % 2 == 0)
                    end
                    lampe(r.bout, 255, 90, 40, 14, 9000)
                end
            end
        elseif r.etat == "mort" then
            r.v *= max(0, 1 - dt * 2)
            r.chute = doux(r.t / 2.4)
            r.arme, r.gueule = max(0, r.arme - dt), 0.7
            r.eclat = (r.eclat or 0) - dt
            if r.eclat <= 0 and r.t < 3 then
                r.eclat = 0.35
                explosion(add(r.coeur or r.p, { hasard(-2, 2), hasard(-2, 2), hasard(-4, 2) }, 1), 4, 1.0, true)
            end
            if r.t > 3.1 then
                for k = 0, 3 do
                    explosion(add(r.p, { hasard(-3, 3), hasard(-3, 3), 1 + k * 1.5 }, 1), 0, 1.5, k == 0)
                end
                secouer(0.9)
                r.etat, r.t = "attente", -hasard(14, 24)
                cacher_robot(r)
                return
            end
        elseif r.etat == "sortie" then
            r.v = 0
            r.haut = max(0, r.t - 0.4) ^ 2 * 7
        end
        if r.ray ~= nil and (r.etat == "marche" or r.etat == "film") then
            rayon_robot(r, dt)
        elseif r.ray ~= nil then
            r.ray = nil
            for _, o in r.o.rayon do
                ranger(o)
            end
        end
        dessiner_robot(r, dt)
        lampe(add(r.bouche, r.face, 0.7), 255, 30, 10, 5, 420) -- visiere
        lampe(r.coeur, 255, 45, 15, 6, 700)
        lampe({ r.p[1], r.p[2], r.z + 6 + (r.haut or 0) }, 150, 200, 230, 11, 260)
    end

    function Ch2.toucher_robot(r: any, n: number, ou: V3)
        if r.etat ~= "marche" then
            return
        end
        r.pv -= n
        if r.pv <= 0 then
            r.etat, r.t = "mort", 0
            bruit("rugir", r.p, 1.0, 40, 340)
        end
    end

    ------------------------------------------------ l'armee
    local armee: any = { l = {}, cibles = {}, chars = {}, t = 0.0 }
    local SOLDATS = { "0xE30935864A8FDB5A", "0xE30935864A8FDB5A", "0xF3DE794C9BFD8990" }
    local function habiller(h: any)
        call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, true) -- le jeu les cree caches
        call("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", h, 255, false)
        call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
    end
    local function demander_ped(modele_: any, p: V3): number
        local ok, r = call("VISE::_CREATE_PED_TRACKED", "u64,v3,f32->u32", modele_, p[1], p[2], p[3], 0.0)
        return if ok and type(r) == "number" then r else 0
    end
    local function recevoir(a: any): boolean -- vrai quand il vient d'arriver
        if a.h ~= nil or a.req == nil or a.req <= 0 then
            return false
        end
        local ok, st, h = call("VISE::_CREATE_RESULT", "u32->i32,h", a.req)
        if ok and st == 2 and alive(h) then
            a.h = h
            call("VISE::_CREATE_RELEASE", "u32->", a.req)
            a.req = 0
            return true
        elseif not ok or st == 3 or st == 0 then
            call("VISE::_CREATE_RELEASE", "u32->", a.req)
            a.req = 0
        end
        return false
    end
    function armee.appeler(n: number, ou: (number) -> V3)
        for i = 1, n do
            armee.l[i] = { n = i, req = demander_ped(SOLDATS[(i - 1) % 3 + 1], ou(i)), cad = hasard(0, 1), raf = 0, tache = 0.0, mort = 0.0 }
        end
        for i = 1, 2 do -- cibles invisibles (un civil : ils refusent de viser un des leurs) : les soldats visent vraiment la bete ou le robot
            armee.cibles[i] = { req = demander_ped("0xDC98940D190FA776", ou(i)), p = ou(i) }
        end
    end
    function armee.vehicule(modele_: string, p: V3, cap: number)
        call("STREAMING::REQUEST_MODEL", "u64->", modele_)
        table.insert(armee.chars, { modele = modele_, p = p, cap = cap, req = 0, essai = 0 })
    end
    function armee.arrivees(dt: number)
        for _, a in armee.l do
            if etat == "film" and a.h ~= nil and (a.age or 0) > 1 and alive(a.h) then -- caches, ils se taisent
                call("AUDIO::STOP_CURRENT_PLAYING_SPEECH", "h,i32->", a.h, 0)
                call("AUDIO::STOP_CURRENT_PLAYING_AMBIENT_SPEECH", "h,i32->", a.h, 0)
            end
            if recevoir(a) then
                a.age, a.raf, a.face, a.ok = 0.0, 0, false, false
                habiller(a.h)
                call("WEAPON::_GIVE_WEAPON_COLLECTION_TO_PED", "h,u32,u32->", a.h, 0xADBC0C67, 0x066532DD)
                for _, c in { { 6, true }, { 7, true }, { 8, false }, { 36, true }, { 38, true }, { 42, true }, { 43, true }, { 65, false }, { 107, true } } do
                    call("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", a.h, c[1], c[2])
                end
                call("PED::SET_PED_COMBAT_ABILITY", "h,i32->", a.h, 2)
                call("PED::SET_PED_COMBAT_MOVEMENT", "h,i32->", a.h, if etat == "guerre" then 2 else 0) -- dans le film, ils tiennent la ligne
                call("PED::SET_PED_CAN_RAGDOLL", "h,b->", a.h, etat ~= "film" and etat ~= "charge")
            end
        end
        for _, a in armee.cibles do
            if recevoir(a) then
                Ch2.prise[a.h] = true -- jamais une proie : elles la devoreraient sans la voir
                call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", a.h, true, true)
                call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", a.h, false)
                call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", a.h, true)
                call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", a.h, true)
                call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", a.h, false, false, false)
                call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", a.h, true)
            end
        end
        for _, c in armee.chars do
            if c.h == nil and c.req == 0 and c.essai < 200 then
                c.essai += 1
                local ok, oui = call("STREAMING::HAS_MODEL_LOADED", "u64->b", c.modele)
                if ok and oui == true then
                    local a, r = call("VISE::_CREATE_VEHICLE_TRACKED", "u64,v3,f32->u32", c.modele, c.p[1], c.p[2], c.p[3] + 0.6, c.cap)
                    c.req = if a and type(r) == "number" then r else 0
                    c.essai += 40
                end
            elseif recevoir(c) then
                call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", c.h, true, true)
                call("VEHICLE::SET_VEHICLE_ON_GROUND_PROPERLY", "h,b->b", c.h, true)
                call("PHYSICS::ACTIVATE_PHYSICS", "h->", c.h)
                call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", c.h, etat ~= "guerre")
            end
        end
    end
    function armee.renvoyer()
        for _, l in { armee.l, armee.cibles } do
            for _, a in l do
                if a.req ~= nil and a.req > 0 then
                    call("VISE::_CREATE_RELEASE", "u32->", a.req)
                end
                if a.h ~= nil and alive(a.h) then
                    call("PED::DELETE_PED", "buf->", buffer.fromstring(a.h))
                end
            end
        end
        for _, c in armee.chars do
            if c.h ~= nil and alive(c.h) then
                call("VEHICLE::DELETE_VEHICLE", "buf->", buffer.fromstring(c.h))
            end
        end
        armee.l, armee.cibles, armee.chars = {}, {}, {}
    end
    local function vivant(h: any): boolean
        if h == nil or Ch2.prise[h] ~= nil or not alive(h) then
            return false
        end
        local ok, mort = call("PED::IS_PED_DEAD_OR_DYING", "h,b->b", h, true)
        return ok and mort == false
    end
    function armee.vivre(dt: number)
        armee.arrivees(dt)
        -- ou est la troupe, et sur quoi elle tire
        local cx, cy, n = 0, 0, 0
        for _, a in armee.l do
            a.age = (a.age or 0) + dt
            a.ok = a.age > 2 and vivant(a.h) -- avant, le jeu n'a pas fini son squelette : y toucher plante
            if a.ok then
                a.p = pos(a.h) or a.p
                cx, cy, n = cx + a.p[1], cy + a.p[2], n + 1
            end
        end
        local milieu: V3 = if n > 0 then { cx / n, cy / n, C[3] } else C
        if n > 0 then
            milieu[3] = sol(milieu[1], milieu[2], (armee.l[1].p or C)[3] + 1) or C[3]
        end
        armee.milieu = milieu
        local b1, d1 = nil, 75
        for _, b in betes do
            if b.etat == "chasse" or b.etat == "attaque" or b.etat == "mange" or b.etat == "film" then
                local d = plat(b.p, milieu) * (if b == armee.bete then 0.6 else 1)
                if d < d1 then
                    b1, d1 = b, d
                end
            end
        end
        armee.bete = b1
        local r1, d2 = nil, 130
        for _, r in robots do
            if r.etat == "marche" or r.etat == "film" then
                local d = plat(r.p, milieu)
                if d < d2 then
                    r1, d2 = r, d
                end
            end
        end
        local vises = { { o = b1, h = 0.8 }, { o = r1, h = 8.5 } }
        for i, c in armee.cibles do
            local o = vises[i].o
            if c.h ~= nil and alive(c.h) and o ~= nil then
                call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", c.h, o.p[1], o.p[2], o.p[3] + 1.0, false, false, false, 0.0)
            end
        end
        for _, a in armee.l do
            if not a.ok then
                if (a.h ~= nil and a.age > 2) or (a.h == nil and a.req == 0) then
                    a.mort += dt
                    if a.mort > 9 and etat == "guerre" then -- la releve arrive, hors de vue
                        if a.h ~= nil and Ch2.prise[a.h] == nil and alive(a.h) then
                            call("PED::DELETE_PED", "buf->", buffer.fromstring(a.h))
                        end
                        a.h, a.mort, a.tache = nil, 0, 0
                        local q = endroit(35, 65)
                        a.req = if q ~= nil then demander_ped(SOLDATS[a.n % 3 + 1], add(q, Z, 0.3)) else 0
                    end
                end
                continue
            end
            a.tais = (a.tais or 0) - dt
            if a.tais <= 0 then -- pas de « haut les mains » a un monstre
                a.tais = 0.15
                call("AUDIO::STOP_CURRENT_PLAYING_SPEECH", "h,i32->", a.h, 0)
                call("AUDIO::STOP_CURRENT_PLAYING_AMBIENT_SPEECH", "h,i32->", a.h, 0)
            end
            local i = if r1 ~= nil and (b1 == nil or a.n % 3 == 0) then 2 else 1
            local o = vises[i].o
            local ci = armee.cibles[i]
            a.tache -= dt
            if o == nil or ci == nil or ci.h == nil then
                continue
            end
            if a.tache <= 0 or a.i ~= i then
                a.tache, a.i = hasard(5, 8), i
                call("TASK::TASK_COMBAT_PED", "h,h,u32,i32,i32,i32->", a.h, ci.h, 0, 16, 0, 0)
            end
            a.cad -= dt
            if a.cad <= 0 and (etat ~= "film" or t > 34.4) then
                local but: V3 = { o.p[1] + hasard(-0.3, 0.3), o.p[2] + hasard(-0.3, 0.3), o.p[3] + vises[i].h + hasard(-0.3, 0.3) * (if i == 2 then 8 else 1) }
                if a.raf <= 0 then
                    a.raf, a.cad = math.random(5, 9), hasard(0.4, 1.1)
                    local _, cap = call("ENTITY::GET_ENTITY_HEADING", "h->f32", a.h)
                    a.face = type(cap) == "number" and abs(ecart(cap, cap_vers(a.p, but))) < 0.6 and plat(a.p, but) < 95 and (etat == "film" or libre(add(a.p, Z, 0.6), mel(add(a.p, Z, 0.6), but, 0.85)))
                else
                    a.raf -= 1
                    a.cad = 0.10
                    local m = if a.face then os_point(a.h, "SKEL_R_HAND", 0) else nil
                    if m ~= nil then
                        local d = unit(add(but, m, -1))
                        local canon_ = add(add(m, d, 0.6), Z, 0.08)
                        call("MISC::SHOOT_SINGLE_BULLET_BETWEEN_COORDS", "v3,v3,i32,b,u32,h,b,f32,b->", canon_[1], canon_[2], canon_[3], but[1], but[2], but[3], 1, true, 0x5875B5DC, string.rep("\0", 16), false, 900.0, false)
                        lampe(add(canon_, d, 0.25), 255, 190, 110, 5, 700)
                        if a.raf % 2 == 0 then
                            bruit("fusil", canon_, 0.55, 14, 180)
                        end
                        if i == 1 then
                            toucher_bete(o, if etat == "film" then 0 else 5, true)
                        elseif etat == "guerre" then
                            Ch2.toucher_robot(o, 0.25, but)
                        end
                        if math.random() < 0.3 then
                            table.insert(eclats, { p = add(but, d, -0.3), t = 0.55 })
                        end
                    end
                end
            end
        end
    end
    ------------------------------------------------ le joueur se defend
    local function defense(dt: number)
        blesse_t = max(0, blesse_t - dt)
        tir_joueur -= dt
        local moi = joueur()
        local ok, tire = call("PED::IS_PED_SHOOTING", "h->b", moi)
        if ok and tire == true and tir_joueur <= 0 then
            tir_joueur = 0.07
            local best, d0, robot = nil, 1e9, false
            for _, b in betes do
                if b.etat ~= "attente" and b.etat ~= "mort" and b.etat ~= "parti" then
                    local v = add(add(b.p, Z, 0.85 + b.haut), cam_pos, -1)
                    local k = sca(v, cam_dir)
                    if k > 0 and k < min(d0, 160) and long(add(v, cam_dir, -k)) < 0.85 + k * 0.004 then
                        best, d0, robot = b, k, false
                    end
                end
            end
            for _, r in robots do
                if r.etat == "marche" then
                    for _, h in { 2, 5, 8, 11, 13 } do
                        local v = add(add(r.p, Z, h), cam_pos, -1)
                        local k = sca(v, cam_dir)
                        if k > 0 and k < d0 and long(add(v, cam_dir, -k)) < 1.7 then
                            best, d0, robot = r, k, true
                        end
                    end
                end
            end
            if best ~= nil and libre(add(cam_pos, cam_dir, 2.5), add(cam_pos, cam_dir, max(2.6, d0 - 1.5))) then
                if robot then
                    table.insert(eclats, { p = add(cam_pos, cam_dir, d0 - 1.6), t = 0.42 })
                    Ch2.toucher_robot(best, 1, best.p)
                else
                    toucher_bete(best, 30)
                end
            end
        end
        -- une voiture lancee ecrase une bete
        local ok2, dans = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", moi, false)
        if ok2 and dans == true then
            local _, v = call("ENTITY::GET_ENTITY_SPEED", "h->f32", moi)
            local p = pos(moi)
            if p ~= nil and type(v) == "number" and v > 8 then
                for _, b in betes do
                    if (b.etat == "chasse" or b.etat == "attaque" or b.etat == "mange") and plat(b.p, p) < 2.9 then
                        toucher_bete(b, 200)
                        bruit("pas2", b.p, 0.8, 9, 90)
                    end
                end
            end
        end
    end

    ------------------------------------------------ ce que voit le reste du mod
    local function retirer(l: any) -- rend des pieces au jeu en pleine partie
        local enlever: { [any]: boolean } = {}
        for _, o in l do
            enlever[o] = true
            if o.h ~= nil and alive(o.h) then
                call("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(o.h))
            end
        end
        for i = #objets, 1, -1 do
            if enlever[objets[i]] then
                table.remove(objets, i)
            end
        end
    end
    function Ch2.creer()
        betes, robots, proies, proies_t, poses, victimes, corps = {}, {}, {}, 0, {}, {}, {}
        Ch2.prise = {}
        for _, q in { "g", "r", "a", "m", "d", "h" } do
            creer_seq(q)
        end
        for i = 1, 3 do
            corps[i] = objet("bd09")
        end
        creer_gore()
        for i = 1, NB_BETES[R.taille] do
            table.insert(betes, nouvelle_bete(i))
        end
        troncons = {}
        for k = 1, 7 do
            troncons[k] = objet("plasma")
        end
        for i = 1, 2 do -- les deux autres robots arrivent apres le film
            table.insert(robots, nouveau_robot(i))
        end
    end
    local function apres_film()
        if Ch2.voiture ~= nil and alive(Ch2.voiture) then
            call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", Ch2.voiture, false)
        end
        Ch2.voiture = nil
        for v in Ch2.gelees or {} do
            if alive(v) then
                call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", v, false)
            end
        end
        Ch2.gelees = {}
    end
    function Ch2.fin()
        apres_film()
        for _, v in victimes do
            liberer(v)
        end
        betes, robots, proies, victimes, poses, gore, corps = {}, {}, {}, {}, {}, {}, {}
        mourants, tenaces, eclairs = {}, {}, {}
        Ch2.prise = {}
        armee.renvoyer()
        Ch2.renvoyer_gens()
    end
    function Ch2.vider() -- tout le monde quitte l'aeroport
        for _, v in victimes do
            liberer(v)
        end
        victimes, proies, proies_t = {}, {}, 0
        mourants, tenaces, eclairs = {}, {}, {}
        Ch2.prise = {}
        armee.renvoyer()
        Ch2.renvoyer_gens()
        for _, b in betes do
            b.victime, b.cible, b.membre, b.repas, b.eclair, b.hurle_t, b.film, b.ordre = nil, nil, nil, nil, nil, nil, nil, nil
            b.etat, b.t, b.v, b.pv = "attente", -9, 0, 100
            cacher_bete(b)
        end
        for _, r in robots do
            r.ray, r.but, r.vise, r.raf = nil, nil, nil, 0
            r.etat, r.t, r.v, r.pv, r.chute = "attente", -9, 0, 110, 0
            cacher_robot(r)
        end
        for _, o in troncons do
            ranger(o)
        end
    end
    local function image_debut(dt: number)
        image += 1
        vivre_eclairs(dt)
    end
    local function image_fin(dt: number)
        for _, v in victimes do
            vivre_victime(v, dt)
        end
        vivre_gore(dt)
        balayer()
    end
    function Ch2.guerre(dt: number)
        charger(dt)
        image_debut(dt)
        chercher_proies(dt)
        for _, b in betes do
            vivre_bete(b, dt)
        end
        for _, r in robots do
            vivre_robot(r, dt)
        end
        armee.vivre(dt)
        image_fin(dt)
        defense(dt)
    end
    function Ch2.debut_guerre()
        apres_film()
        local l = {}
        for _, o in poses.h or {} do
            table.insert(l, o)
        end
        poses.h = nil
        retirer(l)
        for i = 3, NB_ROBOTS do
            table.insert(robots, nouveau_robot(i))
        end
        for i, b in betes do
            b.haut, b.repos, b.hurle_t, b.film, b.fache, b.ordre = 0, 0, nil, nil, nil, nil
            if b.etat == "film" or b.etat == "attaque" then
                b.etat, b.t, b.cible = "chasse", 0, nil
            elseif b.etat == "attente" then
                b.t = -hasard(0, 1.4) * i -- elles tombent une a une, un peu partout
            end
        end
        Ch2.assaut = hasard(13, 18) -- le temps de prendre une arme
        for i = 1, 2 do -- les robots marchent deja dans la ville
            local r = robots[i]
            local q = if r ~= nil and r.etat == "attente" and r.o.tete.h ~= nil then (endroit(40, 60, math.atan2(D[1], D[2]) + (if i == 1 then 0.2 else 2.6)) or endroit(38, 80)) else nil
            if q ~= nil then
                r.p, r.cap, r.etat, r.t, r.pv, r.chute, r.z, r.haut, r.v = q, cap_vers(q, C) + 0.9, "marche", 0, 110, 0, q[3], 0, 2
                r.pied[1].z, r.pied[2].z, r.pied[1].zb, r.pied[2].zb = q[3], q[3], q[3], q[3]
            end
        end
        for i, r in robots do
            if r.etat == "film" then
                r.etat, r.t = "marche", 0
            elseif r.etat == "attente" then
                r.t = -5 * i + 3
            end
        end
        for _, a in armee.l do
            if a.h ~= nil and alive(a.h) then
                call("PED::SET_PED_CAN_RAGDOLL", "h,b->", a.h, true)
                call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", a.h, false)
                call("PED::SET_PED_COMBAT_MOVEMENT", "h,i32->", a.h, 2)
            end
        end
        if #armee.l == 0 then
            armee.appeler(6, function(i)
                return add(endroit(25, 45) or C, Z, 0.3)
            end)
        end
    end
    function Ch2.partir()
        for _, b in betes do
            if b.etat ~= "attente" then
                if b.victime ~= nil then
                    b.victime.tient, b.victime = false, nil
                end
                b.etat, b.t, b.eclair, b.haut = "sortie", 0, nil, 0
            end
        end
        for _, r in robots do
            if r.etat ~= "attente" then
                r.etat, r.t = "sortie", 0
            end
        end
    end
    function Ch2.depart(dt: number)
        image_debut(dt)
        for _, b in betes do
            vivre_bete(b, dt)
        end
        for _, r in robots do
            vivre_robot(r, dt)
        end
        image_fin(dt)
    end

    ------------------------------------------------ les figurants du film
    local acteurs: { any } = {}
    local F: V3, S: V3, FO: V3 = { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 0 } -- sens de la fuite, cote, depart
    function Ch2.casting(vus: any, liste: any) -- les passants du coin, sans policiers ni soldats
        local ok, tous = pcall(Monde.get_all_peds, 200)
        for _, h in if ok then tous else {} do
            if h ~= joueur() and alive(h) then
                local a, hu = call("PED::IS_PED_HUMAN", "h->b", h)
                local b, mo = call("ENTITY::GET_ENTITY_MODEL", "h->u64", h)
                local c, genre = call("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", h)
                if a and hu == true and b and mo ~= nil and tostring(mo) ~= "0xFBF1DAE41545B75D" and not vus[tostring(mo)] and not (c and (genre == vise.joaat("COP") or genre == vise.joaat("ARMY") or genre == vise.joaat("SECURITY_GUARD"))) then
                    vus[tostring(mo)] = true
                    table.insert(liste, mo)
                end
            end
        end
    end
    function Ch2.demander_gens()
        Ch2.oublier_scene()
        local vus, liste = Ch2.vus or {}, Ch2.liste or {} -- deja vus la ou etait le joueur
        Ch2.vus, Ch2.liste = nil, nil
        Ch2.casting(vus, liste)
        acteurs = {}
        for _, m in { "0xDC98940D190FA776", "0xCD310BA7B5C219B3", "0xC4AA8B6059675C16" } do -- personne dans la rue ? on amene du monde
            if #liste < 4 and not vus[m] then
                table.insert(liste, m)
            end
        end
        for i = 1, 8 do
            local q = add(add(C, D, 9 + i % 3), L, (i - 3.5) * 1.3)
            local a, r = call("VISE::_CREATE_PED_TRACKED", "u64,v3,f32->u32", liste[(i - 1) % #liste + 1], q[1], q[2], q[3] + 0.2, 0.0)
            if a and type(r) == "number" and r > 0 then
                table.insert(acteurs, { n = i, req = r })
            end
        end
    end
    function Ch2.gens_prets()
        for _, a in acteurs do
            if a.h == nil and a.req > 0 then
                local ok, st, h = call("VISE::_CREATE_RESULT", "u32->i32,h", a.req)
                if ok and st == 2 and alive(h) then
                    a.h = h
                    call("VISE::_CREATE_RELEASE", "u32->", a.req)
                    a.req = 0
                    call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, true) -- le jeu les cree caches
                    call("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", h, 255, false)
                    call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
                    call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
                elseif not ok or st == 3 or st == 0 then
                    a.req = 0
                end
            end
        end
    end
    function Ch2.renvoyer_gens()
        for _, a in acteurs do
            if a.h ~= nil and alive(a.h) then
                call("PED::DELETE_PED", "buf->", buffer.fromstring(a.h))
            end
        end
        acteurs = {}
    end
    function Ch2.est_acteur(h: any): boolean
        for _, a in acteurs do
            if a.h == h then
                return true
            end
        end
        return false
    end
    function Ch2.gens_du_film(out: { any }) -- pendant la partie, ce sont des proies comme les autres
        for _, a in acteurs do
            if a.h ~= nil and Ch2.prise[a.h] == nil and alive(a.h) then
                local ok, mort = call("PED::IS_PED_DEAD_OR_DYING", "h,b->b", a.h, true)
                local p = pos(a.h)
                if ok and mort == false and p ~= nil then
                    table.insert(out, { h = a.h, p = p })
                end
            end
        end
    end
    local gens_seuls = Ch2.gens_du_film
    function Ch2.gens_du_film(out: { any }) -- les soldats aussi sont des proies
        gens_seuls(out)
        for _, a in armee.l do
            if a.ok and a.p ~= nil then
                table.insert(out, { h = a.h, p = a.p })
            end
        end
    end
    local acteur_seul = Ch2.est_acteur
    function Ch2.est_acteur(h: any): boolean
        if acteur_seul(h) then
            return true
        end
        for _, a in armee.l do
            if a.h == h then
                return true
            end
        end
        return false
    end
    local function acteur(i: number): V3
        local a = acteurs[i]
        local p = if a ~= nil and a.h ~= nil then pos(a.h) else nil
        if p ~= nil then
            if a.t ~= nil and t - a.t > 0.12 then -- sens et vitesse reels de sa course
                local k = 1 / (t - a.t)
                local v: V3 = { (p[1] - a.q[1]) * k, (p[2] - a.q[2]) * k, 0 }
                a.v = if a.v == nil then v else mel(a.v, v, 0.35)
                a.t, a.q = t, p
            elseif a.t == nil then
                a.t, a.q = t, p
            end
            a.p = p
            return p
        end
        -- pas de passant : la camera suit quand meme la course
        local k = math.clamp(t - 17.6, 0, 6) * 4
        return if a ~= nil and a.p ~= nil then a.p else add(add(add(FO, F, k), S, (i - 3) * 1.2), Z, 1)
    end

    local function course_de(i: number): (V3, V3) -- vers ou il court, et le cote
        local a = acteurs[i]
        if a ~= nil and a.v ~= nil and long(a.v) > 2 then
            a.dir = unit(a.v)
        end
        local f = if a ~= nil and a.dir ~= nil then a.dir else F
        local s: V3 = { f[2], -f[1], 0 }
        return f, if sca(s, S) < 0 then { -s[1], -s[2], 0 } else s
    end

    ------------------------------------------------ le film : une minute
    local function pt(d: number, l: number, h: number): V3
        return { C[1] + D[1] * d + L[1] * l, C[2] + D[2] * d + L[2] * l, C[3] + h }
    end
    local function pres(d: number, l: number): V3 -- au sol, au plus loin sans mur
        local k = 1.0
        for _, e in { 1.0, 0.8, 0.6, 0.45 } do
            k = e
            if libre(pt(0, 0, 0.6), pt(d * e, l * e, 0.9)) then
                break
            end
        end
        local q = pt(d * k, l * k, 0)
        q[3] = sol(q[1], q[2], C[3] + 3) or (C[3] - 1)
        return q
    end
    -- la scene : un terrain plat et degage, cherche pendant le chargement
    local scene: any = { n = 0, note = -1e9 }
    local function chercher_scene()
        scene = { n = 0, note = -1e9 }
    end
    Ch2.oublier_scene = chercher_scene
    local function essayer_scene(): boolean -- un endroit par appel
        local n = scene.n
        scene.n += 1
        if n >= 84 then
            return false
        end
        local d, an = 9 + 8 * (n // 14), (n % 14) / 14 * 2 * pi + (n // 14) * 0.2
        local x, y = C[1] + sin(an) * d, C[2] + cos(an) * d
        local z = sol(x, y, C[3] + 5)
        if z == nil or z > C[3] + 2 or z < C[3] - 14 or not libre({ x, y, z + 1 }, { x, y, z + 30 }) then
            return true
        end
        local o: V3 = { x, y, z }
        for i = 0, 11 do
            local a = i / 12 * 2 * pi
            local v: V3 = { sin(a), cos(a), 0 }
            local w: V3 = { v[2], -v[1], 0 }
            local l, zp, ok = 0, z, true
            for _, k in { -5, -11, 6, 12, 18, 24, 30, 36 } do
                if k == 6 then
                    zp = z
                end
                local q = add(o, v, k)
                local zq = sol(q[1], q[2], zp + 1.5)
                if zq == nil or abs(zq - zp) > 0.7 then
                    ok = k > 0
                    break
                end
                local de = add(add(o, v, if k > 0 then k - 6 else (if k == -5 then 0 else -5)), Z, zp - z + 0.8)
                local vers: V3 = { q[1], q[2], zq + 0.8 }
                if not (libre(add(de, w, 1.6), add(vers, w, 1.6)) and libre(add(de, w, -1.6), add(vers, w, -1.6))) then
                    ok = k > 0
                    break
                end
                zp = zq
                if k > 0 then
                    l = k
                end
            end
            if ok and l >= 12 then
                local m = add(add(o, v, l * 0.7), Z, 1)
                local g1, g2 = libre(m, add(m, w, 5)), libre(m, add(m, w, -5))
                local note = l + (if g1 or g2 then 6 else 0) - d * 0.12
                if note > scene.note then
                    scene = { n = scene.n, note = note, FO = o, F = v, S = if g1 then w else { -w[1], -w[2], 0 }, l = l }
                end
            end
        end
        return true
    end
    function Ch2.scene_pas()
        for _ = 1, 2 do
            if not essayer_scene() then
                break
            end
        end
    end
    local function choisir_scene()
        local x, y = LIEU[1] + 13, LIEU[2] + 10 -- la course va vers le sud : le soleil dans le dos de la camera, la ville au fond
        local z = sol(x, y, LIEU[3] + 3)
        if z ~= nil and plat(C, LIEU) < 15 then
            scene = { n = 999, note = 99, FO = { x, y, z }, F = { 0, -1, 0 }, S = { -1, 0, 0 }, l = 36 }
        end
        while scene.FO == nil and essayer_scene() do
        end
        if scene.FO ~= nil then
            FO, F, S = scene.FO, scene.F, scene.S
        else -- nulle part de plat : devant le joueur
            FO, F, S = pres(9.5, 0), { L[1], L[2], 0 }, { D[1], D[2], 0 }
        end
        vise.log(string.format("ovni: scene a %.0f m, course de %s m", plat(FO, C), tostring(scene.l)))
    end
    local function lieu(f_: number, s_: number): V3 -- un point du terrain, au sol
        local q = add(add(FO, F, f_), S, s_)
        q[3] = sol(q[1], q[2], FO[3] + 1.8) or FO[3]
        return q
    end
    function Ch2.preparer(moi: any)
        Ch2.gens_prets()
        choisir_scene()
        Ch2.gelees, Ch2.route_t = {}, 0
        local long_c = math.clamp((scene.l or 24) - 7, 17, 24)
        scene.fond, scene.cote_cam = long_c, nil
        -- { ou elle tombe, quand }
        local CHUTES = { { -8, 0, 9.7 }, { -6, 4.2, 10.7 }, { -7, -4.4, 11.5 }, { -15, 3, 19.5 }, { -15, -3.5, 20.4 }, { -20, 0, 21.5 }, { -22, 5, 30 }, { -22, -5, 30.8 } }
        for i, c in CHUTES do
            local b = betes[i]
            if b ~= nil then
                local q = lieu(c[1], c[2])
                b.film = { q[1], q[2], q[3], c[3], math.atan2(-F[1], F[2]) }
            end
        end
        for i, a in acteurs do -- ils regardent le ciel
            if a.h ~= nil then
                local q = lieu(-((i % 2) * 1.3), ({ -3.3, -2.4, -1.4, 2.6, -0.5, 0.5, 1.5, -4.3 })[i] or 0) -- le 4e, la proie, au bord : personne ne passe devant la camera
                call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", a.h, q[1], q[2], q[3] + 1.0, false, false, false, 0.0)
                call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", a.h, false, false)
                call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", a.h, true)
                call("PED::SET_PED_CAN_RAGDOLL", "h,b->", a.h, false)
                Ch2.lever(a.h)
            end
        end
        -- le barrage de l'armee, la ou la foule va courir
        armee.appeler(6, function(i)
            return add(lieu(long_c - 1 + (i % 2) * 1.5, (i - 3.5) * 1.7), Z, 0.3)
        end)
        for i, a in armee.l do -- sa place dans la ligne de tir
            a.poste = lieu(long_c - 1 + (i % 2) * 1.5, (i - 3.5) * 1.7)
        end
        local cap_f = math.atan2(-F[1], F[2])
        armee.vehicule("0x3E44C05A19E2EBBD", lieu(long_c + 7.5, 5.5), cap_f + 2.2)
        armee.vehicule("0x0BB9FDEFC4BDE3DB", lieu(long_c + 7.5, -5.5), cap_f + 1.2)
        local function poser_robot(r: any, q: V3, cap: number)
            r.p, r.cap, r.etat, r.t, r.z, r.haut, r.chute, r.ph, r.v = q, cap, "film", 0, q[3], 0, 0, 0.05, 0
            for i = 1, 2 do
                r.pied[i].z, r.pied[i].zb = q[3], q[3]
            end
        end
        local r, r2 = robots[1], robots[2]
        poser_robot(r, lieu(-9, 0), cap_f)
        local q2 = add(add(FO, F, -34), S, 17)
        q2[3] = sol(q2[1], q2[2], FO[3] + 6) or FO[3]
        poser_robot(r2, q2, cap_f)
        local b1 = betes[1]
        local function tete_b(): V3
            return b1.gueule or add(b1.p, Z, 1.3)
        end
        local function oeil(): V3
            return add(pos(moi) or C, { 0, 0, 0.62 }, 1)
        end
        local coin: V3? = nil
        local vue: any = nil
        local garde: any = nil -- la troupe, au debut de son plan
        local haute: boolean? = nil
        local vf: V3?, vs: V3? = nil, nil
        local repas: V3?, rf: V3?, rs: V3? = nil, nil, nil
        local function table_() -- l'endroit du festin, fige des que la bete est posee
            if repas == nil or t < 24.2 then
                repas = table.clone(b1.p)
                rf = { -sin(b1.cap), cos(b1.cap), 0 }
                rs = { (rf :: V3)[2], -(rf :: V3)[1], 0 }
                if not libre(add(repas, Z, 0.9), add(add(repas, rs :: V3, 4), Z, 0.9)) then
                    rs = { -(rs :: V3)[1], -(rs :: V3)[2], 0 }
                end
            end
            return repas :: V3, rf :: V3, rs :: V3
        end
        local angles: { [string]: any } = {}
        local function angle(nom: string, g: V3, l: { any }): any -- le premier point de vue sans rien devant l'objectif
            if angles[nom] == nil then
                angles[nom] = l[#l]
                for _, a in l do
                    local c = add(add(add(g, rf :: V3, a[1] * 1.15), rs :: V3, a[2] * 1.15), Z, a[3])
                    if libre(add(g, Z, 0.55), c) and libre(c, add(g, Z, 0.95)) then
                        angles[nom] = a
                        break
                    end
                end
            end
            return angles[nom]
        end
        plans = {
            { fin = 4.6, secousse = 0.3, base = oeil, f = function(u) -- le ciel, par-dessus l'epaule
                local h = oeil()
                return add(add(add(h, D, -2.5 - 0.5 * u), L, 0.75), Z, -0.15 + 0.3 * u), add(add(h, D, 30), Z, 18 - 12 * doux(u)), 60
            end },
            { fin = 9.2, secousse = 0.3, f = function(u) -- ils regardent en l'air ; on glisse d'un visage a l'autre
                local a, b = acteur(2), acteur(6)
                local m = mel(a, b, 0.25 + 0.5 * doux(u))
                return add(add(m, F, 3.7 - 0.7 * u), Z, 0.05), add(m, Z, 0.45), 40
            end },
            { fin = 13.0, secousse = 0.9, f = function(u) -- la foudre tombe derriere eux, quelque chose en sort
                local p = b1.film
                return add(add(add(FO, F, 7.5 - 0.9 * u), S, 1.9 - 0.6 * u), Z, 1.5), { p[1], p[2], p[3] + 1.3 + 5 * max(0, 1 - u * 5) }, 50
            end },
            { fin = 17.6, secousse = 0.45, f = function(u) -- sa gueule, la bave qui coule
                local g = tete_b()
                return add(add(add(g, F, 1.75 - 0.75 * doux(u)), S, 0.62 - 0.35 * u), Z, -0.16 + 0.12 * u), add(g, Z, 0.05), 40
            end },
            { fin = 21.6, secousse = 1.0, f = function(u) -- la meute charge, la foule vient sur nous
                local a = acteur(4)
                local f, s = course_de(4)
                vf = if vf == nil then f else unit(mel(vf, f, 0.06))
                vs = if vs == nil then s else unit(mel(vs, s, 0.06))
                return add(add(add(a, vf, 5.0 - 1.4 * u), vs, 1.7 - 0.2 * u), Z, -0.05 + 0.25 * u), add(add(a, vf, -3.0), Z, 0.15), 56
            end },
            { fin = 24.4, secousse = 0.9, f = function(u) -- elle bondit et le prend dans sa gueule
                local a = if t < 23.05 then acteur(4) else b1.gueule or b1.p
                local m = mel(a, b1.p, if t < 23.05 then 0.4 else 0.25)
                m[3] = b1.p[3] + 0.95
                if coin == nil then -- le cote degage, garde pour tout le plan
                    local v = unit({ a[1] - b1.p[1], a[2] - b1.p[2], 0 })
                    coin = { v[2], -v[1], 0 }
                    local loin = add(m, v, 5)
                    if sca(coin :: V3, S) < 0 then -- soleil dans le dos
                        coin = { v[2] * -1, v[1], 0 }
                    end
                    if mur(m, add(m, coin :: V3, 5)) or mur(loin, add(loin, coin :: V3, 5)) or not (true or libre(loin, add(loin, coin :: V3, 5))) then
                        coin = add({ 0, 0, 0 }, coin :: V3, -1)
                    end
                    vue = m
                end
                for k = 1, 3 do
                    vue[k] += (m[k] - vue[k]) * 0.35
                end
                return add(add(vue, coin :: V3, 4.6 - 1.2 * doux(u)), Z, 0.15), vue, 54
            end },
            { fin = 29.0, secousse = 0.4, f = function(u) -- de cote, au ras du sol : le bras part
                local p, f = table_()
                local g = add(p, f, 0.75)
                local a = angle("cote", g, { { 0.9, 2.5, 0.5 }, { 0.9, -2.5, 0.5 }, { 2.2, 1.4, 0.6 }, { 2.2, -1.4, 0.6 }, { 1.2, 2.2, 1.7 }, { 1.2, -2.2, 1.7 } })
                return add(add(add(g, f, a[1] - 0.5 * u), rs :: V3, a[2] * (1 - 0.13 * u)), Z, a[3] + 0.15 * u), add(g, Z, 0.55), 46
            end },
            { fin = 32.6, secousse = 0.4, f = function(u) -- de face, tout pres
                local p, f = table_()
                local g = add(p, f, 0.75)
                local a = angle("face", g, { { 2.15, -0.95, 0.62 }, { 2.15, 0.95, 0.62 }, { 1.2, -2.0, 0.8 }, { 1.2, 2.0, 0.8 }, { 2.0, -0.8, 1.7 }, { 2.0, 0.8, 1.7 } })
                return add(add(add(g, f, a[1] - 0.3 * u), rs :: V3, a[2] * (1 - 0.45 * u)), Z, a[3]), add(g, Z, 0.62), 42
            end },
            { fin = 34.6, secousse = 0.5, f = function(u) -- repue, elle releve la tete vers nous et hurle
                local g = tete_b()
                local p, f, s = table_()
                return add(add(add(p, f, 2.1 - 0.35 * u), s, 0.45), Z, 0.95), add(g, Z, 0.02), 40
            end },
            { fin = 38.0, secousse = 1.1, f = function(u) -- l'armee ouvre le feu
                garde = garde or lieu(long_c - 0.25, 0)
                local a = add(add(garde, F, 3.4 - 0.6 * u), S, 1.9 - 1.3 * u)
                return add(a, Z, 1.75), add(add(garde, F, -7), Z, 0.7), 60
            end },
            { fin = 40.4, secousse = 1.0, f = function(u) -- vus de face, les canons crachent
                if garde.cote == nil then -- la place d'ou aucun soldat ne bouche la vue
                    local mieux = -1
                    for _, e in { { -5.6, -1.8 }, { -5.6, 1.8 }, { -7, -3.2 }, { -7, 3.2 }, { -7.5, 0 } } do
                        local c = add(add(garde, F, e[1]), S, e[2])
                        local d = if libre(add(garde, Z, 1.2), add(c, Z, 0.8)) then 9 else 0
                        for _, h in armee.l do
                            if h.p ~= nil then
                                d = min(d, plat(h.p, c))
                            end
                        end
                        if d > mieux then
                            mieux, garde.cote = d, e
                        end
                    end
                end
                scene.cote_cam = garde.cote[2]
                local a = add(add(garde, F, garde.cote[1] + 0.7 * u), S, garde.cote[2])
                return add(a, Z, 0.75), add(garde, Z, 1.15), 50
            end },
            { fin = 44.4, secousse = 0.9, f = function(u) -- le sol tremble : le geant
                local p = add(add(r.p, F, 13), S, 3.0)
                p[3] = r.p[3] + 0.6
                if haute == nil then
                    haute = not libre({ p[1], p[2], p[3] + 4 }, p) or not libre(p, add(p, F, 4))
                end
                return { p[1], p[2], p[3] + (if haute then 2.2 else 0) }, add(r.p, Z, 1.5 + 9.5 * doux(u * 1.15)), 62
            end },
            { fin = 47.0, secousse = 0.7, f = function(u) -- son visage s'ouvre
                local g = r.bouche or add(r.p, Z, 13)
                return add(add(add(g, F, 11.0 - 2.5 * u), S, 4), Z, -2.6), add(add(g, Z, -0.6), S, -0.8 * u), 44
            end },
            { fin = 50.2, secousse = 1.3, f = function(u) -- le rayon balaie le barrage
                local g = r.bouche or add(r.p, Z, 13)
                local but = if r.ray ~= nil and r.ray.but ~= nil then r.ray.but else lieu(long_c + 3, 0)
                local v = unit({ but[1] - g[1], but[2] - g[2], 0 })
                return add(add(add(g, v, -6), { v[2], -v[1], 0 }, 7.5), Z, 2.6), mel(add(g, v, 8), but, 0.6), 58
            end },
            { fin = 54.6, secousse = 0.5, f = function(u) -- la ville est a eux
                local a = add(add(FO, F, 32 + 5 * u), S, 3)
                return add(a, Z, 9 + 8 * doux(u)), add(mel(r.p, r2.p, 0.35), Z, 11 - 1.5 * u), 60
            end },
            { fin = 57.2, secousse = 0.35, base = oeil, visage = true, f = function(u) -- toi. elle est juste derriere.
                local q = oeil()
                return add(add(add(q, D, 1.75 - 0.25 * u), L, 0.62), Z, 0.02), add(add(q, D, -1.5), L, -0.35), 46
            end },
            { fin = t_fin, secousse = 1.3, base = oeil, visage = true, f = function(u) -- fuir
                local q = oeil()
                local v = unit({ abri[1] - q[1], abri[2] - q[2], 0 })
                return add(add(add(q, v, 3.6 + 0.6 * u), { v[2], -v[1], 0 }, 1.3), Z, 0.1), add(q, Z, 0.1), 60
            end },
        }
    end
    local function courir(a: any, i: number)
        local but = add(add(FO, F, scene.fond + 9), S, (i - 4.5) * 0.9)
        local p = pos(a.h)
        if p ~= nil and Ch2.prise[a.h] == nil then
            call("TASK::TASK_CLEAR_LOOK_AT", "h->", a.h)
            call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", a.h, false, false)
            call("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", a.h, but[1], but[2], but[3] + 1, 3.0, string.rep("\0", 16), false, 0, 0.0)
        end
    end
    local BOND = { { 4, 23.0 }, { 1, 24.4 }, { 6, 25.6 } } -- qui elle prend, et quand la gueule se ferme
    -- eclairage de cinema : une source chaude pres de la camera, un contre-jour froid derriere le sujet
    local eclat = 7
    local function eclairage(p: V3, taille: number, force: number)
        local v = unit({ cam_pos[1] - p[1], cam_pos[2] - p[2], 0 })
        local c: V3 = { v[2], -v[1], 0 }
        lampe(add(add(add(p, v, taille * 0.9), c, taille * 0.8), Z, taille * 0.7), 255, 222, 190, taille * 4, force * eclat)
        lampe(add(add(add(p, v, -taille), c, -taille * 0.8), Z, taille * 0.9), 140, 185, 255, taille * 4.4, force * eclat * 1.5)
    end
    local function foncer(b: any, but: V3, v: number, dt: number, vif: number)
        b.cap += math.clamp(ecart(b.cap, cap_vers(b.p, but)), -1, 1) * min(1, dt * vif)
        b.v += (v - b.v) * min(1, dt * 4)
        b.p[1] -= sin(b.cap) * b.v * dt
        b.p[2] += cos(b.cap) * b.v * dt
        au_sol(b, dt)
    end
    -- une course en ligne droite : elle entre, elle traverse, elle sort. Jamais de demi-tour
    local function filer(b: any, cote: number, v: number, dt: number)
        local f = (b.p[1] - FO[1]) * F[1] + (b.p[2] - FO[2]) * F[2]
        foncer(b, add(add(FO, F, f + 9), S, cote), v, dt, 5)
        if f > scene.fond + 14 then
            b.etat, b.ordre, b.film = "attente", nil, nil
        end
    end
    local function ranger_bete(b: any)
        if b.victime ~= nil then
            b.victime.tient = false
            b.victime = nil
        end
        b.membre, b.repas, b.cible, b.hurle_t, b.ordre = nil, nil, nil, nil, nil
        b.etat, b.t, b.v = "attente", 0, 0
    end
    -- { bete, entree, ou (nil = depuis le barrage), cote, vitesse, depart, cri, quand }
    local VAGUES: { { any } } = {
        { 4, 34.6, -28, -2.2, 8.4, 34.6 }, { 5, 34.6, -33, 2.4, 8.4, 34.6 }, { 6, 34.6, -31, 0.4, 8.8, 36.9, "hurle3", 34.75 },
        { 7, 34.6, -27, -5.4, 0, 99, "hurle2", 35.7 }, { 8, 34.6, -28, 5.6, 0, 99, "hurle3", 36.8 },
    }
    local VAGUES2: { { any } } = { -- autour du geant, puis dans la ville prise
        { 2, 40.4, -14, -4.8, 8.8, 40.4 }, { 3, 40.4, -20, -6.6, 8.6, 40.4 }, { 7, 40.4, -17, 7.0, 8.7, 40.4 },
        { 1, 50.2, -10, -6.0, 8.4, 50.2 }, { 2, 50.2, -13, 6.5, 8.8, 50.2 }, { 3, 50.2, -19, -8.5, 8.5, 50.2 }, { 7, 50.2, -26, 8.6, 8.9, 50.2 }, { 8, 50.2, -31, -5.0, 8.7, 50.2 },
    }
    local function entrer(l: { any }, base: number)
        for _, o in l do
            local b = betes[o[1]]
            if b ~= nil and t < o[2] + 3 and une_fois("vague" .. o[1] .. "_" .. o[2], o[2]) then
                ranger_bete(b)
                b.p, b.cap = lieu(base + o[3], o[4]), math.atan2(-F[1], F[2])
                b.zf, b.zb, b.pente, b.haut, b.cri, b.pv = b.p[3], b.p[3], 0, 0, hasard(0, 0.5), 100
                b.etat, b.v, b.ordre = "film", if o[6] <= t then o[5] else 0, o
            end
        end
    end
    function Ch2.film(dt: number)
        Ch2.gens_prets()
        armee.arrivees(dt)
        call("VEHICLE::SET_VEHICLE_DENSITY_MULTIPLIER_THIS_FRAME", "f32->", 0.0)
        if une_fois("garage", 0.1) then -- sa voiture ne doit pas y passer
            local ok, v = call("PLAYER::GET_PLAYERS_LAST_VEHICLE", "->h")
            if ok and v ~= nil and alive(v) then
                Ch2.voiture = v
                call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", v, true)
            end
        end
        if R.moment == 1 then -- le jour tombe au fil du film : les changements d'heure se cachent dans les coupes
            for i, h in { { 24.4, 18, 42 }, { 34.6, 18, 50 }, { 40.4, 18, 58 }, { 47.0, 19, 4 }, { 54.6, 19, 9 } } do
                if une_fois("heure" .. i, h[1]) then
                    Monde.set_clock(h[2], h[3], 0, true)
                end
            end
        end
        Ch2.route_t = (Ch2.route_t or 0) - dt
        if Ch2.route_t <= 0 and ok_monde then -- les conducteurs s'arretent, tetanises : aucune voiture ne traverse la scene
            Ch2.route_t = 0.4
            local ok, tous = pcall(Monde.get_all_vehicles, 200)
            for _, v in if ok then tous else {} do
                if v ~= Ch2.voiture and Ch2.gelees[v] == nil and alive(v) then
                    local p = pos(v)
                    local a, mission = call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", v)
                    if p ~= nil and plat(p, FO) < 70 and a and mission == false then
                        Ch2.gelees[v] = true
                        call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", v, true)
                    end
                end
            end
        end
        if une_fois("face", 54.3) then
            call("ENTITY::SET_ENTITY_HEADING", "h,f32->", joueur(), math.atan2(-D[1], D[2]))
        end
        image_debut(dt)
        proies_t = 1
        proies = {}
        if t > 41 then
            Ch2.gens_du_film(proies)
        end
        for i, a in acteurs do
            if a.h ~= nil and une_fois("cours" .. i, 18.3 + ((i * 7) % 4) * 0.12) then
                courir(a, i)
            end
        end
        if une_fois("leve", 4.5) and regard ~= nil then -- la foule se tourne vers la lumiere
            placer(regard, add(add(FO, F, 22), Z, 30), 0, 0, 0)
        end
        if une_fois("tonnerre", 6.4) or une_fois("tonnerre2", 8.3) then
            call("MISC::FORCE_LIGHTNING_FLASH", "->")
        end
        if t >= 34.6 and une_fois("coupe1", 34.6) then -- hors champ, la scene se vide
            for _, b in betes do
                if b.etat ~= "mort" then
                    ranger_bete(b)
                end
            end
        end
        if (t >= 47.0 and une_fois("coupe2", 47.0)) or (t >= 54.6 and une_fois("coupe3", 54.6)) or (t >= 40.4 and une_fois("coupe4", 40.4)) then
            for _, b in betes do
                ranger_bete(b)
            end
        end
        entrer(VAGUES, scene.fond)
        entrer(VAGUES2, 0)
        for i, a in acteurs do -- les gens hurlent en fuyant
            if a.h ~= nil and t > 18.3 and t < 34 and (Ch2.prise[a.h] == nil or t < (a.fini or 1e9)) then
                a.voix = (a.voix or 0.1 * i) - dt
                if Ch2.prise[a.h] ~= nil and a.fini == nil then
                    a.voix, a.fini = 0, t + 1.6
                end
                if a.voix <= 0 then
                    a.voix = hasard(1.6, 3.0)
                    if a.homme == nil then
                        local ok, m = call("PED::IS_PED_MALE", "h->b", a.h)
                        a.homme = ok and m == true
                    end
                    if a.gorge ~= nil then
                        vise.audio.stop(a.gorge)
                    end
                    local p = pos(a.h)
                    if p ~= nil then
                        a.gorge = bruit("cri_" .. (if a.homme then "h" else "f") .. (if a.fini ~= nil then 3 else math.random(1, 2)), add(p, Z, 0.65), if a.fini ~= nil then 1.2 else 0.75, 9, 110)
                    end
                end
                if a.gorge ~= nil and vise.audio.playing(a.gorge) then
                    local p = pos(a.h)
                    if p ~= nil then
                        vise.audio.move(a.gorge, p[1], p[2], p[3] + 0.65)
                    end
                end
            end
        end
        for i, b in betes do
            local f = b.film
            if f ~= nil and b.etat == "attente" and t >= f[4] and t < 34 then
                faire_tomber(b, f[1], f[2], f[3], f[5])
            end
            if b.etat == "chasse" or b.etat == "film" then
                b.etat = "film"
                local bond = BOND[i]
                local proie = if bond ~= nil then acteurs[bond[1]] else nil
                local quand = if bond ~= nil then bond[2] else 0
                local depart = 17.75 + (i - 1) * 0.3 -- la premiere donne l'ordre, les autres repondent et suivent
                local o = b.ordre
                if o ~= nil then
                    if o[7] ~= nil and une_fois("ordre" .. i .. "_" .. o[2], o[8]) then
                        hurler(b, o[7], 1.5)
                    end
                    if t >= o[6] then
                        b.hurle_t = nil
                        local cote = o[4]
                        if i == 6 and scene.cote_cam ~= nil then -- elle frole la camera, de l'autre cote
                            cote = if scene.cote_cam > 0 then -1.2 else 1.2
                        end
                        filer(b, cote, o[5], dt)
                    else
                        b.v = 0
                    end
                elseif t < depart and i <= 3 then
                    b.v = 0
                    local h = ({ { 14.3, "hurle1" }, { 15.6, "hurle2" }, { 16.2, "hurle3" } })[i]
                    if i == 1 and une_fois("souffle", 12.8) then -- d'abord son souffle, tout pres
                        cri_de(b, "rale2", 1.5)
                    end
                    if t > 12.8 and t < h[1] then
                        b.cri = 1
                    end
                    if une_fois("hurle" .. i, h[1]) then
                        hurler(b, h[2], if i == 1 then 1.5 else 1.2)
                    end
                elseif t < 57.2 and proie ~= nil and proie.h ~= nil and t < quand + 0.4 and Ch2.prise[proie.h] == nil then
                    b.hurle_t = nil
                    local p = acteur(proie.n) -- elle arrive sur sa proie pile au bon moment
                    local d = plat(p, b.p)
                    local lui = if proie.v ~= nil then min(8, long(proie.v)) else 5
                    foncer(b, p, math.clamp((d - 3.6) / max(0.2, quand - 0.57 - t) + lui, 0, 15), dt, 7)
                    if t >= quand - 0.57 and d < 6.5 then
                        b.etat, b.t, b.frappe, b.cible, b.repas = "attaque", 0, false, proie.h, 4
                        cri_de(b, "bondit", 1.5)
                    end
                elseif t < 57.2 and i >= 4 and i <= 6 then -- celles-la poursuivent le reste de la foule
                    b.hurle_t = nil
                    filer(b, ({ -4.8, -6.6, -5.7 })[i - 3], 8.6, dt)
                elseif t < 57.2 then -- sur place : elle souffle, elle guette, elle hurle
                    b.v *= max(0, 1 - dt * 6)
                    local h = ({ [1] = { 32.65, "hurle3" }, [7] = { 31.5, "hurle2" }, [8] = { 33.3, "hurle3" } })[i]
                    if h ~= nil and t < 34.6 and une_fois("appel" .. i, h[1]) then
                        hurler(b, h[2], if i == 1 then 1.5 else 1.3)
                    end
                else -- la meute est sur le joueur
                    local moi = pos(joueur()) or C
                    local v = unit({ moi[1] - b.p[1], moi[2] - b.p[2], 0 })
                    local but = add(moi, { v[2], -v[1], 0 }, ((i - 1) % 5 - 2) * 1.7) -- chacune sa ligne
                    foncer(b, but, if plat(but, b.p) > 4.5 + (i % 3) * 1.6 then 7.5 else 3.2, dt, 6)
                end
            end
            -- les balles finissent par les coucher, l'une apres l'autre
            local fin_ = ({ [4] = 37.2, [5] = 37.75, [6] = 39.95 })[i]
            if fin_ ~= nil and b.etat == "film" and une_fois("abattue" .. i, fin_) then
                toucher_bete(b, 999)
            end
            if i <= 7 and une_fois("meute" .. i, if i == 7 then 54.7 else 57.2) then
                if b.victime ~= nil then
                    b.victime.tient = false
                end
                if i == 7 then
                    Ch2.dos = -1.2
                    for _, l in { -1.2, 1.5, -2.4, 2.8 } do
                        if libre(add(pres(-7.5, l), Z, 1), add(pres(1.75, -0.62), Z, 1.65)) then
                            Ch2.dos = l
                            break
                        end
                    end
                end
                local q = if i == 7 then pres(-7.5, Ch2.dos) else pres(8 + (i % 3) * 2.5, ((i - 1) % 5 - 2) * 2.4)
                faire_tomber(b, q[1], q[2], q[3], if i == 7 then math.atan2(-D[1], D[2]) else math.atan2(D[1], -D[2]))
                b.etat, b.haut = "film", 0
            end
            if i == 7 and t > 54.7 and t < 57.2 then -- elle approche dans son dos, sans bruit
                b.etat = "film"
                local moi = pos(joueur()) or C
                b.p = pres(-6.6 + 2.4 * (min(t, 56.2) - 54.7), Ch2.dos)
                b.cap, b.v = cap_vers(b.p, moi), if t < 56.2 then 2.4 else 0
                if t > 56.2 then
                    if une_fois("dos", 56.2) then
                        hurler(b, "hurle3", 1.5)
                    end
                end
            end
            if (i == 2 or i == 3) and b.etat == "film" and b.v > 3 and t > 22 and t < 34.6 then -- jamais devant l'objectif pendant le repas
                local a3 = betes[1].p
                local vx, vy = a3[1] - cam_pos[1], a3[2] - cam_pos[2]
                local n2 = max(0.01, vx * vx + vy * vy)
                local u = math.clamp(((b.p[1] - cam_pos[1]) * vx + (b.p[2] - cam_pos[2]) * vy) / n2, 0, 1)
                local ox, oy = b.p[1] - cam_pos[1] - vx * u, b.p[2] - cam_pos[2] - vy * u
                local dl = sqrt(ox * ox + oy * oy)
                local marge = 4.2 - 1.6 * u
                if dl < marge and dl > 0.05 then
                    local pas = min(marge - dl, 3 * dt)
                    b.p[1] += ox / dl * pas
                    b.p[2] += oy / dl * pas
                end
            end
            if b.etat ~= "attente" then
                vivre_bete(b, dt)
                if b.etat == "chasse" then
                    b.etat = "film"
                end
            end
        end
        -- lumieres de chaque plan
        if t > 4.6 and t < 9.2 then
            local a = mel(acteur(2), acteur(6), 0.25 + 0.5 * doux((t - 4.6) / 4.6))
            lampe(add(add(a, F, 2.2), Z, 2.4), 190, 220, 255, 11, 1800 + 900 * sin(t * 9) ^ 2)
        elseif t > 9.7 and t < 13 then
            eclairage(add(betes[1].p, Z, 0.8), 3.2, 700)
        elseif t < 17.6 and t >= 13 then
            eclairage(betes[1].gueule or betes[1].p, 1.3, 130)
        elseif t < 23.0 and t >= 17.6 then
            eclairage(acteur(4), 3.0, 420)
            eclairage(add(betes[1].p, Z, 0.8), 3.0, 420)
        elseif t < 34.6 and t >= 23.0 then
            eclairage(add(betes[1].gueule or betes[1].p, Z, 0.2), 2.2, 330)
        elseif t < 40.4 and t >= 34.6 then
            local a = lieu(scene.fond, 0)
            eclairage(add(a, Z, 1), 5, 700)
            eclairage(add(lieu(scene.fond - 8, 0), Z, 1), 5, 900)
        elseif t >= 54.7 and t < 57.2 and betes[7] ~= nil then
            eclairage(add(betes[7].p, Z, 0.8), 1.8, 260)
            eclairage(add(pos(joueur()) or C, Z, 0.6), 1.0, 60)
        end
        if t > 25 then
            armee.vivre(dt)
        end
        -- l'armee n'entre en scene qu'a son plan
        for _, l in { armee.l, armee.chars } do
            for _, a in l do
                if a.h ~= nil and a.cache ~= (t < 34.5) and alive(a.h) then
                    a.cache = t < 34.5
                    if a.poste ~= nil then -- cache et fige jusqu'a son plan, puis bien en ligne, face aux betes
                        call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", a.h, a.cache)
                        call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", a.h, a.poste[1], a.poste[2], a.poste[3] + 1.0, false, false, false, 0.0)
                        call("ENTITY::SET_ENTITY_HEADING", "h,f32->", a.h, math.atan2(F[1], -F[2]))
                        a.tache = 0
                    end
                    call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", a.h, not a.cache)
                end
            end
        end
        local r, r2 = robots[1], robots[2]
        if t > 40 and t < 50.2 then
            lampe(add(add(r.p, F, 14), Z, 9), 255, 200, 165, 34, 14000)
            lampe(add(add(r.p, F, -8), Z, 13), 140, 180, 255, 28, 16000)
        end
        if t > 40.2 then
            local arret = t > 44.6 and t < 50.2
            r.v += ((if arret then 0 else 3.4) - r.v) * min(1, dt * (if arret then 2 else 4))
            r.p[1] -= sin(r.cap) * r.v * dt
            r.p[2] += cos(r.cap) * r.v * dt
            r.ph = (r.ph + dt * r.v / 10) % 1
            r.vis = 0.45
            if une_fois("klaxon", 41.0) then
                bruit("klaxon", add(r.p, Z, 12), 1.0, 60, 500)
            end
            if une_fois("rayon2", 45.8) then
                tirer_rayon(r, lieu(scene.fond - 4, -7), lieu(scene.fond + 5, 6))
                r.regard = 0
            end
            if t > 47.2 and t < 50 then -- le barrage saute
                for i, c in armee.chars do
                    if c.h ~= nil and alive(c.h) and une_fois("char" .. i, if i == 1 then 49.0 else 47.6) then
                        explosion(add(c.p, Z, 0.8), 5, 1.0, true)
                        explosion(add(c.p, Z, 0.4), 2, 1.0, false)
                    end
                end
            end
            if une_fois("recul", 57.2) then -- ne pas marcher sur le joueur qui fuit
                local loin, q = -1, r.p
                for _, f in { -7, 2, 12, 22, 32 } do
                    local p = lieu(f, 0)
                    local d = min(plat(p, C), plat(p, abri))
                    if d > loin and (loin < 20 or d < 34) then
                        loin, q = d, p
                    end
                end
                r.p, r.cap = q, cap_vers(q, C)
                r.pied[1].z, r.pied[2].z, r.pied[1].zb, r.pied[2].zb, r.z = q[3], q[3], q[3], q[3], q[3]
            end
            if r.ray ~= nil then
                r.regard += (math.clamp(ecart(r.cap, cap_vers(r.p, r.ray.but or r.ray.a)), -1, 1) - r.regard) * min(1, dt * 3)
            end
            vivre_robot(r, dt)
        end
        if t > 50 then
            r2.v, r2.vis = 3.4, 0.4
            r2.p[1] -= sin(r2.cap) * r2.v * dt
            r2.p[2] += cos(r2.cap) * r2.v * dt
            r2.ph = (r2.ph + dt * r2.v / 10) % 1
            vivre_robot(r2, dt)
            lampe(add(add(r2.p, F, 12), Z, 10), 255, 200, 165, 34, 12000)
            for k = 1, 3 do
                if une_fois("f" .. k, 50.4 + k * 1.05) then
                    foudre(add(add(FO, F, -20 - 14 * k), S, ({ -16, 26, 4 })[k]), true)
                end
            end
        end
        image_fin(dt)
    end
end)()

---------------------------------------------------------------- deroulement
local sirene_t, moteur_t, tir_t, rayon_t, mort_t = 0.0, 0.0, 0.0, 0.0, 0.0
local depart: any, depart_t = nil, 0.0
pcall(function()
    local d = vise.storage.get("depart")
    if type(d) == "table" and type(d[1]) == "number" and type(d[2]) == "number" and type(d[3]) == "number" then
        depart = d
    end
end)
function Ch2.noter(d: any)
    depart, depart_t = if d ~= nil then { d.p[1], d.p[2], d.p[3], d.cap or 0 } else nil, 0
    pcall(vise.storage.set, "depart", depart or {})
end
function Ch2.oublie(dt: number) -- rien en cours, mais un voyage jamais termine
    depart_t += dt
    if depart == nil or depart_t < 1.5 or not alive(joueur()) then
        return
    end
    local p, d = pos(joueur()), depart
    if p == nil then
        return
    end
    if (p[1] - LIEU[1]) ^ 2 + (p[2] - LIEU[2]) ^ 2 < 90000 and (d[1] - LIEU[1]) ^ 2 + (d[2] - LIEU[2]) ^ 2 > 90000 then
        vise.log("ovni: voyage interrompu, retour au point de depart")
        fait = {}
        Ch2.retour = { p = { d[1], d[2], d[3] }, cap = d[4] or 0 }
        Ch2.rentrer(false)
    else
        Ch2.noter(nil)
    end
end
local function tout_arreter(pourquoi: string)
    if etat == "rien" then
        return
    end
    if etat == "film" then
        rendre_la_main()
    elseif etat == "voyage" or etat == "retour" then
        rendre_la_main()
        Ch2.fin_voyage()
    end
    if Ch2.retour ~= nil then
        Ch2.reprendre_voiture(Ch2.retour)
        Ch2.retour = nil
    end
    noir_but = 0
    if alive(joueur()) then
        call("PLAYER::SET_POLICE_IGNORE_PLAYER", "h,b->", joueur(), false)
    end
    etat, t = "rien", 0
    Ch2.fin()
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
local BASE = { petit = true, anneau = true, mere_haut = true, mere_bas = true, tir = true, rayon = true, grand = true } -- pieces du chapitre 1
local function a_ch2(): boolean -- les pieces du chapitre 2 (mod a part) sont-elles installees ?
    local ok, oui = call("STREAMING::IS_MODEL_VALID", "u64->b", modele.plasma)
    return ok and oui == true
end
local function pret(): boolean -- tout est la ? sinon dire clairement quoi faire
    if R.chapitre == 2 and not a_ch2() then
        dire(T("Chapitre 2 pas installé : télécharge « La Traque » sur gta6-mods.fr, puis relance le jeu.", "Chapter 2 is not installed: download 'La Traque' on gta6-mods.fr, then restart the game."), 12)
        return false
    end
    local n, total, manque = 0, 0, ""
    for nom, m in modele do
        if R.chapitre ~= 2 and not BASE[nom] then
            continue
        end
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
local function meilleure_vue(tete: V3, cap0: number): (number, number)
    local best, note = 0, -1
    for k = 0, 15 do
        local a = cap0 + k * pi / 8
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
    return best, note
end
-- le chapitre 2 : le film se tourne a l'aeroport, puis le joueur revient ici
function Ch2.partance(moi: any, p: V3): any
    local z = sol(p[1], p[2], p[3] + 1)
    if z == nil or p[3] - z > 5 then
        dire(T("Pose-toi au sol pour lancer l'invasion.", "Get back on the ground to start the invasion."))
        return nil
    end
    local _, cap = call("ENTITY::GET_ENTITY_HEADING", "h->f32", moi)
    local d: any = { p = { p[1], p[2], z }, cap = if type(cap) == "number" then cap else 0 }
    if libre({ p[1], p[2], z + 3.2 }, { p[1], p[2], z + 120 }) then
        local _, dedans = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", moi, false)
        local a, v = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", moi, false)
        if dedans == true and a and alive(v) then
            d.v, d.vp = v, pos(v)
            local c, vc = call("ENTITY::GET_ENTITY_HEADING", "h->f32", v)
            d.vc = if c and type(vc) == "number" then vc else d.cap
            local b, m = call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", v)
            d.v_libre = b and m == false
            call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", v, true, true) -- elle nous attend
        end
        return d
    end
    for k = 1, 90 do -- sous un toit : on reviendra juste devant, dehors
        local a, e = k * 2.4, 5 + k * 0.9
        local x, y = p[1] + sin(a) * e, p[2] + cos(a) * e
        local g = sol(x, y, z + 3)
        if g ~= nil and abs(g - z) < 3 and libre({ x, y, g + 0.5 }, { x, y, g + 120 }) and libre({ x, y, g + 1 }, { x + 1.2, y, g + 1 }) and libre({ x, y, g + 1 }, { x - 1.2, y, g + 1 }) then
            d.p = { x, y, g }
            return d
        end
    end
    dire(T("Va dehors, à ciel ouvert, pour lancer l'invasion.", "Go outside, under the open sky, to start the invasion."))
    return nil
end
local function lancer(arrive: boolean?)
    if etat ~= "rien" or not pret() then
        return
    end
    local moi = joueur()
    local p = pos(moi)
    if p == nil then
        return
    end
    local vu, mort = call("PED::IS_PED_DEAD_OR_DYING", "h,b->b", moi, true)
    if vu and mort == true then
        return
    end
    if R.chapitre == 2 and not arrive then -- le chapitre 2 se joue toujours au meme endroit
        local d = Ch2.partance(moi, p)
        if d == nil then
            return
        end
        Ch2.retour = d
        Ch2.noter(d)
        etat, t, fait, noir_but = "voyage", 0, {}, 1
        Ch2.vus, Ch2.liste = {}, {}
        Ch2.casting(Ch2.vus, Ch2.liste)
        controle(false)
        call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", moi, true)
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
    local best, note = meilleure_vue(tete, if arrive then LIEU[4] else cam_cap)
    C, D = p, { -sin(best), cos(best), 0 }
    L = { cos(best), sin(best), 0 }
    refus, fait, gens, gens_t, plan_i, figurant = false, {}, {}, 0, 0, nil
    chap = R.chapitre
    creer_flotte()
    creer_lasers()
    if chap == 2 then
        Ch2.creer()
        Ch2.demander_gens()
    end
    regard = objet("tir")
    etat, t = "charge", 0
    vise.log(string.format("ovni: lancement chapitre %d, %d soucoupes, vue %.1f", chap, #flotte, note))
end
local function fin_voyage()
    local moi = joueur()
    call("STREAMING::LOAD_SCENE_STOP", "->")
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", moi, false)
    call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", moi, false)
    controle(true)
end
Ch2.fin_voyage = fin_voyage
local function voyager()
    local moi = joueur()
    if t < 0.7 then
        return
    end
    if une_fois("part", 0.7) then
        call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", moi, false, false) -- meme en voiture ou a couvert
        if Ch2.retour ~= nil and Ch2.retour.v ~= nil then
            -- le jeu efface une voiture laissee trop loin : elle vient avec nous, cachee sous la piste
            call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", Ch2.retour.v, true)
            call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", Ch2.retour.v, LIEU[1], LIEU[2], LIEU[3] - 30, false, false, false, 0.0)
        end
        call("STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", LIEU[1], LIEU[2], LIEU[3])
        call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", moi, LIEU[1], LIEU[2], LIEU[3] + 1.0, false, false, false, 0.0)
        call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", moi, true)
        call("STREAMING::LOAD_SCENE_START_SPHERE", "v3,f32,i32->b", LIEU[1], LIEU[2], LIEU[3], 90.0, 0)
        return
    end
    local z = sol(LIEU[1], LIEU[2], LIEU[3] + 3)
    local _, charge = call("STREAMING::IS_LOAD_SCENE_LOADED", "->b")
    if t < 3 or ((z == nil or charge ~= true) and t < 14) then
        return
    end
    vise.log(string.format("ovni: voyage de %.1f s, sol %s, decor %s", t, tostring(z), tostring(charge)))
    fin_voyage()
    if z == nil then
        Ch2.rentrer(false)
        dire(T("Le décor met trop de temps à charger. Réessaie.", "The area takes too long to load. Try again."))
        return
    end
    call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", moi, LIEU[1], LIEU[2], z + 1.0, false, false, false, 0.0)
    call("ENTITY::SET_ENTITY_HEADING", "h,f32->", moi, LIEU[4])
    etat = "rien"
    lancer(true)
    if etat == "rien" then
        Ch2.rentrer(false)
    end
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
    etat, t, noir_but = "film", 0, 0
    call("PLAYER::CLEAR_PLAYER_WANTED_LEVEL", "h->", joueur())
    call("PLAYER::SET_POLICE_IGNORE_PLAYER", "h,b->", joueur(), true) -- la police a mieux a faire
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
    if chap == 2 then -- les vaisseaux sont deja la
        t_fin = 60
        mere.p = mere.chez
        for _, o in flotte do
            o.t0, o.d, o.p = -20, 1, table.clone(o.chez)
        end
        Ch2.preparer(moi)
        musique("intro4", 1.0)
    else
        preparer_plans(moi)
        musique("arrivee", 1.0)
    end
end
function Ch2.placer_voiture(d: any)
    if d.v ~= nil and d.vp ~= nil and alive(d.v) then
        call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", d.v, d.vp[1], d.vp[2], d.vp[3] + 0.1, false, false, false, 0.0)
        call("ENTITY::SET_ENTITY_HEADING", "h,f32->", d.v, d.vc)
    end
end
function Ch2.reprendre_voiture(d: any)
    if d.v == nil or not alive(d.v) then
        return
    end
    Ch2.placer_voiture(d)
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", d.v, false)
    call("VEHICLE::SET_VEHICLE_ON_GROUND_PROPERLY", "h,b->b", d.v, true)
    if d.v_libre then
        call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", d.v, false, false)
    end
end
function Ch2.rentrer(suite: boolean): boolean -- fondu au noir, puis la ou etait le joueur ; suite : l'invasion continue
    if Ch2.retour == nil or etat == "retour" then
        return Ch2.retour ~= nil
    end
    if etat == "film" and t < t_fin then
        silence()
    end
    Ch2.suite = suite
    etat, t, noir_but, fait.ret, fait.ret2 = "retour", 0, 1, nil, nil
    return true
end
function Ch2.revenir()
    local d, moi = Ch2.retour, joueur()
    if noir < 1 and t < 2 then
        return
    end
    if une_fois("ret", 0) then
        course = -1
        controle(false)
        if cam ~= nil then -- la camera du film reste, collee au sol : si l'ecran noir saute une image, rien ne se voit
            call("CAMERA::SET_CAM_COORD", "i32,v3,b->", cam, LIEU[1], LIEU[2], LIEU[3] - 0.15, true)
            call("CAMERA::SET_CAM_ROT", "i32,v3,i32,b->", cam, -pi / 2, 0.0, 0.0, 2, true)
        end
        Ch2.vider()
        cacher_rayons()
        gros = nil
        call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", moi, true)
        call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", moi, false, false)
        call("STREAMING::LOAD_SCENE_STOP", "->")
        call("STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", d.p[1], d.p[2], d.p[3])
        call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", moi, d.p[1], d.p[2], d.p[3] + 1, false, false, false, 0.0)
        call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", moi, true)
        Ch2.placer_voiture(d)
        call("STREAMING::LOAD_SCENE_START_SPHERE", "v3,f32,i32->b", d.p[1], d.p[2], d.p[3], 90.0, 0)
        t = 0
        return
    end
    local z = sol(d.p[1], d.p[2], d.p[3] + 2)
    local _, charge = call("STREAMING::IS_LOAD_SCENE_LOADED", "->b")
    if t < 2.5 or ((z == nil or charge ~= true) and t < 14) then
        return
    end
    if fait.ret2 == nil then -- la vue du joueur revient derriere le noir, une seconde avant la fin
        fait.ret2 = true
        d.vue = t
        rendre_la_main()
        controle(false)
        call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", moi, true)
    end
    if t < d.vue + 0.8 then
        return
    end
    vise.log(string.format("ovni: retour en %.1f s, sol %s, decor %s, voiture %s", t, tostring(z), tostring(charge), tostring(d.v ~= nil and alive(d.v))))
    Ch2.fin_voyage()
    call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", moi, d.p[1], d.p[2], (z or d.p[3]) + 1, false, false, false, 0.0)
    call("ENTITY::SET_ENTITY_HEADING", "h,f32->", moi, d.cap)
    Ch2.reprendre_voiture(d)
    if d.v ~= nil and alive(d.v) then
        call("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", moi, d.v, -1)
    end
    Ch2.retour, noir_but = nil, 0
    Ch2.noter(nil)
    if not Ch2.suite then
        tout_arreter("retour")
        return
    end
    -- la flotte se remet en place au-dessus de la ville
    C = { d.p[1], d.p[2], (z or d.p[3]) + 1 }
    local avant = math.atan2(D[1], D[2])
    local best = meilleure_vue(add(C, { 0, 0, 2.4 }, 1), d.cap)
    D, L = { -sin(best), cos(best), 0 }, { cos(best), sin(best), 0 }
    local tour = math.atan2(D[1], D[2]) - avant
    mere.chez = add(add(C, D, 210), { 0, 0, 220 }, 1)
    for _, o in flotte do
        o.ang += tour
        o.chez = { C[1] + sin(o.ang) * o.ray, C[2] + cos(o.ang) * o.ray, C[3] + o.haut }
    end
    dernier = add(C, D, 60)
    t = 0
    Ch2.en_ville()
end
local function commencer_guerre()
    if etat == "film" and chap == 2 and Ch2.rentrer(true) then
        return
    end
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
    if chap == 2 then
        Ch2.debut_guerre()
        rayon_t = 22
        dire(T("Ils te traquent ! Prends une arme ou cours. Touche " .. Kiki.nom .. " : menu, pour arrêter.", "They are hunting you! Grab a gun or run. Key " .. Kiki.nom .. ": menu, to stop."), 7)
    else
        dire(T("Survis ! Touche " .. Kiki.nom .. " : menu, pour arrêter l'invasion.", "Survive! Key " .. Kiki.nom .. ": menu, to stop the invasion."))
    end
end
function Ch2.en_ville()
    commencer_guerre()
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
        if chap == 2 then
            Ch2.partir()
        end
        cacher_rayons()
        gros = nil
        silence()
        musique("fin", 0.8)
        rendre_les_gens()
    elseif etat == "charge" and not Ch2.rentrer(false) then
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
        Ch2.oublie(dt)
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

    if etat == "voyage" then
        voyager()
        return
    elseif etat == "retour" then
        Ch2.revenir()
        return
    end
    if etat == "charge" then
        local n = charger(dt)
        if chap == 2 then
            Ch2.gens_prets()
            Ch2.scene_pas()
        end
        if n == #objets then
            vise.log(string.format("ovni: %d objets en %.1f s", n, t))
            commencer_film()
        elseif t > 60 then
            vise.log(string.format("ovni: %d objets sur %d, trop long", n, #objets))
            dire(T("Chargement trop long. Relance le jeu puis réessaie.", "Loading took too long. Restart the game and try again."))
            if not Ch2.rentrer(false) then
                tout_arreter("chargement")
            end
        end
        return
    end

    if etat == "film" and chap == 2 then
        voler_film(dt)
        mere.rot += dt * 0.012
        voler_mere()
        if une_fois("eclair1", 1.0) or une_fois("eclair2", 3.4) then
            call("MISC::FORCE_LIGHTNING_FLASH", "->")
        end
        if une_fois("voix", 40.7) then
            musique(if R.langue == 1 then "voix2_fr" else "voix2_en", 1.4)
        end
        soustitre = ""
        for _, v in VOIX2 do
            local a, b, f, e = v[1], v[2], v[3], v[4]
            if t >= a and t < b then
                soustitre = if R.langue == 1 then f else e
            end
        end
        if t < 17.3 then
            gens_regardent(dt)
        else
            gens_fuient(dt)
        end
        if une_fois("course", t_fin - 2.9) then
            local moi = joueur()
            call("TASK::TASK_CLEAR_LOOK_AT", "h->", moi)
            call("TASK::CLEAR_PED_TASKS", "h,b->", moi, true)
            call("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", moi, abri[1], abri[2], abri[3], 3.0, string.rep("\0", 16), false, 0, 0.0)
            course = 0
        end
        if course >= 0 then
            course += dt
        end
        Ch2.film(dt)
        avancer_tirs(dt)
        eclairer()
        if t >= t_fin - 0.55 then
            noir_but = 1
        end
        if t >= t_fin then
            commencer_guerre()
        else
            camera(dt)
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
            tir_t = CADENCE[R.taille] * hasard(0.4, 1.6) * (if chap == 2 then 4 else 1)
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
            rayon_t = hasard(9, 16) * (if chap == 2 then 2 else 1)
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
        if chap == 2 then
            Ch2.guerre(dt)
        end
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
        if chap == 2 then
            Ch2.depart(dt)
        end
        avancer_tirs(dt)
        eclairer()
        if t > 9 then
            tout_arreter("invasion repoussee")
            Kiki.fin(chap)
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
    -- le chapitre 3 vit dans son propre fichier (invasion_ch3.luau) ; ici on ne fait que le lien avec le menu
    local X3: any = (vise :: any).exports
    local c3 = { la = false, etat = "rien", finis = nil } :: any
    local c2, c2_t = false, 0.0
    if type(X3) == "table" then
        X3.provide("ovni.base", function() return 3 end) -- les chapitres 2 et 3 verifient que le chapitre 1 est la
    end
    local function voir2(dt: number)
        c2_t -= dt
        if not c2 and c2_t <= 0 and vise.native.available() then
            c2_t = 2.0
            c2 = a_ch2()
        end
    end
    local function voir3()
        c3.la = type(X3) == "table" and X3.has("ovni3.etat")
        local ok, q = false, nil :: any
        if c3.la then
            ok, q = pcall(X3.call, "ovni3.etat", R.langue)
        end
        if not ok or type(q) ~= "table" then
            c3.la, c3.etat, c3.finis = false, "rien", nil
            return
        end
        c3.etat = q.etat
        if c3.finis ~= nil and q.finis > c3.finis then
            Kiki.fin(3)
        end
        c3.finis = q.finis
    end
    local function agir3(id: string)
        if c3.la then
            pcall(X3.call, "ovni3.agir", id)
        end
    end
    local fini, dernier = 0, 0 -- chapitres termines : le menu montre le suivant
    pcall(function()
        local f = vise.storage.get("fini")
        if type(f) == "number" and f >= 1 and f <= 3 and f % 1 == 0 then
            dernier, fini = f, 1
        end
    end)
    Kiki.fiche = {
        rubrique = "chapitres", titre = "Invasion", chapitres = function() return if c3.la then 3 elseif c2 then 2 else 1 end,
        etat = function() return if c3.etat ~= "rien" then c3.etat elseif etat == "voyage" or etat == "retour" then "charge" else etat end,
        en_cours = function() return if c3.etat ~= "rien" then 3 else chap end,
        fini = function() return fini end,
        dernier = function() return dernier end,
    }
    Kiki.fin = function(n: number)
        fini, dernier = fini + 1, n
        pcall(vise.storage.set, "fini", n)
        dire(if n == 1 and not c2 or n == 2 and not c3.la then T("Chapitre " .. n .. " terminé. Le chapitre " .. (n + 1) .. " est sur gta6-mods.fr.", "Chapter " .. n .. " complete. Chapter " .. (n + 1) .. " is on gta6-mods.fr.")
            elseif n < 3 then T("Chapitre " .. n .. " terminé. Le chapitre " .. (n + 1) .. " t'attend : touche " .. Kiki.nom .. ".", "Chapter " .. n .. " complete. Chapter " .. (n + 1) .. " awaits: key " .. Kiki.nom .. ".")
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
        if n == 3 then
            if etat == "rien" then
                agir3("lancer")
            end
        elseif etat == "rien" and c3.etat == "rien" then
            R.chapitre = if n == 2 then 2 else 1
            vise.storage.set("reglages", R)
            lancer()
        end
    end
    Kiki.agir.passer = function()
        agir3("passer")
        if etat == "film" then
            commencer_guerre()
        end
    end
    Kiki.agir.arreter = function(n: any)
        if c3.etat ~= "rien" then
            agir3("arreter")
        else
            arreter(n)
        end
    end
    Kiki.agir.effacer = function()
        agir3("arreter")
        if etat == "guerre" or etat == "depart" or not Ch2.rentrer(false) then
            tout_arreter("menu")
        end
    end
    local attente, accueil = 0.0, false
    vise.on_tick(function(dt: number)
        local I = vise.input
        Kiki.vivre(dt)
        R.langue = Kiki.langue
        voir2(dt)
        voir3()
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
        noir = math.clamp(noir + (if noir_but == 1 then dt * 1.8 else -dt * 0.9), 0, 1)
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
        if noir > 0 then
            D2.rect(0, 0, w, h, { 0, 0, 0, doux(noir) })
            if noir_but == 1 and noir >= 1 then
                centre(T("CHARGEMENT…", "LOADING…"), h * 0.86, 28, 0.6)
            end
        end
        if bandes > 0 then -- bandes de cinema
            local e = h * 0.105 * doux(bandes)
            D2.rect(0, 0, w, e, { 0, 0, 0, 1 })
            D2.rect(0, h - e, w, e + 1, { 0, 0, 0, 1 })
            if soustitre ~= "" then
                centre(soustitre, h - e - 66, 38, 1)
            end
        end
        if etat == "film" and chap == 2 and t > 0.8 and t < 4.4 then -- titre
            local a = min(1, (t - 0.8) * 2, (4.4 - t) * 2)
            centre(T("CHAPITRE 2", "CHAPTER 2"), h * 0.40, 84, a)
            centre(T("LA TRAQUE", "THE HUNT"), h * 0.40 + 96, 40, a)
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
vise.log("ovni: V1.3 prete")
