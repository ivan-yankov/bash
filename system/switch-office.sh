function switch-office {
  cmd-dsc "Switch default office document associations between ONLYOFFICE and LibreOffice."
  cmd-dsc "Updates xdg-mime defaults for MS Office and OpenDocument formats without uninstalling either suite."
  cmd-arg suite string "Target suite: onlyoffice, libreoffice, or status"
  cmd-flag -v --verbose "Print detailed MIME association changes"
  cmd-example "switch-office onlyoffice"
  cmd-example "switch-office libreoffice --verbose"
  cmd-example "switch-office status"
  cmd-parse "$@" || return $CMD_RC

  local word_mimes=(
    "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
    "application/msword"
    "application/vnd.oasis.opendocument.text"
  )
  local sheet_mimes=(
    "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
    "application/vnd.ms-excel"
    "application/vnd.oasis.opendocument.spreadsheet"
  )
  local slide_mimes=(
    "application/vnd.openxmlformats-officedocument.presentationml.presentation"
    "application/vnd.ms-powerpoint"
    "application/vnd.oasis.opendocument.presentation"
  )
  local all_mimes=("${word_mimes[@]}" "${sheet_mimes[@]}" "${slide_mimes[@]}")

  # Helper to apply a .desktop handler and optionally print progress
  _apply_mime() {
    local desktop="$1"
    shift
    local mime
    for mime in "$@"; do
      xdg-mime default "$desktop" "$mime" || return 1
      if [[ "$ARG_verbose" == "1" || "$ARG_verbose" == "true" ]]; then
        printf "  %-65s -> %s\n" "$mime" "$desktop"
      fi
    done
  }

  case "$ARG_suite" in
    onlyoffice)
      local oo_desktop="onlyoffice-desktopeditors.desktop"
      if [[ ! -f "/usr/share/applications/$oo_desktop" ]]; then
        echo "Error: /usr/share/applications/$oo_desktop not found." >&2
        return 1
      fi
      _apply_mime "$oo_desktop" "${all_mimes[@]}" || return 1
      echo "Default office suite switched to ONLYOFFICE."
      ;;

    libreoffice)
      if [[ -f "/usr/share/applications/libreoffice-writer.desktop" ]]; then
        _apply_mime "libreoffice-writer.desktop" "${word_mimes[@]}" || return 1
        _apply_mime "libreoffice-calc.desktop" "${sheet_mimes[@]}" || return 1
        _apply_mime "libreoffice-impress.desktop" "${slide_mimes[@]}" || return 1
      elif [[ -f "/usr/share/applications/libreoffice-startcenter.desktop" ]]; then
        _apply_mime "libreoffice-startcenter.desktop" "${all_mimes[@]}" || return 1
      else
        echo "Error: LibreOffice .desktop files not found in /usr/share/applications." >&2
        return 1
      fi
      echo "Default office suite switched to LibreOffice."
      ;;

    status)
      local mime current
      for mime in "${all_mimes[@]}"; do
        current="$(xdg-mime query default "$mime" 2>/dev/null || echo "unset")"
        printf "  %-65s -> %s\n" "$mime" "$current"
      done
      ;;

    *)
      echo "Error: Invalid suite '$ARG_suite'. Expected: onlyoffice, libreoffice, or status." >&2
      return 1
      ;;
  esac

  unset -f _apply_mime
}
