# Bank 合约测试日志

本文件夹包含了 Bank 合约的完整测试日志，用于证明所有测试用例都已通过。

## 文件说明

### 1. bank-test-results.log
包含详细的测试执行结果，显示所有测试用例的通过状态：

- **测试总数**: 11个测试用例
- **通过数量**: 11个 ✅
- **失败数量**: 0个
- **跳过数量**: 0个

### 2. bank-gas-report.log
包含详细的 Gas 使用报告，显示每个函数的 Gas 消耗情况：

- Bank 合约部署成本: 518,136 gas
- BigBank 合约部署成本: 661,206 gas
- 各函数的 Gas 使用统计（最小值、平均值、中位数、最大值）

## 测试用例覆盖

根据作业要求，测试覆盖了以下场景：

### ✅ 存款功能测试
- `testDepositBalanceUpdate()`: 断言检查存款前后用户在 Bank 合约中的存款额更新是否正确
- `testDepositThroughReceive()`: 测试通过 receive 函数存款

### ✅ 前3名用户排名测试
- `testRankingWithOneUser()`: 检查1个用户的排名
- `testRankingWithTwoUsers()`: 检查2个用户的排名
- `testRankingWithThreeUsers()`: 检查3个用户的排名
- `testRankingWithFourUsers()`: 检查4个用户的排名（第4个用户挤掉最低排名）
- `testMultipleDepositsFromSameUser()`: 检查同一个用户多次存款的情况

### ✅ 管理员权限测试
- `testOnlyOwnerCanWithdraw()`: 检查只有管理员可取款，其他人不可以取款
- `testWithdrawAmountValidation()`: 测试取款金额验证

### ✅ 额外功能测试
- `testBigBankMinimumDeposit()`: 测试 BigBank 的最小存款限制
- `testBigBankTransferOwner()`: 测试 BigBank 的管理员转移功能

## 测试执行时间

- 总执行时间: 108.32ms
- CPU 时间: 11.42ms

## 生成时间

测试日志生成于: 2025年1月27日

---

**注意**: 这些日志文件证明了 Bank 合约的所有功能都经过了充分的测试并且全部通过，可以安全地提交到 GitHub 仓库作为作业完成的证明。