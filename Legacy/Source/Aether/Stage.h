#pragma once
#include "Duel.h"
#include "Profile.h"

namespace Aether
{
struct Stage
{
    Duel fight;
    Profile profile;
    static constexpr int Rewards[] = {0,20,25,25,40,90};
    void Camp(Profile data)
    {
        *this=Stage{};
        profile=data;
        fight.health=fight.maxHP=profile.MaxHP();
        fight.power=profile.Power();
    }
    int wave = 0;
    bool released = false;
    float elapsed = 0;
    static constexpr int Life[] = {0,35,50,40,85,150};
    bool Won() const { return wave==5 && fight.boss==0; }
    bool Lost() const { return fight.health==0; }
    bool Waiting() const { return wave==0 || fight.Finished(); }

    void Tick(float seconds, float horizontal, float vertical, bool attack, bool evade, int skill=-1)
    {
        if (Waiting())
        {
            if (!attack) released=true;
            if (!released || !attack) return;
            released=false;
            if (Won() || Lost()) { Camp(profile); return; }
            ++wave;
            const int life=std::min(profile.MaxHP(),fight.health+20);
            fight=Duel{};
            fight.health=life;
            fight.maxHP=profile.MaxHP();
            fight.power=profile.Power();
            fight.boss=Life[wave];
            fight.finalBoss=wave==5;
            fight.speed=wave==3 ? 165.f : 95.f;
            fight.damage=wave==4 ? 28 : 20;
            elapsed=0;
            return;
        }
        fight.Use(skill);
        constexpr float Step=1.f/120;
        elapsed+=std::clamp(seconds,0.f,0.1f);
        while (elapsed>=Step && !fight.Finished())
        {
            fight.Step(Step,horizontal,attack,evade,vertical);
            elapsed-=Step;
        }
        if (fight.boss==0) profile.Award(Rewards[wave]);
    }
};
}
