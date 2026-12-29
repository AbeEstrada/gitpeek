#!/usr/bin/env bash
# Self check of the gitpeek subcommands. Needs git, no terminal and no fzf.
set -u
unset COLORTERM
G="$(cd "$(dirname "$0")" && pwd)/gitpeek"
T=$(mktemp -d) || exit 1
trap 'rm -rf "$T"' EXIT
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
fails=0

is() {  # name, got, want
    [[ "$2" == "$3" ]] && { echo "ok   $1" ; return ; }
    fails=$(( fails + 1 ))
    printf 'FAIL %s\n  got:  %q\n  want: %q\n' "$1" "$2" "$3"
}
plain() { sed $'s/\033\\[[0-9;]*m//g' ; }
# "XY path" per row, joined by |
rows() { "$G" _list | tr '\0\t' '\n|' | plain | awk -F'|' '{printf "%s %s|", $2, $3}' ; }

git init -q "$T/a" && cd "$T/a" || exit 1
printf 'one\ntwo\nthree\n' | tee mod 'sp ace' '[id].tsx' i.tsx >/dev/null
seq 1 40 > old
git add . && git commit -qm init

printf 'one\nTWO\nthree\n' | tee mod 'sp ace' '[id].tsx' i.tsx >/dev/null
git mv old new ; echo x > "$(printf 'z\ttab')"
is "list: order and status" "$(rows)" ' M [id].tsx| M i.tsx| M mod|R  new| M sp ace|?? z?tab|'

"$G" _toggle 'sp ace' mod "$(printf 'z\ttab')" >/dev/null
is "toggle: several files" "$(rows)" ' M [id].tsx| M i.tsx|M  mod|R  new|M  sp ace|A  z?tab|'
"$G" _toggle mod '[id].tsx' >/dev/null
is "toggle: mixed set stages, brackets are literal" "$(rows)" 'M  [id].tsx| M i.tsx|M  mod|R  new|M  sp ace|A  z?tab|'
"$G" _toggle mod '[id].tsx' >/dev/null
is "toggle: all staged unstages" "$(rows)" ' M [id].tsx| M i.tsx| M mod|R  new|M  sp ace|A  z?tab|'
"$G" _toggle new >/dev/null
is "toggle: rename unstages both sides" "$(git diff --cached --name-only -- old new)" ''
git add old new
touch .git/index.lock
is "toggle: git error reaches the screen" "$("$G" _toggle mod | grep -c 'change-border-label~.*index.lock')" 1
rm .git/index.lock

echo four >> mod ; git add mod ; echo five >> mod
bad=0 ; n=0
while IFS=$'\t' read -r -d '' num _ text path; do
    n=$(( n + 1 ))
    [[ "$("$G" _preview "$path" | sed -n "${num}p" | plain | sed 's/^ *[0-9]* │ //' | tr '\t' ' ')" == "$(plain <<< "$text")" ]] || bad=$(( bad + 1 ))
done < <("$G" _lines)
is "lines: numbers match the preview" "$(( n > 10 )) $bad" '1 0'
is "preview: staged and unstaged parts" "$("$G" _preview mod | grep -c '^===')" 2
seq 1 20 > nums ; echo '-- x' >> nums ; git add nums ; git commit -qm nums nums
sed -e '2s/.*/two/' -e '/^-- x/d' nums > nums2 ; printf 'end' >> nums2 ; mv nums2 nums
is "preview: file line numbers" "$("$G" _preview nums | plain | grep -E '│ [-+]|^@@|^\\' | tr '\n' '|')" \
    '@@ -1,5 +1,5 @@|    2 │ -2|    2 │ +two|@@ -18,4 +18,4 @@|   21 │ --- x|   21 │ +end|\ No newline at end of file|'
is "commit: file line numbers" "$("$G" _show HEAD | plain | grep -c '^   21 │ +-- x')" 1
git checkout -q nums
is "preview: unchanged file" "$("$G" _preview nope)" 'no longer changed: nope'

printf n | "$G" _discard '[id].tsx' >/dev/null
is "discard: n keeps the change" "$(sed -n 2p '[id].tsx')" TWO
printf y | "$G" _discard '[id].tsx' >/dev/null
is "discard: y restores only that file" "$(sed -n 2p '[id].tsx') $(sed -n 2p i.tsx)" 'two TWO'
printf y | "$G" _discard new >/dev/null
is "discard: rename" "$(ls old new 2>/dev/null)" old
printf y | "$G" _discard "$(printf 'z\ttab')" >/dev/null
is "discard: new file" "$(ls | grep -c tab)" 0

main=$(git symbolic-ref --short HEAD)
git checkout -qf . ; git reset -q --hard ; git checkout -qb other ; echo o > mod ; git commit -qam o
git checkout -q - ; echo m > mod ; git commit -qam m ; git merge -q other >/dev/null 2>&1
is "discard: refuses an unmerged file" "$(printf y | "$G" _discard mod | grep -c 'resolve the conflict') $(rows)" '1 UU mod|'

branch() { git symbolic-ref --short HEAD ; }
is "switch: refused during a merge" "$(printf x | "$G" _switch other | grep -c 'press any key') $(branch)" "1 $main"
git reset -q --hard ; echo keep > i.tsx
"$G" _switch other </dev/null
is "switch: local changes come along" "$(branch) $(cat i.tsx)" 'other keep'
echo dirty > mod
is "switch: refuses to overwrite changes" "$(printf x | "$G" _switch "$main" | grep -c 'would be overwritten') $(branch) $(cat mod)" '1 other dirty'

git init -q "$T/b" && cd "$T/b" || exit 1
echo x > f
"$G" _toggle f >/dev/null ; is "no commits: stage" "$(rows)" 'A  f|'
"$G" _toggle f >/dev/null ; is "no commits: unstage" "$(rows)" '?? f|'

(( fails == 0 )) && echo "all passed"
exit $(( fails > 0 ))
