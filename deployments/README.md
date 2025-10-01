# Deployments

这个文件夹用于存储合约部署记录。

## 文件格式

每个部署记录都是一个 JSON 文件，包含以下信息：

- `contractName`: 合约名称
- `contractAddress`: 部署后的合约地址
- `deployer`: 部署者地址
- `network`: 部署的网络名称
- `blockNumber`: 部署交易所在的区块号
- `transactionHash`: 部署交易哈希
- `gasUsed`: 消耗的 gas 数量
- `timestamp`: 部署时间戳
- `constructorArgs`: 构造函数参数
- `verified`: 是否已在区块链浏览器上验证
- `verificationTxHash`: 验证交易哈希（如果已验证）

## 使用方法

部署脚本会自动在此文件夹中创建部署记录文件，文件名格式为：
`{contractName}_{network}_{timestamp}.json`

例如：`MyToken_sepolia_20240101_120000.json`