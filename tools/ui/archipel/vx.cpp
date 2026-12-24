// Moteur de rendu voxel (décors des maquettes)
#include <cstdio>
#include <cstdlib>
#include <cstdint>
#include <cmath>
#include <cstring>
#include <vector>
#include <string>
#include <functional>
#include <algorithm>
using namespace std;
struct V{float x,y,z;V(float a=0,float b=0,float c=0):x(a),y(b),z(c){}};
V operator+(V a,V b){return V(a.x+b.x,a.y+b.y,a.z+b.z);}V operator-(V a,V b){return V(a.x-b.x,a.y-b.y,a.z-b.z);}
V operator*(V a,float s){return V(a.x*s,a.y*s,a.z*s);}V operator*(V a,V b){return V(a.x*b.x,a.y*b.y,a.z*b.z);}
float dot(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;}V norm(V a){return a*(1/sqrtf(dot(a,a)));}
V cross(V a,V b){return V(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x);}
V mix(V a,V b,float t){return a*(1-t)+b*t;}
V hex(int h){V c(((h>>16)&255)/255.f,((h>>8)&255)/255.f,(h&255)/255.f);return V(powf(c.x,2.2),powf(c.y,2.2),powf(c.z,2.2));}
int W,H,D,NOH=0;vector<uint32_t>G;
bool in(int x,int y,int z){return x>=0&&y>=0&&z>=0&&x<W&&y<H&&z<D;}
uint32_t at(int x,int y,int z){return in(x,y,z)?G[((size_t)z*H+y)*W+x]:0;}
uint32_t hsh(int x,int y,int z){uint32_t h=x*374761393u+y*668265263u+z*2147483647u;h=(h^(h>>13))*1274126177u;return h^(h>>16);}
float rnd(int x,int y,int z){return (hsh(x,y,z)&0xffff)/65535.f;}
// couleur 24 bits, drapeaux : 1 = plein, 2 = émissif, 4 = eau
void put(int x,int y,int z,int c,float jit=.12f,int fl=1){if(!in(x,y,z))return;float j=1+(rnd(x,y,z)-.5f)*2*jit;int r=min(255.f,((c>>16)&255)*j),g=min(255.f,((c>>8)&255)*j),b=min(255.f,(c&255)*j);G[((size_t)z*H+y)*W+x]=(fl|1)<<24|r<<16|g<<8|b;}
float vn(float x,float z,int s){int xi=floorf(x),zi=floorf(z);float u=x-xi,v=z-zi;u=u*u*(3-2*u);v=v*v*(3-2*v);auto r=[&](int a,int b){return rnd(a,s,b);};return (r(xi,zi)*(1-u)+r(xi+1,zi)*u)*(1-v)+(r(xi,zi+1)*(1-u)+r(xi+1,zi+1)*u)*v;}
float fbm(float x,float z,int s,int o=4){float a=.5,t=0;for(int i=0;i<o;i++){t+=a*vn(x,z,s+i);x*=2.03;z*=2.03;a*=.5;}return t;}
void box(int x0,int y0,int z0,int x1,int y1,int z1,int c,float j=.1,int fl=1){for(int z=z0;z<z1;z++)for(int y=y0;y<y1;y++)for(int x=x0;x<x1;x++)put(x,y,z,c,j,fl);}
void ell(V c,V r,function<int(int,int,int)>col,float erode=0,float j=.12){for(int z=c.z-r.z-1;z<=c.z+r.z+1;z++)for(int y=c.y-r.y-1;y<=c.y+r.y+1;y++)for(int x=c.x-r.x-1;x<=c.x+r.x+1;x++){V p((x-c.x)/r.x,(y-c.y)/r.y,(z-c.z)/r.z);float d=dot(p,p);if(d<1&&!(d>.45&&rnd(x,y,z)<erode))put(x,y,z,col(x,y,z),j);}}
void ellc(V c,V r,int col,float e=0,float j=.12){ell(c,r,[=](int,int,int){return col;},e,j);}
void cap(V a,V b,float ra,float rb,int c,float j=.1){float r=max(ra,rb)+1;V d=b-a;float L=max(1e-6f,dot(d,d));for(int z=min(a.z,b.z)-r;z<=max(a.z,b.z)+r;z++)for(int y=min(a.y,b.y)-r;y<=max(a.y,b.y)+r;y++)for(int x=min(a.x,b.x)-r;x<=max(a.x,b.x)+r;x++){V p=V(x,y,z)-a;float t=min(1.f,max(0.f,dot(p,d)/L));V q=p-d*t;if(dot(q,q)<powf(ra+(rb-ra)*t,2))put(x,y,z,c,j);}}
// --- dinosaures ---
struct Dino{V o;float s,yaw;int c1,c2,c3;
 V w(V p){float c=cosf(yaw),n=sinf(yaw);return o+V(p.x*c-p.z*n,p.y,p.x*n+p.z*c)*s;}
 void k(V a,V b,float ra,float rb,int mode=0,int fc=0){V A=w(a),B=w(b);float RA=ra*s,RB=rb*s,r=max(RA,RB)+1;V d=B-A;float L=max(1e-6f,dot(d,d));
  for(int z=min(A.z,B.z)-r;z<=max(A.z,B.z)+r;z++)for(int y=min(A.y,B.y)-r;y<=max(A.y,B.y)+r;y++)for(int x=min(A.x,B.x)-r;x<=max(A.x,B.x)+r;x++){V p=V(x,y,z)-A;float t=min(1.f,max(0.f,dot(p,d)/L));V q=p-d*t;float R=RA+(RB-RA)*t;if(dot(q,q)<R*R){int c=fc;if(!mode){float u=q.y/R;c=u<-.45?c3:c1;float st=sinf((A.x+d.x*t+A.z+d.z*t)/s*38+vn(x*.15,z*.15+y*.1,5)*4);if(u>.05&&st>.25)c=c2;}put(x,y,z,c,.13);}}}
 void rex(float slim=1,float head=1,float arm=1){
  auto R=[&](float r){return r*slim;};
  k(V(0,.62),V(.32,.69),R(.17),R(.155));k(V(.30,.70),V(.46,.86),R(.14),R(.10));
  k(V(0,.62),V(-.45,.63),R(.155),R(.075));k(V(-.45,.63),V(-1.0,.74),R(.075),.012);
  for(int i=0;i<2;i++){float z=i?.13f*slim:-.13f*slim,f=i?.13:-.10;V kn(.12+f*.6,.36,z),an(-.04+f,.15,z);k(V(0.02,.58,z*.8),kn,R(.125),R(.075));k(kn,an,R(.068),R(.036));V ft(an.x+.06,.03,z);k(an,ft,R(.037),R(.034));for(int t=-1;t<2;t++){k(ft,V(ft.x+.13,.018,z+t*.05),.026,.018);k(V(ft.x+.13,.018,z+t*.05),V(ft.x+.165,.012,z+t*.055),.014,.008,1,0x1b1714);}
   V sh(.36,.60,z*.95),el(.42,.60-.09*arm,z*1.05),ha(.42+.09*arm,.585-.07*arm,z*1.0);k(sh,el,.034,.024);k(el,ha,.024,.018);k(ha,ha+V(.03,-.035,.012),.011,.007,1,0x1b1714);k(ha,ha+V(.03,-.035,-.012),.011,.007,1,0x1b1714);}
  V n(.46,.90);float h=head;auto P=[&](float x,float y,float z){return n+V(x,y,z)*h;};
  k(P(0,.03,0),P(.12,.05,0),.105*h,.10*h);k(P(.12,.045,.02),P(.36,.03,.015),.085*h,.055*h);k(P(.12,.045,-.02),P(.36,.03,-.015),.085*h,.055*h);
  k(P(.04,-.03,0),P(.30,-.135,0),.055*h,.04*h);k(P(.08,-.025,0),P(.30,-.065,0),.045*h,.03*h,1,0x8e2f35);k(P(.12,-.06,0),P(.27,-.10,0),.022*h,.018*h,1,0xc8646a);
  for(int s2=-1;s2<2;s2+=2){for(int i=0;i<8;i++){float x=.15+i*.03;k(P(x,-.02,s2*.055),P(x+.004,-.055-.012*(i%3),s2*.053),.010*h,.004*h,1,0xf4ecd6);if(i<7)k(P(x-.01,-.065-.032*i*.5,s2*.037),P(x,-.045-.030*i*.5,s2*.037),.008*h,.004*h,1,0xf4ecd6);}
   k(P(.115,.105,s2*.078),P(.125,.105,s2*.082),.020*h,.018*h,1,0xffc21a);k(P(.130,.106,s2*.094),P(.132,.106,s2*.096),.009*h,.009*h,1,0x100c08);k(P(.07,.135,s2*.06),P(.17,.125,s2*.065),.022*h,.016*h,1,c2);k(P(.37,.065,s2*.025),P(.375,.065,s2*.027),.010*h,.010*h,1,0x2a1c18);}
 }
 void bra(){k(V(-.2,.5),V(.25,.56),.21,.19);k(V(.25,.62),V(.55,1.15),.13,.06);k(V(.55,1.15),V(.66,1.42),.06,.045);k(V(.66,1.43),V(.80,1.40),.055,.035);k(V(-.3,.52),V(-1.1,.2),.15,.02);for(int i=0;i<4;i++){float x=i<2?-.2:.24,z=i%2?.13:-.13;k(V(x,.45,z),V(x+.02,.03,z),.075,.06);}}
};
struct B{const char*n;int seed,g1,g2,dirt,rock,tree,leaf1,leaf2,trunk,flower,crop;V sky1,sky2;V sun;V sunc;float amb,fog;int night;int dino;float relief;int snow;int c1,c2,c3;};
void tree(int x,int y,int z,B&b,int k){float r=rnd(x,77,z);int L1=b.leaf1,L2=b.leaf2;auto lc=[=](int a,int bb,int c){return fbm(a*.12,(bb+c)*.12,9,2)>.38?L1:L2;};
 if(k==0){int h=34+r*22;cap(V(x,y-2,z),V(x+2,y+h,z),4.2,2.6,b.trunk);for(int i=0;i<4;i++){float a=i*1.7+r*6;V e(x+cosf(a)*15,y+h+4+i*3,z+sinf(a)*15);cap(V(x,y+h*.6,z),e,2,1.2,b.trunk);ell(e,V(12+r*4,9,12+r*3),lc,.35);}ell(V(x,y+h+14,z),V(16,12,16),lc,.35);}
 if(k==1){int h=58+r*40;cap(V(x,y-2,z),V(x,y+h,z),3,1,b.trunk);for(int j=10;j<h+4;j++){float t=(j-10)/(h-6.f);float R=(1-t)*17*(0.62+0.38*(1-fmodf(j,9)/9))+1.2;for(int dz=-R;dz<=R;dz++)for(int dx=-R;dx<=R;dx++){float d=sqrtf(dx*dx+dz*dz);if(d<R&&rnd(x+dx,j,z+dz)>.25*d/R){int c=lc(x+dx,y+j,z+dz);if(b.snow&&d>R*.35&&fmodf(j,9)>4.5)c=0xeef4fa;put(x+dx,y+j,z+dz,c);}}}}
 if(k==2){int h=50+r*34;V t(x+8*(r-.5),y+h,z+5);cap(V(x,y-2,z),t,2.8,2,b.trunk);for(int i=0;i<9;i++){float a=i*.7+r;V p=t;for(int s=1;s<=8;s++){V q=t+V(cosf(a)*s*3.4,5*sinf(s*.42)-s*s*.18,sinf(a)*s*3.4);cap(p,q,1.7,1.3,s%2?L1:L2);V sd(-sinf(a),-.4,cosf(a));cap(q,q+sd*(5-s*.4),1,.8,L2);cap(q,q-V(sd.x,.4,sd.z)*(5-s*.4),1,.8,L1);p=q;}}}
 if(k==3){int h=26+r*18;cap(V(x,y-2,z),V(x+3,y+h,z),3.2,1.4,b.trunk);for(int i=0;i<5;i++){float a=i*1.3+r*5;V s(x+1.5,y+h*(.45+i*.12),z);cap(s,s+V(cosf(a)*13,9,sinf(a)*13),1.5,.8,b.trunk);}}
 if(k==4){int h=36+r*14;V m(x+3,y+h*.55,z);cap(V(x,y-2,z),m,3.4,2.6,b.trunk);for(int i=0;i<4;i++){float a=i*1.57+r*3;V e=m+V(cosf(a)*17,h*.45,sinf(a)*17);cap(m,e,2,1.1,b.trunk);ell(e+V(0,3,0),V(15,4.5,15),lc,.35);}ell(m+V(0,h*.45+6,0),V(19,4.5,19),lc,.35);}
 if(k==5){int h=26+r*16;cap(V(x,y,z),V(x,y+h,z),4,4,L1);cap(V(x,y+h*.5,z),V(x+10,y+h*.55,z),2.6,2.6,L1);cap(V(x+10,y+h*.55,z),V(x+10,y+h*.85,z),2.6,2.4,L2);cap(V(x,y+h*.35,z),V(x-9,y+h*.4,z),2.4,2.4,L1);cap(V(x-9,y+h*.4,z),V(x-9,y+h*.7,z),2.4,2.2,L2);}
}
struct Light{V p,c;float r;};vector<Light>Ls;
void crop(int x,int y,int z,int t,float g){float r=rnd(x,3,z);
 if(t==0){int h=6+g*12+r*3;for(int i=0;i<h;i++)put(x,y+i,z,i>h-6&&g>.5?0xe5b13a:(g>.5?0xb99a3c:0x6fa53a));if(g>.5){put(x+1,y+h-3,z,0xf0c655);put(x-1,y+h-4,z,0xd89f2e);put(x,y+h-3,z+1,0xf0c655);put(x,y+h-5,z-1,0xd89f2e);}}
 if(t==1){for(int i=0;i<6;i++){float a=i*1.05+r;cap(V(x,y,z),V(x+cosf(a)*4,y+4+g*6,z+sinf(a)*4),.9,.6,i%2?0x4f9a36:0x6fbb45);}if(g>.5)ellc(V(x,y,z),V(2.4,2.6,2.4),0xf07a24);}
 if(t==2){for(int i=0;i<5;i++){float a=i*1.26+r;V e(x+cosf(a)*5,y+4,z+sinf(a)*5);cap(V(x,y,z),e,.8,.7,0x4c8a35);ellc(e,V(2.8,1,2.8),0x5c9e3e);}if(g>.4){ell(V(x+1,y+3.5,z),V(5.2,4.2,5.2),[=](int a,int b,int c){float q=atan2f(c-z,a-x-1);return sinf(q*8)>.3?0xd9651a:0xf08a28;});cap(V(x+1,y+7,z),V(x+2,y+10,z),1,.8,0x5b7a2c);}}
 if(t==3){for(int i=0;i<12+g*7;i++)put(x+(i/6)%2,y+i,z,0x4c8b34);for(int i=0;i<4;i++){float a=i*1.6+r*3;cap(V(x,y+4+i*3,z),V(x+cosf(a)*5,y+6+i*3,z+sinf(a)*5),.9,.6,0x62a63f);}if(g>.5){ellc(V(x+1.5,y+12,z),V(1.7,3.2,1.7),0xf4cf3c);}}
 if(t==4){for(int i=0;i<9;i++){float a=i*.7+r,q=i<5?4.5:2.5;ellc(V(x+cosf(a)*q,y+2+(i>4)*2,z+sinf(a)*q),V(2,2.2,2),i%2?0x9fcf66:0x79b34b);}ellc(V(x,y+3,z),V(2.6,2.6,2.6),0xc6e58a);}}
