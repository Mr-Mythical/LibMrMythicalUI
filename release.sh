#!/usr/bin/env bash

set -Eeuo pipefail

readonly DEFAULT_VERSION="v0.0.0"
readonly DOCS_FILE_REGEX='(^README\.md$|^LICENSE$|\.md$|\.txt$|\.rst$|\.adoc$|^docs/|^documentation/)'
readonly OLLAMA_URL="${OLLAMA_URL:-http://localhost:11434}"

ASSUME_YES=false
DRY_RUN=false
MESSAGE_FILE=""
PUSH_RELEASE=true
RELEASE_COMMIT_CREATED=false
RELEASE_MESSAGE=""
REPO_ROOT=""
VERSION_TYPE=""

usage() {
    cat <<USAGE
Usage: $(basename "$0") [options] major|minor|patch ["release message"]

Creates a semantic-version release for a World of Warcraft addon repository.

Options:
  -y, --yes     Skip the confirmation prompt.
      --dry-run Show the release plan without staging, committing, tagging, or pushing.
      --no-push Create the local commit/tag but do not push to origin.
  -h, --help    Show this help message.

Examples:
  $(basename "$0") patch "Fix tooltip display"
  $(basename "$0") minor
  $(basename "$0") major --no-push "Breaking change: new API structure"
USAGE
}

info() {
    printf '%s\n' "$*"
}

die() {
    printf 'Error: %s\n' "$*" >&2
    exit 1
}

cleanup() {
    if [[ -n "${MESSAGE_FILE:-}" && -f "$MESSAGE_FILE" ]]; then
        rm -f "$MESSAGE_FILE"
    fi
}

require_command() {
    command -v "$1" >/dev/null 2>&1 || die "Required command not found: $1"
}

append_release_message_arg() {
    if [[ -z "$RELEASE_MESSAGE" ]]; then
        RELEASE_MESSAGE=$1
    else
        RELEASE_MESSAGE="$RELEASE_MESSAGE $1"
    fi
}

parse_args() {
    if [[ $# -eq 0 ]]; then
        usage
        exit 1
    fi

    while [[ $# -gt 0 ]]; do
        case "$1" in
            -h|--help)
                usage
                exit 0
                ;;
            -y|--yes)
                ASSUME_YES=true
                shift
                ;;
            --dry-run)
                DRY_RUN=true
                shift
                ;;
            --no-push)
                PUSH_RELEASE=false
                shift
                ;;
            --)
                shift
                while [[ $# -gt 0 ]]; do
                    append_release_message_arg "$1"
                    shift
                done
                ;;
            major|minor|patch)
                [[ -z "$VERSION_TYPE" ]] || die "Version type was provided more than once."
                VERSION_TYPE=$1
                shift
                ;;
            -*)
                die "Unknown option: $1"
                ;;
            *)
                [[ -n "$VERSION_TYPE" ]] || die "Version type must be one of: major, minor, or patch."
                append_release_message_arg "$1"
                shift
                ;;
        esac
    done

    [[ -n "$VERSION_TYPE" ]] || die "Version type is required. Use major, minor, or patch."
}

enter_repo_root() {
    require_command git

    REPO_ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || die "Run this script from inside a Git repository."
    cd "$REPO_ROOT" || die "Unable to enter repository root: $REPO_ROOT"
}

has_origin() {
    git remote get-url origin >/dev/null 2>&1
}

has_head() {
    git rev-parse --verify HEAD >/dev/null 2>&1
}

get_current_branch() {
    git symbolic-ref --quiet --short HEAD || die "Detached HEAD is not supported for releases. Check out a branch and try again."
}

get_latest_tag() {
    git describe --tags --abbrev=0 2>/dev/null || printf '%s\n' "$DEFAULT_VERSION"
}

get_commits_since() {
    local current_version=$1

    if [[ "$current_version" == "$DEFAULT_VERSION" ]]; then
        git log --oneline -n 20 2>/dev/null || true
    else
        git log "$current_version"..HEAD --oneline 2>/dev/null || true
    fi
}

increment_version() {
    local version=${1#v}
    local type=$2
    local major minor patch

    [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "Latest tag must look like v1.2.3 or 1.2.3. Found: $1"

    IFS='.' read -r major minor patch <<< "$version"

    case "$type" in
        major)
            ((major += 1))
            minor=0
            patch=0
            ;;
        minor)
            ((minor += 1))
            patch=0
            ;;
        patch)
            ((patch += 1))
            ;;
        *)
            die "Invalid version type. Use major, minor, or patch."
            ;;
    esac

    printf 'v%s.%s.%s\n' "$major" "$minor" "$patch"
}

