#!/bin/bash
set -ex

# Work around conda-forge clang's -isysroot bug: for Darwin targets it reads
# CONDA_BUILD_SYSROOT (falling back to xcrun --show-sdk-path) and appends a
# second -isysroot after the user's, which wins during header search.  Both
# SDKROOT and CONDA_BUILD_SYSROOT must point at the staged SDK for the header
# scans; otherwise the staged frameworks are treated as user headers and clang
# dumps Doxygen comments containing non-UTF-8 bytes.  Only set them for
# invocations that already pass -isysroot; host tools have no -isysroot and
# keep using the host SDK.
REAL_CLANG=$(command -v clang)
WRAPPER="${SRC_DIR}/clang-isysroot-wrapper.sh"
cat > "${WRAPPER}" <<EOF
#!/bin/bash
args=("\$@")
for ((i=0; i<\${#args[@]}; i++)); do
  if [[ "\${args[i]}" == "-isysroot" ]]; then
    export SDKROOT="\${args[i+1]}"
    export CONDA_BUILD_SYSROOT="\${args[i+1]}"
    break
  fi
done
exec "${REAL_CLANG}" "\${args[@]}"
EOF
chmod +x "${WRAPPER}"

# patch on linux host
if [[ "$(uname)" == "Linux" ]]; then
  # run fetch step in order to perform shebang patches to sources
  # shellcheck disable=SC2154
  ./make-open-sdk.sh -s fetch --macos "${sdk_version}" --clang "${WRAPPER}"
  # hardcoded shebang patches
  ## /bin/sh
  ## https://github.com/tpoechtrager/osxcross-open-sdk/blob/82b266db60eb0053012a1c7fc0230386f2cf88de/lib/headers.sh#L35
  mkdir -p "$HOME/.local/bin"
  ln -sf "$(command -v bash)" "$HOME/.local/bin/sh"
  export PATH="$HOME/.local/bin:$PATH"
  # find "${SRC_DIR}/build/src/xnu" -type f -name "*.sh" -exec sed -i.bak "1s|^#!.*/bin/sh|#!/bin/bash|" {} +
  ## perl
  find "${SRC_DIR}/build/src/Libc" -type f -name "*.pl" -exec sed -i.bak "1s|^#!.*|#!${BUILD_PREFIX}/bin/perl|" {} +
fi

# shellcheck disable=SC2154
./make-open-sdk.sh --macos "${sdk_version}" --clang "${WRAPPER}"
cd out/
files=(*.tar.xz)
tar xJf "${files[0]}"
dirs=(*.sdk)
mkdir -p "${PREFIX}/osxcross-open-sdk"
# -f: with --keep-build the previous install's files are mode 444 and plain cp
# cannot overwrite them (the destination directories are writable, so cp -f
# unlinks and recreates each file).
cp -Rf "${dirs[0]}"/* "${PREFIX}/osxcross-open-sdk/"

mkdir -p "${PREFIX}/etc/conda/activate.d" "${PREFIX}/etc/conda/deactivate.d"
cp "${RECIPE_DIR}/activate.sh" "${PREFIX}/etc/conda/activate.d/activate_osxcross-open-sdk.sh"
cp "${RECIPE_DIR}/deactivate.sh" "${PREFIX}/etc/conda/deactivate.d/deactivate_osxcross-open-sdk.sh"