void human(V o,float yaw,int shirt,int hat){auto w=[&](float x,float y,float z){float c=cosf(yaw),n=sinf(yaw);return o+V(x*c-z*n,y,x*n+z*c);};
 cap(w(-2.6,1.5,2),w(-2.4,12,0),2.1,2.3,0x35476b);cap(w(2.6,1.5,-2),w(2.4,12,0),2.1,2.3,0x3b4f78);cap(w(-2.6,1,2.5),w(-2.6,1,4),2.2,1.8,0x4b2f1e);cap(w(2.6,1,-1.5),w(2.6,1,0),2.2,1.8,0x4b2f1e);
 cap(w(0,13,0),w(0,22,0),4.6,4.9,shirt);cap(w(0,15,-4),w(0,21,-4),3.6,3.6,0x7a5230);cap(w(-2,21,-5),w(2,21,-5),2,2,0xb98c55);
 cap(w(-5.4,21,0),w(-7,14,3),1.9,1.7,shirt);cap(w(5.4,21,0),w(7,15,4),1.9,1.7,shirt);ellc(w(-7,13,4),V(1.8,1.8,1.8),0xd9a273);ellc(w(7,14,5),V(1.8,1.8,1.8),0xd9a273);
 ellc(w(0,28,0),V(4.2,4.6,4.2),0xd9a273);ellc(w(0,29,-1.2),V(4.5,4.4,4),0x5a3a22);ellc(w(0,31.5,0),V(9,1.3,9),hat);ellc(w(0,33.5,0),V(4.8,3.2,4.8),hat);ellc(w(0,32.6,0),V(5.1,1,5.1),0x8a3324);
 cap(w(8,2,8),w(7,31,2),.9,.9,0x8b5e34);cap(w(7,31,2),w(7,29,8),1.3,1,0x8f979c);}
