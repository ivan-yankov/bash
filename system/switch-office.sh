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
    # Microsoft Word documents
    "application/vnd.openxmlformats-officedocument.wordprocessingml.document"  # .docx
    "application/msword"                                                       # .doc
    "application/vnd.ms-word.document.macroEnabled.12"                          # .docm

    # Microsoft Word templates
    "application/vnd.openxmlformats-officedocument.wordprocessingml.template"  # .dotx
    "application/msword-template"                                              # .dot
    "application/vnd.ms-word.template.macroEnabled.12"                          # .dotm

    # OpenDocument documents and templates
    "application/vnd.oasis.opendocument.text"                                  # .odt
    "application/vnd.oasis.opendocument.text-template"                         # .ott
  )

  local sheet_mimes=(
    # Microsoft Excel documents
    "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"         # .xlsx
    "application/vnd.ms-excel"                                                 # .xls, .xlt
    "application/vnd.ms-excel.sheet.macroEnabled.12"                            # .xlsm
    "application/vnd.ms-excel.sheet.binary.macroEnabled.12"                     # .xlsb

    # Microsoft Excel templates
    "application/vnd.openxmlformats-officedocument.spreadsheetml.template"      # .xltx
    "application/vnd.ms-excel.template.macroEnabled.12"                         # .xltm

    # OpenDocument documents and templates
    "application/vnd.oasis.opendocument.spreadsheet"                           # .ods
    "application/vnd.oasis.opendocument.spreadsheet-template"                  # .ots
  )

  local slide_mimes=(
    # Microsoft PowerPoint documents
    "application/vnd.openxmlformats-officedocument.presentationml.presentation" # .pptx
    "application/vnd.ms-powerpoint"                                           # .ppt, .pot, .pps
    "application/vnd.ms-powerpoint.presentation.macroEnabled.12"                # .pptm

    # Microsoft PowerPoint templates
    "application/vnd.openxmlformats-officedocument.presentationml.template"     # .potx
    "application/vnd.ms-powerpoint.template.macroEnabled.12"                    # .potm

    # Microsoft PowerPoint slideshows
    "application/vnd.openxmlformats-officedocument.presentationml.slideshow"    # .ppsx
    "application/vnd.ms-powerpoint.slideshow.macroEnabled.12"                   # .ppsm

    # OpenDocument documents and templates
    "application/vnd.oasis.opendocument.presentation"                         # .odp
    "application/vnd.oasis.opendocument.presentation-template"                # .otp
  )

  local all_mimes=(
    "${word_mimes[@]}"
    "${sheet_mimes[@]}"
    "${slide_mimes[@]}"
  )

  local rc=0
  local suite_name=""

  # Helper to apply a .desktop handler and optionally print progress.
  # Verify each association and continue processing on failure.
  _apply_mime() {
    local desktop="$1"
    shift

    local mime current
    local failed=0

    for mime in "$@"; do
      if ! xdg-mime default "$desktop" "$mime"; then
        printf "Error: Failed to set %s -> %s\n" \
          "$mime" "$desktop" >&2
        failed=1
        continue
      fi

      if ! current="$(xdg-mime query default "$mime" 2>/dev/null)"; then
        printf "Warning: Unable to verify association for %s\n" \
          "$mime" >&2
        failed=1
        continue
      fi

      if [[ "$current" != "$desktop" ]]; then
        printf "Warning: Association mismatch for %s\n" "$mime" >&2
        printf "  Expected: %s\n" "$desktop" >&2
        printf "  Actual:   %s\n" "${current:-unset}" >&2
        failed=1
        continue
      fi

      if [[ "$ARG_verbose" == "1" || "$ARG_verbose" == "true" ]]; then
        printf "  %-85s -> %s\n" "$mime" "$desktop"
      fi
    done

    return "$failed"
  }

  case "$ARG_suite" in
    onlyoffice)
      local oo_desktop="onlyoffice-desktopeditors.desktop"

      if [[ ! -f "/usr/share/applications/$oo_desktop" ]]; then
        echo "Error: /usr/share/applications/$oo_desktop not found." >&2
        rc=1
      else
        suite_name="ONLYOFFICE"
        _apply_mime "$oo_desktop" "${all_mimes[@]}" || rc=1
      fi
      ;;

    libreoffice)
      local lo_writer="libreoffice-writer.desktop"
      local lo_calc="libreoffice-calc.desktop"
      local lo_impress="libreoffice-impress.desktop"
      local lo_startcenter="libreoffice-startcenter.desktop"

      suite_name="LibreOffice"

      if [[ -f "/usr/share/applications/$lo_writer" ]]; then
        _apply_mime "$lo_writer" "${word_mimes[@]}" || rc=1
        _apply_mime "$lo_calc" "${sheet_mimes[@]}" || rc=1
        _apply_mime "$lo_impress" "${slide_mimes[@]}" || rc=1
      elif [[ -f "/usr/share/applications/$lo_startcenter" ]]; then
        _apply_mime "$lo_startcenter" "${all_mimes[@]}" || rc=1
      else
        echo "Error: LibreOffice .desktop files not found in /usr/share/applications." >&2
        rc=1
      fi
      ;;

    status)
      local mime current

      for mime in "${all_mimes[@]}"; do
        current="$(xdg-mime query default "$mime" 2>/dev/null)" || current=""
        printf "  %-85s -> %s\n" "$mime" "${current:-unset}"
      done
      ;;

    *)
      echo "Error: Invalid suite '$ARG_suite'. Expected: onlyoffice, libreoffice, or status." >&2
      rc=1
      ;;
  esac

  # Always clean up the helper, including on failure.
  unset -f _apply_mime

  # Report the final result only for switching operations.
  if [[ -n "$suite_name" ]]; then
    if [[ "$rc" == "0" ]]; then
      echo "Default office suite switched to $suite_name."
    else
      echo "Error: Failed to fully switch default office suite to $suite_name." >&2
    fi
  fi

  return "$rc"
}
