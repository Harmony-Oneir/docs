# Лёгкий образ только для сборки HAP (hvigor + ohpm + подпись).
# SDK в образ не входит: он выбирается при запуске (--sdk) и хранится в томе /sdk.
#
# Сборка образа:
#   docker build -t hap-builder .
# Другая версия инструментов:
#   docker build -t hap-builder --build-arg CLT_VERSION=6.0.0.868 .

FROM ubuntu:22.04

ARG DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates curl unzip xz-utils git openjdk-17-jre-headless \
    && rm -rf /var/lib/apt/lists/*

# Node.js — та же версия, что лежит в prebuilts дерева OpenHarmony 6.1.
ARG NODE_VERSION=18.20.1
RUN curl -fsSL "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-x64.tar.xz" \
      | tar -xJ -C /opt \
    && mv "/opt/node-v${NODE_VERSION}-linux-x64" /opt/node

# command-line-tools (hvigorw, ohpm) — тот же архив, что качает
# build/prebuilts_download.sh в prebuilts/tool/command-line-tools/6.x.
ARG CLT_VERSION=6.0.0.868
ARG CLT_URL=https://repo.huaweicloud.com/harmonyos/compiler/hvigor/${CLT_VERSION}/command-line-tools.tar
RUN mkdir -p /opt/command-line-tools \
    && curl -fsSL "${CLT_URL}" | tar -x -C /opt/command-line-tools \
    && chmod -R a+rX /opt/command-line-tools

ENV NODE_HOME=/opt/node \
    DEVECO_NODE_HOME=/opt/node \
    PATH=/opt/node/bin:/opt/command-line-tools/bin:$PATH \
    LANG=C.UTF-8

# Подготовка ohpm и открытое хранилище OpenHarmony вместо закрытого HarmonyOS.
ARG OHPM_REGISTRY=https://ohpm.openharmony.cn/ohpm/
RUN (/opt/command-line-tools/ohpm/bin/init || true) \
    && ohpm config set registry "${OHPM_REGISTRY}" \
    && ohpm -v && hvigorw --version

COPY build-hap.sh /usr/local/bin/build-hap
RUN chmod +x /usr/local/bin/build-hap

VOLUME /sdk
WORKDIR /project
ENTRYPOINT ["build-hap"]
