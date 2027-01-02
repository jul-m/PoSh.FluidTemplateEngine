#!/usr/bin/env bash
# Writes a module version to the project file and the module manifest.
# Usage: set-module-version.sh <major.minor.patch>
set -euo pipefail

version=$1
sed -i.bak -E "s|<Version>[^<]+</Version>|<Version>${version}</Version>|" src/PoSh.FluidTemplateEngine.csproj
sed -i.bak -E "s|(ModuleVersion = )'[^']*'|\1'${version}'|; s|(Prerelease = )'[^']*'|\1''|" \
  PoSh.FluidTemplateEngine.psd1
rm src/PoSh.FluidTemplateEngine.csproj.bak PoSh.FluidTemplateEngine.psd1.bak
