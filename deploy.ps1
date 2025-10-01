# 通用智能合约部署脚本
# 使用 forge create 命令实现真正的通用部署
# 作者: AI Assistant
# 版本: 1.0

param(
    [string]$ConfigFile = ".env",
    [switch]$DryRun = $false,
    [switch]$Help = $false
)

# 显示帮助信息
if ($Help) {
    Write-Host @"
通用智能合约部署脚本

用法:
    .\deploy.ps1 [-ConfigFile <path>] [-DryRun] [-Help]

参数:
    -ConfigFile    指定环境配置文件路径 (默认: .env)
    -DryRun        仅显示将要执行的命令，不实际部署
    -Help          显示此帮助信息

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
    .\deploy.ps1                    # 使用默认 .env 文件部署
    .\deploy.ps1 -DryRun           # 预览部署命令
    .\deploy.ps1 -ConfigFile prod.env  # 使用指定配置文件
"@
    exit 0
}

# 颜色输出函数
function Write-ColorOutput {
    param(
        [string]$Message,
        [string]$Color = "White"
    )
    Write-Host $Message -ForegroundColor $Color
}

# 错误处理函数
function Write-Error-Exit {
    param([string]$Message)
    Write-ColorOutput "❌ 错误: $Message" "Red"
    exit 1
}

# 成功输出函数
function Write-Success {
    param([string]$Message)
    Write-ColorOutput "✅ $Message" "Green"
}

# 警告输出函数
function Write-Warning {
    param([string]$Message)
    Write-ColorOutput "⚠️  $Message" "Yellow"
}

# 信息输出函数
function Write-Info {
    param([string]$Message)
    Write-ColorOutput "ℹ️  $Message" "Cyan"
}

# 检查必要工具
function Test-Prerequisites {
    Write-Info "检查必要工具..."
    
    # 检查 forge 命令
    try {
        $forgeVersion = forge --version 2>$null
        if ($LASTEXITCODE -ne 0) {
            Write-Error-Exit "未找到 forge 命令。请确保已安装 Foundry。"
        }
        Write-Success "Foundry 已安装: $($forgeVersion.Split("`n")[0])"
    }
    catch {
        Write-Error-Exit "无法执行 forge 命令。请检查 Foundry 安装。"
    }
}

# 加载环境变量
function Load-Environment {
    param([string]$ConfigPath)
    
    Write-Info "加载配置文件: $ConfigPath"
    
    if (-not (Test-Path $ConfigPath)) {
        Write-Error-Exit "配置文件不存在: $ConfigPath"
    }
    
    # 读取 .env 文件
    Get-Content $ConfigPath | ForEach-Object {
        if ($_ -match '^([^#][^=]+)=(.*)$') {
            $name = $matches[1].Trim()
            $value = $matches[2].Trim()
            
            # 移除引号
            if ($value.StartsWith('"') -and $value.EndsWith('"')) {
                $value = $value.Substring(1, $value.Length - 2)
            }
            
            # 设置环境变量
            [Environment]::SetEnvironmentVariable($name, $value, "Process")
            Write-Info "已加载: $name"
        }
    }
}

# 验证必需的环境变量
function Test-RequiredVariables {
    $required = @("CONTRACT_PATH", "RPC_URL", "PRIVATE_KEY")
    $missing = @()
    
    foreach ($var in $required) {
        $value = [Environment]::GetEnvironmentVariable($var)
        if ([string]::IsNullOrEmpty($value)) {
            $missing += $var
        }
    }
    
    if ($missing.Count -gt 0) {
        Write-Error-Exit "缺少必需的环境变量: $($missing -join ', ')"
    }
    
    Write-Success "所有必需的环境变量已设置"
}

# 解析构造函数参数
function Get-ConstructorArgs {
    $argsJson = [Environment]::GetEnvironmentVariable("CONSTRUCTOR_ARGS")
    
    if ([string]::IsNullOrEmpty($argsJson)) {
        return @()
    }
    
    try {
        # 解析 JSON 数组
        $args = $argsJson | ConvertFrom-Json
        if ($args -is [array]) {
            return $args
        } else {
            return @($args)
        }
    }
    catch {
        Write-Warning "无法解析构造函数参数，将作为单个参数处理: $argsJson"
        return @($argsJson)
    }
}

# 构建 forge create 命令
function Build-DeployCommand {
    $contractPath = [Environment]::GetEnvironmentVariable("CONTRACT_PATH")
    $rpcUrl = [Environment]::GetEnvironmentVariable("RPC_URL")
    $privateKey = [Environment]::GetEnvironmentVariable("PRIVATE_KEY")
    $etherscanKey = [Environment]::GetEnvironmentVariable("ETHERSCAN_API_KEY")
    $verify = [Environment]::GetEnvironmentVariable("VERIFY_CONTRACT")
    $gasLimit = [Environment]::GetEnvironmentVariable("GAS_LIMIT")
    $gasPrice = [Environment]::GetEnvironmentVariable("GAS_PRICE")
    $value = [Environment]::GetEnvironmentVariable("VALUE")
    
    # 基础命令
    $cmd = @("forge", "create", $contractPath)
    $cmd += @("--rpc-url", $rpcUrl)
    $cmd += @("--private-key", $privateKey)
    $cmd += @("--broadcast")
    
    # 构造函数参数
    $constructorArgs = Get-ConstructorArgs
    if ($constructorArgs.Count -gt 0) {
        $cmd += @("--constructor-args")
        $cmd += $constructorArgs
    }
    
    # 验证合约
    if ($verify -ne "false" -and -not [string]::IsNullOrEmpty($etherscanKey)) {
        $cmd += @("--verify")
        $cmd += @("--etherscan-api-key", $etherscanKey)
    }
    
    # Gas 设置
    if (-not [string]::IsNullOrEmpty($gasLimit)) {
        $cmd += @("--gas-limit", $gasLimit)
    }
    
    if (-not [string]::IsNullOrEmpty($gasPrice)) {
        $cmd += @("--gas-price", $gasPrice)
    }
    
    # 发送 ETH
    if (-not [string]::IsNullOrEmpty($value) -and $value -ne "0") {
        $cmd += @("--value", $value)
    }
    
    return $cmd
}

# 保存部署记录
function Save-DeploymentRecord {
    param(
        [string]$Output,
        [array]$Command
    )
    
    $timestamp = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"
    $recordFile = "deployments\deployment_$timestamp.json"
    
    # 创建部署记录目录
    if (-not (Test-Path "deployments")) {
        New-Item -ItemType Directory -Path "deployments" | Out-Null
    }
    
    # 解析部署输出
    $deployedTo = ""
    $transactionHash = ""
    $deployer = ""
    
    $Output -split "`n" | ForEach-Object {
        if ($_ -match "Deployed to:\s*(.+)") {
            $deployedTo = $matches[1].Trim()
        }
        elseif ($_ -match "Transaction hash:\s*(.+)") {
            $transactionHash = $matches[1].Trim()
        }
        elseif ($_ -match "Deployer:\s*(.+)") {
            $deployer = $matches[1].Trim()
        }
    }
    
    # 创建部署记录
    $record = @{
        timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        contract_path = [Environment]::GetEnvironmentVariable("CONTRACT_PATH")
        deployed_to = $deployedTo
        transaction_hash = $transactionHash
        deployer = $deployer
        rpc_url = [Environment]::GetEnvironmentVariable("RPC_URL")
        constructor_args = [Environment]::GetEnvironmentVariable("CONSTRUCTOR_ARGS")
        command = ($Command -join " ")
        output = $Output
    }
    
    # 保存为 JSON
    $record | ConvertTo-Json -Depth 10 | Out-File -FilePath $recordFile -Encoding UTF8
    Write-Success "部署记录已保存: $recordFile"
    
    if ($deployedTo) {
        Write-Success "合约已部署到: $deployedTo"
    }
}

