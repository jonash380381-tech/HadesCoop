//
// Copyright (c) Uladzislau Nikalayevich <thenormalnij@gmail.com>. All rights reserved.
// Licensed under the MIT license. See LICENSE file in the project root for details.
//

#include "PlayerManagerExtension.h"
#include "../interface/PlayerManager.h"

bool PlayerManagerExtension::AssignGamepad(size_t playerIndex, uint8_t gamepadIndex) {
    auto *player = GetPlayer(playerIndex);

    if (!player)
        return false;

    auto *input = GetInput(player->GetControllerIndex());

    if (!input)
        return false;

    input->SetGamepadId(gamepadIndex);

    return true;
}

uint8_t PlayerManagerExtension::GetGamepad(size_t playerIndex) {
    auto *player = GetPlayer(playerIndex);

    if (!player)
        return -1;

    auto *input = GetInput(player->GetControllerIndex());

    if (!input)
        return -1;

    return input->GetGamepadId();
}

bool PlayerManagerExtension::AssignController(SGG::Player *player, uint8_t ccontroler) {
    auto *instance = SGG::PlayerManager::Instance();
    if (!instance)
        return false;
    instance->AssignController(player, ccontroler);
    return false;
}

bool PlayerManagerExtension::HasPlayer(size_t index) {
    return GetPlayer(index) != nullptr;
}

// The game has no verified symbol to remove a player. Do not call delete on a
// player made by the game: the game allocates it, so the mod must not free it.
// Clear the slot only. The small Player object leaks on leave (WP11).
void PlayerManagerExtension::RemovePlayer(size_t index) {
    auto *instance = SGG::PlayerManager::Instance();
    if (!instance)
        return;

    if (index < instance->m_palyers.size())
        instance->m_palyers[index] = nullptr;
}

SGG::Player *PlayerManagerExtension::CreatePlayer(size_t index) {
    auto *instance = SGG::PlayerManager::Instance();
    if (!instance)
        return nullptr;

    if (index >= MAX_PLAYERS)
        return nullptr;

    // This struct has size 2 in the game
    if (instance->m_palyers.size() <= index)
        return nullptr;

    if (instance->m_palyers[index] != nullptr)
        return nullptr;

    uint8_t controller = 1;

    auto player = instance->AddPlayer(index);
    if (!player)
        return nullptr;

    AssignController(player, controller);

    return player;
}

SGG::Player *PlayerManagerExtension::GetPlayer(size_t index) {
    auto *instance = SGG::PlayerManager::Instance();
    if (!instance)
        return nullptr;
    return instance->GetPlayer(index);
}
SGG::InputHandler *PlayerManagerExtension::GetInput(size_t index) {
    auto *instance = SGG::PlayerManager::Instance();

    if (index >= instance->m_inputMethods.size())
        return nullptr;

    return instance->m_inputMethods[index];
};

size_t PlayerManagerExtension::GetPlayersCount() const noexcept {
    auto *instance = SGG::PlayerManager::Instance();
    if (!instance)
        return 0;
    size_t size = 0;
    for (auto *player : instance->m_palyers)
        if (player)
            size++;

    return size;
}
