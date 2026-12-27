//
// Copyright (c) Uladzislau Nikalayevich <thenormalnij@gmail.com>. All rights reserved.
// Licensed under the MIT license. See LICENSE file in the project root for details.
//

#include "pch.h"

#include <cstdio>
#include <string>

#include "../include/HadesModApi.h"
#include "CoopContext.h"
#include "HookTable.h"

static void ReportLoadError(const char *message) {
    std::fprintf(stderr, "%s\n", message);
    OutputDebugStringA(message);
    OutputDebugStringA("\n");
    MessageBoxA(nullptr, message, "Hades Co-op Mod", MB_OK | MB_ICONERROR);
}

HADES_MOD_API void _cdecl HadesModLuaCreated(lua_State *luaState) {
    if (!HookTable::Instance().IsValid())
        return;

    CoopContext::GetInstance()->InitLua(luaState);
};

HADES_MOD_API bool _cdecl HadesModInit(const IModApi *modApi) {
    if (!modApi || modApi->version < MOD_API_VERSION) {
        ReportLoadError("Hades Co-op Mod: the mod loader API version is not supported. Update the mod or the mod loader.");
        return false;
    }

    if (!modApi->GetSymbolAddress) {
        ReportLoadError("Hades Co-op Mod: the mod loader did not provide a symbol lookup function. Update the mod or the mod loader.");
        return false;
    }

    HookTable &hooks = HookTable::Instance();
    hooks.Init(modApi->GetSymbolAddress);

    if (const char *missingSymbol = hooks.FirstMissingSymbol()) {
        std::string message = "Hades Co-op Mod: this Hades build is not supported. Required game code was not found: ";
        message += missingSymbol;
        message += ". Update the mod, or check your Hades game version. The mod was not loaded.";
        ReportLoadError(message.c_str());
        return false;
    }

    return true;
};

HADES_MOD_API bool _cdecl HadesModStart() { return true; };

HADES_MOD_API bool _cdecl HadesModStop() { return true; };