# 主函数
function Main {
    Write-ColorOutput "`n🚀 通用智能合约部署脚本" "Magenta"
    Write-ColorOutput "================================`n" "Magenta"
    
    # 检查先决条件
    Test-Prerequisites
    
    # 加载环境变量
    Load-Environment -ConfigPath $ConfigFile
    
    # 验证必需变量
    Test-RequiredVariables
    
    # 构建部署命令
    $deployCommand = Build-DeployCommand
    
    Write-Info "准备执行部署命令:"
    Write-ColorOutput "  $($deployCommand -join ' ')" "Yellow"
    
    if ($DryRun) {
        Write-Warning "这是预览模式，不会实际执行部署。"
        Write-Info "要执行实际部署，请运行: .\deploy.ps1"
        return
    }
    
    # 确认部署
    Write-Host "`n是否继续部署? (y/N): " -NoNewline -ForegroundColor Yellow
    $confirmation = Read-Host
    
    if ($confirmation -ne "y" -and $confirmation -ne "Y") {
        Write-Warning "部署已取消。"
        return
    }
    
    Write-Info "`n开始部署合约..."
    
    try {
        # 执行部署命令
        $output = & $deployCommand[0] $deployCommand[1..($deployCommand.Length-1)] 2>&1
        $exitCode = $LASTEXITCODE
        
        if ($exitCode -eq 0) {
            Write-Success "`n部署成功！"
            Write-Host $output
            
            # 保存部署记录
            Save-DeploymentRecord -Output $output -Command $deployCommand
        }
        else {
            Write-Error-Exit "部署失败，退出代码: $exitCode`n$output"
        }
    }
    catch {
        Write-Error-Exit "执行部署命令时发生错误: $($_.Exception.Message)"
    }
}

# 执行主函数
Main