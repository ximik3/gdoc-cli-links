#!/bin/bash

DOC_ID=""
PROJECT_ID=""



# Display help message and exit
usage() {
  echo "Usage: $(basename "$0") [-r|--refresh] --doc-id <ID> --project-id <ID> [-h|--help]"
  echo ""
  echo "Fetches and displays links from a Google Docs document."
  echo ""
  echo "Options:"
  echo "  -r, --refresh      Force refresh the links file from Google Docs API."
  echo "  -d, --doc-id       Specify the Google Doc ID. (Required)"
  echo "  -p, --project-id   Specify the Google Cloud Project ID. (Required)"
  echo "  -h, --help         Display this help message and exit."
  exit 0
}

force_refresh=false

while getopts "r:d:p:h-:" opt; do
  case "$opt" in
    r)
      force_refresh=true
      ;;
    d)
      DOC_ID="$OPTARG"
      ;;
    p)
      PROJECT_ID="$OPTARG"
      ;;
    h)
      usage
      ;;
    -)
      case "${OPTARG}" in
        refresh)
          force_refresh=true
          ;;
        doc-id=*)
          DOC_ID="${OPTARG#*=}"
          ;;
        project-id=*)
          PROJECT_ID="${OPTARG#*=}"
          ;;
        help)
          usage
          ;;
        *)
          echo "Invalid option: --${OPTARG}" >&2
          exit 1
          ;;
      esac
      ;;
    \?)
      echo "Invalid option: -$OPTARG" >&2
      exit 1
      ;;
  esac
done
shift $((OPTIND - 1))

# Function to check if required scopes are present in the access token
check_token_scopes() {
  local token="$1"
  local required_scopes_str="https://www.googleapis.com/auth/cloud-platform https://www.googleapis.com/auth/documents.readonly"

  if [ -z "$token" ]; then
    return 1 # Token is empty
  fi

  # Get token info
  token_info=$(curl -s "https://oauth2.googleapis.com/tokeninfo?access_token=$token")
  if [ $? -ne 0 ]; then
    return 1 # Failed to get token info
  fi

  current_scopes=$(echo "$token_info" | jq -r '.scope' 2>/dev/null)
  if [ "$current_scopes" == "null" ] || [ -z "$current_scopes" ]; then
      return 1 # No scope in token info or jq failed
  fi

  # Check if all required scopes are present in current scopes
  for req_scope in $required_scopes_str; do
    if ! echo "$current_scopes" | grep -q "\b$req_scope\b"; then
      return 1 # Required scope not found
    fi
  done
  return 0 # All required scopes are present
}

# Validate required arguments
if [ -z "$DOC_ID" ]; then
  echo "Error: --doc-id is required." >&2
  usage
fi

if [ -z "$PROJECT_ID" ]; then
  echo "Error: --project-id is required." >&2
  usage
fi

CACHE="/tmp/$DOC_ID.json"

if [ "$force_refresh" = true ] || [ ! -f "$CACHE" ]; then
  if [ "$force_refresh" = true ]; then
    echo "Force refreshing CACHE file at $CACHE. Attempting to download from Google Docs API..." >&2
  else
    echo "CACHE file not found at $CACHE. Attempting to download from Google Docs API..." >&2
  fi

  # Get application-default access token
  access_token=$(gcloud auth application-default print-access-token 2>/dev/null)

  # Check token and scopes
  if ! check_token_scopes "$access_token"; then
    echo "gcloud application-default access token missing or lacking required scopes. Attempting to log in..." >&2
    gcloud auth application-default login --scopes=https://www.googleapis.com/auth/cloud-platform,https://www.googleapis.com/auth/documents.readonly
    access_token=$(gcloud auth application-default print-access-token 2>/dev/null) # Try again after login
    if ! check_token_scopes "$access_token"; then
      echo "Error: Failed to obtain gcloud application-default access token with required scopes even after login attempt. Please ensure gcloud is installed and authenticated." >&2
      exit 1
    fi
  fi

  # Construct API URL
  DOCS_API_URL="https://docs.googleapis.com/v1/documents/$DOC_ID"

  # Download the document
  if ! curl -s -H "Authorization: Bearer $access_token" -H "X-Goog-User-Project: $PROJECT_ID" "$DOCS_API_URL" -o "$CACHE"; then
    echo "Error: Failed to download document from Google Docs API." >&2
    exit 1
  fi

  echo "Downloaded document to $CACHE" >&2
fi


# Picking available OS opener
if command -v xdg-open >/dev/null 2>&1; then
  OPENER=xdg-open         # Linux / many desktops
elif command -v open >/dev/null 2>&1; then
  OPENER=open             # macOS
elif command -v cygstart >/dev/null 2>&1; then
  OPENER=cygstart         # Git Bash / Cygwin
else
  echo "No URL opener found (xdg-open/open/cygstart)." >&2
  OPENER=echo
fi


cat $CACHE | jq -r '.body.content[] | select(.paragraph != null) | .paragraph as $p | { type: $p.paragraphStyle.namedStyleType, text: [$p.elements[]?.textRun.content] | add | gsub("\\n"; "") | split(":") | first, url: ([$p.elements[]?.textRun.textStyle.link.url | select(. != null)] | .[-1]) } | (.type + "\t" + .text + "\t" + .url)' | awk -F"\t" '
BEGIN {
    h1_text = "";
    h3_text = "";
    url = "";
}
{
    type = $1;
    text = $2;
    url = $3;
    if (type == "HEADING_1") {
        h1_text = text;
        h3_text = " ";
        url = "<>";
    } else if (type == "HEADING_3") {
        h3_text = text;
        url = "";
    } else if (type == "NORMAL_TEXT" && text != "Table of Contents" && text != "" && url != null) {
        print "\033[33m" h1_text "\033[0m | \033[90m" h3_text "\033[0m | \033[36m" text "\033[0m\t" url;
    }
}' | fzf --ansi --delimiter="\t" --with-nth=1 --accept-nth=2 \
    --bind "enter:execute-silent($OPENER {2})+abort" \
    --bind=ctrl-k:kill-line

