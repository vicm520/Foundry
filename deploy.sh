#!/bin/bash

# 通用智能合约部署脚本 (Bash版本)
# 使用 forge create 命令实现真正的通用部署
# 作者: AI Assistant
# 版本: 1.0

set -e  # 遇到错误时退出

# 默认配置
CONFIG_FILE=".env"
DRY_RUN=false
HELP=false

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
NC='\033[0m' # No Color

# 输出函数
log_error() {
    echo -e "${RED}❌ 错误: $1${NC}" >&2
}

log_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

log_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

log_info() {
    echo -e "${CYAN}ℹ️  $1${NC}"
}

log_header() {
    echo -e "${MAGENTA}$1${NC}"
}

# 错误退出函数
error_exit() {
    log_error "$1"
    exit 1
}

# 显示帮助信息
show_help() {
    cat << EOF
通用智能合约部署脚本 (Bash版本)

用法:
    ./deploy.sh [选项]

选项:
    -c, --config <file>    指定环境配置文件路径 (默认: .env)
    -d, --dry-run         仅显示将要执行的命令，不实际部署
    -h, --help            显示此帮助信息

环境变量配置 (在 .env 文件中设置):
    CONTRACT_PATH          合约文件路径 (例如: src/MyToken.sol:MyToken)
    CONSTRUCTOR_ARGS       构造函数参数 (JSON数组格式，例如: ["MyToken", "MTK"])
    RPC_URL               RPC节点URL
    PRIVATE_KEY           部署账户私钥
    ETHERSCAN_API_KEY     Etherscan API密钥 (用于验证)
    VERIFY_CONTRACT       是否验证合约 (true/false，默认: true)
    GAS_LIMIT             Gas限制 (可选)
    GAS_PRICE             Gas价格 (可选)
    VALUE                 发送的ETH数量 (可选，默认: 0)

示例:
    ./deploy.sh                           # 使用默认 .env 文件部署
    ./deploy.sh --dry-run                # 预览部署命令
    ./deploy.sh --config prod.env        # 使用指定配置文件
EOF
}

# 解析命令行参数
parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            -c|--config)
                CONFIG_FILE="$2"
                shift 2
                ;;
            -d|--dry-run)
                DRY_RUN=true
                shift
                ;;
            -h|--help)
                HELP=true
                shift
                ;;
            *)
                error_exit "未知参数: $1"
                ;;
        esac
    done
}

# 检查必要工具
check_prerequisites() {
    log_info "检查必要工具..."
    
    # 检查 forge 命令
    if ! command -v forge &> /dev/null; then
        error_exit "未找到 forge 命令。请确保已安装 Foundry。"
    fi
    
    local forge_version=$(forge --version | head -n1)
    log_success "Foundry 已安装: $forge_version"
    
    # 检查 jq 命令 (用于 JSON 解析)
    if ! command -v jq &> /dev/null; then
        log_warning "未找到 jq 命令，JSON 解析功能可能受限。建议安装: sudo apt install jq"
    fi
}

