#!/usr/bin/env bash
# Runs timeloop-mapper on every configuration; outputs in out/<name>/
set -e
cd "$(dirname "$0")"
mkdir -p out/conv1_WS && (cd out/conv1_WS && timeloop-mapper ../../configs/conv1_WS.yaml > mapper.log 2>&1) && echo done conv1_WS
mkdir -p out/conv1_OS && (cd out/conv1_OS && timeloop-mapper ../../configs/conv1_OS.yaml > mapper.log 2>&1) && echo done conv1_OS
mkdir -p out/conv1_OSrtl && (cd out/conv1_OSrtl && timeloop-mapper ../../configs/conv1_OSrtl.yaml > mapper.log 2>&1) && echo done conv1_OSrtl
mkdir -p out/conv1_RS && (cd out/conv1_RS && timeloop-mapper ../../configs/conv1_RS.yaml > mapper.log 2>&1) && echo done conv1_RS
mkdir -p out/conv2_WS && (cd out/conv2_WS && timeloop-mapper ../../configs/conv2_WS.yaml > mapper.log 2>&1) && echo done conv2_WS
mkdir -p out/conv2_OS && (cd out/conv2_OS && timeloop-mapper ../../configs/conv2_OS.yaml > mapper.log 2>&1) && echo done conv2_OS
mkdir -p out/conv2_OSrtl && (cd out/conv2_OSrtl && timeloop-mapper ../../configs/conv2_OSrtl.yaml > mapper.log 2>&1) && echo done conv2_OSrtl
mkdir -p out/conv2_RS && (cd out/conv2_RS && timeloop-mapper ../../configs/conv2_RS.yaml > mapper.log 2>&1) && echo done conv2_RS
mkdir -p out/conv3_WS && (cd out/conv3_WS && timeloop-mapper ../../configs/conv3_WS.yaml > mapper.log 2>&1) && echo done conv3_WS
mkdir -p out/conv3_OS && (cd out/conv3_OS && timeloop-mapper ../../configs/conv3_OS.yaml > mapper.log 2>&1) && echo done conv3_OS
mkdir -p out/conv3_OSrtl && (cd out/conv3_OSrtl && timeloop-mapper ../../configs/conv3_OSrtl.yaml > mapper.log 2>&1) && echo done conv3_OSrtl
mkdir -p out/conv3_RS && (cd out/conv3_RS && timeloop-mapper ../../configs/conv3_RS.yaml > mapper.log 2>&1) && echo done conv3_RS
mkdir -p out/fc1_WS && (cd out/fc1_WS && timeloop-mapper ../../configs/fc1_WS.yaml > mapper.log 2>&1) && echo done fc1_WS
mkdir -p out/fc1_OS && (cd out/fc1_OS && timeloop-mapper ../../configs/fc1_OS.yaml > mapper.log 2>&1) && echo done fc1_OS
mkdir -p out/fc1_OSrtl && (cd out/fc1_OSrtl && timeloop-mapper ../../configs/fc1_OSrtl.yaml > mapper.log 2>&1) && echo done fc1_OSrtl
mkdir -p out/fc2_WS && (cd out/fc2_WS && timeloop-mapper ../../configs/fc2_WS.yaml > mapper.log 2>&1) && echo done fc2_WS
mkdir -p out/fc2_OS && (cd out/fc2_OS && timeloop-mapper ../../configs/fc2_OS.yaml > mapper.log 2>&1) && echo done fc2_OS
mkdir -p out/fc2_OSrtl && (cd out/fc2_OSrtl && timeloop-mapper ../../configs/fc2_OSrtl.yaml > mapper.log 2>&1) && echo done fc2_OSrtl
