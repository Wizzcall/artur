// Lanceur minimal de tests Luau (hors Roblox).
// Fournit au script de test :
//   __readfile(chemin)            -> contenu du fichier
//   __load(code, nom, env)        -> fonction compilée avec l'environnement "env" (simulations Roblox)
use mlua::prelude::*;

fn main() -> LuaResult<()> {
    let path = std::env::args().nth(1).expect("usage: luau-test-runner <script.luau>");
    let lua = Lua::new();
    let readfile = lua.create_function(|_, p: String| {
        std::fs::read_to_string(&p).map_err(|e| LuaError::RuntimeError(format!("{}: {}", p, e)))
    })?;
    lua.globals().set("__readfile", readfile)?;
    let load = lua.create_function(|lua, (code, name, env): (String, String, LuaTable)| {
        lua.load(&code).set_name(name).set_environment(env).into_function()
    })?;
    lua.globals().set("__load", load)?;
    let code = std::fs::read_to_string(&path).expect("lecture du script");
    lua.load(&code).set_name(path).exec()
}
