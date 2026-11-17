#!/bin/bash

osxcross_sdkroot="${CONDA_PREFIX:-${PREFIX}}/osxcross-open-sdk"

if [ -z "${SDKROOT:-}" ] && [ -d "${osxcross_sdkroot}" ]; then
    export SDKROOT="${osxcross_sdkroot}"
    export _OSXCROSS_OPENSDK_SDKROOT_SET=1
fi

if [ "${CONDA_BUILD:-0}" = "1" ] && [ -z "${CONDA_BUILD_SYSROOT:-}" ] && [ -d "${osxcross_sdkroot}" ]; then
    export CONDA_BUILD_SYSROOT="${osxcross_sdkroot}"
    export _OSXCROSS_OPENSDK_BUILD_SYSROOT_SET=1
fi

unset osxcross_sdkroot
