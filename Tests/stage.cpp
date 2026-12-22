#include "../Source/Aether/Stage.h"
#include <cassert>
#include <iostream>

int main()
{
    Aether::Duel hero;
    hero.Step(.1f,1,false,false,1);
    assert(std::abs(std::hypot(hero.x-150,hero.y-180)-23)<.001f);
    hero.x=hero.enemy;
    hero.y=100;
    hero.enemyY=250;
    hero.Step(.01f,0,true,false);
    assert(hero.boss==150);

    for (int fps : {30,60,120})
    {
        Aether::Stage stage;
        const float dt=1.f/fps;
        auto tick=[&](bool attack){stage.Tick(dt,0,0,attack,false);};
        auto advance=[&](){tick(false); tick(true);};
        tick(true);
        assert(stage.wave==0);
        for (int n=1;n<=5;++n)
        {
            advance();
            assert(stage.wave==n && stage.fight.boss==stage.Life[n]);
            assert(stage.fight.finalBoss==(n==5));
            for(int frame=0;frame<fps*15 && !stage.Waiting();++frame)
                stage.Tick(dt,stage.fight.x<450?1:0,0,true,false);
            assert(stage.fight.boss==0 && !stage.Lost());
            tick(true);
            assert(stage.wave==n && stage.Won()==(n==5));
        }
        advance();
        assert(stage.wave==0 && !stage.Won());
        assert(stage.profile.xp==200 && stage.profile.Rank()==3);
        advance();
        for(int i=0;i<fps*20;++i) tick(false);
        assert(stage.Lost());
        advance();
        assert(stage.wave==0 && stage.fight.health==stage.profile.MaxHP());
        std::cout<<"OK - fase, vitoria e derrota a "<<fps<<" FPS simulados\n";
    }
}
