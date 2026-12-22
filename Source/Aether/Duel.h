#pragma once
#include <algorithm>
#include <cmath>

namespace Aether
{
struct Duel
{
    int health = 100, boss = 150, combo = 0;
    float x = 150, enemy = 600, delay = 0, strike = 2, dodge = 0;
    bool Finished() const { return health <= 0 || boss <= 0; }
    bool Enraged() const { return boss <= 75; }

    void Step(float dt, float axis, bool attack, bool evade)
    {
        if (Finished()) return;
        delay -= dt;
        dodge -= dt;
        strike -= dt;
        if (evade && dodge <= 0) dodge = 1.2f;
        const bool rolling = dodge > 0.9f;
        x = std::clamp(x + axis * dt * (rolling ? 480.f : 230.f), 25.f, 775.f);
        if (delay < -0.6f) combo = 0;
        if (attack && !rolling && delay <= 0)
        {
            combo = combo % 3 + 1;
            delay = combo == 3 ? 0.48f : 0.25f;
            if (std::abs(enemy-x) <= 110)
                boss = std::max(0, boss - (combo == 3 ? 26 : 12));
        }
        if (boss == 0) return;
        if (strike > 0.55f && std::abs(enemy-x) > 60)
            enemy += (enemy > x ? -1.f : 1.f) * dt * (Enraged() ? 150 : 95);
        if (strike <= 0)
        {
            if (!rolling && std::abs(enemy-x) <= 95)
                health = std::max(0, health - (Enraged() ? 35 : 20));
            strike = Enraged() ? 1.15f : 1.8f;
        }
    }
};
}
