// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

/// @title ERC-721–compatible NFT collection skeleton with capped supply and safe transfers
contract NftCollection {
	// Core metadata
	string public name;
	string public symbol;

	// Supply controls
	uint256 public immutable maxSupply;
	uint256 public totalSupply;

	// Minting controls
	bool public mintingPaused;
	string private _baseTokenUri;

	// Ownership and approvals
	mapping(uint256 => address) private _owners; // tokenId => owner
	mapping(address => uint256) private _balances; // owner => balance
	mapping(uint256 => address) private _tokenApprovals; // tokenId => approved address
	mapping(address => mapping(address => bool)) private _operatorApprovals; // owner => operator => approved

	// Admin
	address public owner;

	event MintingPaused(address indexed owner);
	event MintingUnpaused(address indexed owner);
	event BaseURIUpdated(string newBaseURI);

	// Events as defined by ERC-721
	event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);
	event Approval(address indexed owner, address indexed approved, uint256 indexed tokenId);
	event ApprovalForAll(address indexed owner, address indexed operator, bool approved);

	error NotTokenOwnerOrApproved();
	error MintToZeroAddress();
	error TokenAlreadyMinted();
	error NonexistentToken();
	error ApproveToOwner();
	error ApproveCallerNotOwnerNorOperator();
	error InvalidOperatorApproval();
	error MaxSupplyReached();

	constructor(string memory name_, string memory symbol_, uint256 maxSupply_, string memory baseURI_) {
		require(maxSupply_ > 0, "Max supply must be positive");
		name = name_;
		symbol = symbol_;
		maxSupply = maxSupply_;
		owner = msg.sender;
		_baseTokenUri = baseURI_;
	}

	// --- ERC-721 views ---
	function balanceOf(address account) public view returns (uint256) {
		require(account != address(0), "Zero address not allowed");
		return _balances[account];
	}

	function ownerOf(uint256 tokenId) public view returns (address) {
		address tokenOwner = _owners[tokenId];
		if (tokenOwner == address(0)) revert NonexistentToken();
		return tokenOwner;
	}

	function getApproved(uint256 tokenId) public view returns (address) {
		if (!_exists(tokenId)) revert NonexistentToken();
		return _tokenApprovals[tokenId];
	}

	function isApprovedForAll(address tokenOwner, address operator) public view returns (bool) {
		return _operatorApprovals[tokenOwner][operator];
	}

	// --- Approvals ---
	function approve(address to, uint256 tokenId) external {
		address tokenOwner = ownerOf(tokenId);
		if (to == tokenOwner) revert ApproveToOwner();
		if (msg.sender != tokenOwner && !isApprovedForAll(tokenOwner, msg.sender)) {
			revert ApproveCallerNotOwnerNorOperator();
		}
		_approve(to, tokenId);
	}

	function setApprovalForAll(address operator, bool approved) external {
		if (operator == msg.sender) revert InvalidOperatorApproval();
		_operatorApprovals[msg.sender][operator] = approved;
		emit ApprovalForAll(msg.sender, operator, approved);
	}

	// --- Transfers ---
	function transferFrom(address from, address to, uint256 tokenId) public {
		_transfer(from, to, tokenId);
	}

	function safeTransferFrom(address from, address to, uint256 tokenId) external {
		_safeTransfer(from, to, tokenId, "");
	}

	function safeTransferFrom(address from, address to, uint256 tokenId, bytes memory data) public {
		_safeTransfer(from, to, tokenId, data);
	}

	// --- Minting ---
	function safeMint(address to, uint256 tokenId) external onlyOwner {
		require(!mintingPaused, "Minting is paused");
		_safeMint(to, tokenId, "");
	}

	function pauseMinting() external onlyOwner {
		mintingPaused = true;
		emit MintingPaused(msg.sender);
	}

	function unpauseMinting() external onlyOwner {
		mintingPaused = false;
		emit MintingUnpaused(msg.sender);
	}

	function setBaseURI(string calldata newBaseURI) external onlyOwner {
		_baseTokenUri = newBaseURI;
		emit BaseURIUpdated(newBaseURI);
	}

	// --- Internal logic ---
	function _safeTransfer(address from, address to, uint256 tokenId, bytes memory data) internal {
		_transfer(from, to, tokenId);
		if (!_checkOnERC721Received(from, to, tokenId, data)) {
			revert("ERC721: transfer to non ERC721Receiver implementer");
		}
	}

	function _transfer(address from, address to, uint256 tokenId) internal {
		address tokenOwner = ownerOf(tokenId);
		if (tokenOwner != from) revert NonexistentToken();
		if (!_isApprovedOrOwner(msg.sender, tokenId)) revert NotTokenOwnerOrApproved();
		require(to != address(0), "Transfer to zero address");

		_approve(address(0), tokenId);
		_balances[from] -= 1;
		_balances[to] += 1;
		_owners[tokenId] = to;

		emit Transfer(from, to, tokenId);
	}

	function _safeMint(address to, uint256 tokenId, bytes memory data) internal {
		_mint(to, tokenId);
		if (!_checkOnERC721Received(address(0), to, tokenId, data)) {
			revert("ERC721: transfer to non ERC721Receiver implementer");
		}
	}

	function _mint(address to, uint256 tokenId) internal {
		if (to == address(0)) revert MintToZeroAddress();
		if (_exists(tokenId)) revert TokenAlreadyMinted();
		if (totalSupply >= maxSupply) revert MaxSupplyReached();

		_balances[to] += 1;
		_owners[tokenId] = to;
		totalSupply += 1;

		emit Transfer(address(0), to, tokenId);
	}

	function _approve(address to, uint256 tokenId) internal {
		_tokenApprovals[tokenId] = to;
		emit Approval(ownerOf(tokenId), to, tokenId);
	}

	function _isApprovedOrOwner(address spender, uint256 tokenId) internal view returns (bool) {
		address tokenOwner = ownerOf(tokenId);
		return (spender == tokenOwner || isApprovedForAll(tokenOwner, spender) || getApproved(tokenId) == spender);
	}

	function _exists(uint256 tokenId) internal view returns (bool) {
		return _owners[tokenId] != address(0);
	}

	// --- Metadata ---
	function tokenURI(uint256 tokenId) public view returns (string memory) {
		if (!_exists(tokenId)) revert NonexistentToken();
		string memory base = _baseURI();
		return bytes(base).length > 0 ? string(abi.encodePacked(base, _toString(tokenId))) : "";
	}

	function _baseURI() internal view virtual returns (string memory) {
		return _baseTokenUri;
	}

	// --- ERC-165 ---
	function supportsInterface(bytes4 interfaceId) public pure returns (bool) {
		return interfaceId == 0x80ac58cd; // ERC721 interface ID
	}

	// --- Access control ---
	modifier onlyOwner() {
		require(msg.sender == owner, "Not contract owner");
		_;
	}

	// --- ERC721 receiver check ---
	function _checkOnERC721Received(address from, address to, uint256 tokenId, bytes memory data) private returns (bool) {
		if (isContract(to)) {
			try IERC721Receiver(to).onERC721Received(msg.sender, from, tokenId, data) returns (bytes4 retval) {
				return retval == IERC721Receiver.onERC721Received.selector;
			} catch (bytes memory reason) {
				if (reason.length == 0) {
					return false;
				} else {
					assembly {
						revert(add(32, reason), mload(reason))
					}
				}
			}
		}
		return true;
	}

	function isContract(address account) internal view returns (bool) {
		return account.code.length > 0;
	}

	// --- Utility ---
	function _toString(uint256 value) internal pure returns (string memory) {
		if (value == 0) {
			return "0";
		}
		uint256 temp = value;
		uint256 digits;
		while (temp != 0) {
			digits++;
			temp /= 10;
		}
		bytes memory buffer = new bytes(digits);
		while (value != 0) {
			digits -= 1;
			buffer[digits] = bytes1(uint8(48 + uint256(value % 10)));
			value /= 10;
		}
		return string(buffer);
	}
}

/// @dev Minimal ERC721 receiver interface
interface IERC721Receiver {
	function onERC721Received(address operator, address from, uint256 tokenId, bytes calldata data) external returns (bytes4);
}
