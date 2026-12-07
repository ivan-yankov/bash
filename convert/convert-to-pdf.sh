function convert-to-pdf {
  cmd-dsc "Convert office document to pdf using libreoffice headless mode."
  cmd-arg outputdir dir "Output directory"
  cmd-arg file file "File to convert"
  cmd-example "convert-to-pdf outputdir file"
  cmd-parse "$@" || return $CMD_RC

  libreoffice --headless --convert-to pdf --outdir "$ARG_outputdir" "$ARG_file"
}