# 加载环境变量
load_environment() {
    local config_path="$1"
    
    log_info "加载配置文件: $config_path"
    
    if [[ ! -f "$config_path" ]]; then
        error_exit "配置文件不存在: $config_path"
    fi
    
    # 读取 .env 文件并设置环境变量
    while IFS= read -r line; do
        # 跳过注释和空行
        if [[ "$line" =~ ^[[:space:]]*# ]] || [[ -z "$line" ]]; then
            continue
        fi
        
        # 解析 key=value 格式
        if [[ "$line" =~ ^([^=]+)=(.*)$ ]]; then
            local key="${BASH_REMATCH[1]}"
            local value="${BASH_REMATCH[2]}"
            
            # 移除引号
            value=$(echo "$value" | sed 's/^"//;s/"$//')
            
            # 导出环境变量
            export "$key"="$value"
            log_info "已加载: $key"
        fi
    done < "$config_path"
}

# 验证必需的环境变量
check_required_variables() {
    local required_vars=("CONTRACT_PATH" "RPC_URL" "PRIVATE_KEY")
    local missing_vars=()
    
    for var in "${required_vars[@]}"; do
        if [[ -z "${!var}" ]]; then
            missing_vars+=("$var")
        fi
    done
    
    if [[ ${#missing_vars[@]} -gt 0 ]]; then
        error_exit "缺少必需的环境变量: ${missing_vars[*]}"
    fi
    
    log_success "所有必需的环境变量已设置"
}

# 解析构造函数参数
parse_constructor_args() {
    if [[ -z "$CONSTRUCTOR_ARGS" ]]; then
        echo ""
        return
    fi
    
    # 如果有 jq，使用它解析 JSON
    if command -v jq &> /dev/null; then
        echo "$CONSTRUCTOR_ARGS" | jq -r '.[]' 2>/dev/null || echo "$CONSTRUCTOR_ARGS"
    else
        # 简单的 JSON 数组解析
        echo "$CONSTRUCTOR_ARGS" | sed 's/^\[//;s/\]$//;s/","/"\n"/g' | sed 's/^"//;s/"$//'
    fi
}

# 构建 forge create 命令
build_deploy_command() {
    local cmd=("forge" "create" "$CONTRACT_PATH")
    cmd+=("--rpc-url" "$RPC_URL")
    cmd+=("--private-key" "$PRIVATE_KEY")
    cmd+=("--broadcast")
    
    # 构造函数参数
    local constructor_args
    constructor_args=$(parse_constructor_args)
    if [[ -n "$constructor_args" ]]; then
        cmd+=("--constructor-args")
        while IFS= read -r arg; do
            [[ -n "$arg" ]] && cmd+=("$arg")
        done <<< "$constructor_args"
    fi
    
    # 验证合约
    if [[ "$VERIFY_CONTRACT" != "false" && -n "$ETHERSCAN_API_KEY" ]]; then
        cmd+=("--verify")
        cmd+=("--etherscan-api-key" "$ETHERSCAN_API_KEY")
    fi
    
    # Gas 设置
    [[ -n "$GAS_LIMIT" ]] && cmd+=("--gas-limit" "$GAS_LIMIT")
    [[ -n "$GAS_PRICE" ]] && cmd+=("--gas-price" "$GAS_PRICE")
    
    # 发送 ETH
    if [[ -n "$VALUE" && "$VALUE" != "0" ]]; then
        cmd+=("--value" "$VALUE")
    fi
    
    echo "${cmd[@]}"
}

# 保存部署记录
save_deployment_record() {
    local output="$1"
    local command="$2"
    local timestamp=$(date +"%Y-%m-%d_%H-%M-%S")
    local record_file="deployments/deployment_$timestamp.json"
    
    # 创建部署记录目录
    mkdir -p deployments
    
    # 解析部署输出
    local deployed_to=$(echo "$output" | grep -o "Deployed to: .*" | cut -d' ' -f3 || echo "")
    local transaction_hash=$(echo "$output" | grep -o "Transaction hash: .*" | cut -d' ' -f3 || echo "")
    local deployer=$(echo "$output" | grep -o "Deployer: .*" | cut -d' ' -f2 || echo "")
    
    # 创建 JSON 记录
    cat > "$record_file" << EOF
{
  "timestamp": "$(date '+%Y-%m-%d %H:%M:%S')",
  "contract_path": "$CONTRACT_PATH",
  "deployed_to": "$deployed_to",
  "transaction_hash": "$transaction_hash",
  "deployer": "$deployer",
  "rpc_url": "$RPC_URL",
  "constructor_args": "$CONSTRUCTOR_ARGS",
  "command": "$command",
  "output": $(echo "$output" | jq -R -s '.' 2>/dev/null || echo "\"$output\"")
}
EOF
    
    log_success "部署记录已保存: $record_file"
    
    if [[ -n "$deployed_to" ]]; then
        log_success "合约已部署到: $deployed_to"
    fi
}

# 主函数
main() {
    log_header ""
    log_header "🚀 通用智能合约部署脚本"
    log_header "================================"
    log_header ""
    
    # 检查先决条件
    check_prerequisites
    
    # 加载环境变量
    load_environment "$CONFIG_FILE"
    
    # 验证必需变量
    check_required_variables
    
    # 构建部署命令
    local deploy_command
    deploy_command=$(build_deploy_command)
    
    log_info "准备执行部署命令:"
    echo -e "${YELLOW}  $deploy_command${NC}"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_warning "这是预览模式，不会实际执行部署。"
        log_info "要执行实际部署，请运行: ./deploy.sh"
        return 0
    fi
    
    # 确认部署
    echo -e -n "${YELLOW}是否继续部署? (y/N): ${NC}"
    read -r confirmation
    
    if [[ "$confirmation" != "y" && "$confirmation" != "Y" ]]; then
        log_warning "部署已取消。"
        return 0
    fi
    
    log_info ""
    log_info "开始部署合约..."
    
    # 执行部署命令
    local output
    if output=$(eval "$deploy_command" 2>&1); then
        log_success ""
        log_success "部署成功！"
        echo "$output"
        
        # 保存部署记录
        save_deployment_record "$output" "$deploy_command"
    else
        error_exit "部署失败：$output"
    fi
}

# 解析命令行参数
parse_args "$@"

# 显示帮助信息
if [[ "$HELP" == "true" ]]; then
    show_help
    exit 0
fi

# 执行主函数
main