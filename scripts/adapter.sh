#!/bin/bash
set +euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CACHE_DIR="${SCRIPT_DIR}/../cache"
CONFIG_FILE="${CACHE_DIR}/adapter-config.json"

init() {
    mkdir -p "$CACHE_DIR"
    if [[ ! -f "$CONFIG_FILE" ]]; then
        cat > "$CONFIG_FILE" << 'EOF'
{
  "endpoints": {},
  "default_timeout": 30,
  "retry_count": 3,
  "headers": {}
}
EOF
    fi
}

cmd_rest_call() {
    local method="${1:-GET}"
    local url="$2"
    local data="$3"
    
    if [[ -z "$url" ]]; then
        echo "Usage: $0 rest <GET|POST|PUT|DELETE> <url> [json-data]"
        return 1
    fi
    
    echo "═══════════════════════════════════════════════════════════"
    echo "                    🌐 REST API Call"
    echo "═══════════════════════════════════════════════════════════"
    echo "Method: $method"
    echo "URL: $url"
    [[ -n "$data" ]] && echo "Data: $data"
    echo ""
    
    local start_time=$(date +%s%3N)
    
    if [[ -n "$data" ]]; then
        response=$(curl -s -w "\n%{http_code}" -X "$method" \
            -H "Content-Type: application/json" \
            -d "$data" \
            "$url" 2>/dev/null)
    else
        response=$(curl -s -w "\n%{http_code}" -X "$method" \
            "$url" 2>/dev/null)
    fi
    
    local end_time=$(date +%s%3N)
    local elapsed=$((end_time - start_time))
    
    local status_code=$(echo "$response" | tail -1)
    local body=$(echo "$response" | sed '$d')
    
    echo "Status: $status_code"
    echo "Time: ${elapsed}ms"
    echo ""
    echo "Response:"
    echo "$body" | jq '.' 2>/dev/null || echo "$body"
    
    if [[ "$status_code" =~ ^2[0-9][0-9]$ ]]; then
        echo ""
        echo "✅ Success"
        return 0
    else
        echo ""
        echo "❌ Failed"
        return 1
    fi
}

cmd_graphql_call() {
    local endpoint="$1"
    local query="$2"
    local variables="$3"
    
    if [[ -z "$endpoint" ]]; then
        echo "Usage: $0 graphql <endpoint> <query> [variables]"
        return 1
    fi
    
    echo "═══════════════════════════════════════════════════════════"
    echo "                    📊 GraphQL Call"
    echo "═══════════════════════════════════════════════════════════"
    echo "Endpoint: $endpoint"
    echo ""
    
    local json="{\"query\": \"$query\""
    if [[ -n "$variables" ]]; then
        json="$json, \"variables\": $variables"
    fi
    json="$json}"
    
    echo "Request: $json"
    echo ""
    
    response=$(curl -s -w "\n%{http_code}" -X POST \
        -H "Content-Type: application/json" \
        -d "$json" \
        "$endpoint" 2>/dev/null)
    
    local status_code=$(echo "$response" | tail -1)
    local body=$(echo "$response" | sed '$d')
    
    echo "Status: $status_code"
    echo ""
    echo "Response:"
    echo "$body" | jq '.' 2>/dev/null || echo "$body"
}

cmd_batch() {
    local method="$1"
    local base_url="$2"
    local items="$3"
    
    if [[ -z "$items" ]]; then
        echo "Usage: $0 batch <GET|POST> <base-url> <items-json-array>"
        return 1
    fi
    
    echo "═══════════════════════════════════════════════════════════"
    echo "                    📦 Batch API Calls"
    echo "═══════════════════════════════════════════════════════════"
    echo "Base URL: $base_url"
    echo "Items: $items"
    echo ""
    
    local count=$(echo "$items" | jq 'length')
    echo "Processing $count items..."
    echo ""
    
    local results="[]"
    
    for i in $(echo "$items" | jq -r '.[] | @base64'); do
        local item=$(echo "$i" | base64 -d)
        local id=$(echo "$item" | jq -r '.id')
        
        if [[ "$method" == "GET" ]]; then
            url="$base_url/$id"
            echo "GET $url"
            curl -s "$url" > /dev/null 2>&1
        else
            echo "POST $base_url - $item"
            curl -s -X POST -H "Content-Type: application/json" -d "$item" "$base_url" > /dev/null 2>&1
        fi
    done
    
    echo ""
    echo "✅ Batch complete"
}

cmd_webhook() {
    local url="$1"
    local event="$2"
    local payload="$3"
    
    if [[ -z "$url" ]]; then
        echo "Usage: $0 webhook <url> <event> <payload-json>"
        return 1
    fi
    
    echo "═══════════════════════════════════════════════════════════"
    echo "                    🪝 Webhook"
    echo "═══════════════════════════════════════════════════════════"
    echo "URL: $url"
    echo "Event: $event"
    echo ""
    
    local json="{\"event\": \"$event\", \"data\": $payload, \"timestamp\": \"$(date -Iseconds)\"}"
    
    echo "Payload: $json"
    echo ""
    
    response=$(curl -s -w "\n%{http_code}" -X POST \
        -H "Content-Type: application/json" \
        -d "$json" \
        "$url" 2>/dev/null)
    
    local status_code=$(echo "$response" | tail -1)
    
    echo "Status: $status_code"
    
    if [[ "$status_code" =~ ^2[0-9][0-9]$ ]]; then
        echo "✅ Webhook sent"
    else
        echo "❌ Failed"
    fi
}

cmd_oauth() {
    local provider="$1"
    local action="$2"
    
    echo "═══════════════════════════════════════════════════════════"
    echo "                    🔐 OAuth Flow"
    echo "═══════════════════════════════════════════════════════════"
    echo "Provider: $provider"
    echo "Action: $action"
    echo ""
    
    case "$provider" in
        github)
            echo "GitHub OAuth:"
            echo "1. Go to: https://github.com/settings/developers"
            echo "2. Create OAuth App"
            echo "3. Get client_id and client_secret"
            ;;
        google)
            echo "Google OAuth:"
            echo "1. Go to: https://console.cloud.google.com"
            echo "2. Create OAuth credentials"
            ;;
        *)
            echo "Supported: github, google, slack"
            ;;
    esac
}

main() {
    init
    
    local cmd="${1:-}"
    shift || true
    
    case "$cmd" in
        rest)
            cmd_rest_call "$1" "$2" "$3"
            ;;
        graphql)
            cmd_graphql_call "$1" "$2" "$3"
            ;;
        batch)
            cmd_batch "$1" "$2" "$3"
            ;;
        webhook)
            cmd_webhook "$1" "$2" "$3"
            ;;
        oauth)
            cmd_oauth "$1" "$2"
            ;;
        *)
            echo "API Adapter - REST/GraphQL Integration"
            echo ""
            echo "Usage:"
            echo "  $0 rest <GET|POST|PUT|DELETE> <url> [data]     Make REST call"
            echo "  $0 graphql <endpoint> <query> [vars]            Make GraphQL call"
            echo "  $0 batch <GET|POST> <base-url> <items>         Batch API calls"
            echo "  $0 webhook <url> <event> <payload>             Send webhook"
            echo "  $0 oauth <provider> <action>                   OAuth setup"
            ;;
    esac
}

main "$@"
