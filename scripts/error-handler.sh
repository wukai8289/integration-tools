#!/bin/bash
set +euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="${SCRIPT_DIR}/../cache"

init() {
    mkdir -p "$LOG_DIR"
}

log_error() {
    local error_code="$1"
    local message="$2"
    local context="$3"
    
    local timestamp=$(date -Iseconds)
    local log_file="${LOG_DIR}/errors.jsonl"
    
    echo "{\"timestamp\":\"$timestamp\",\"code\":\"$error_code\",\"message\":\"$message\",\"context\":\"$context\"}" >> "$log_file"
    
    echo "❌ Error [$error_code]: $message"
}

handle_http_error() {
    local status_code="$1"
    
    case "$status_code" in
        400)
            log_error "BAD_REQUEST" "请求参数错误" "HTTP $status_code"
            echo "💡 提示: 检查请求参数格式是否正确"
            ;;
        401)
            log_error "UNAUTHORIZED" "认证失败" "HTTP $status_code"
            echo "💡 提示: 检查API密钥或Token是否有效"
            ;;
        403)
            log_error "FORBIDDEN" "权限不足" "HTTP $status_code"
            echo "💡 提示: 检查是否有访问此资源的权限"
            ;;
        404)
            log_error "NOT_FOUND" "资源不存在" "HTTP $status_code"
            echo "💡 提示: 检查URL路径是否正确"
            ;;
        429)
            log_error "RATE_LIMIT" "请求频率超限" "HTTP $status_code"
            echo "💡 提示: 降低请求频率，增加重试间隔"
            ;;
        500)
            log_error "SERVER_ERROR" "服务器内部错误" "HTTP $status_code"
            echo "💡 提示: 稍后重试，联系API提供商"
            ;;
        502)
            log_error "BAD_GATEWAY" "网关错误" "HTTP $status_code"
            echo "💡 提示: 服务暂时不可用，等待恢复"
            ;;
        503)
            log_error "SERVICE_UNAVAILABLE" "服务不可用" "HTTP $status_code"
            echo "💡 提示: 服务暂时不可用，稍后重试"
            ;;
        504)
            log_error "GATEWAY_TIMEOUT" "网关超时" "HTTP $status_code"
            echo "💡 提示: 增加超时时间"
            ;;
        *)
            log_error "UNKNOWN" "未知错误" "HTTP $status_code"
            echo "💡 提示: 未知错误码，请查阅API文档"
            ;;
    esac
}

handle_network_error() {
    local error="$1"
    
    case "$error" in
        *"Connection refused"*)
            log_error "CONNECTION_REFUSED" "连接被拒绝" "$error"
            echo "💡 提示: 服务未启动或端口错误"
            ;;
        *"Connection timeout"*)
            log_error "TIMEOUT" "连接超时" "$error"
            echo "💡 提示: 网络慢或服务端超时，增加超时时间"
            ;;
        *"No route to host"*)
            log_error "NO_ROUTE" "无法路由" "$error"
            echo "💡 提示: 检查网络连接"
            ;;
        *"Name or service not known"*)
            log_error "DNS_ERROR" "DNS解析失败" "$error"
            echo "💡 提示: 检查域名是否正确"
            ;;
        *"SSL"*)
            log_error "SSL_ERROR" "SSL证书错误" "$error"
            echo "💡 提示: 检查SSL证书是否有效"
            ;;
        *)
            log_error "NETWORK_ERROR" "网络错误" "$error"
            echo "💡 提示: 检查网络连接"
            ;;
    esac
}

handle_json_error() {
    local error="$1"
    
    if [[ "$error" == *"parse error"* ]]; then
        log_error "JSON_PARSE_ERROR" "JSON解析错误" "$error"
        echo "💡 提示: JSON格式不正确，检查语法"
        return 0
    fi
    
    if [[ "$error" == *"Invalid"* ]]; then
        log_error "JSON_INVALID" "无效JSON" "$error"
        echo "💡 提示: JSON格式无效"
        return 0
    fi
    
    return 1
}

cmd_catch() {
    local error_message="$1"
    local error_type="${2:-auto}"
    
    echo "═══════════════════════════════════════════════════════════"
    echo "                    🐛 Error Handler"
    echo "═══════════════════════════════════════════════════════════"
    echo "Error: $error_message"
    echo "Type: $error_type"
    echo ""
    
    if [[ "$error_type" == "auto" ]]; then
        if [[ "$error_message" =~ ^[0-9]+$ ]]; then
            handle_http_error "$error_message"
        elif [[ "$error_message" == *"HTTP"* ]]; then
            local code=$(echo "$error_message" | grep -oE '[0-9]{3}' | head -1)
            handle_http_error "$code"
        elif [[ "$error_message" == *"json"* || "$error_message" == *"JSON"* ]]; then
            handle_json_error "$error_message"
        else
            handle_network_error "$error_message"
        fi
    elif [[ "$error_type" == "http" ]]; then
        handle_http_error "$error_message"
    elif [[ "$error_type" == "network" ]]; then
        handle_network_error "$error_message"
    elif [[ "$error_type" == "json" ]]; then
        handle_json_error "$error_message"
    fi
}