ensure_tag_available() {
    local tag=$1

    if git rev-parse --quiet --verify "refs/tags/$tag" >/dev/null; then
        die "Tag $tag already exists. Choose a different release type or delete the tag intentionally."
    fi
}

sync_with_remote() {
    local branch=$1

    if ! has_origin; then
        info "No origin remote configured. Release will remain local."
        return 0
    fi

    if [[ "$DRY_RUN" == true ]]; then
        info "Dry run: skipping remote fetch and rebase."
        return 0
    fi

    info "Fetching origin and tags..."
    git fetch --prune origin --tags

    if git show-ref --verify --quiet "refs/remotes/origin/$branch"; then
        info "Rebasing local work onto origin/$branch..."
        git pull --rebase --autostash origin "$branch" || die "Failed to rebase onto origin/$branch. Resolve conflicts and re-run."
    else
        info "Remote branch origin/$branch was not found. The first push will set upstream."
    fi
}

collect_untracked_preview() {
    local file preview
    preview=""

    while IFS= read -r -d '' file; do
        [[ -f "$file" ]] || continue

        preview+=$'\n--- /dev/null\n+++ b/'"$file"$'\n'
        if grep -Iq . "$file"; then
            preview+="$(head -n 80 -- "$file")"
            preview+=$'\n'
        else
            preview+=$'(binary or empty file omitted)\n'
        fi
    done < <(git ls-files --others --exclude-standard -z)

    printf '%s' "$preview"
}

extract_changed_diff_lines() {
    local line

    while IFS= read -r line; do
        case "$line" in
            "+++"*|"---"*)
                continue
                ;;
            +*|-*)
                printf '%s\n' "$line"
                ;;
        esac
    done
}

build_change_context() {
    local current_version=$1
    local logs uncommitted_files uncommitted_diff_raw changed_diff_lines untracked_diff changed_files docs_changed non_docs_changed

    logs=$(get_commits_since "$current_version")
    uncommitted_files=$(git status --short)

    if has_head; then
        uncommitted_diff_raw=$(git diff --no-color HEAD)
        changed_files=$( { git diff --name-only HEAD; git ls-files --others --exclude-standard; } | sed '/^$/d' | sort -u )
    else
        uncommitted_diff_raw=$(git diff --no-color)
        changed_files=$( { git diff --name-only; git ls-files --others --exclude-standard; } | sed '/^$/d' | sort -u )
    fi

    changed_diff_lines=$(printf '%s\n' "$uncommitted_diff_raw" | extract_changed_diff_lines)
    untracked_diff=$(collect_untracked_preview)
    docs_changed=$(printf '%s\n' "$changed_files" | grep -Ei "$DOCS_FILE_REGEX" || true)
    non_docs_changed=$(printf '%s\n' "$changed_files" | grep -Evi "$DOCS_FILE_REGEX" || true)

    cat <<CONTEXT
Actual Edited Lines:
$changed_diff_lines

Changed Non-Docs Files:
$non_docs_changed

Changed Docs/Meta Files:
$docs_changed

Untracked File Preview:
$untracked_diff

Committed History:
$logs

Uncommitted File Changes:
$uncommitted_files

Code Diffs (Context):
$uncommitted_diff_raw
CONTEXT
}

write_fallback_message_template() {
    local output_file=$1

    cat <<'TEMPLATE' > "$output_file"
<!-- No release notes could be generated automatically.                            -->
<!-- Write your changelog below as bullet points, for example:                      -->
<!--   - Fixed tooltip flickering on low-resolution screens                         -->
<!--   - Added option to disable auto-repair for specific items                     -->
<!-- Save and close this file when done.                                            -->
<!-- To abort the release entirely, clear all content, then save and close.         -->
TEMPLATE
}