int gh(B&b,int x,int z){float d=max(0.f,(z-330)/570.f);float side=fabsf(x-W/2)/(W/2.f);float h=26+fbm(x*.012,z*.012,b.seed)*14-7;float m=fbm(x*.0075+9,z*.0075,b.seed+40,5);h+=b.relief*(d*d*150*m+powf(max(0.f,side-.45f),2)*150*m*(z>150));
 // terrasse agricole
 float fx=max(0.f,fabsf(x-W/2.f+10)-135)/60,fz=max(0.f,fabsf(z-215.f)-150)/70;float t=min(1.f,max(fx,fz));t=t*t*(3-2*t);return 26*(1-t)+h*t;}
void world(B&b){W=640;H=200;D=900;G.assign((size_t)W*H*D,0);vector<int>T(W*D);
 #pragma omp parallel for
 for(int z=0;z<D;z++)for(int x=0;x<W;x++){int h=min(H-30,gh(b,x,z));T[z*W+x]=h;float n=fbm(x*.03,z*.03,b.seed+3,3);int slope=abs(gh(b,x+3,z)-h)+abs(gh(b,x,z+3)-h);for(int y=0;y<=h;y++){int c=y>h-2?(n>.45?b.g1:b.g2):y>h-6?b.dirt:b.rock;if(slope>6&&y>h-4)c=b.rock;if(b.relief>1.2&&slope>3&&((y/5)%2))c=b.dirt;if(b.snow&&y>h-3&&slope<7)c=n>.45?0xf3f7fc:0xe2ecf7;put(x,y,z,c,.07);}}
 auto Y=[&](int x,int z){return T[min(D-1,max(0,z))*W+min(W-1,max(0,x))]+1;};
 auto farm=[&](int x,int z){return abs(x-310)<150&&z>70&&z<350;};
 // herbe, fleurs, cailloux
 for(int i=0;i<52000;i++){int x=rnd(i,1,b.seed)*W,z=rnd(i,2,b.seed)*600;if(farm(x,z)&&rnd(i,8,1)<.55&&z>120)continue;int y=Y(x,z);float r=rnd(i,3,b.seed);if(b.snow&&r<.9)continue;if(r<.82){int h=2+rnd(i,4,1)*4;for(int j=0;j<h;j++)put(x+(j>2),y+j,z,j>h/2?b.g1:b.g2,.2);}else if(r<.92){put(x,y,z,b.g2);put(x,y+1,z,b.g2);put(x,y+2,z,b.g2);for(int d=0;d<5;d++)put(x+(d==1)-(d==2),y+3,z+(d==3)-(d==4),d?b.flower:0xffe58a);}else ellc(V(x,y,z),V(2+r*2,1.6,2),b.rock);}
 // mare
 for(int z=95;z<180;z++)for(int x=455;x<560;x++){float d=powf((x-508)/46.f,2)+powf((z-138)/36.f,2)+fbm(x*.06,z*.06,4,2)*.4;if(d<1.05){for(int y=18;y<H-60&&y<60;y++)if(y>23)G[((size_t)z*H+y)*W+x]=0;if(d<.98){put(x,23,z,b.snow?0xbfe0f2:0x3f8fae,.05,b.snow?1:5);}else put(x,24,z,0xc9b382);}}
 // champs : 6 parcelles
 int ct[6]={0,1,2,3,4,0};for(int p=0;p<6;p++){int cx=205+(p%3)*78,cz=130+(p/3)*88;int t=(ct[p]+b.crop)%5;for(int z=cz;z<cz+72;z++)for(int x=cx;x<cx+64;x++){int y=27;bool ed=x<cx+2||x>=cx+62||z<cz+2||z>=cz+70;if(ed){put(x,y,z,b.trunk);put(x,y+1,z,b.trunk);}else{int f=(x-cx)%10;put(x,y-1,z,f>7?0x3d291b:0x5a3b26,.15);if(f<7&&f>1)put(x,y,z,0x6a472e,.18);}}
  for(int z=cz+6;z<cz+68;z+=t==2?14:t==0?3:9)for(int x=cx+6;x<cx+60;x+=t==2?16:t==0?5:10)crop(x+(int)(rnd(x,9,z)*2),28,z,t,p==4?.25:.6+rnd(x,1,z)*.4);}
 // clôture
 for(int x=180;x<=450;x+=15)for(int s=0;s<2;s++){int z=s?318:112;if(!s&&x>290&&x<350)continue;box(x,27,z,x+3,40,z+3,b.trunk);if(x<450&&!(!s&&x>=275&&x<350)){box(x,31,z+1,x+15,33,z+2,b.trunk);box(x,36,z+1,x+15,38,z+2,b.trunk);}}
 for(int z=112;z<=318;z+=15)for(int s=0;s<2;s++){int x=s?450:180;box(x,27,z,x+3,40,z+3,b.trunk);if(z<310){box(x+1,31,z,x+2,33,z+15,b.trunk);box(x+1,36,z,x+2,38,z+15,b.trunk);}}
 // cabane
 {int X=92,Z=235,w=66,d=54;int y=27;for(int yy=y;yy<y+34;yy++)for(int z=Z;z<Z+d;z++)for(int x=X;x<X+w;x++){bool e=x<X+3||x>=X+w-3||z<Z+3||z>=Z+d-3;if(e){int c=(yy%5==0)?0x5d3d25:0x8f6239;if(yy<y+5)c=0x7d7f80;put(x,yy,z,c,.1);}}
  box(X+27,y,Z-1,X+41,y+23,Z+3,0x4a2e1b);box(X+38,y+11,Z-2,X+40,y+13,Z,0xe0b040);for(int q=0;q<2;q++){int wx=X+8+q*39;box(wx,y+12,Z-1,wx+12,y+24,Z+2,0xffd27a,.03,3);box(wx+5,y+12,Z-2,wx+7,y+24,Z-1,0x4a2e1b);box(wx-1,y+17,Z-2,wx+13,y+19,Z-1,0x4a2e1b);}
  box(X+w-1,y+12,Z+18,X+w+1,y+24,Z+32,0xffd27a,.03,3);
  for(int i=0;i<33;i++)for(int z=Z-6;z<Z+d+6;z++)for(int s=0;s<2;s++){int x=s?X+w+5-i-1:X-5+i;for(int k=0;k<4;k++){int c=((i/4+z/6)%2)?0xa2452f:0x8a3726;if(b.snow&&k==3)c=0xf0f5fb;put(x,y+31+i*8/10+k,z,c,.12);}}
  for(int i=0;i<33;i++)for(int x=X+i;x<X+w-i;x++)for(int s=0;s<2;s++)put(x,y+34+i*8/10,s?Z+d-2:Z+1,0x7e5431);
  box(X+48,y+40,Z+30,X+58,y+74,Z+40,0x84807a);for(int i=0;i<7;i++)ellc(V(X+54+i*3,y+82+i*9,Z+35+i*3),V(4+i*1.3,3+i,4+i),0xd9d6d0,.5,.04);
  Ls.push_back({V(X+34,y+20,Z-12),V(1.0,.62,.25),70});}
 // épouvantail + puits + lanternes
 {int x=372,z=121;box(x,27,z,x+2,56,z+2,0x6b4a2b);box(x-12,46,z,x+14,48,z+2,0x6b4a2b);cap(V(x+1,37,z+1),V(x+1,47,z+1),4,5,0xb0483a);ellc(V(x+1,54,z+1),V(4.5,4.5,4.5),0xe3c27a);ellc(V(x+1,58,z+1),V(8,1.2,8),0x54402c);ellc(V(x+1,60,z+1),V(4,4,4),0x54402c);}
 for(int i=0;i<3;i++){int x=(int[]){282,352,454}[i],z=(int[]){110,110,214}[i];box(x,27,z,x+2,50,z+2,0x4a3524);box(x-2,50,z-2,x+4,57,z+4,0xffc860,.02,3);box(x-3,57,z-3,x+5,59,z+5,0x33291f);Ls.push_back({V(x+1,52,z-6),V(1.0,.6,.22),55});}
 // arbres
 for(int i=0;i<430;i++){int x=rnd(i,11,b.seed)*W,z=60+rnd(i,12,b.seed)*830;if((x>70&&x<480&&z<362)||(x>440&&x<580&&z<200)||(z<130&&x>90))continue;if(b.dino<9&&x>330&&x<600&&z>330&&z<470)continue;float den=fbm(x*.008,z*.008,b.seed+8,2);if(den<.33+.1*(b.tree>=3))continue;int y=Y(x,z);if(y>H-75)continue;int k=b.tree;if(k==0&&rnd(i,14,1)<.2)k=1;if(k==5&&rnd(i,14,1)<.3)k=3;if(k==2&&rnd(i,14,1)<.4)k=0;tree(x,y,z,b,k);}
 if(!NOH)human(V(316,27,92),-.05,0xc9502e,0xd9b25f);
}
void sky(B&b,V d,V&o,V sd){float t=max(0.f,d.y);o=mix(b.sky2,b.sky1,min(1.f,powf(t*1.9f,.75f)));float s=max(0.f,dot(d,sd));o=o+b.sunc*(.10f*powf(s,10)+.35f*powf(s,160));if(b.night){if(s>.9992)o=V(.95,.95,.85);int a=(atan2f(d.x,d.z)+4)*260,e=d.y*330;if(d.y>.03&&rnd(a,e,5)>.9972)o=o+V(.7,.75,.9)*rnd(a,e,6);}
 else if(s>.9988)o=V(1.3,1.15,.85);
 if(d.y>.02){float k=1/(d.y+.12);float n=fbm(floorf((d.x*k*2+7)*22)/22,floorf((d.z*k*2)*22)/22,b.seed+90,4);float c=min(1.f,max(0.f,(n-.52f)*9))*min(1.f,d.y*9)*.75;o=mix(o,b.night?V(.05,.07,.13):mix(V(1,1,1),b.sky2,.35)*1.02,c);}}
