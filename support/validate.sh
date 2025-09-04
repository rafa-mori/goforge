#!/usr/bin/env bash
# lib/validate.sh – Validação da versão do Go e dependências

install_package() {
  local _package_name="${1:-}"
  local _sudo_cmd=""
  local _package_manager_cmd=""

  if command -v sudo &> /dev/null; then
    if ! sudo -v &> /dev/null; then
      log error "You do not have permission to install $_package_name."
      log warn "If you want binary packing, please install $_package_name manually."
      return 1
    fi
    _sudo_cmd="sudo"
  else
    if [[ "$(id -u)" -ne 0 ]]; then
      log error "You do not have permission to install $_package_name."
      log warn "If you want binary packing, please install $_package_name manually."
      return 1
    fi
  fi
  
  if [[ "$(uname)" == "Darwin" ]]; then
    brew install "$_package_name" >/dev/null
  elif command -v apt-get &> /dev/null; then
    $_sudo_cmd apt-get install -y "$_package_name" >/dev/null
  elif command -v yum &> /dev/null; then
    $_sudo_cmd yum install -y "$_package_name" >/dev/null
  elif command -v dnf &> /dev/null; then
    $_sudo_cmd dnf install -y "$_package_name" >/dev/null
  elif command -v pacman &> /dev/null; then
    $_sudo_cmd pacman -S --noconfirm "$_package_name" >/dev/null
  elif command -v zypper &> /dev/null; then
    $_sudo_cmd zypper install -y "$_package_name" >/dev/null
  elif command -v apk &> /dev/null; then
    $_sudo_cmd apk add "$_package_name" >/dev/null
  elif command -v port &> /dev/null; then
    $_sudo_cmd port install "$_package_name" >/dev/null
  elif command -v snap &> /dev/null; then
    $_sudo_cmd snap install "$_package_name" >/dev/null
  elif command -v flatpak &> /dev/null; then
    $_sudo_cmd flatpak install flathub org.uptane.upx -y >/dev/null
  else
    log warn "If you want binary packing, please install $_package_name manually."
    return 1
  fi
  return 0
}

validate_versions() {
    local _GO_SETUP='https://raw.githubusercontent.com/rafa-mori/gosetup/refs/heads/main/go.sh'
    local go_version
    go_version=$(go version | awk '{print $3}' | tr -d 'go' || echo "")
    if [[ -z "$go_version" ]]; then
        log error "Go is not installed or not found in PATH."
        return 1
    fi
    local version_target=""
    version_target="$(grep '^go ' go.mod | awk '{print $2}')"
    if [[ -z "$version_target" ]]; then
        log error "Could not determine the target Go version from go.mod."
        return 1
    fi
    if [[ "$go_version" != "$version_target" ]]; then
      local _go_installation_output
      if [[ -t 0 ]]; then
        _go_installation_output="$(bash -c "$(curl -sSfL "${_GO_SETUP}")" -s --version "$version_target" >/dev/tty)"
      else
        _go_installation_output="$(export NON_INTERACTIVE=true; bash -c "$(curl -sSfL "${_GO_SETUP}")" -s --version "$version_target")"
      fi
      if [[ $? -ne 0 ]]; then
          log error "Failed to install Go version ${version_target}. Output: ${_go_installation_output}"
          return 1
      fi
    fi
    # Check for required dependencies upx zip tar curl gzip
    check_dependencies "git" "curl" "jq" "upx" "zip" "tar" "gzip" || return 1
    return 0
}

check_dependencies() {
  if [[ $# -eq 0 ]]; then
    log error "No dependencies specified for validation."
    return 1
  fi
  for dep in "$@"; do
    if ! command -v "$dep" > /dev/null; then
      log error "$dep is not installed."
      return 1
    fi
  done
}

get_dependencies_to_install() {
  if [[ $# -eq 0 ]]; then
    return 1
  fi
  local dependencies_to_install=()
  for dep in "$@"; do
    if ! command -v "$dep" > /dev/null; then
      dependencies_to_install+=("$dep")
    fi
  done
  if [[ ${#dependencies_to_install[@]} -gt 0 ]]; then
    echo "${dependencies_to_install[@]}"
  else
    echo ""
  fi
  return 0
}

export -f validate_versions
export -f check_dependencies