normalize_bullet_markers() {
    local input_file=$1
    local tmp_file

    tmp_file=$(mktemp "${TMPDIR:-/tmp}/wow-addon-bullets.XXXXXX") || return 1

    awk '
        {
            line = $0

            if (line ~ /^[[:space:]]*[-*+•·◦][[:space:]]+/) {
                sub(/^[[:space:]]*[-*+•·◦][[:space:]]+/, "- ", line)
                print line
                next
            }

            if (line ~ /^[[:space:]]*[0-9]+[.)][[:space:]]+/) {
                sub(/^[[:space:]]*[0-9]+[.)][[:space:]]+/, "- ", line)
                print line
                next
            }

            if (line ~ /^[[:space:]]*-[[:space:]]*/) {
                sub(/^[[:space:]]*-[[:space:]]*/, "- ", line)
                print line
                next
            }

            print line
        }
    ' "$input_file" > "$tmp_file"

    mv "$tmp_file" "$input_file"
}

is_unhelpful_release_message() {
    local input_file=$1
    local meaningful

    meaningful=$(sed '/^[[:space:]]*$/d; /^[[:space:]]*<!--/d' "$input_file" \
        | sed -E 's/^[[:space:]]*[-*+][[:space:]]*//; s/[[:space:]]+$//')

    [[ -n "$meaningful" ]] || return 0

    if printf '%s\n' "$meaningful" \
        | grep -Eivq '^(none|n/?a|not applicable|nothing to report|no( user-facing)? (changes|release notes)( detected| needed| available)?)[.]?$'; then
        return 1
    fi

    return 0
}

has_json_tooling() {
    command -v jq >/dev/null 2>&1 || command -v node >/dev/null 2>&1
}

json_first_model_name() {
    local json_input=$1

    if command -v jq >/dev/null 2>&1; then
        printf '%s' "$json_input" | jq -r '.models[0].name // empty'
    elif command -v node >/dev/null 2>&1; then
        printf '%s' "$json_input" | node -e "
let data = '';
process.stdin.setEncoding('utf8');
process.stdin.on('data', chunk => data += chunk);
process.stdin.on('end', () => {
  try {
    const parsed = JSON.parse(data);
    const model = parsed?.models?.[0]?.name || '';
    process.stdout.write(model);
  } catch {
    process.exit(1);
  }
});
"
    else
        return 1
    fi
}

json_build_ollama_payload() {
    local model=$1
    local prompt=$2

    if command -v jq >/dev/null 2>&1; then
        jq -n --arg model "$model" --arg prompt "$prompt" '{model: $model, prompt: $prompt, stream: false}'
    elif command -v node >/dev/null 2>&1; then
        MODEL="$model" PROMPT="$prompt" node -e "
process.stdout.write(JSON.stringify({
  model: process.env.MODEL,
  prompt: process.env.PROMPT,
  stream: false
}));
"
    else
        return 1
    fi
}

json_extract_ollama_response_text() {
    local json_input=$1

    if command -v jq >/dev/null 2>&1; then
        printf '%s' "$json_input" | jq -r -j '.response // empty'
    elif command -v node >/dev/null 2>&1; then
        printf '%s' "$json_input" | node -e "
let data = '';
process.stdin.setEncoding('utf8');
process.stdin.on('data', chunk => data += chunk);
process.stdin.on('end', () => {
  try {
    const parsed = JSON.parse(data);
    process.stdout.write(parsed?.response || '');
  } catch {
    process.exit(1);
  }
});
"
    else
        return 1
    fi
}

