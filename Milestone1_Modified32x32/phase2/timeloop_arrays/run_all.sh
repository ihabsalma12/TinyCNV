#!/usr/bin/env bash
# Runs timeloop-mapper on every configuration; outputs in out/<name>/
set -e
cd "$(dirname "$0")"
[ -f out/4x4_conv1_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/4x4_conv1_OS && cd out/4x4_conv1_OS && timeloop-mapper ../../configs/4x4_conv1_OS.yaml > mapper.log 2>&1) && echo done 4x4_conv1_OS
[ -f out/4x4_conv2_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/4x4_conv2_OS && cd out/4x4_conv2_OS && timeloop-mapper ../../configs/4x4_conv2_OS.yaml > mapper.log 2>&1) && echo done 4x4_conv2_OS
[ -f out/4x4_conv3_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/4x4_conv3_OS && cd out/4x4_conv3_OS && timeloop-mapper ../../configs/4x4_conv3_OS.yaml > mapper.log 2>&1) && echo done 4x4_conv3_OS
[ -f out/4x4_fc1_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/4x4_fc1_OS && cd out/4x4_fc1_OS && timeloop-mapper ../../configs/4x4_fc1_OS.yaml > mapper.log 2>&1) && echo done 4x4_fc1_OS
[ -f out/4x4_fc2_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/4x4_fc2_OS && cd out/4x4_fc2_OS && timeloop-mapper ../../configs/4x4_fc2_OS.yaml > mapper.log 2>&1) && echo done 4x4_fc2_OS
[ -f out/4x4_fc1_WS/timeloop-mapper.stats.txt ] || (mkdir -p out/4x4_fc1_WS && cd out/4x4_fc1_WS && timeloop-mapper ../../configs/4x4_fc1_WS.yaml > mapper.log 2>&1) && echo done 4x4_fc1_WS
[ -f out/4x4_fc2_WS/timeloop-mapper.stats.txt ] || (mkdir -p out/4x4_fc2_WS && cd out/4x4_fc2_WS && timeloop-mapper ../../configs/4x4_fc2_WS.yaml > mapper.log 2>&1) && echo done 4x4_fc2_WS
[ -f out/8x8_conv1_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/8x8_conv1_OS && cd out/8x8_conv1_OS && timeloop-mapper ../../configs/8x8_conv1_OS.yaml > mapper.log 2>&1) && echo done 8x8_conv1_OS
[ -f out/8x8_conv2_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/8x8_conv2_OS && cd out/8x8_conv2_OS && timeloop-mapper ../../configs/8x8_conv2_OS.yaml > mapper.log 2>&1) && echo done 8x8_conv2_OS
[ -f out/8x8_conv3_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/8x8_conv3_OS && cd out/8x8_conv3_OS && timeloop-mapper ../../configs/8x8_conv3_OS.yaml > mapper.log 2>&1) && echo done 8x8_conv3_OS
[ -f out/8x8_fc1_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/8x8_fc1_OS && cd out/8x8_fc1_OS && timeloop-mapper ../../configs/8x8_fc1_OS.yaml > mapper.log 2>&1) && echo done 8x8_fc1_OS
[ -f out/8x8_fc2_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/8x8_fc2_OS && cd out/8x8_fc2_OS && timeloop-mapper ../../configs/8x8_fc2_OS.yaml > mapper.log 2>&1) && echo done 8x8_fc2_OS
[ -f out/8x8_fc1_WS/timeloop-mapper.stats.txt ] || (mkdir -p out/8x8_fc1_WS && cd out/8x8_fc1_WS && timeloop-mapper ../../configs/8x8_fc1_WS.yaml > mapper.log 2>&1) && echo done 8x8_fc1_WS
[ -f out/8x8_fc2_WS/timeloop-mapper.stats.txt ] || (mkdir -p out/8x8_fc2_WS && cd out/8x8_fc2_WS && timeloop-mapper ../../configs/8x8_fc2_WS.yaml > mapper.log 2>&1) && echo done 8x8_fc2_WS
[ -f out/16x8_conv1_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/16x8_conv1_OS && cd out/16x8_conv1_OS && timeloop-mapper ../../configs/16x8_conv1_OS.yaml > mapper.log 2>&1) && echo done 16x8_conv1_OS
[ -f out/16x8_conv2_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/16x8_conv2_OS && cd out/16x8_conv2_OS && timeloop-mapper ../../configs/16x8_conv2_OS.yaml > mapper.log 2>&1) && echo done 16x8_conv2_OS
[ -f out/16x8_conv3_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/16x8_conv3_OS && cd out/16x8_conv3_OS && timeloop-mapper ../../configs/16x8_conv3_OS.yaml > mapper.log 2>&1) && echo done 16x8_conv3_OS
[ -f out/16x8_fc1_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/16x8_fc1_OS && cd out/16x8_fc1_OS && timeloop-mapper ../../configs/16x8_fc1_OS.yaml > mapper.log 2>&1) && echo done 16x8_fc1_OS
[ -f out/16x8_fc2_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/16x8_fc2_OS && cd out/16x8_fc2_OS && timeloop-mapper ../../configs/16x8_fc2_OS.yaml > mapper.log 2>&1) && echo done 16x8_fc2_OS
[ -f out/16x8_fc1_WS/timeloop-mapper.stats.txt ] || (mkdir -p out/16x8_fc1_WS && cd out/16x8_fc1_WS && timeloop-mapper ../../configs/16x8_fc1_WS.yaml > mapper.log 2>&1) && echo done 16x8_fc1_WS
[ -f out/16x8_fc2_WS/timeloop-mapper.stats.txt ] || (mkdir -p out/16x8_fc2_WS && cd out/16x8_fc2_WS && timeloop-mapper ../../configs/16x8_fc2_WS.yaml > mapper.log 2>&1) && echo done 16x8_fc2_WS
[ -f out/8x16_conv1_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/8x16_conv1_OS && cd out/8x16_conv1_OS && timeloop-mapper ../../configs/8x16_conv1_OS.yaml > mapper.log 2>&1) && echo done 8x16_conv1_OS
[ -f out/8x16_conv2_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/8x16_conv2_OS && cd out/8x16_conv2_OS && timeloop-mapper ../../configs/8x16_conv2_OS.yaml > mapper.log 2>&1) && echo done 8x16_conv2_OS
[ -f out/8x16_conv3_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/8x16_conv3_OS && cd out/8x16_conv3_OS && timeloop-mapper ../../configs/8x16_conv3_OS.yaml > mapper.log 2>&1) && echo done 8x16_conv3_OS
[ -f out/8x16_fc1_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/8x16_fc1_OS && cd out/8x16_fc1_OS && timeloop-mapper ../../configs/8x16_fc1_OS.yaml > mapper.log 2>&1) && echo done 8x16_fc1_OS
[ -f out/8x16_fc2_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/8x16_fc2_OS && cd out/8x16_fc2_OS && timeloop-mapper ../../configs/8x16_fc2_OS.yaml > mapper.log 2>&1) && echo done 8x16_fc2_OS
[ -f out/8x16_fc1_WS/timeloop-mapper.stats.txt ] || (mkdir -p out/8x16_fc1_WS && cd out/8x16_fc1_WS && timeloop-mapper ../../configs/8x16_fc1_WS.yaml > mapper.log 2>&1) && echo done 8x16_fc1_WS
[ -f out/8x16_fc2_WS/timeloop-mapper.stats.txt ] || (mkdir -p out/8x16_fc2_WS && cd out/8x16_fc2_WS && timeloop-mapper ../../configs/8x16_fc2_WS.yaml > mapper.log 2>&1) && echo done 8x16_fc2_WS
[ -f out/16x16_conv1_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/16x16_conv1_OS && cd out/16x16_conv1_OS && timeloop-mapper ../../configs/16x16_conv1_OS.yaml > mapper.log 2>&1) && echo done 16x16_conv1_OS
[ -f out/16x16_conv2_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/16x16_conv2_OS && cd out/16x16_conv2_OS && timeloop-mapper ../../configs/16x16_conv2_OS.yaml > mapper.log 2>&1) && echo done 16x16_conv2_OS
[ -f out/16x16_conv3_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/16x16_conv3_OS && cd out/16x16_conv3_OS && timeloop-mapper ../../configs/16x16_conv3_OS.yaml > mapper.log 2>&1) && echo done 16x16_conv3_OS
[ -f out/16x16_fc1_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/16x16_fc1_OS && cd out/16x16_fc1_OS && timeloop-mapper ../../configs/16x16_fc1_OS.yaml > mapper.log 2>&1) && echo done 16x16_fc1_OS
[ -f out/16x16_fc2_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/16x16_fc2_OS && cd out/16x16_fc2_OS && timeloop-mapper ../../configs/16x16_fc2_OS.yaml > mapper.log 2>&1) && echo done 16x16_fc2_OS
[ -f out/16x16_fc1_WS/timeloop-mapper.stats.txt ] || (mkdir -p out/16x16_fc1_WS && cd out/16x16_fc1_WS && timeloop-mapper ../../configs/16x16_fc1_WS.yaml > mapper.log 2>&1) && echo done 16x16_fc1_WS
[ -f out/16x16_fc2_WS/timeloop-mapper.stats.txt ] || (mkdir -p out/16x16_fc2_WS && cd out/16x16_fc2_WS && timeloop-mapper ../../configs/16x16_fc2_WS.yaml > mapper.log 2>&1) && echo done 16x16_fc2_WS
[ -f out/32x32_conv1_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/32x32_conv1_OS && cd out/32x32_conv1_OS && timeloop-mapper ../../configs/32x32_conv1_OS.yaml > mapper.log 2>&1) && echo done 32x32_conv1_OS
[ -f out/32x32_conv2_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/32x32_conv2_OS && cd out/32x32_conv2_OS && timeloop-mapper ../../configs/32x32_conv2_OS.yaml > mapper.log 2>&1) && echo done 32x32_conv2_OS
[ -f out/32x32_conv3_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/32x32_conv3_OS && cd out/32x32_conv3_OS && timeloop-mapper ../../configs/32x32_conv3_OS.yaml > mapper.log 2>&1) && echo done 32x32_conv3_OS
[ -f out/32x32_fc1_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/32x32_fc1_OS && cd out/32x32_fc1_OS && timeloop-mapper ../../configs/32x32_fc1_OS.yaml > mapper.log 2>&1) && echo done 32x32_fc1_OS
[ -f out/32x32_fc2_OS/timeloop-mapper.stats.txt ] || (mkdir -p out/32x32_fc2_OS && cd out/32x32_fc2_OS && timeloop-mapper ../../configs/32x32_fc2_OS.yaml > mapper.log 2>&1) && echo done 32x32_fc2_OS
[ -f out/32x32_fc1_WS/timeloop-mapper.stats.txt ] || (mkdir -p out/32x32_fc1_WS && cd out/32x32_fc1_WS && timeloop-mapper ../../configs/32x32_fc1_WS.yaml > mapper.log 2>&1) && echo done 32x32_fc1_WS
[ -f out/32x32_fc2_WS/timeloop-mapper.stats.txt ] || (mkdir -p out/32x32_fc2_WS && cd out/32x32_fc2_WS && timeloop-mapper ../../configs/32x32_fc2_WS.yaml > mapper.log 2>&1) && echo done 32x32_fc2_WS
