## Foundry

**Foundry is a blazing fast, portable and modular toolkit for Ethereum application development written in Rust.**

Foundry consists of:

- **Forge**: Ethereum testing framework (like Truffle, Hardhat and DappTools).
- **Cast**: Swiss army knife for interacting with EVM smart contracts, sending transactions and getting chain data.
- **Anvil**: Local Ethereum node, akin to Ganache, Hardhat Network.
- **Chisel**: Fast, utilitarian, and verbose solidity REPL.

## Documentation

https://book.getfoundry.sh/

## Usage

### Build

```shell
$ forge build
```

### Test

```shell
$ forge test
```

### Format

```shell
$ forge fmt
```

### Gas Snapshots

```shell
$ forge snapshot
```

### Anvil

```shell
$ anvil
```

### Deploy

本项目提供了两种部署脚本：

#### 1. 通用部署脚本 (Deploy.s.sol)

支持部署任意合约，通过环境变量配置：

```shell
# 设置环境变量
export PRIVATE_KEY="your_private_key"
export CONTRACT_NAME="MyToken"
export CONSTRUCTOR_ARGS='["MyToken", "MTK"]'
export NETWORK="sepolia"
export SAVE_DEPLOYMENT=true
export VERIFY_CONTRACT=false

# 运行部署
forge script script/Deploy.s.sol --rpc-url <your_rpc_url> --broadcast
```

#### 2. MyToken 专用部署脚本 (DeployMyToken.s.sol)

专门用于快速部署 MyToken 合约：

```shell
# 设置环境变量
export PRIVATE_KEY="your_private_key"
export TOKEN_NAME="MyAwesomeToken"    # 可选，默认为 "MyToken"
export TOKEN_SYMBOL="MAT"             # 可选，默认为 "MTK"
export NETWORK="sepolia"              # 可选，默认为 "localhost"

# 运行部署
forge script script/DeployMyToken.s.sol --rpc-url <your_rpc_url> --broadcast
```

#### 环境变量说明

- `PRIVATE_KEY`: 部署者私钥（必需）
- `CONTRACT_NAME`: 要部署的合约名称（通用脚本必需）
- `CONSTRUCTOR_ARGS`: 构造函数参数，JSON格式（可选）
- `TOKEN_NAME`: 代币名称（MyToken脚本可选）
- `TOKEN_SYMBOL`: 代币符号（MyToken脚本可选）
- `NETWORK`: 网络名称（可选，默认为localhost）
- `SAVE_DEPLOYMENT`: 是否保存部署信息（可选，默认为true）
- `VERIFY_CONTRACT`: 是否验证合约（可选，默认为false）

#### 部署信息保存

部署成功后，脚本会自动将部署信息保存到 `deployments/` 目录下，文件名格式为：
`{network}_{contractName}_{timestamp}.json`

### Cast

```shell
$ cast <subcommand>
```

### Help

```shell
$ forge --help
$ anvil --help
$ cast --help
```
