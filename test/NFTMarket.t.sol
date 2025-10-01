// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Test.sol";
import "../src/NFTMarket.sol";

contract NFTMarketTest is Test {
    NFTMarket public market;
    
    // 测试钱包地址 - 使用foundry作弊码
    address public seller = makeAddr("seller");
    address public buyer = makeAddr("buyer");
    address public buyer2 = makeAddr("buyer2");
    address public owner = makeAddr("owner");
    
    // 合约地址
    address public nftContract = makeAddr("nftContract");
    address public tokenContract = makeAddr("tokenContract");
    
    // 测试数据
    uint256 constant NFT_ID = 123;
    uint256 constant PRICE = 100 * 10**18; // 100 tokens
    uint256 constant MIN_PRICE = 1 * 10**16; // 0.01 token (符合要求的最低价格)
    
    function setUp() public {
        // 使用vm.prank设置合约部署者
        vm.prank(owner);
        market = new NFTMarket(MIN_PRICE);
        
        vm.prank(owner);
        market.updateMinPrice(MIN_PRICE);
        
        // 给测试钱包分配ETH余额
        vm.deal(seller, 10 ether);
        vm.deal(buyer, 10 ether);
        vm.deal(buyer2, 10 ether);
    }
    
    // ========== 辅助函数 ==========
    
    function _mockNFTOwnership(address nft, uint256 tokenId, address ownerAddr) internal {
        vm.mockCall(
            nft,
            abi.encodeWithSignature("ownerOf(uint256)", tokenId),
            abi.encode(ownerAddr)
        );
    }
    
    function _mockNFTApproval(address nft, address ownerAddr, address operator) internal {
        vm.mockCall(
            nft,
            abi.encodeWithSignature("isApprovedForAll(address,address)", ownerAddr, operator),
            abi.encode(true)
        );
    }
    
    function _mockTokenBalance(address token, address account, uint256 balance) internal {
        vm.mockCall(
            token,
            abi.encodeWithSignature("balanceOf(address)", account),
            abi.encode(balance)
        );
    }
    
    function _mockTokenAllowance(address token, address ownerAddr, address spender, uint256 allowance) internal {
        vm.mockCall(
            token,
            abi.encodeWithSignature("allowance(address,address)", ownerAddr, spender),
            abi.encode(allowance)
        );
    }
    
    function _mockTokenTransfer(address token, address from, address to, uint256 amount) internal {
        vm.mockCall(
            token,
            abi.encodeWithSignature("transferFrom(address,address,uint256)", from, to, amount),
            abi.encode(true)
        );
    }
    
    function _mockNFTTransfer(address nft, address from, address to, uint256 tokenId) internal {
        vm.mockCall(
            nft,
            abi.encodeWithSignature("safeTransferFrom(address,address,uint256)", from, to, tokenId),
            abi.encode()
        );
    }
    
    // ========== NFT购买测试 ==========
    
    function _setupListedNFT() internal {
        // 设置一个已上架的NFT
        _mockNFTOwnership(nftContract, NFT_ID, seller);
        _mockNFTApproval(nftContract, seller, address(market));
        
        vm.prank(seller);
        market.listNFT(nftContract, NFT_ID, PRICE, tokenContract);
    }
    
    function testBuyNFTSuccess() public {
        // 先上架NFT
        _setupListedNFT();
        
        // Mock buyer有足够的token余额和授权
        _mockTokenBalance(tokenContract, buyer, PRICE);
        _mockTokenAllowance(tokenContract, buyer, address(market), PRICE);
        _mockTokenTransfer(tokenContract, buyer, seller, PRICE);
        _mockNFTTransfer(nftContract, seller, buyer, NFT_ID);
        
        // 期望事件发出
        vm.expectEmit(true, true, true, true);
        emit NFTMarket.NFTSold(nftContract, NFT_ID, seller, buyer, PRICE, tokenContract);
        
        // 使用vm.prank切换到buyer
        vm.prank(buyer);
        market.buyNFT(nftContract, NFT_ID);
        
        // 验证NFT已下架
        (address listedSeller, , , ) = market.listings(nftContract, NFT_ID);
        assertEq(listedSeller, address(0));
    }
    
    function testBuyNFTFailNotListed() public {
        vm.prank(buyer);
        vm.expectRevert("NFTMarket: NFT not listed for sale");
        market.buyNFT(nftContract, NFT_ID);
    }
    
    function testBuyNFTFailSelfPurchase() public {
        // 先上架NFT
        _setupListedNFT();
        
        // seller尝试购买自己的NFT
        vm.prank(seller);
        vm.expectRevert("NFTMarket: Cannot buy your own NFT");
        market.buyNFT(nftContract, NFT_ID);
    }
    
    function testBuyNFTFailInsufficientBalance() public {
        // 先上架NFT
        _setupListedNFT();
        
        // Mock buyer余额不足
        _mockTokenBalance(tokenContract, buyer, PRICE - 1);
        
        vm.prank(buyer);
        vm.expectRevert("NFTMarket: Insufficient token balance");
        market.buyNFT(nftContract, NFT_ID);
    }
    
    function testBuyNFTFailInsufficientAllowance() public {
        // 先上架NFT
        _setupListedNFT();
        
        // Mock buyer有足够余额但授权不足
        _mockTokenBalance(tokenContract, buyer, PRICE);
        _mockTokenAllowance(tokenContract, buyer, address(market), PRICE - 1);
        
        vm.prank(buyer);
        vm.expectRevert("NFTMarket: Insufficient token allowance");
        market.buyNFT(nftContract, NFT_ID);
    }
    
    function testBuyNFTFailAlreadySold() public {
        // 先上架NFT
        _setupListedNFT();
        
        // 第一个buyer成功购买
        _mockTokenBalance(tokenContract, buyer, PRICE);
        _mockTokenAllowance(tokenContract, buyer, address(market), PRICE);
        _mockTokenTransfer(tokenContract, buyer, seller, PRICE);
        _mockNFTTransfer(nftContract, seller, buyer, NFT_ID);
        
        vm.prank(buyer);
        market.buyNFT(nftContract, NFT_ID);
        
        // 第二个buyer尝试购买已售出的NFT
         vm.prank(buyer2);
         vm.expectRevert("NFTMarket: NFT not listed for sale");
         market.buyNFT(nftContract, NFT_ID);
     }
     
     // ========== 模糊测试 ==========
     
     function testFuzzListingPrices(uint256 price) public {
         // 限制价格范围：0.01 - 10000 tokens (符合要求)
        price = bound(price, 1 * 10**16, 10000 * 10**18); // 0.01 Token 到 10000 Token
         
         // Mock NFT所有权和授权
         _mockNFTOwnership(nftContract, NFT_ID, seller);
         _mockNFTApproval(nftContract, seller, address(market));
         
         vm.prank(seller);
         market.listNFT(nftContract, NFT_ID, price, tokenContract);
         
         // 验证上架成功
         (, uint256 listedPrice, , ) = market.listings(nftContract, NFT_ID);
         assertEq(listedPrice, price);
     }
     
     function testFuzzBuyerAddresses(address randomBuyer) public {
         // 排除零地址、seller地址和合约地址
         vm.assume(randomBuyer != address(0));
         vm.assume(randomBuyer != seller);
         vm.assume(randomBuyer != address(market));
         vm.assume(randomBuyer.code.length == 0); // 排除合约地址
         
         // 先上架NFT
         _setupListedNFT();
         
         // Mock随机buyer有足够的token余额和授权
         _mockTokenBalance(tokenContract, randomBuyer, PRICE);
         _mockTokenAllowance(tokenContract, randomBuyer, address(market), PRICE);
         _mockTokenTransfer(tokenContract, randomBuyer, seller, PRICE);
         _mockNFTTransfer(nftContract, seller, randomBuyer, NFT_ID);
         
         vm.prank(randomBuyer);
         market.buyNFT(nftContract, NFT_ID);
         
         // 验证NFT已下架
         (address listedSeller, , , ) = market.listings(nftContract, NFT_ID);
         assertEq(listedSeller, address(0));
     }
     
     function testFuzzRandomPriceAndBuyer(uint256 price, address randomBuyer) public {
         // 限制价格范围和地址：0.01 - 10000 tokens (符合要求)
         price = bound(price, 1 * 10**16, 10000 * 10**18); // 0.01 Token 到 10000 Token
         vm.assume(randomBuyer != address(0));
         vm.assume(randomBuyer != seller);
         vm.assume(randomBuyer != address(market));
         vm.assume(randomBuyer.code.length == 0);
         
         // Mock NFT所有权和授权
         _mockNFTOwnership(nftContract, NFT_ID, seller);
         _mockNFTApproval(nftContract, seller, address(market));
         
         // 上架NFT
         vm.prank(seller);
         market.listNFT(nftContract, NFT_ID, price, tokenContract);
         
         // Mock随机buyer购买
         _mockTokenBalance(tokenContract, randomBuyer, price);
         _mockTokenAllowance(tokenContract, randomBuyer, address(market), price);
         _mockTokenTransfer(tokenContract, randomBuyer, seller, price);
         _mockNFTTransfer(nftContract, seller, randomBuyer, NFT_ID);
         
         vm.prank(randomBuyer);
         market.buyNFT(nftContract, NFT_ID);
         
         // 验证交易成功
         (address listedSeller, , , ) = market.listings(nftContract, NFT_ID);
         assertEq(listedSeller, address(0));
     }
     
     // ========== 不变量测试 ==========
     
     function testInvariantContractNeverHoldsTokens() public {
         // 执行多次交易
         for (uint i = 0; i < 5; i++) {
             uint256 nftId = NFT_ID + i;
             uint256 price = PRICE + i * 10**18;
             
             // Mock NFT所有权和授权
             _mockNFTOwnership(nftContract, nftId, seller);
             _mockNFTApproval(nftContract, seller, address(market));
             
             // 上架NFT
             vm.prank(seller);
             market.listNFT(nftContract, nftId, price, tokenContract);
             
             // Mock buyer购买
             _mockTokenBalance(tokenContract, buyer, price);
             _mockTokenAllowance(tokenContract, buyer, address(market), price);
             _mockTokenTransfer(tokenContract, buyer, seller, price);
             _mockNFTTransfer(nftContract, seller, buyer, nftId);
             
             vm.prank(buyer);
             market.buyNFT(nftContract, nftId);
             
             // 验证合约token余额始终为0
             _mockTokenBalance(tokenContract, address(market), 0);
             (bool success, bytes memory data) = tokenContract.call(
                 abi.encodeWithSignature("balanceOf(address)", address(market))
             );
             assertTrue(success);
             uint256 balance = abi.decode(data, (uint256));
             assertEq(balance, 0, "Contract should never hold tokens");
         }
     }
     
     function testInvariantListingConsistency() public {
         // 测试上架状态的一致性
         uint256 nftId = NFT_ID;
         
         // 初始状态：未上架
         (address seller1, uint256 price1, address token1, bool active1) = market.listings(nftContract, nftId);
         assertEq(seller1, address(0));
         assertEq(token1, address(0));
         assertEq(price1, 0);
         
         // 上架NFT
         _mockNFTOwnership(nftContract, nftId, seller);
         _mockNFTApproval(nftContract, seller, address(market));
         
         vm.prank(seller);
         market.listNFT(nftContract, nftId, PRICE, tokenContract);
         
         // 验证上架状态
         (address seller2, uint256 price2, address token2, bool active2) = market.listings(nftContract, nftId);
         assertEq(seller2, seller);
         assertEq(token2, tokenContract);
         assertEq(price2, PRICE);
         
         // 购买NFT
         _mockTokenBalance(tokenContract, buyer, PRICE);
         _mockTokenAllowance(tokenContract, buyer, address(market), PRICE);
         _mockTokenTransfer(tokenContract, buyer, seller, PRICE);
         _mockNFTTransfer(nftContract, seller, buyer, nftId);
         
         vm.prank(buyer);
         market.buyNFT(nftContract, nftId);
         
         // 验证下架状态
         (address seller3, uint256 price3, address token3, bool active3) = market.listings(nftContract, nftId);
         assertEq(seller3, address(0));
         assertEq(token3, address(0));
         assertEq(price3, 0);
     }
    
    function testListNFTSuccess() public {
        // Mock NFT所有权和授权
        _mockNFTOwnership(nftContract, NFT_ID, seller);
        _mockNFTApproval(nftContract, seller, address(market));
        
        // 期望事件发出
        vm.expectEmit(true, true, true, true);
        emit NFTMarket.NFTListed(nftContract, NFT_ID, seller, PRICE, tokenContract);
        
        // 使用vm.prank切换到seller
        vm.prank(seller);
        market.listNFT(nftContract, NFT_ID, PRICE, tokenContract);
        
        // 验证上架状态
        (address listedSeller, uint256 listedPrice, address listedToken, bool active) = market.listings(nftContract, NFT_ID);
        assertEq(listedSeller, seller);
        assertEq(listedToken, tokenContract);
        assertEq(listedPrice, PRICE);
    }
    
    function testListNFTFailNotOwner() public {
        // Mock NFT所有权为其他人
        _mockNFTOwnership(nftContract, NFT_ID, buyer);
        
        vm.prank(seller);
        vm.expectRevert("NFTMarket: Not the owner of this NFT");
        market.listNFT(nftContract, NFT_ID, PRICE, tokenContract);
    }
    
    function testListNFTFailPriceTooLow() public {
        // Mock NFT所有权和授权
        _mockNFTOwnership(nftContract, NFT_ID, seller);
        _mockNFTApproval(nftContract, seller, address(market));
        
        vm.prank(seller);
        vm.expectRevert("NFTMarket: Price below minimum");
        market.listNFT(nftContract, NFT_ID, MIN_PRICE - 1, tokenContract);
    }
    
    function testListNFTFailAlreadyListed() public {
        // 先成功上架一次
        _mockNFTOwnership(nftContract, NFT_ID, seller);
        _mockNFTApproval(nftContract, seller, address(market));
        
        vm.prank(seller);
        market.listNFT(nftContract, NFT_ID, PRICE, tokenContract);
        
        // 尝试再次上架同一个NFT
        vm.prank(seller);
        vm.expectRevert("NFTMarket: NFT already listed");
        market.listNFT(nftContract, NFT_ID, PRICE, tokenContract);
    }
    
    // ========== NFT上架测试 ==========

}