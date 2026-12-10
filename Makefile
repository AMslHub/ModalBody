CXX = g++
FAUST = faust
CXXFLAGS = -O3 -march=native -std=c++17
AUDIO_BUFFER ?= 1024
NODE ?= node

.DELETE_ON_ERROR:
.PHONY: all run test demo core-demo clean strudel strudel-test strudel-benchmark
all: build/ModalBody build/dsp-check build/pitch-check

build:
	mkdir -p $@

build/dsp.stamp: ModalBody.dsp tools/build_dsp.py | build
	python3 tools/build_dsp.py
	touch $@

build/ModalBody: src/main.cpp src/ModalBody.hpp build/dsp.stamp Makefile
	$(CXX) $(CXXFLAGS) -fPIC -Isrc -Ibuild $< $$(pkg-config --cflags --libs Qt5Widgets portaudio-2.0) -o $@

build/dsp-check: tests/dsp_check.cpp src/ModalBody.hpp build/dsp.stamp Makefile
	$(CXX) $(CXXFLAGS) -Isrc -Ibuild $< $$(pkg-config --cflags --libs sndfile) -o $@

build/pitch-check: tests/pitch_check.cpp src/ModalBody.hpp build/dsp.stamp Makefile
	$(CXX) $(CXXFLAGS) -Isrc -Ibuild $< -o $@

run: build/ModalBody
	./build/ModalBody --buffer $(AUDIO_BUFFER)

test: build/dsp-check build/pitch-check
	./build/dsp-check
	./build/pitch-check

demo: build/dsp-check
	./build/dsp-check --demo build/ModalBody-demo.wav

core-demo: build/dsp-check
	./build/dsp-check --core-demo build/ModalBody-TonalCore-AB.wav

strudel: build/dsp.stamp
	python3 tools/build_strudel.py
	python3 tools/pack_strudel.py

build/strudel/native-reference: strudel/tests/native_reference.cpp src/ModalBody.hpp build/dsp.stamp
	mkdir -p build/strudel
	$(CXX) -O3 -ffp-contract=off -fwrapv -std=c++17 -Isrc -Ibuild $< -o $@

strudel-test: strudel build/strudel/native-reference
	MB_FULL_CONTROLS=1 MB_OUTPUT="$(CURDIR)/build/strudel-full" python3 tools/build_strudel.py
	$(NODE) strudel/tests/validate.mjs

strudel-benchmark:
	$(NODE) strudel/tests/benchmark.mjs

clean:
	rm -rf build
