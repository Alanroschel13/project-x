#include "../Source/Aether/Stage.h"
#include <cassert>
#include <iostream>

int main()
{
    Aether::Profile p;
    assert(!p.Restore(1,0,1,0));
    assert(p.Restore(1,200,2,2));
    assert(!p.Restore(2,200,1,1));
    assert(!p.Restore(1,-1,0,0));
    assert(!p.Restore(1,901,0,0));
    assert(!p.Restore(1,200,-1,0));
    assert(!p.Restore(1,200,0,3));
    assert(p.xp==200 && p.MaxHP()==130 && p.Power()==8);
    p.Award(10000);
    assert(p.Rank()==10 && p.xp==900);
    Aether::Stage stage;
    stage.Camp(p);
    stage.Tick(.01f,0,0,false,false);
    stage.Tick(.01f,0,0,true,false);
    assert(stage.fight.health==165 && stage.fight.power==15);
    stage.fight.x=stage.fight.enemy;
    stage.fight.boss=20;
    stage.profile.xp=200;
    stage.Tick(.01f,0,0,false,false,0);
    assert(stage.profile.xp==220);
    for(int i=0;i<500;i++) stage.Tick(.01f,0,0,false,false,0);
    assert(stage.profile.xp==220);

    Aether::Duel d;
    assert(!d.Use(-1) && !d.Use(4));
    assert(!d.Use(0) && !d.Use(2) && d.rage==30);
    d.x=d.enemy;
    assert(!d.Use(3));
    d.rage=100;
    assert(d.Use(0) && d.boss==126 && !d.Use(0));
    d.strike=.01f;
    assert(d.Use(1));
    d.Step(.02f,0,false,false);
    assert(d.health==100);
    d.health=90;
    assert(d.Use(2) && d.health==100);
    assert(d.Use(3) && d.boss==71 && d.rage==0);
    for(int i=0;i<250;i++) d.Step(.01f,0,false,false);
    assert(d.health==65 && d.cooldown[0]==0 && d.guard==0);
    d.Step(.01f,0,true,false);
    assert(d.rage==10);
    std::cout<<"OK - perfil, equipamentos, XP unica, furia e habilidades\n";
}
