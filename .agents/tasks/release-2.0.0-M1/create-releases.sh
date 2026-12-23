#!/usr/bin/env bash
#
# Creates the `v2.0.0-M1` pre-releases listed in `targets.tsv`.
#
# Usage: create-releases.sh [--publish] [repo...]
#
# Without `--publish`, only runs the checks. Repositories that already have
# the release are skipped, so it is safe to run again after a failure.
#
set -euo pipefail

org='SpineEventEngine'
version='2.0.0-M1'
tag="v$version"
maven='https://europe-maven.pkg.dev/spine-event-engine/releases'
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

publish=false
if [[ "${1:-}" == '--publish' ]]; then publish=true; shift; fi
only=" $* "
failed=0

fail() { echo "FAIL  $1: $2" >&2; failed=1; }

while IFS=$'\t' read -r repo sha artifact <&3; do
    [[ "$only" == '  ' || "$only" == *" $repo "* ]] || continue

    if ! tags="$(gh api "repos/$org/$repo/git/matching-refs/tags/$tag" --jq '.[].ref')" \
        || ! releases="$(gh api --paginate "repos/$org/$repo/releases" --jq '.[].tag_name')"; then
        fail "$repo" 'cannot read tags or releases'; continue
    fi
    if grep -qxF "$tag" <<< "$releases"; then
        echo "SKIP  $repo: release $tag exists"; continue
    fi
    if grep -qxF "refs/tags/$tag" <<< "$tags"; then
        fail "$repo" "tag $tag exists without a release"; continue
    fi
    if ! source="$(gh api "repos/$org/$repo/contents/version.gradle.kts?ref=$sha" \
        -H 'Accept: application/vnd.github.raw')" || ! grep -qF "\"$version\"" <<< "$source"; then
        fail "$repo" "$sha is not at $version"; continue
    fi
    group="${artifact%%:*}"; name="${artifact##*:}"
    if ! curl -fsIm 30 -o /dev/null \
        "$maven/${group//.//}/$name/$version/$name-$version.pom"; then
        fail "$repo" "$artifact:$version is not published"; continue
    fi
    if ! $publish; then
        echo "READY $repo: $tag -> $sha"; continue
    fi
    gh release create "$tag" -R "$org/$repo" --target "$sha" --title "$version" \
        --notes-file "$dir/notes/$repo.md" --prerelease --latest=false \
        || fail "$repo" 'the release was not created'
done 3< "$dir/targets.tsv"

exit "$failed"
