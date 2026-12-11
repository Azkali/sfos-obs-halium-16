#!/bin/bash
# Offline checks for this tree: XML, specs, and that every _service source resolves.
cd "$(dirname "$0")" || exit 1
rc=0

echo "== xmllint"
while IFS= read -r f; do
    xmllint --noout "$f" && echo "ok  $f" || rc=1
done < <(find . -path ./.git -prune -o \( -name _meta -o -name _service -o -name _link -o -name _constraints \) -print | sort)

echo "== rpmspec"
for s in */*/*.spec; do
    rpmspec -P "$s" >/dev/null 2>&1 && echo "ok  $s" || { echo "BAD $s"; rc=1; }
done

echo "== git ls-remote"
for f in */*/_service; do
    url=$(xmllint --xpath 'string(//param[@name="url"])' "$f")
    br=$(xmllint --xpath 'string(//param[@name="branch"])' "$f")
    rev=$(xmllint --xpath 'string(//param[@name="revision"])' "$f")
    ref=${rev:-$br}
    [ "$ref" = HEAD ] && ref=$br
    hit=$(git ls-remote "$url" "$ref" "refs/heads/$ref" "refs/tags/$ref" 2>/dev/null | head -1 | cut -c1-12)
    if [ -n "$hit" ]; then
        echo "ok  $f $ref $hit"
    else
        echo "MISSING $f $url $ref"
        rc=1
    fi
done
exit $rc
