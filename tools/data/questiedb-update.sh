#!/usr/bin/env bash
# Rebuilds Pathwise's data from a newer QuestieDB commit and opens a pull
# request with it. The weekly workflow (.github/workflows/questiedb.yml) runs
# this; it works by hand too, from the repo root (bash, git, lua5.1, node,
# and gh for the pull request):
#
#   bash tools/data/questiedb-update.sh
#
# Settings (environment):
#   QDB_COMMIT  build this QuestieDB commit (default: QuestieDB's newest)
#   DRY_RUN=1   build, test and write the summary, but push nothing
#   FORCE=1     rebuild even when Pathwise already has that commit, or a
#               pull request for it was opened (and maybe closed) before
#   SUMMARY     a file to append the pull request text to as well
#               (the workflow passes $GITHUB_STEP_SUMMARY)
#
# What it does: the same steps as docs/DATA.md, by hand.
#   1. Finds the commit Pathwise was built from (D.SOURCE in Data.lua) and
#      QuestieDB's newest; stops when they match, or when a pull request for
#      that commit exists (open or closed: closing one skips that commit).
#   2. Exports QuestieDB's Forever folders into data/sources/questiedb.
#   3. npm run data (with PATHWISE_QUESTIEDB_COMMIT), gear:data, loot (on the
#      Forever client build Loot.lua already names) and insights:routes.
#   4. Runs the route audit before and after, npm test, and
#      tools/data/diff.lua for the summary.
#   5. Commits to questiedb/<commit> and opens a pull request to main; a
#      draft when the tests fail. It never merges, tags or releases.
set -euo pipefail

REPO_URL=https://github.com/Questie/QuestieDB
FOLDERS="data/Forever src/corrections/Forever src/corrections/enum src/meta support/Forever"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

log() { echo "questiedb: $*" >&2; }

current=$(sed -n 's/^D\.SOURCE = "QuestieDB Forever \(.*\)"$/\1/p' Pathwise/Data/Data.lua)
[ -n "$current" ] || { log "no D.SOURCE in Pathwise/Data/Data.lua"; exit 1; }

