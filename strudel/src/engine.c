// Same summing order and persistent states as src/ModalBody.hpp.
// Faust -ec separates UI-dependent coefficient calculation from audio samples.
#include <string.h>
#include <math.h>
#include "modules.h"
#define BLOCK 256
#define PROCESSORS 108
typedef struct { void* dsp; void (*control)(void*,uint64_t); void (*compute)(void*,int,float**,float**); uint64_t dirty; } Processor;
typedef struct { float* value; int owner; } Zone;
static Processor processors[PROCESSORS];
static Zone zones[PARAM_COUNT][PROCESSORS];
static int counts[PARAM_COUNT], processor_count, collecting, mode, generation;
static float values[PARAM_COUNT], *meter_zones[METER_COUNT];
static int initialized, controls_run;
static float excitation[BLOCK], secondary[BLOCK], mono[BLOCK], left[BLOCK], right[BLOCK];
static float low[BLOCK], mid[BLOCK], high[BLOCK], mixedL[BLOCK], mixedR[BLOCK];
static float pickup[BLOCK], coreL[BLOCK], coreR[BLOCK], outputL[BLOCK], outputR[BLOCK];
static int modes[96], cores[6], trigger, bloom, crash, output, coreGain, cavity;
static void box(void* u,const char* s) {}
static void close_box(void* u) {}
static void declare(void* u,float* z,const char* k,const char* v) {}
static void add(void* u,const char* label,float* z,float init,float min,float max,float step) {
    if (!strcmp(label,"Internal/Mode")) { *z=mode; return; }
    if (!strcmp(label,"Internal/Generation")) { *z=generation; return; }
    for (int p=0;p<PARAM_COUNT;p++) if (!strcmp(label,param_names[p])) {
        zones[p][counts[p]++]=(Zone){z,collecting};
        *z=param_defaults[p]; return;
    }
}
static void button(void* u,const char* l,float* z) { add(u,l,z,0,0,1,1); }
static void meter(void* u,const char* l,float* z,float min,float max) {
    for(int p=0;p<METER_COUNT;p++) if(!strcmp(l,meter_names[p]) && !meter_zones[p]) meter_zones[p]=z;
}
static UIGlue ui={0,box,box,box,close_box,button,button,add,add,add,meter,meter,0,declare};
static int add_processor(void* (*create)(void),void (*init)(void*,int),
                         void (*build)(void*,UIGlue*),void (*control)(void*,uint64_t),
                         void (*compute)(void*,int,float**,float**),int rate) {
    int p=processor_count++;
    processors[p]=(Processor){create(),control,compute,UINT64_MAX};
    init(processors[p].dsp,rate); collecting=p; build(processors[p].dsp,&ui); return p;
}
#define ADD(N) add_processor(new##N,init##N,buildUserInterface##N,masked##N,compute##N,rate)
int mb_init(int rate) {
    if(initialized) return 0;
    if(rate<22050 || rate>192000) return -1;
    trigger=ADD(TriggerDSP); bloom=ADD(BloomDSP); crash=ADD(CrashDSP);
    output=ADD(OutputDSP); coreGain=ADD(CoreGainDSP); cavity=ADD(CavityDSP);
    const int keys[]={1,2,3,4,13,14,15,16,19,20,5,6,7,8,17,18,21,22,23,9,10,11,12,24};
    int i=0;
    for(int bank=0;bank<3;bank++) {
        int first=bank==0?0:bank==1?10:19, last=bank==0?10:bank==1?19:24;
        for(generation=0;generation<4;generation++) for(int k=first;k<last;k++) {
            mode=keys[k]; modes[i++]=ADD(ModalUnitDSP);
        }
    }
    for(int k=0;k<6;k++) { mode=k+1; cores[k]=ADD(CoreUnitDSP); }
    memcpy(values,param_defaults,sizeof(values));
    // Prepare constants before the node is connected, outside its render callback.
    for(int p=0;p<processor_count;p++) {
        processors[p].control(processors[p].dsp,UINT64_MAX);
        processors[p].dirty=0; controls_run++;
    }
    initialized=1; return 1;
}
int mb_init_count(void) { return initialized; }
int mb_control_count(void) { return controls_run; }
void mb_set(int p,float v) {
    if(p<0 || p>=PARAM_COUNT || !isfinite(v) || values[p]==v) return;
    values[p]=v;
    for(int i=0;i<counts[p];i++) { Zone z=zones[p][i]; *z.value=v; processors[z.owner].dirty |= UINT64_C(1)<<p; }
}
float mb_get(int p) { return p>=0 && p<PARAM_COUNT?values[p]:0; }
void mb_hit(int hit) { mb_set(0,hit?1:0); }
float mb_meter(int p) { return p>=0 && p<METER_COUNT && meter_zones[p]?*meter_zones[p]:0; }
float* mb_left(void) { return outputL; }
float* mb_right(void) { return outputR; }
static void compute(int p,int n,float** in,float** out) {
    Processor* a=&processors[p];
    if(a->dirty) { a->control(a->dsp,a->dirty); a->dirty=0; controls_run++; }
    a->compute(a->dsp,n,in,out);
}
static void bank(int n,int first,int last,float* energy) {
    memset(energy,0,n*sizeof(float));
    float* in[]={excitation,secondary}; float* out[]={mono,left,right};
    for(int k=first;k<last;k++) {
        compute(modes[k],n,in,out);
        for(int i=0;i<n;i++) { energy[i]+=mono[i]; mixedL[i]+=left[i]; mixedR[i]+=right[i]; }
    }
}
int mb_compute(int n) {
    if(!initialized || n<1 || n>BLOCK) return -1;
    float* exOut[]={excitation}; compute(trigger,n,0,exOut);
    memset(secondary,0,n*sizeof(float)); memset(mixedL,0,n*sizeof(float)); memset(mixedR,0,n*sizeof(float));
    bank(n,0,40,low);
    float* bloomIn[]={low}; float* secOut[]={secondary}; compute(bloom,n,bloomIn,secOut);
    bank(n,40,76,mid);
    float* crashIn[]={low,mid}; compute(crash,n,crashIn,secOut);
    bank(n,76,96,high);
    for(int i=0;i<n;i++) { pickup[i]=0.5f*(mixedL[i]+mixedR[i]); coreL[i]=coreR[i]=0; }
    float* coreIn[]={excitation,pickup}; float* stereo[]={left,right};
    for(int k=0;k<6;k++) {
        compute(cores[k],n,coreIn,stereo);
        for(int i=0;i<n;i++) { coreL[i]+=left[i]; coreR[i]+=right[i]; }
    }
    float* gainIn[]={coreL,coreR}; compute(coreGain,n,gainIn,stereo);
    for(int i=0;i<n;i++) { mixedL[i]+=left[i]; mixedR[i]+=right[i]; }
    float* cavityIn[]={excitation}; compute(cavity,n,cavityIn,stereo);
    for(int i=0;i<n;i++) { mixedL[i]+=left[i]; mixedR[i]+=right[i]; }
    float* finalIn[]={mixedL,mixedR}; float* finalOut[]={outputL,outputR}; compute(output,n,finalIn,finalOut);
    return n;
}
