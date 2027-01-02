#!/usr/bin/env bash
# Prints the next module version, or the version already tagged on HEAD.
# major.minor follow the Fluid.Core package reference; patch counts existing stable tags from 0.
set -euo pipefail

base=$(sed -nE 's/.*Include="Fluid\.Core" Version="([0-9]+\.[0-9]+).*/\1/p' src/PoSh.FluidTemplateEngine.csproj)
if [ -z "$base" ]; then
  echo "Could not determine Fluid.Core version from csproj" >&2
  exit 1
fi

patch=0
while read -r tag; do
  [[ "$tag" =~ ^${base//./\\.}\.([0-9]+)$ ]] || continue
  if [ "$(git rev-parse "$tag^{commit}")" = "$(git rev-parse HEAD)" ]; then
    echo "$tag"
    exit 0
  fi
  if (( BASH_REMATCH[1] >= patch )); then patch=$((BASH_REMATCH[1] + 1)); fi
done < <(git tag --list "${base}.*")
echo "${base}.${patch}"
