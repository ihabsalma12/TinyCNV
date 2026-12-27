#!/usr/bin/env bash
# Runs timeloop-mapper on every configuration; outputs in out/<name>/
set -e
cd "$(dirname "$0")"
mkdir -p out/conv2_WS_8x8 && (cd out/conv2_WS_8x8 && timeloop-mapper ../../configs/conv2_WS_8x8.yaml > mapper.log 2>&1) && echo done conv2_WS_8x8
mkdir -p out/conv3_WS_8x8 && (cd out/conv3_WS_8x8 && timeloop-mapper ../../configs/conv3_WS_8x8.yaml > mapper.log 2>&1) && echo done conv3_WS_8x8
mkdir -p out/conv2_OS_8x8 && (cd out/conv2_OS_8x8 && timeloop-mapper ../../configs/conv2_OS_8x8.yaml > mapper.log 2>&1) && echo done conv2_OS_8x8
mkdir -p out/conv3_OS_8x8 && (cd out/conv3_OS_8x8 && timeloop-mapper ../../configs/conv3_OS_8x8.yaml > mapper.log 2>&1) && echo done conv3_OS_8x8
mkdir -p out/conv2_WS_4x4 && (cd out/conv2_WS_4x4 && timeloop-mapper ../../configs/conv2_WS_4x4.yaml > mapper.log 2>&1) && echo done conv2_WS_4x4
mkdir -p out/conv3_WS_4x4 && (cd out/conv3_WS_4x4 && timeloop-mapper ../../configs/conv3_WS_4x4.yaml > mapper.log 2>&1) && echo done conv3_WS_4x4
mkdir -p out/conv2_OS_4x4 && (cd out/conv2_OS_4x4 && timeloop-mapper ../../configs/conv2_OS_4x4.yaml > mapper.log 2>&1) && echo done conv2_OS_4x4
mkdir -p out/conv3_OS_4x4 && (cd out/conv3_OS_4x4 && timeloop-mapper ../../configs/conv3_OS_4x4.yaml > mapper.log 2>&1) && echo done conv3_OS_4x4
mkdir -p out/conv2_OSrtl_8x8 && (cd out/conv2_OSrtl_8x8 && timeloop-mapper ../../configs/conv2_OSrtl_8x8.yaml > mapper.log 2>&1) && echo done conv2_OSrtl_8x8
mkdir -p out/conv3_OSrtl_8x8 && (cd out/conv3_OSrtl_8x8 && timeloop-mapper ../../configs/conv3_OSrtl_8x8.yaml > mapper.log 2>&1) && echo done conv3_OSrtl_8x8
