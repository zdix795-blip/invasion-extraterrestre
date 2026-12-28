-- INVASION EXTRATERRESTRE, chapitre 2 : La Traque (GTA VI, VISE)
-- Les pieces 3D et les textures sont dans le dossier mods ; le script qui les anime est dans "Invasion extraterrestre" (chapitre 1), obligatoire.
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
            vise.log("C2: il manque Invasion extraterrestre V1.3")
            pcall((vise :: any).subtitle.show, "Invasion - chapitre 2: install \"Invasion extraterrestre\" V1.3 (gta6-mods.fr) / installe « Invasion extraterrestre » V1.3 (gta6-mods.fr)", 15000)
        end
    end)
end
vise.log("C2 pret")
