// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * 支持设定任意ERC20价格来上架NFT
 * 支持支付ERC20购买指定的NFT
 */
contract NFTMarket is Ownable {
    
    
    struct Listing {
        address seller;          //卖家地址
        uint256 price;           // 价格
        address paymentToken;    // 支付代币合约地址
        bool active;             // 是否处于激活状态
    }
    
    // NFT 上架信息 
    mapping(address => mapping(uint256 => Listing)) public listings;
    
    // 最低价格限制
    uint256 public minPrice;
    
    
    /**
     * NFT 上架事件
     * @param nftContract NFT 合约地址
     * @param tokenId NFT ID
     * @param seller 卖家地址
     * @param price 价格
     * @param paymentToken 支付代币地址
     */
    event NFTListed(
        address indexed nftContract,
        uint256 indexed tokenId,
        address indexed seller,
        uint256 price,
        address paymentToken
    );
    
    /**
     * @param nftContract NFT 合约地址
     * @param tokenId NFT ID
     * @param seller 卖家地址
     * @param buyer 买家地址
     * @param price 成交价格
     * @param paymentToken 支付代币地址
     */
    event NFTSold(
        address indexed nftContract,
        uint256 indexed tokenId,
        address indexed seller,
        address buyer,
        uint256 price,
        address paymentToken
    );
    
    /**
     * NFT 下架事件
     * @param nftContract NFT 合约地址
     * @param tokenId NFT 代币 ID
     * @param seller 卖家地址
     */
    event NFTDelisted(
        address indexed nftContract,
        uint256 indexed tokenId,
        address indexed seller
    );
    

    
    /**
     * 最低价格更新事件
     * @param minPrice 新的最低价格限制
     */
    event MinPriceUpdated(uint256 minPrice);
    
    
    
    /**
     * 检查 NFT 是否存在且调用者是所有者
     */
    modifier onlyNFTOwner(address nftContract, uint256 tokenId) {
        require(
            IERC721(nftContract).ownerOf(tokenId) == msg.sender,
            "NFTMarket: Not the owner of this NFT"
        );
        _;
    }
    

    
    /**
     * 检查 NFT 是否已上架
     */
    modifier onlyActiveListing(address nftContract, uint256 tokenId) {
        require(
            listings[nftContract][tokenId].active,
            "NFTMarket: NFT not listed for sale"
        );
        _;
    }
    
    
    
    /**
     * 构造函数
     * @param _minPrice 最低价格限制
     */
    constructor(uint256 _minPrice) Ownable(msg.sender) {
        minPrice = _minPrice;
    }
    
    
    
    /**
     * 上架 NFT
     * @param nftContract NFT 合约地址
     * @param tokenId NFT 代币 ID
     * @param price 设定价格
     * @param paymentToken 接受的支付代币地址
     */
    function listNFT(
        address nftContract,
        uint256 tokenId,
        uint256 price,
        address paymentToken
    ) 
        external 
        onlyNFTOwner(nftContract, tokenId)
    {
        require(nftContract != address(0), "NFTMarket: Invalid NFT contract");
        require(paymentToken != address(0), "NFTMarket: Invalid payment token");
        require(price >= minPrice, "NFTMarket: Price below minimum");
        require(!listings[nftContract][tokenId].active, "NFTMarket: NFT already listed");
        
        // 检查合约是否被授权转移此 NFT
        require(
            IERC721(nftContract).isApprovedForAll(msg.sender, address(this)) ||
            IERC721(nftContract).getApproved(tokenId) == address(this),
            "NFTMarket: Contract not approved to transfer NFT"
        );
        
        // 创建上架信息
        listings[nftContract][tokenId] = Listing({
            seller: msg.sender,
            price: price,
            paymentToken: paymentToken,
            active: true
        });
        
        emit NFTListed(nftContract, tokenId, msg.sender, price, paymentToken);
    }
    
    /**
     * @dev 购买 NFT
     * @param nftContract NFT 合约地址
     * @param tokenId NFT 代币 ID
     */
    function buyNFT(
        address nftContract,
        uint256 tokenId
    )
        external
        onlyActiveListing(nftContract, tokenId)
    {
        Listing memory listing = listings[nftContract][tokenId];
        
        require(msg.sender != listing.seller, "NFTMarket: Cannot buy your own NFT");
        
        // 检查买家代币余额和授权
        IERC20 paymentToken = IERC20(listing.paymentToken);
        require(
            paymentToken.balanceOf(msg.sender) >= listing.price,
            "NFTMarket: Insufficient token balance"
        );
        require(
            paymentToken.allowance(msg.sender, address(this)) >= listing.price,
            "NFTMarket: Insufficient token allowance"
        );
        
        // 删除上架信息
        delete listings[nftContract][tokenId];
        
        // 执行代币转账 - 直接将全部金额转给卖家
        require(
            paymentToken.transferFrom(msg.sender, listing.seller, listing.price),
            "NFTMarket: Payment transfer failed"
        );
        
        // 转移 NFT
        IERC721(nftContract).safeTransferFrom(listing.seller, msg.sender, tokenId);
        
        emit NFTSold(
            nftContract,
            tokenId,
            listing.seller,
            msg.sender,
            listing.price,
            listing.paymentToken
        );
    }
    
    /**
     * @dev 下架 NFT
     * @param nftContract NFT 合约地址
     * @param tokenId NFT 代币 ID
     */
    function delistNFT(
        address nftContract,
        uint256 tokenId
    )
        external
        onlyActiveListing(nftContract, tokenId)
    {
        Listing memory listing = listings[nftContract][tokenId];
        
        require(
            msg.sender == listing.seller || msg.sender == owner(),
            "NFTMarket: Not authorized to delist"
        );
        
        // 删除上架信息
        delete listings[nftContract][tokenId];
        
        emit NFTDelisted(nftContract, tokenId, listing.seller);
    }
    
    
    /**
     *  获取 NFT 上架信息
     */
    function getListing(  address nftContract, uint256 tokenId ) external view returns (Listing memory listing) {
        return listings[nftContract][tokenId];
    }

    /**
     *  更新最低价格限制
     */
    function updateMinPrice(uint256 _minPrice) external onlyOwner {
        minPrice = _minPrice;
        emit MinPriceUpdated(_minPrice);
    }
    
}