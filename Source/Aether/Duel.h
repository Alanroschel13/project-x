#pragma once
#include <algorithm>
#include <cmath>

namespace Aether
{
struct Duel
{
    int health = 100, boss = 150, combo = 0;
    float x = 150, enemy = 600, delay = 0, strike = 2, dodge = 0;
    float y = 180, enemyY = 180, speed = 95;
    int damage = 20, power = 0, rage = 30, maxHP = 100;
    float guard = 0, cooldown[4]{};
    static constexpr int Cost[] = {15,20,25,40};
    static constexpr float Recovery[] = {2,4,6,5};

    bool Use(int index)
    {
        if (index<0 || index>=4 || Finished() || cooldown[index]>0 ||
            rage<Cost[index] || dodge>0.9f) return false;
        const float range=Distance();
        if ((index==0 && range>175) || (index==2 && health==maxHP) ||
            (index==3 && range>125)) return false;
        rage-=Cost[index];
        cooldown[index]=Recovery[index];
        switch(index)
        {
            case 0: boss=std::max(0,boss-24-power); break;
            case 1: guard=1.5f; break;
            case 2: health=std::min(maxHP,health+30); break;
            case 3: boss=std::max(0,boss-55-power); break;
        }
        return true;
    }
    bool finalBoss = true;
    float Distance() const { return std::hypot(x-enemy,y-enemyY); }
    bool Finished() const { return health <= 0 || boss <= 0; }
    bool Enraged() const { return finalBoss && boss <= 75; }

    void Step(float dt, float axis, bool attack, bool evade, float vertical = 0)
    {
        if (Finished()) return;
        guard=std::max(0.f,guard-dt);
        for (float& timer:cooldown) timer=std::max(0.f,timer-dt);
        delay -= dt;
        dodge -= dt;
        strike -= dt;
        if (evade && dodge <= 0) dodge = 1.2f;
        const bool rolling = dodge > 0.9f;
        const float travel = dt * (rolling ? 480.f : 230.f) / std::max(1.f,std::hypot(axis,vertical));
        y = std::clamp(y + vertical * travel, 100.f, 250.f);
        x = std::clamp(x + axis * travel, 25.f, 775.f);
        if (delay < -0.6f) combo = 0;
        if (attack && !rolling && delay <= 0)
        {
            combo = combo % 3 + 1;
            delay = combo == 3 ? 0.48f : 0.25f;
            if (Distance() <= 110)
            {
                boss = std::max(0, boss - (combo == 3 ? 26 : 12) - power);
                rage = std::min(100,rage+10);
            }
        }
        if (boss == 0) return;
        if (strike > 0.55f && Distance() > 60)
        {
            const float scale = dt * (Enraged() ? 150.f : speed) / Distance();
            enemy += (x-enemy)*scale;
            enemyY += (y-enemyY)*scale;
        }
        if (strike <= 0)
        {
            if (!rolling && guard<=0 && Distance() <= 95)
                health = std::max(0, health - (Enraged() ? 35 : damage));
            strike = Enraged() ? 1.15f : 1.8f;
        }
    }
};
}
