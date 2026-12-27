# Slim FINN environment: everything that works WITHOUT Vivado / Vitis HLS.
# It is FINN's own recipe (docker/Dockerfile.finn, tag v1.0.0-alpha-pre_dotp) with CPU-only PyTorch, no XRT, no
# Jupyter and no board files, so the download is well under 1 GB instead of several GB.
FROM ubuntu:noble-20240605
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential g++-13 git ca-certificates python3 python-is-python3 python3-pip python3-dev \
    python3-setuptools-scm pybind11-dev zlib1g-dev libgmp-dev libmpfr-dev zip unzip locales \
 && locale-gen en_US.UTF-8 && rm -rf /var/lib/apt/lists/*
SHELL ["/bin/bash", "-c"]
ENV PIP_BREAK_SYSTEM_PACKAGES=1 PIP_NO_CACHE_DIR=1 PIP_ROOT_USER_ACTION=ignore
ENV FINN_ROOT=/opt/finn FINN_BUILD_DIR=/tmp/finn_build
ARG FINN_COMMIT=893210c3918371cde59fdb58731393e77e5b6042
RUN git clone https://github.com/Xilinx/finn.git $FINN_ROOT && cd $FINN_ROOT && git checkout -q $FINN_COMMIT
# Same pinned commits as FINN's fetch-repos.sh (only the repos the compiler itself needs)
RUN cd $FINN_ROOT && mkdir -p deps && eval "$(grep -E '^(QONNX|FINN_EXP|BREVITAS|HLSLIB)_(COMMIT|URL|DIR)=' fetch-repos.sh)" \
 && for r in QONNX FINN_EXP BREVITAS HLSLIB; do u=${r}_URL; c=${r}_COMMIT; d=${r}_DIR; \
      git clone -q "${!u}" "deps/${!d}" && git -C "deps/${!d}" checkout -q "${!c}" || exit 1; done
RUN pip install --ignore-installed typing_extensions packaging \
 && pip install torch==2.8.0 torchvision==0.23.0 --index-url https://download.pytorch.org/whl/cpu
RUN grep -v -E '^(sphinx|sphinx_rtd_theme|gspread|pre-commit|pyscaffold|setupext-janitor)' $FINN_ROOT/requirements.txt > /tmp/req.txt \
 && pip install --ignore-installed -r /tmp/req.txt \
 && pip install pandas==2.1.4 scikit-learn==1.4.0 tqdm==4.64.1 deap==1.4.1 mip==1.13.0 networkx==2.8 \
      dependencies==2.0.1 future-annotations==1.0.0 tokenize-rt==4.2.1 pyyaml==6.0.1 setuptools==68.2.2
RUN cd $FINN_ROOT/deps/qonnx && mv pyproject.toml pyproject.tmp && pip install --no-build-isolation --no-deps -e . ; mv pyproject.tmp pyproject.toml \
 && pip install --no-deps --no-build-isolation -e $FINN_ROOT/deps/finn-experimental \
 && SETUPTOOLS_SCM_PRETEND_VERSION=0.0.0 pip install --no-build-isolation -e $FINN_ROOT/deps/brevitas \
 && SETUPTOOLS_SCM_PRETEND_VERSION=0.0.0 pip install --no-deps --no-build-isolation -e $FINN_ROOT
# PyTorch pulled in a newer numpy and --ignore-installed left both versions on disk: keep only FINN's pinned one
RUN pip uninstall -y numpy; rm -rf /usr/local/lib/python3.12/dist-packages/numpy* \
 && pip install numpy==1.26.4 && python -c "import onnx, torch, scipy, onnxruntime, qonnx, finn, brevitas; print('imports ok')"
# FINN's build steps import pytest
RUN pip install pytest==7.4.4 matplotlib==3.8.2 && python -c "import finn.builder.build_dataflow_steps, numpy; assert numpy.__version__ == '1.26.4'"
RUN mkdir -p $FINN_BUILD_DIR
WORKDIR /work
CMD ["bash"]
