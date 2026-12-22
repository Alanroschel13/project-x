#pragma once
#include <algorithm>

namespace Aether
{
struct Profile
{
    static constexpr int Limit=900;
    int xp=0, weapon=0, armor=0;
    int Rank() const { return 1+xp/100; }
    int Available() const { return std::min(3, Rank()); }
    int MaxHP() const { return 100+5*(Rank()-1)+armor*10; }
    int Power() const { return Rank()-1+weapon*3; }
    void Award(int amount) { xp+=std::clamp(amount,0,Limit-xp); }
    bool Restore(int version,int points,int blade,int coat)
    {
        if (version!=1 || points<0 || points>Limit) return false;
        const Profile candidate{points,blade,coat};
        if (blade<0 || coat<0 || blade>=candidate.Available() || coat>=candidate.Available()) return false;
        *this=candidate;
        return true;
    }
};
}