cmd_retry() {
    local command="$1"
    local max_attempts="${2:-3}"
    local delay="${3:-1}"
    
    echo "═══════════════════════════════════════════════════════════"
    echo "                    🔄 Retry Handler"
    echo "═══════════════════════════════════════════════════════════"
    echo "Command: $command"
    echo "Max Attempts: $max_attempts"
    echo "Delay: ${delay}s"
    echo ""
    
    local attempt=1
    
    while [[ $attempt -le $max_attempts ]]; do
        echo "Attempt $attempt/$max_attempts..."
        
        if eval "$command" 2>/dev/null; then
            echo "✅ Success on attempt $attempt"
            return 0
        fi
        
        if [[ $attempt -lt $max_attempts ]]; then
            echo "⚠️  Failed, retrying in ${delay}s..."
            sleep "$delay"
            delay=$((delay * 2))
        fi
        
        attempt=$((attempt + 1))
    done
    
    echo "❌ All attempts failed"
    return 1
}

cmd_circuit_breaker() {
    local action="$1"
    local name="${2:-default}"
    
    local state_file="${LOG_DIR}/circuit-${name}.json"
    
    echo "═══════════════════════════════════════════════════════════"
    echo "                    🔌 Circuit Breaker"
    echo "═══════════════════════════════════════════════════════════"
    echo "Name: $name"
    echo "Action: $action"
    echo ""
    
    case "$action" in
        status)
            if [[ -f "$state_file" ]]; then
                cat "$state_file" | jq '.'
            else
                echo "🟢 CLOSED (no failures)"
            fi
            ;;
        open)
            echo '{"state":"open","failures":5}' > "$state_file"
            echo "🔴 Circuit OPENED"
            ;;
        close)
            echo '{"state":"closed","failures":0}' > "$state_file"
            echo "🟢 Circuit CLOSED"
            ;;
        reset)
            rm -f "$state_file"
            echo "✅ Circuit reset"
            ;;
    esac
}

cmd_fallback() {
    local primary="$1"
    local fallback="$2"
    
    echo "═══════════════════════════════════════════════════════════"
    echo "                    🛟 Fallback Handler"
    echo "═══════════════════════════════════════════════════════════"
    echo "Primary: $primary"
    echo "Fallback: $fallback"
    echo ""
    
    echo "Running primary..."
    if eval "$primary" 2>/dev/null; then
        echo "✅ Primary succeeded"
        return 0
    fi
    
    echo "⚠️  Primary failed, running fallback..."
    if eval "$fallback" 2>/dev/null; then
        echo "✅ Fallback succeeded"
        return 0
    fi
    
    echo "❌ Both failed"
    return 1
}

cmd_errors() {
    local log_file="${LOG_DIR}/errors.jsonl"
    
    echo "═══════════════════════════════════════════════════════════"
    echo "                    📋 Error Log"
    echo "═══════════════════════════════════════════════════════════"
    echo ""
    
    if [[ -f "$log_file" ]]; then
        tail -20 "$log_file" | jq -s '.' | jq '.'
    else
        echo "No errors logged"
    fi
}

cmd_clear_errors() {
    local log_file="${LOG_DIR}/errors.jsonl"
    rm -f "$log_file"
    echo "✅ Error log cleared"
}

main() {
    init
    
    local cmd="${1:-}"
    shift || true
    
    case "$cmd" in
        catch)
            cmd_catch "$1" "$2"
            ;;
        retry)
            cmd_retry "$1" "$2" "$3"
            ;;
        circuit)
            cmd_circuit_breaker "$1" "$2"
            ;;
        fallback)
            cmd_fallback "$1" "$2"
            ;;
        errors)
            cmd_errors
            ;;
        clear)
            cmd_clear_errors
            ;;
        *)
            echo "Error Handler Framework"
            echo ""
            echo "Usage:"
            echo "  $0 catch <error> [type]     Handle error (auto|http|network|json)"
            echo "  $0 retry <cmd> [attempts]   Retry with backoff"
            echo "  $0 circuit <action> [name]  Circuit breaker"
            echo "  $0 fallback <cmd> <cmd>     Primary with fallback"
            echo "  $0 errors                    Show error log"
            echo "  $0 clear                      Clear error log"
            ;;
    esac
}

main "$@"