generate_message_with_ollama() {
    local output_file=$1
    local change_context=$2
    local model payload_json prompt response status tags_json

    command -v curl >/dev/null 2>&1 || return 1
    has_json_tooling || return 1

    status=$(curl --silent --output /dev/null --write-out "%{http_code}" "$OLLAMA_URL/api/tags" || printf '000')
    [[ "$status" == "200" ]] || return 1

    tags_json=$(curl --fail --silent "$OLLAMA_URL/api/tags") || return 1
    model=$(json_first_model_name "$tags_json") || return 1
    [[ -n "$model" ]] || return 1

    info "Using local Ollama model ($model) to draft release notes..."

    prompt=$(cat <<PROMPT
Write concise release notes for a World of Warcraft addon from the Git context below.

Read the evidence this way:
- "Actual Edited Lines" is the source of truth. Lines starting with + were added. Lines starting with - were removed.
- "Code Diffs (Context)" is only surrounding context. Do not describe unchanged context as a release change.
- A file listed under "Changed Non-Docs Files" is not automatically a feature or behavior change.

Comment and documentation rules:
- In Lua files, edited lines that begin with + --, + ---, - --, or - --- are comment changes.
- Other comment markers include //, #, ;, /*, *, */, and <!-- after the + or - marker.
- If all actual edited lines are comments, documentation, blank lines, or formatting, describe the release as comments, documentation, clarity, or maintainability work.
- Do not call comment-only or documentation-only edits features, fixes, UI changes, settings changes, performance changes, or behavior changes.

Code-change rules:
- Only describe runtime behavior when actual edited lines include non-comment code.
- If non-comment code changed but the user-facing impact is unclear, use a conservative maintenance bullet.

Output rules:
- Never output "None", "N/A", "No changes", or similar.
- If the only evidence is comments or docs, write a useful bullet such as "- Updated code comments for clarity and maintainability."
- Output only a flat list of bullet points starting with '- '.
- No headings, categories, explanations, or markdown code fences.

Context:

$change_context
PROMPT
)

    payload_json=$(json_build_ollama_payload "$model" "$prompt") || return 1
    response=$(printf '%s' "$payload_json" \
        | curl --fail --silent --show-error -X POST "$OLLAMA_URL/api/generate" \
            -H "Content-Type: application/json" \
            --data-binary @-) || return 1

    json_extract_ollama_response_text "$response" > "$output_file" || return 1
    [[ -s "$output_file" ]] || { info "Ollama returned an empty response." >&2; return 1; }
    normalize_bullet_markers "$output_file" || return 1
    [[ -s "$output_file" ]] || return 1
    if is_unhelpful_release_message "$output_file"; then
        info "Ollama generated unusable release notes." >&2
        return 1
    fi
    cat <<'FOOTER' >> "$output_file"

<!-- The notes above were generated automatically. Edit, add, or remove bullets as needed. -->
<!-- Save and close this file when done.                                                    -->
<!-- To abort the release entirely, clear all content, then save and close.                 -->
FOOTER
}

open_release_message_editor() {
    local output_file=$1

    info ""
    info "Review and edit the release notes, then save and close the file to continue."
    info "To abort the release, clear all content from the file, save, and close."
    info "File: $output_file"
    info ""
    if command -v code >/dev/null 2>&1; then
        code --wait "$output_file"
    elif [[ -n "${VISUAL:-}" ]]; then
        "$VISUAL" "$output_file"
    elif [[ -n "${EDITOR:-}" ]]; then
        "$EDITOR" "$output_file"
    elif command -v nano >/dev/null 2>&1; then
        nano "$output_file"
    else
        die "No editor found. Set EDITOR or install VS Code CLI/nano."
    fi
}

strip_message_comments() {
    local input_file=$1

    sed '/^[[:space:]]*<!--/d' "$input_file" \
        | awk 'NF {last = NR} {lines[NR] = $0} END {for (i = 1; i <= last; i++) print lines[i]}'
}

prepare_release_message() {
    local current_version=$1
    local logs status change_context

    if [[ -n "$RELEASE_MESSAGE" ]]; then
        return 0
    fi

    logs=$(get_commits_since "$current_version")
    status=$(git status --short)
    [[ -n "$logs" || -n "$status" ]] || die "No commits or working tree changes found since $current_version."

    info "No release message provided. Preparing release notes from Git history and local changes..."
    change_context=$(build_change_context "$current_version")
    MESSAGE_FILE=$(mktemp "${TMPDIR:-/tmp}/wow-addon-release.XXXXXX.md") || die "Unable to create a temporary release notes file."

    if ! generate_message_with_ollama "$MESSAGE_FILE" "$change_context"; then
        info "Ollama unavailable or generated unusable release notes. Opening a blank template instead."
        write_fallback_message_template "$MESSAGE_FILE"
    fi

    open_release_message_editor "$MESSAGE_FILE"
    RELEASE_MESSAGE=$(strip_message_comments "$MESSAGE_FILE")

    [[ -n "$RELEASE_MESSAGE" ]] || die "Release message is empty."
}

print_release_plan() {
    local branch=$1
    local current_version=$2
    local new_version=$3
    local changed_files push_mode

    changed_files=$(git status --short)
    if [[ "$DRY_RUN" == true ]]; then
        push_mode="dry run only"
    elif ! has_origin; then
        push_mode="local only (no origin remote)"
    elif [[ "$PUSH_RELEASE" == true ]]; then
        push_mode="push branch and annotated tag"
    else
        push_mode="local only (--no-push)"
    fi

    printf '\nRelease plan\n'
    printf '  Repository: %s\n' "$REPO_ROOT"
    printf '  Branch:     %s\n' "$branch"
    printf '  Version:    %s -> %s\n' "$current_version" "$new_version"
    printf '  Mode:       %s\n' "$push_mode"

    if [[ -n "$changed_files" ]]; then
        printf '\nFiles to include in the release commit:\n%s\n' "$changed_files"
    else
        printf '\nWorking tree is clean; the tag will point at the current HEAD.\n'
    fi

    printf '\nRelease message:\n%s\n\n' "$RELEASE_MESSAGE"
}

