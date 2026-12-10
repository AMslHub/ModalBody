// Render the existing desktop implementation using the same sample schedule.
#include <iostream>
#include <fstream>
#include <vector>
#include <faust/gui/MapUI.h>
#include "ModalBody.hpp"
int main(int argc,char** argv) {
    if(argc!=4) return 2;
    std::ifstream input(argv[1]); std::ofstream output(argv[2],std::ios::binary);
    int count, rate=std::stoi(argv[3]); input>>count;
    std::vector<std::string> labels(count);
    std::string line; std::getline(input,line);
    for(auto& label:labels) std::getline(input,label);
    ModalBodyDSP dsp; MapUI ui; dsp.buildUserInterface(&ui); dsp.init(rate);
    std::vector<float*> controls;
    for(auto& label:labels) { auto* z=ui.getParamZone(label); if(!z) return 3; controls.push_back(z); }
    float l[256],r[256],interleaved[512]; float* out[]={l,r};
    int frames;
    while(input>>frames) {
        for(auto* z:controls) input>>*z;
        while(frames>0) {
            int n=std::min(frames,256); dsp.compute(n,nullptr,out);
            for(int i=0;i<n;i++) { interleaved[i*2]=l[i]; interleaved[i*2+1]=r[i]; }
            output.write(reinterpret_cast<char*>(interleaved),n*2*sizeof(float)); frames-=n;
        }
    }
    return output.good()?0:4;
}
