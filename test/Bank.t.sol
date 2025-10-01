// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {Test, console} from "forge-std/Test.sol";
import {Bank, BigBank} from "../src/Bank.sol";

contract BankTest is Test {
    Bank public bank;
    BigBank public bigBank;
    
    address public owner;
    address public user1;
    address public user2;
    address public user3;
    address public user4;
    address public user5;
    
    function setUp() public {
        owner = address(this);
        user1 = makeAddr("user1");
        user2 = makeAddr("user2");
        user3 = makeAddr("user3");
        user4 = makeAddr("user4");
        user5 = makeAddr("user5");
        
        bank = new Bank();
        bigBank = new BigBank();
        
        // 给测试用户一些ETH
        vm.deal(user1, 10 ether);
        vm.deal(user2, 10 ether);
        vm.deal(user3, 10 ether);
        vm.deal(user4, 10 ether);
        vm.deal(user5, 10 ether);
    }
    
    // 测试存款前后用户余额更新是否正确
    function testDepositBalanceUpdate() public {
        uint256 depositAmount = 1 ether;
        
        // 检查初始余额
        assertEq(bank.balanceOf(user1), 0);
        assertEq(address(bank).balance, 0);
        
        // 用户1存款
        vm.prank(user1);
        bank.depositRecord{value: depositAmount}();
        
        // 检查存款后余额
        assertEq(bank.balanceOf(user1), depositAmount);
        assertEq(address(bank).balance, depositAmount);
        
        // 用户1再次存款
        uint256 secondDeposit = 0.5 ether;
        vm.prank(user1);
        bank.depositRecord{value: secondDeposit}();
        
        // 检查累计余额
        assertEq(bank.balanceOf(user1), depositAmount + secondDeposit);
        assertEq(address(bank).balance, depositAmount + secondDeposit);
    }
    
    // 测试通过receive函数存款
    function testDepositThroughReceive() public {
        uint256 depositAmount = 2 ether;
        
        // 通过直接转账触发receive函数
        vm.prank(user1);
        (bool success,) = address(bank).call{value: depositAmount}("");
        require(success, "Transfer failed");
        
        // 检查余额更新
        assertEq(bank.balanceOf(user1), depositAmount);
        assertEq(address(bank).balance, depositAmount);
    }
    
    // 测试1个用户的排名
    function testRankingWithOneUser() public {
        vm.prank(user1);
        bank.depositRecord{value: 1 ether}();
        
        address[3] memory topThree = bank.getFirstThreeDepositors();
        assertEq(topThree[0], user1);
        assertEq(topThree[1], address(0));
        assertEq(topThree[2], address(0));
        
        (address[3] memory addresses, uint256[3] memory amounts) = bank.getTopThreeWithAmounts();
        assertEq(addresses[0], user1);
        assertEq(amounts[0], 1 ether);
        assertEq(addresses[1], address(0));
        assertEq(amounts[1], 0);
    }
    
    // 测试2个用户的排名
    function testRankingWithTwoUsers() public {
        // user1存款2 ether
        vm.prank(user1);
        bank.depositRecord{value: 2 ether}();
        
        // user2存款1 ether
        vm.prank(user2);
        bank.depositRecord{value: 1 ether}();
        
        address[3] memory topThree = bank.getFirstThreeDepositors();
        assertEq(topThree[0], user1); // 2 ether，排第一
        assertEq(topThree[1], user2); // 1 ether，排第二
        assertEq(topThree[2], address(0));
        
        (address[3] memory addresses, uint256[3] memory amounts) = bank.getTopThreeWithAmounts();
        assertEq(addresses[0], user1);
        assertEq(amounts[0], 2 ether);
        assertEq(addresses[1], user2);
        assertEq(amounts[1], 1 ether);
    }
    
    // 测试3个用户的排名
    function testRankingWithThreeUsers() public {
        // user1存款1 ether
        vm.prank(user1);
        bank.depositRecord{value: 1 ether}();
        
        // user2存款3 ether
        vm.prank(user2);
        bank.depositRecord{value: 3 ether}();
        
        // user3存款2 ether
        vm.prank(user3);
        bank.depositRecord{value: 2 ether}();
        
        address[3] memory topThree = bank.getFirstThreeDepositors();
        assertEq(topThree[0], user2); // 3 ether，排第一
        assertEq(topThree[1], user3); // 2 ether，排第二
        assertEq(topThree[2], user1); // 1 ether，排第三
        
        (address[3] memory addresses, uint256[3] memory amounts) = bank.getTopThreeWithAmounts();
        assertEq(addresses[0], user2);
        assertEq(amounts[0], 3 ether);
        assertEq(addresses[1], user3);
        assertEq(amounts[1], 2 ether);
        assertEq(addresses[2], user1);
        assertEq(amounts[2], 1 ether);
    }
    
    // 测试4个用户的排名（第4个用户应该替换最小的）
    function testRankingWithFourUsers() public {
        // 先让3个用户存款
        vm.prank(user1);
        bank.depositRecord{value: 1 ether}();
        
        vm.prank(user2);
        bank.depositRecord{value: 3 ether}();
        
        vm.prank(user3);
        bank.depositRecord{value: 2 ether}();
        
        // user4存款4 ether，应该排第一，user1被挤出前三
        vm.prank(user4);
        bank.depositRecord{value: 4 ether}();
        
        address[3] memory topThree = bank.getFirstThreeDepositors();
        assertEq(topThree[0], user4); // 4 ether，排第一
        assertEq(topThree[1], user2); // 3 ether，排第二
        assertEq(topThree[2], user3); // 2 ether，排第三
        
        // 验证user1不在前三名中
        bool user1InTop3 = false;
        for (uint i = 0; i < 3; i++) {
            if (topThree[i] == user1) {
                user1InTop3 = true;
                break;
            }
        }
        assertFalse(user1InTop3);
    }
    
    // 测试同一用户多次存款的排名更新
    function testMultipleDepositsFromSameUser() public {
        // user1初始存款1 ether
        vm.prank(user1);
        bank.depositRecord{value: 1 ether}();
        
        // user2存款2 ether
        vm.prank(user2);
        bank.depositRecord{value: 2 ether}();
        
        // user3存款3 ether
        vm.prank(user3);
        bank.depositRecord{value: 3 ether}();
        
        // 验证初始排名
        address[3] memory topThree = bank.getFirstThreeDepositors();
        assertEq(topThree[0], user3); // 3 ether
        assertEq(topThree[1], user2); // 2 ether
        assertEq(topThree[2], user1); // 1 ether
        
        // user1再次存款3 ether，总计4 ether，应该排第一
        vm.prank(user1);
        bank.depositRecord{value: 3 ether}();
        
        topThree = bank.getFirstThreeDepositors();
        assertEq(topThree[0], user1); // 4 ether，排第一
        assertEq(topThree[1], user3); // 3 ether，排第二
        assertEq(topThree[2], user2); // 2 ether，排第三
        
        // 验证user1的总余额
        assertEq(bank.balanceOf(user1), 4 ether);
    }
    
    // 测试只有管理员可以取款
    function testOnlyOwnerCanWithdraw() public {
        // 先存入一些资金
        vm.prank(user1);
        bank.depositRecord{value: 5 ether}();
        
        uint256 withdrawAmount = 2 ether;
        
        // 非管理员尝试取款应该失败
        vm.prank(user1);
        vm.expectRevert("Illegal permission");
        bank.withdraw(withdrawAmount);
        
        vm.prank(user2);
        vm.expectRevert("Illegal permission");
        bank.withdraw(withdrawAmount);
        
        // 管理员取款应该成功
        uint256 ownerBalanceBefore = address(this).balance;
        bank.withdraw(withdrawAmount);
        uint256 ownerBalanceAfter = address(this).balance;
        
        assertEq(ownerBalanceAfter - ownerBalanceBefore, withdrawAmount);
        assertEq(address(bank).balance, 5 ether - withdrawAmount);
    }
    
    // 测试取款金额验证
    function testWithdrawAmountValidation() public {
        // 存入资金
        vm.prank(user1);
        bank.depositRecord{value: 2 ether}();
        
        // 尝试取款0应该失败
        vm.expectRevert("The amount is illegal");
        bank.withdraw(0);
        
        // 尝试取款超过余额应该失败
        vm.expectRevert("Insufficient balance");
        bank.withdraw(3 ether);
        
        // 正常取款应该成功
        bank.withdraw(1 ether);
        assertEq(address(bank).balance, 1 ether);
    }
    
    // 测试BigBank的最小存款限制
    function testBigBankMinimumDeposit() public {
        uint256 minDeposit = bigBank.MIN_DEPOSIT();
        assertEq(minDeposit, 1000000000000000); // 0.001 ether
        
        // 存款少于最小金额应该失败
        vm.prank(user1);
        vm.expectRevert("Amount must be > 0.001 ether");
        bigBank.depositRecord{value: minDeposit - 1}();
        
        // 存款等于最小金额应该失败（因为要求大于）
        vm.prank(user1);
        vm.expectRevert("Amount must be > 0.001 ether");
        bigBank.depositRecord{value: minDeposit}();
        
        // 存款大于最小金额应该成功
        vm.prank(user1);
        bigBank.depositRecord{value: minDeposit + 1}();
        assertEq(bigBank.balanceOf(user1), minDeposit + 1);
    }
    
    // 测试BigBank的管理员转移功能
    function testBigBankTransferOwner() public {
        address newOwner = makeAddr("newOwner");
        
        // 非管理员不能转移所有权
        vm.prank(user1);
        vm.expectRevert("Illegal permission");
        bigBank.transferOwner(newOwner);
        
        // 不能转移给零地址
        vm.expectRevert("cannot be an empty address");
        bigBank.transferOwner(address(0));
        
        // 不能转移给自己
        vm.expectRevert("Cannot be transferred to oneself");
        bigBank.transferOwner(address(this));
        
        // 正常转移应该成功
        bigBank.transferOwner(newOwner);
        assertEq(bigBank.owner(), newOwner);
    }
    
    // 接收ETH的回调函数
    receive() external payable {}
}