struct Hit{int x,y,z,ax,sg;float t;uint32_t v;};
bool trace(V o,V d,float mx,Hit&h,bool sh=false){int p[3];float O[3]={o.x,o.y,o.z},R[3]={d.x,d.y,d.z};int st[3];float tm[3],td[3];int S[3]={W,H,D};float t0=0,t1=mx;int ax=1;
 for(int i=0;i<3;i++){if(fabsf(R[i])<1e-7)R[i]=1e-7;float a=(0-O[i])/R[i],b=(S[i]-O[i])/R[i];if(a>b)swap(a,b);if(a>t0){t0=a;ax=i;}t1=min(t1,b);}if(t0>=t1)return false;
 t0+=1e-3;for(int i=0;i<3;i++){float q=O[i]+R[i]*t0;p[i]=min(S[i]-1,max(0,(int)floorf(q)));st[i]=R[i]>0?1:-1;td[i]=fabsf(1/R[i]);tm[i]=t0+((R[i]>0?p[i]+1-q:q-p[i])*td[i]);}
 float t=t0;ptrdiff_t ix=((ptrdiff_t)p[2]*H+p[1])*W+p[0];ptrdiff_t dx[3]={st[0],(ptrdiff_t)st[1]*W,(ptrdiff_t)st[2]*W*H};
 while(t<t1){uint32_t v=G[ix];if(v){h={p[0],p[1],p[2],ax,-st[ax],t,v};return true;}ax=tm[0]<tm[1]?(tm[0]<tm[2]?0:2):(tm[1]<tm[2]?1:2);t=tm[ax];tm[ax]+=td[ax];p[ax]+=st[ax];if(p[ax]<0||p[ax]>=S[ax])return false;ix+=dx[ax];}return false;}
