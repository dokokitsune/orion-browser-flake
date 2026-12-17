# Updates sources.json from upstream GitHub releases.
# Run via: nix run .#update [-- --force] [-- --reflect-cpp|--all]

sources_file="sources.json"
force=false
update_reflect_cpp=false

for arg in "$@"; do
  case "$arg" in
    --force)
      force=true
      ;;
    --reflect-cpp|--all)
      update_reflect_cpp=true
      ;;
    -h|--help)
      echo "Usage: nix run .#update -- [--force] [--reflect-cpp|--all]"
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 1
      ;;
  esac
done

if [ ! -f "$sources_file" ]; then
  echo "Error: $sources_file not found in current directory ($(pwd))." >&2
  echo "Run this command from the repository root." >&2
  exit 1
fi

github_api() {
  local url="$1"
  local -a headers=(
    -H "Accept: application/vnd.github+json"
    -H "X-GitHub-Api-Version: 2022-11-28"
  )
  local token="${GITHUB_TOKEN:-${GH_TOKEN:-}}"
  if [ -n "$token" ]; then
    headers+=(-H "Authorization: Bearer $token")
  fi
  curl --fail --silent --show-error --location "${headers[@]}" "$url"
}

prefetch_github_tag_hash() {
  local owner="$1"
  local repo="$2"
  local tag="$3"
  local url="https://github.com/${owner}/${repo}/archive/refs/tags/${tag}.tar.gz"
  local hash
  hash="$(nix --extra-experimental-features nix-command \
    store prefetch-file --unpack --json "$url" | jq -r '.hash // empty')"

  if [ -z "$hash" ]; then
    echo "Error: failed to compute hash for ${owner}/${repo} ${tag}." >&2
    exit 1
  fi
  printf '%s\n' "$hash"
}

write_sources() {
  local jq_filter="$1"
  shift
  local tmp
  tmp="$(mktemp "${sources_file}.XXXXXX")"
  if jq "$@" "$jq_filter" "$sources_file" > "$tmp"; then
    mv "$tmp" "$sources_file"
  else
    rm -f "$tmp"
    return 1
  fi
}

update_orion() {
  local owner="DoublOne-Studios"
  local repo="orion-linux"

  echo "Checking latest release for ${owner}/${repo}..."
  local tag
  tag="$(github_api "https://api.github.com/repos/${owner}/${repo}/releases?per_page=20" \
    | jq -r '[.[] | select(.draft == false)][0].tag_name // empty')"

  if [ -z "$tag" ]; then
    echo "No GitHub releases found; falling back to latest tag..."
    tag="$(github_api "https://api.github.com/repos/${owner}/${repo}/tags?per_page=1" \
      | jq -r '.[0].name // empty')"
  fi

  if [ -z "$tag" ]; then
    echo "Error: could not determine latest release or tag for ${owner}/${repo}." >&2
    exit 1
  fi

  local version="${tag#v}"
  local current_tag current_hash
  current_tag="$(jq -r '.["orion-browser"].tag // empty' "$sources_file")"
  current_hash="$(jq -r '.["orion-browser"].hash // empty' "$sources_file")"

  if [ "$force" = false ] && [ "$tag" = "$current_tag" ] && [ -n "$current_hash" ]; then
    echo "orion-browser is already up to date (${tag})."
    return 0
  fi

  echo "Prefetching ${owner}/${repo} ${tag}..."
  local hash
  hash="$(prefetch_github_tag_hash "$owner" "$repo" "$tag")"

  # shellcheck disable=SC2016
  write_sources \
    '.["orion-browser"] = { version: $version, tag: $tag, hash: $hash }' \
    --arg version "$version" \
    --arg tag "$tag" \
    --arg hash "$hash"

  echo "Updated orion-browser: ${current_tag:-none} -> ${tag}"
}

update_reflect_cpp_pkg() {
  local owner="getml"
  local repo="reflect-cpp"

  echo "Checking latest release for ${owner}/${repo}..."
  local tag
  tag="$(github_api "https://api.github.com/repos/${owner}/${repo}/releases/latest" \
    | jq -r '.tag_name // empty')"

  if [ -z "$tag" ]; then
    echo "Error: could not determine latest release for ${owner}/${repo}." >&2
    exit 1
  fi

  local version="${tag#v}"
  local current_version current_hash
  current_version="$(jq -r '.["reflect-cpp"].version // empty' "$sources_file")"
  current_hash="$(jq -r '.["reflect-cpp"].hash // empty' "$sources_file")"

  if [ "$force" = false ] && [ "$version" = "$current_version" ] && [ -n "$current_hash" ]; then
    echo "reflect-cpp is already up to date (v${version})."
    return 0
  fi

  echo "Prefetching ${owner}/${repo} ${tag}..."
  local hash
  hash="$(prefetch_github_tag_hash "$owner" "$repo" "$tag")"

  # shellcheck disable=SC2016
  write_sources \
    '.["reflect-cpp"] = { version: $version, hash: $hash }' \
    --arg version "$version" \
    --arg hash "$hash"

  echo "Updated reflect-cpp: ${current_version:-none} -> ${version}"
}

update_orion

if [ "$update_reflect_cpp" = true ]; then
  update_reflect_cpp_pkg
fi
