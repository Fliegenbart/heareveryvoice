#include "Pipes.h"
#include <math.h>
#include <pthread.h>

// Separate, band-limited stops. These are rendered ahead of playback, never on the audio thread.
static float wave[5][4096];
static pthread_once_t once = PTHREAD_ONCE_INIT;
static void tables(void) {
    const double amplitude[5][7] = {
        {1,.30,.18,.077,.037,.018,.018}, {1,.10,.055,.024,.009,.005,.002},
        {1,.055,.38,.04,.16,.01,.04}, {1,.46,.18,.18,.10,.08,.04}, {1,.57,.11,.015,.025,.02,.01}
    };
    for(int k=0;k<5;k++) for(int i=0;i<4096;i++) {
        double a=2*M_PI*i/4096.0, s=0;
        for(int h=0;h<7;h++) s+=amplitude[k][h]*sin((h+1)*a+h*.29);
        wave[k][i]=(float)(s*.67);
    }
}
// Modes 5–14: two spectra per pitch band, a separate attack and a
// phase-coherent sustain. Absolute note time keeps render chunks continuous.
#define N 2048
static float bank[10][12][2][N];
static pthread_once_t voiceOnce = PTHREAD_ONCE_INIT;
static double bell(double x) { return exp(-x*x); }
static void makeVoices(void) {
    double harmonic[19][N];
    for(int h=1;h<=18;h++) for(int i=0;i<N;i++)
        harmonic[h][i]=sin(2*M_PI*i*h/N+0.69*h*h);
    for(int k=0;k<10;k++) for(int b=0;b<12;b++) for(int bright=0;bright<2;bright++) {
        const double f=440*exp2(((b+1)*8+23-69)/12.);
        double norm=0;
        for(int h=1;h<=18 && h*f<18500;h++) {
            double a=1, x=h*f;
            if(k==0) a=pow(h,bright ? -1.35:-2.1)*exp(-x/(bright?6500:3200))*(h%7==0?.14:1.);
            else if(k==1) a=pow(h,bright ? -1.04:-1.6)*fabs(sin(h*0.48))*exp(-x/8100);
            else if(k<6) {
                double body=0.92+0.4*bell((x-470)/175)+0.5*bell((x-2400)/700);
                a=body*pow(h,bright ? -1.05:-1.48)*exp(-x/(6200-430*(k-2)))*(1.+.17*cos((k+1)*h));
            } else {
                double f1=640.-(k-6)*75.,f2=1320.-(k-6)*110.;
                a=(.42+1.35*bell((x-f1)/175)+.78*bell((x-f2)/240)+.40*bell((x-2660)/340))
                    *pow(h,bright ? -1.25:-1.7);
            }
            norm+=a*a;
            for(int i=0;i<N;i++) bank[k][b][bright][i]+=a*harmonic[h][i];
        }
        float gain=(float)(.83/sqrt(fmax(.01,norm)));
        for(int i=0;i<N;i++) bank[k][b][bright][i]*=gain;
    }
}
static inline float sample(const float *table,double pos) {
    int j=(int)pos;
    return table[j&(N-1)]+(table[(j+1)&(N-1)]-table[j&(N-1)])*(float)(pos-j);
}
static void playVoice(float *out,int offset,int first,int last,int hold,int release,int midi,int k,float strength) {
    pthread_once(&voiceOnce,makeVoices);
    int band=(midi-24)/8;
    if(band<0) band=0;
    if(band>11) band=11;
    const float *body=bank[k][band][0], *edge=bank[k][band][1];
    const double hz=440.*exp2((midi-69)/12.), step=hz*N/44100.;
    const int keys=k<2;
    const float attack=k==0?130:k==1?65:k<6?1210:1840;
    const float tail=keys?(k==0?1.32:2.55):0;
    const float fade=keys?(k==0?7:13):3;
    const float fine=k==0?.00087f:k==1?.0019f:.0025f;
    const double vibHz=4.55+0.19*(k%4);
    for(int i=first;i<last;i++) {
        const double t=i/44100.;
        const float u=fminf(1,i/attack), r=fminf(1,(hold+release-i)/(float)release);
        const float start=u*(2-u), stop=r*r*(3-2*r);
        float env=keys ? .095f+.905f*expf(-t*tail) : .93f+.07f*expf(-t*4);
        const double wobble=keys ? 0 : .0025*hz*N/(2*M_PI*vibHz)*fmin(1,t*3.5)*sin(t*2*M_PI*vibHz);
        const double pos=step*i+wobble;
        float br=.14f+.86f*expf(-t*fade);
        const float core=sample(body,pos), snap=sample(edge,pos);
        float value=(core+(snap-core)*br)*.80f+sample(body,pos*(1.+fine))*.20f;
        if(!keys) value=.91f*value+.09f*sample(edge,pos*(1.-fine*1.35));
        else value+=.055f*sample(edge,pos*2.003)*expf(-t*20);
        out[i+offset]+=strength*value*env*start*stop;
    }
}

void hev_add(float *out, int frames, int offset, int hold, int release, int midi, int colour, float gain) {
    pthread_once(&once,tables);
    const int first = offset<0 ? -offset : 0;
    const int last = hold+release < frames-offset ? hold+release : frames-offset;
    if (first>=last || release<1 || colour<0 || colour>14) return;
    if(colour>=5) { playVoice(out,offset,first,last,hold,release,midi,colour-5,gain); return; }
    double step=440.0*exp2((midi-69)/12.0)*4096.0/44100.0;
    const float *s=wave[colour];
    for(int i=first;i<last;i++) {
        const float a=fminf(1,i/630.f);
        const float d=fminf(1,(hold+release-i)/(float)release);
        const float v=s[((int)(i*step))&4095]+.135f*s[((int)(i*step*1.0018))&4095];
        out[i+offset]+=gain*v*a*(2-a)*d*d;
    }
}