float ao(Hit&h,V q){int n[3]={0,0,0};n[h.ax]=h.sg;int u=(h.ax+1)%3,w=(h.ax+2)%3;int b[3]={h.x+n[0],h.y+n[1],h.z+n[2]};float Q[3]={q.x-h.x,q.y-h.y,q.z-h.z};float fu=Q[u],fw=Q[w];float o[3][3];for(int i=-1;i<2;i++)for(int j=-1;j<2;j++){int c[3]={b[0],b[1],b[2]};c[u]+=i;c[w]+=j;o[i+1][j+1]=at(c[0],c[1],c[2])?1:0;}
 auto cr=[&](int i,int j){float a=o[i][1],c=o[1][j];return (a&&c)?3.f:a+c+o[i][j];};float a=(cr(0,0)*(1-fu)+cr(2,0)*fu)*(1-fw)+(cr(0,2)*(1-fu)+cr(2,2)*fu)*fw;
 float far=0;V N(n[0],n[1],n[2]);V c(h.x+.5,h.y+.5,h.z+.5);for(int k=0;k<5;k++){float R=3+k*3;V p=c+N*R+V(rnd(h.x,k,h.z)-.5,rnd(h.y,k,h.x)-.5+.25,rnd(h.z,k,h.y)-.5)*R;far+=at(p.x,p.y,p.z)?1:0;}
 return (1-.17f*a)*(1-.10f*far);}
