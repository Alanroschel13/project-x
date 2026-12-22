#include "../Source/Aether/Duel.h"
#include <cassert>
int main()
{
    Aether::Duel d;
    d.Step(.01f,0,true,false);
    assert(d.boss==150);
    d={};
    d.enemy=d.x+60;
    for(int i=0;i<65;i++) d.Step(.01f,0,true,false);
    assert(d.combo==3 && d.boss==100);
    for(int i=0;i<150;i++) d.Step(.01f,0,false,false);
    assert(!d.combo && d.health==80);
    d={};
    d.enemy=d.x+60;
    d.strike=.01f;
    d.Step(.02f,0,false,true);
    assert(d.health==100);
    d.boss=75;
    d.strike=.01f;
    d.Step(.4f,0,false,true);
    assert(d.Enraged() && d.health==65);
    for(int fps : {30,60})
    {
        d={};
        for(int i=0;i<fps*15;i++) d.Step(1.f/fps,0,false,false);
        assert(d.health==0 && d.boss==150);
        d={};
        for(int i=0;i<fps*10;i++) d.Step(1.f/fps,d.x<450?1.f:0.f,true,false);
        assert(d.boss==0 && d.health>0);
    }
}
