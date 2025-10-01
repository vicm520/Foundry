// SPDX-License-Identifier: MIT
pragma solidity 0.8.25;

import {Test, console} from "forge-std/Test.sol";
import {MyToken} from "../src/MyToken.sol";

contract MyTokenTest is Test {
    MyToken public token;
    address public owner;
    address public user1;
    address public user2;
    
    uint256 public constant INITIAL_SUPPLY = 1e10 * 1e18; // 100亿个代币

    function setUp() public {
        owner = address(this);
        user1 = makeAddr("user1");
        user2 = makeAddr("user2");
        
        // 部署代币合约
        token = new MyToken("MyToken", "MTK");
    }

    function test_InitialState() public {
        // 测试初始状态
        assertEq(token.name(), "MyToken");
        assertEq(token.symbol(), "MTK");
        assertEq(token.decimals(), 18);
        assertEq(token.totalSupply(), INITIAL_SUPPLY);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY);
    }

    function test_Transfer() public {
        uint256 transferAmount = 1000 * 1e18;
        
        // 测试转账
        token.transfer(user1, transferAmount);
        
        assertEq(token.balanceOf(user1), transferAmount);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY - transferAmount);
    }

    function test_TransferFrom() public {
        uint256 approveAmount = 2000 * 1e18;
        uint256 transferAmount = 1500 * 1e18;
        
        // 授权
        token.approve(user1, approveAmount);
        assertEq(token.allowance(owner, user1), approveAmount);
        
        // 从授权账户转账
        vm.prank(user1);
        token.transferFrom(owner, user2, transferAmount);
        
        assertEq(token.balanceOf(user2), transferAmount);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY - transferAmount);
        assertEq(token.allowance(owner, user1), approveAmount - transferAmount);
    }

    function test_Approve() public {
        uint256 approveAmount = 5000 * 1e18;
        
        // 测试授权
        token.approve(user1, approveAmount);
        assertEq(token.allowance(owner, user1), approveAmount);
        
        // 测试重新授权
        token.approve(user1, 0);
        assertEq(token.allowance(owner, user1), 0);
    }

    function test_BurnNotSupported() public {
        uint256 burnAmount = 1000 * 1e18;
        
        // 测试标准ERC20没有burn功能
        // 尝试调用不存在的burn函数应该失败
        (bool success,) = address(token).call(abi.encodeWithSignature("burn(uint256)", burnAmount));
        assertFalse(success);
    }

    function test_TransferFailures() public {
        uint256 transferAmount = INITIAL_SUPPLY + 1;
        
        // 测试余额不足的转账
        vm.expectRevert();
        token.transfer(user1, transferAmount);
        
        // 测试转账到零地址
        vm.expectRevert();
        token.transfer(address(0), 1000 * 1e18);
    }

    function test_ApproveFailures() public {
        // 测试授权给零地址
        vm.expectRevert();
        token.approve(address(0), 1000 * 1e18);
    }

    function test_TransferFromFailures() public {
        uint256 transferAmount = 1000 * 1e18;
        
        // 测试未授权的转账
        vm.prank(user1);
        vm.expectRevert();
        token.transferFrom(owner, user2, transferAmount);
        
        // 测试超出授权额度的转账
        token.approve(user1, 500 * 1e18);
        vm.prank(user1);
        vm.expectRevert();
        token.transferFrom(owner, user2, transferAmount);
    }

    function test_Events() public {
        uint256 transferAmount = 1000 * 1e18;
        
        // 测试Transfer事件
        vm.expectEmit(true, true, false, true);
        emit Transfer(owner, user1, transferAmount);
        token.transfer(user1, transferAmount);
        
        // 测试Approval事件
        uint256 approveAmount = 2000 * 1e18;
        vm.expectEmit(true, true, false, true);
        emit Approval(owner, user1, approveAmount);
        token.approve(user1, approveAmount);
    }

    function testFuzz_Transfer(uint256 amount) public {
        // 模糊测试转账
        vm.assume(amount <= INITIAL_SUPPLY);
        vm.assume(amount > 0);
        
        uint256 initialOwnerBalance = token.balanceOf(owner);
        uint256 initialUser1Balance = token.balanceOf(user1);
        
        token.transfer(user1, amount);
        
        assertEq(token.balanceOf(owner), initialOwnerBalance - amount);
        assertEq(token.balanceOf(user1), initialUser1Balance + amount);
    }

    function testFuzz_Approve(uint256 amount) public {
        // 模糊测试授权
        vm.assume(amount <= type(uint256).max);
        
        token.approve(user1, amount);
        assertEq(token.allowance(owner, user1), amount);
    }

    // 事件定义
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
}