V vc(uint32_t v){return hex(v&0xffffff);}
V shade(B&b,V o,V d,Hit&h,V sd,int dep){V q=o+d*h.t;V N;h.ax==0?N.x=h.sg:h.ax==1?N.y=h.sg:N.z=h.sg;V c=vc(h.v);int fl=h.v>>24;if(fl&2)return c*(b.night?2.1:1.25);
 float nl=max(0.f,dot(N,sd));float s=0;Hit g;V e=q+N*.02f;if(nl>0&&!trace(e,sd,600,g,true))s=1;float a=ao(h,q);V am=mix(b.sky1,V(.6,.6,.6),.45)*b.amb*(h.ax==1&&h.sg>0?1.12:h.ax==0?.86:.72);V l=am*a+b.sunc*(nl*s)*(.6f+.4f*a)+b.sunc*.10f*a*(h.ax==2?1:.5);
 for(auto&L:Ls){V v=L.p-q;float dd=sqrtf(dot(v,v));if(dd<L.r*2.2){float f=1/(1+dd*dd/(L.r*L.r*.10));f*=max(0.f,dot(N,v)/dd)*.8+.2;l=l+L.c*(f*(b.night?5.5f:1.0f)*a);}}
 V r=c*l;if((fl&4)&&dep<1){V rd=d;rd.y=fabsf(rd.y);rd=norm(rd+V((rnd(h.x/2,1,h.z)-.5)*.05,0,0));Hit g2;V rc;if(trace(q+V(0,.02,0),rd,700,g2))rc=shade(b,q+V(0,.02,0),rd,g2,sd,1);else sky(b,rd,rc,sd);r=mix(r,rc,.55);}
 return r;}
