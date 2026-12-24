namespace Freixo
{
    public enum Seal { Neutral, Light, Shadow }
    public sealed class Opening
    {
        public static readonly string[] Art={"freixo","veyr","generais","ruinas","selo","veyr"};
        public static readonly string[] Lines={
            "Você cresceu em Freixo. Ao cair da tarde, o sino da vila cantava o nome de cada morador.",
            "Hoje, um estranho respondeu ao sino. Veyr ergueu um diapasão e ordenou o cerco.",
            "Brasa rompeu a paliçada. Oren partiu a ponte. Mael ateou fogo aos telhados e Nerez cobriu a fuga com névoa.",
            "Sob as pedras, uma criança chamou por você. Ao estender a mão, você sentiu o tempo parar.",
            "Uma divindade dormia sob o seu selo. A laje se ergueu. A criança escapou. Como você usará o poder que despertou?",
            "Nas mãos de Veyr, o sino pronunciou o seu nome. “Encontrei você.”"
        };
        public int Frame {get; private set;}
        public Seal Choice {get; private set;}
        public bool Deciding => Frame==4;
        public bool Done => Frame==Art.Length;
        public Opening(int saved) { Choice=saved==1?Seal.Light:saved==2?Seal.Shadow:Seal.Neutral; }
        public void Advance() { if(!Done && !Deciding) Frame++; }
        public void Decide(Seal value)
        {
            if(!Deciding || (value!=Seal.Light && value!=Seal.Shadow)) return;
            Choice=value;
            Frame++;
        }
        public void Skip() { Frame=Art.Length; }
    }
}
