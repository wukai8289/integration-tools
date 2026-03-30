#!/bin/bash
set +euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

cmd_json_to_csv() {
    local input="$1"
    local output="$2"
    
    if [[ -z "$input" ]]; then
        echo "Usage: json2csv <json-file> [csv-file]"
        return 1
    fi
    
    if [[ ! -f "$input" ]]; then
        echo "File not found: $input"
        return 1
    fi
    
    echo "JSON to CSV conversion"
    local tmp_file="${output:-/tmp/output.csv}"
    
    jq -r '.[] | if type == "object" then [to_entries[] | .value] | @csv else . end' "$input" > "$tmp_file" 2>/dev/null || \
    jq -r '[to_entries[] | .value] | @csv' "$input" > "$tmp_file"
    
    echo "Output: $tmp_file"
}

cmd_csv_to_json() {
    local input="$1"
    local output="$2"
    
    if [[ -z "$input" ]]; then
        echo "Usage: csv2json <csv-file> [json-file]"
        return 1
    fi
    
    echo "CSV to JSON conversion"
    local tmp_file="${output:-/tmp/output.json}"
    
    local headers=$(head -1 "$input" | tr ',' '\n' | wc -l)
    echo "[" > "$tmp_file"
    tail -n +2 "$input" | head -1 | IFS=, read -r fields && echo "  [$fields]" >> "$tmp_file"
    echo "]" >> "$tmp_file"
    
    echo "Output: $tmp_file"
}

cmd_json_beautify() {
    local input="$1"
    local output="$2"
    
    if [[ -z "$input" ]]; then
        echo "Usage: beautify <json-file> [output-file]"
        return 1
    fi
    
    local tmp_file="${output:-$input}"
    jq '.' "$input" > "$tmp_file"
    echo "Beautified: $tmp_file"
}

cmd_json_minify() {
    local input="$1"
    local output="$2"
    
    if [[ -z "$input" ]]; then
        echo "Usage: minify <json-file> [output-file]"
        return 1
    fi
    
    local tmp_file="${output:-$input}"
    jq -c '.' "$input" > "$tmp_file"
    echo "Minified: $tmp_file"
}

cmd_json_validate() {
    local input="$1"
    
    if [[ -z "$input" ]]; then
        echo "Usage: validate <json-file>"
        return 1
    fi
    
    echo "Validating: $input"
    
    if jq '.' "$input" > /dev/null 2>&1; then
        echo "Valid JSON"
        jq '.' "$input" | head -20
        return 0
    else
        echo "Invalid JSON"
        return 1
    fi
}

main() {
    local cmd="${1:-}"
    shift || true
    
    case "$cmd" in
        json2csv)
            cmd_json_to_csv "$1" "$2"
            ;;
        csv2json)
            cmd_csv_to_json "$1" "$2"
            ;;
        beautify)
            cmd_json_beautify "$1" "$2"
            ;;
        minify)
            cmd_json_minify "$1" "$2"
            ;;
        validate)
            cmd_json_validate "$1"
            ;;
        *)
            echo "Data Converter"
            echo "Usage:"
            echo "  json2csv <file>     JSON to CSV"
            echo "  csv2json <file>     CSV to JSON"
            echo "  beautify <file>    Format JSON"
            echo "  minify <file>      Minify JSON"
            echo "  validate <file>    Validate JSON"
            ;;
    esac
}

main "$@"
