//
// Copyright (c) Uladzislau Nikalayevich <thenormalnij@gmail.com>. All rights reserved.
// Licensed under the MIT license. See LICENSE file in the project root for details.
//

#include "HookTable.h"

namespace {
struct SymbolEntry {
    const char *Name;
    size_t HookTable::*Member;
};

const SymbolEntry g_Symbols[] = {
    {"sgg::PlayerManager::Instance", &HookTable::PlayerManager_Instance},
    {"sgg::PlayerManager::AddPlayer", &HookTable::PlayerManager_AddPlayer},
    {"sgg::PlayerManager::AssignController", &HookTable::PlayerManager_AssignController},
    {"sgg::Player::Player", &HookTable::Player_Player},
    {"sgg::PlayerUnit::PlayerUnit", &HookTable::PlayerUnit_PlayerUnit},
    {"sgg::UnitManager::ENTITY_MANAGER", &HookTable::UnitManager_ENTITY_MANAGER},
    {"sgg::UnitManager::Add", &HookTable::UnitManager_Add},
    {"sgg::UnitManager::Get", &HookTable::UnitManager_Get},
    {"sgg::UnitManager::CreatePlayerUnit", &HookTable::UnitManager_CreatePlayerUnit},
    {"sgg::Unit::Delete", &HookTable::Unit_Delete},
    {"sgg::Interact::Use", &HookTable::Interact_Use},
    {"sgg::World::Instance", &HookTable::World_Instance},
    {"sgg::World::GetActiveThing", &HookTable::World_GetActiveThing},
    {"sgg::GameDataManager::GetUnitData", &HookTable::GameDataManager_GetUnitData},
    {"getGamePadNameForIndex", &HookTable::getGamePadNameForIndex},
};
} // namespace

static HookTable g_HookTable{};

HookTable& HookTable::Instance() {
    return g_HookTable;
}

void HookTable::Init(IModApi::GetSymbolAddress_t GetSymbolAddress) {
    *this = HookTable{};

    if (!GetSymbolAddress)
        return;

    for (const auto &symbol : g_Symbols) {
        this->*symbol.Member = GetSymbolAddress(symbol.Name);
    }
}

const char *HookTable::FirstMissingSymbol() const {
    for (const auto &symbol : g_Symbols) {
        if (!(this->*symbol.Member))
            return symbol.Name;
    }
    return nullptr;
}