confirm_release() {
    local reply

    [[ "$ASSUME_YES" == true ]] && return 0

    read -r -p "Proceed with release? (y/N): " reply
    [[ "$reply" =~ ^[Yy]$ ]] || die "Release cancelled."
}

create_release_commit_if_needed() {
    local new_version=$1

    git add --all

    if git diff --cached --quiet; then
        info "No working tree changes to commit. Tagging the current HEAD."
        return 0
    fi

    git commit -m "$RELEASE_MESSAGE"
    RELEASE_COMMIT_CREATED=true
}

create_release_tag() {
    local tag=$1
    local message=$2

    git tag -a "$tag" -m "$tag" -m "$message"
}

push_with_recovery() {
    local branch=$1
    local tag=$2
    local message=$3

    if ! has_origin; then
        info "No origin remote configured. Skipping push."
        return 0
    fi

    if git show-ref --verify --quiet "refs/remotes/origin/$branch"; then
        if git push origin "$branch" --follow-tags; then
            return 0
        fi

        info "Initial push failed. Trying a one-time rebase and retry..."
        git fetch --prune origin --tags
        git pull --rebase --autostash origin "$branch" || {
            printf 'Automatic recovery failed during rebase. Resolve conflicts manually, then run:\n' >&2
            printf '  git push origin %s --follow-tags\n' "$branch" >&2
            return 1
        }

        git tag -d "$tag" >/dev/null 2>&1 || true
        create_release_tag "$tag" "$message"
        git push origin "$branch" --follow-tags
    else
        git push -u origin "$branch" --follow-tags
    fi
}

perform_release() {
    local branch=$1
    local new_version=$2

    if [[ "$DRY_RUN" == true ]]; then
        info "Dry run complete. No files were staged, committed, tagged, or pushed."
        return 0
    fi

    create_release_commit_if_needed "$new_version"
    create_release_tag "$new_version" "$RELEASE_MESSAGE"

    if [[ "$PUSH_RELEASE" == true ]]; then
        push_with_recovery "$branch" "$new_version" "$RELEASE_MESSAGE"
    else
        info "Skipping push because --no-push was set."
    fi
}

main() {
    local CURRENT_BRANCH CURRENT_VERSION NEW_VERSION

    trap cleanup EXIT
    parse_args "$@"
    enter_repo_root

    CURRENT_BRANCH=$(get_current_branch)
    sync_with_remote "$CURRENT_BRANCH"

    CURRENT_VERSION=$(get_latest_tag)
    NEW_VERSION=$(increment_version "$CURRENT_VERSION" "$VERSION_TYPE")
    ensure_tag_available "$NEW_VERSION"
    prepare_release_message "$CURRENT_VERSION"

    print_release_plan "$CURRENT_BRANCH" "$CURRENT_VERSION" "$NEW_VERSION"
    confirm_release
    perform_release "$CURRENT_BRANCH" "$NEW_VERSION"

    if [[ "$DRY_RUN" == true ]]; then
        printf '\nDry run for release %s completed successfully.\n' "$NEW_VERSION"
        printf 'Commit: not created.\n'
        printf 'Tag: not created.\n'
        printf 'Remote: not pushed.\n'
        return 0
    fi

    printf '\nRelease %s completed successfully.\n' "$NEW_VERSION"
    if [[ "$RELEASE_COMMIT_CREATED" == true ]]; then
        printf 'Commit: release: %s\n' "$NEW_VERSION"
    else
        printf 'Commit: none created; existing HEAD was tagged.\n'
    fi
    printf 'Tag: %s\n' "$NEW_VERSION"
    if [[ "$PUSH_RELEASE" == true && "$DRY_RUN" != true ]]; then
        printf 'Remote: pushed branch and annotated tag.\n'
    elif [[ "$DRY_RUN" == true ]]; then
        printf 'Remote: not pushed because this was a dry run.\n'
    else
        printf 'Remote: not pushed because --no-push was set.\n'
    fi
}

main "$@"