unsigned char tm(float x){x=max(0.f,x);x=x*(2.51f*x+.03f)/(x*(2.43f*x+.59f)+.14f);x=powf(min(1.f,x),1/2.2f);return min(255.f,x*255+.5f);}
void save(string f,vector<unsigned char>&o){FILE*F=fopen(f.c_str(),"wb");fwrite(o.data(),1,o.size(),F);fclose(F);}
void render(B&b,V eye,V look,float fov,int w,int h,int ss,string f){V sd=norm(b.sun);V F=norm(look-eye),R=norm(cross(V(0,1,0),F)),U=cross(F,R);float tf=tanf(fov*.5f*3.14159/180);vector<unsigned char>o(w*h*3);
 #pragma omp parallel for schedule(dynamic,4)
 for(int y=0;y<h;y++)for(int x=0;x<w;x++){V s;for(int i=0;i<ss*ss;i++){float px=((x+(i%ss+.5f)/ss)/w*2-1)*tf*w/h,py=(1-(y+(i/ss+.5f)/ss)/h*2)*tf;V d=norm(F+R*px+U*py);Hit g;V c,sk;sky(b,d,sk,sd);if(trace(eye,d,1600,g)){c=shade(b,eye,d,g,sd,0);V hz;V dh=norm(V(d.x,max(.02f,d.y),d.z));sky(b,dh,hz,sd);float k=1-expf(-powf(g.t*b.fog,1.6f));c=mix(c,hz,min(1.f,k));}else c=sk;c=V(min(c.x,4.f),min(c.y,4.f),min(c.z,4.f));s=s+c;}s=s*(1.f/(ss*ss));o[(y*w+x)*3]=tm(s.x*1.05);o[(y*w+x)*3+1]=tm(s.y*1.05);o[(y*w+x)*3+2]=tm(s.z*1.05);}
 save(f,o);}
