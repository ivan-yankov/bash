function convert-pdf-to-gray {
  cmd-dsc "Convert pdf file to gray scale color mode."
  cmd-arg input file "Input file"
  cmd-arg output string "Output file"
  cmd-example "convert-pdf-to-gray input.pdf output.pdf"
  cmd-parse "$@" || return $CMD_RC

  echo $ARG_input
  echo $ARG_output
  
  gs -sDEVICE=pdfwrite -sProcessColorModel=DeviceGray -sColorConversionStrategy=Gray -dOverrideICC -o "$ARG_output" "$ARG_input"
}