# The commit to build, fetched with its history's last commit only.
git init -q "$TMP/qdb"
git -C "$TMP/qdb" remote add origin "$REPO_URL"
if [ -n "${QDB_COMMIT:-}" ]; then
	# A short commit is looked up first: git fetches only full ones.
	full=$QDB_COMMIT
	if [ ${#full} -lt 40 ]; then
		full=$(curl -fsSL "https://api.github.com/repos/Questie/QuestieDB/commits/$QDB_COMMIT" | grep -o '^  "sha": "[0-9a-f]\{40\}"' | grep -o '[0-9a-f]\{40\}' | head -1)
		[ -n "$full" ] || { log "no QuestieDB commit $QDB_COMMIT"; exit 1; }
	fi
	git -C "$TMP/qdb" fetch -q --depth 1 origin "$full"
else
	git -C "$TMP/qdb" fetch -q --depth 1 origin HEAD
fi
sha=$(git -C "$TMP/qdb" rev-parse FETCH_HEAD)
short=${sha:0:7}
date=$(git -C "$TMP/qdb" log -1 --format=%cs FETCH_HEAD)
log "Pathwise has $current, QuestieDB's is $short ($date)"

if [ "${FORCE:-}" != 1 ]; then
	case "$sha" in "$current"*) log "already up to date"; exit 0 ;; esac
fi

branch="questiedb/$short"
if [ "${FORCE:-}" != 1 ] && [ "${DRY_RUN:-}" != 1 ]; then
	seen=$(gh pr list --head "$branch" --state all --json number --jq length)
	if [ "$seen" != 0 ]; then log "a pull request for $short exists already"; exit 0; fi
fi

# 2. The sources.
rm -rf data/sources/questiedb
mkdir -p data/sources/questiedb
# shellcheck disable=SC2086
git -C "$TMP/qdb" archive FETCH_HEAD $FOLDERS | tar -x -C data/sources/questiedb

# 3. The build. The old data and audit are kept to compare.
cp Pathwise/Data/Data.lua "$TMP/old.lua"
lua5.1 tools/routes/audit.lua > "$TMP/audit-old.txt"
lootBuild=$(sed -n 's/.*(build \([0-9.]*\), via wago\.tools.*/\1/p' Pathwise_Loot/Data/Loot.lua | head -1)
[ -n "$lootBuild" ] || { log "no client build in Pathwise_Loot/Data/Loot.lua"; exit 1; }

PATHWISE_QUESTIEDB_COMMIT=$short lua5.1 tools/data/build.lua
lua5.1 tools/gear/data.lua
PATHWISE_QUESTIEDB_COMMIT=$short node tools/data/loot.js "$lootBuild"
lua5.1 tools/insights/routes.lua

# Only the commit label changed (QuestieDB's commit touched other games' data):
# nothing to send.
same=1
for f in Pathwise/Data/Data.lua Pathwise_Gear/Data/Gear.lua Pathwise_Loot/Data/Loot.lua Pathwise_Insights/Data/Routes.lua; do
	if ! diff -q <(git show "HEAD:$f" | sed "s/$current/COMMIT/g") <(sed "s/$short/COMMIT/g" "$f") > /dev/null; then same=0; fi
done
if [ "$same" = 1 ] && [ "${FORCE:-}" != 1 ]; then
	log "QuestieDB $short changes nothing Pathwise uses"
	git checkout -q -- Pathwise/Data Pathwise_Gear/Data Pathwise_Loot/Data Pathwise_Insights/Data
	[ -n "${SUMMARY:-}" ] && echo "QuestieDB $short ($date) changes nothing Pathwise uses; no pull request." >> "$SUMMARY"
	exit 0
fi

# The commit the docs name.
sed -i "s/commit \`$current\` ([0-9-]*)/commit \`$short\` ($date)/; s/\`$current\`/\`$short\`/g" docs/DATA.md
sed -i "s/commit \`$current\`/commit \`$short\`/g" THIRD_PARTY.md

# 4. Checks.
lua5.1 tools/routes/audit.lua > "$TMP/audit-new.txt"
tests=passed
if ! npm test > "$TMP/test.txt" 2>&1; then tests=failed; fi
log "npm test $tests"
lua5.1 tools/data/diff.lua "$TMP/old.lua" Pathwise/Data/Data.lua --audit "$TMP/audit-old.txt" "$TMP/audit-new.txt" > "$TMP/diff.md"

# 5. The pull request.
{
	echo "QuestieDB's Forever data has a newer commit. This pull request was made by the weekly QuestieDB check (\`.github/workflows/questiedb.yml\`); nothing in it was written by hand."
	echo
	echo "- Old: [\`$current\`]($REPO_URL/commit/$current)"
	echo "- New: [\`$short\`]($REPO_URL/commit/$sha) ($date)"
	echo "- What changed in QuestieDB: [$current...$short]($REPO_URL/compare/$current...$sha)"
	echo
	echo "Rebuilt the way docs/DATA.md says: \`npm run data\`, \`gear:data\`, \`loot\` (client build $lootBuild, unchanged) and \`insights:routes\`."
	echo
	if [ "$tests" = passed ]; then
		echo "**\`npm test\` passes.**"
	else
		echo "**\`npm test\` fails, so this is a draft.** What failed:"
		echo
		echo '```'
		grep -E -A2 '^(FAIL|not ok)|^[^ ].*(Error|error):' "$TMP/test.txt" | head -n 60 || true
		echo '```'
		echo
		echo "The end of its output:"
		echo
		echo '```'
		tail -n 5 "$TMP/test.txt"
		echo '```'
	fi
	echo
	echo "**Not checked in game.**"
	echo
	echo "## What changed in Pathwise's data"
	echo
	cat "$TMP/diff.md"
	echo "## Before merging"
	echo
	echo "- [ ] Read the route findings above and fix the routes (by hand, with a why) where they break"
	echo "- [ ] Check a few changed quests in game"
	echo "- [ ] Add a line to CHANGELOG.md under \"Unreleased\""
	echo
	echo "This workflow never merges, tags or releases."
} > "$TMP/body.md"

[ -n "${SUMMARY:-}" ] && cat "$TMP/body.md" >> "$SUMMARY"

if [ "${DRY_RUN:-}" = 1 ]; then
	log "dry run: the pull request would read"
	cat "$TMP/body.md"
	exit 0
fi

title="Data: QuestieDB $short ($date)"
[ "$tests" = passed ] || title="$title, tests fail"
git switch -q -c "$branch"
git add Pathwise/Data Pathwise_Gear/Data Pathwise_Loot/Data Pathwise_Insights/Data docs/DATA.md THIRD_PARTY.md
git -c user.name="github-actions[bot]" -c user.email="41898282+github-actions[bot]@users.noreply.github.com" \
	commit -q -m "Data: QuestieDB $short ($date)" -m "Rebuilt by the weekly QuestieDB check from $REPO_URL/commit/$sha. npm test $tests. Not checked in game."
git push -q --force origin "$branch"
draft=()
[ "$tests" = passed ] || draft=(--draft)
gh pr create --base main --head "$branch" --title "$title" --body-file "$TMP/body.md" "${draft[@]}"