// rendu orthographique avec transparence
void ortho(V dir,V up,V c,float ext,int w,int h,int ss,string f,float amb=.62){V F=norm(dir),R=norm(cross(up,F)),U=cross(F,R);V sd=norm(R*-.55+U*.75+F*-.55);vector<unsigned char>o(w*h*4);
 #pragma omp parallel for schedule(dynamic,4)
 for(int y=0;y<h;y++)for(int x=0;x<w;x++){V s;float al=0;for(int i=0;i<ss*ss;i++){float px=((x+(i%ss+.5f)/ss)/w*2-1)*ext*w/h,py=(1-(y+(i/ss+.5f)/ss)/h*2)*ext;V O=c+R*px+U*py-F*900;Hit g;if(trace(O,F,2400,g)){V N;g.ax==0?N.x=g.sg:g.ax==1?N.y=g.sg:N.z=g.sg;V q=O+F*g.t;Hit g2;float nl=max(0.f,dot(N,sd));float sh=nl>0&&!trace(q+N*.02f,sd,500,g2)?1:0;V cc=vc(g.v);if((g.v>>24)&2)cc=cc*1.5;else cc=cc*(V(.92,.96,1.08)*(amb*ao(g,q))+V(1.12,1.02,.86)*(nl*sh*1.15f));s=s+cc;al+=1;}}
  if(al>0){s=s*(1/al);o[(y*w+x)*4]=tm(s.x);o[(y*w+x)*4+1]=tm(s.y);o[(y*w+x)*4+2]=tm(s.z);o[(y*w+x)*4+3]=255*al/(ss*ss);}}
 save(f,o);
 }
void prj(V dir,V up,V c,float ext,int w,int h,V p,const char*n){V F=norm(dir),R=norm(cross(up,F)),U=cross(F,R);V q=p-c;printf("%s %.1f %.1f\n",n,(dot(q,R)/(ext*w/h)+1)/2*w,(1-dot(q,U)/ext)/2*h);}
// --- iles de l'arbre de competences : <branche>_<etat>.rgba et moyeu.rgba (voir archipel.py)
int top_[5]={0x6aa6c8,0xc4583c,0x8dbb45,0xd29a4a,0xa583cf},t2_[5]={0x4f8db4,0xa3452f,0x6f9f38,0xb5803a,0x8463b3};
void ile(int br,int st,string f){W=D=96;H=70;G.assign((size_t)W*H*D,0);int X=48,Y=40,Z=48;float R=br<0?44:24;
 if(br<0){W=D=150;H=170;G.assign((size_t)W*H*D,0);X=Z=75;Y=64;}
 for(int z=-R;z<=R;z++)for(int x=-R;x<=R;x++){float r=hypotf(x,z)/R+fbm((x+90*br+400)*.12,(z+40*br+400)*.12,3,2)*.35-.16;if(r>1)continue;int dep=(1-r*r)*R*(1.05+.35*rnd((x+X)/3,1,(z+Z)/3));
  for(int y=-dep;y<=0;y++){bool q=rnd((x+60)/3,br+9,(z+60)/3)>.5;int c=y==0?(br<0?(q?0xe9d9a6:0xd9c58c):q?top_[br]:t2_[br]):y>-4?0x7a5535:0x857f78;if(st==0)c=y==0?(q?0xaab4c4:0x98a3b5):y>-4?0x7b8496:0x6a7386;put(X+x,Y+y,Z+z,c,.07);}
  if(st==1&&r>.80&&r<=.96)for(int k=1;k<3;k++)put(X+x,Y+k,Z+z,0xffd84a,.02,3);}
 if(br<0){int Yy=Y+1;cap(V(X,Yy,Z),V(X,Yy+42,Z),6,4,0x6b4a2c);auto lc=[](int a,int b,int c){return fbm(a*.12,(b+c)*.12,9,2)>.38?0x6fb544:0x4c9238;};for(int q=0;q<6;q++){float an=q*1.05;ell(V(X+cosf(an)*17,Yy+48+(q%2)*7,Z+sinf(an)*17),V(14,11,14),lc,.3);}ell(V(X,Yy+62,Z),V(17,13,17),lc,.3);for(int q=0;q<14;q++)ellc(V(X+cosf(q*2.4)*22,Yy+42+(q*5)%18,Z+sinf(q*2.4)*22),V(2.4,2.4,2.4),0xe8412f);}
 V dir(1,-.92,1),up(0,1,0);if(br<0)ortho(dir,up,V(X,Y+14,Z),66,480,640,3,f,.7);else ortho(dir,up,V(X,Y-8,Z),25,312,220,4,f,.7);}
int main(){const char*n[5]={"survie","chasse","ferme","artisanat","dressage"};for(int b=0;b<5;b++)for(int s=1;s<3;s++)ile(b,s,string(n[b])+"_"+(s==2?"acquis":"dispo")+".rgba");ile(1,0,"verrou.rgba");ile(-1,2,"moyeu.rgba");}
