pragma solidity ^0.4.25;

import "./safemath.sol";

contract KittyLocal {
    using SafeMath for uint256;

    event Transfer(address indexed _from, address indexed _to, uint256 indexed _tokenId);
    event Approval(address indexed _owner, address indexed _approved, uint256 indexed _tokenId);

    struct Kitty {
        uint256 genes;
        uint64 birthTime;
        uint32 matronId;
        uint32 sireId;
        uint16 generation;
        uint32 level;
    }

    Kitty[] public kitties;
    mapping (uint256 => address) public kittyToOwner;
    mapping (address => uint256) public ownerKittyCount;
    mapping (uint256 => address) public kittyApprovals;
    // owner => list of kitty IDs owned (for easy enumeration)
    mapping (address => uint256[]) internal ownerToKitties;

    address public owner;

    modifier onlyOwner() {
        require(msg.sender == owner, "only owner");
        _;
    }

    modifier onlyOwnerOf(uint256 _kittyId) {
        require(msg.sender == kittyToOwner[_kittyId]);
        _;
    }

    constructor() public {
        owner = msg.sender;
    }

    event LevelUp(uint256 indexed kittyId, address indexed owner, uint32 newLevel);

    // Minimal ERC721-like functions used by the demo
    function balanceOf(address _owner) external view returns (uint256) {
        return ownerKittyCount[_owner];
    }

    function ownerOf(uint256 _tokenId) external view returns (address) {
        return kittyToOwner[_tokenId];
    }

    function approve(address _approved, uint256 _tokenId) external payable onlyOwnerOf(_tokenId) {
        kittyApprovals[_tokenId] = _approved;
        emit Approval(msg.sender, _approved, _tokenId);
    }

    function _transfer(address _from, address _to, uint256 _tokenId) internal {
        ownerKittyCount[_to] = ownerKittyCount[_to].add(1);
        ownerKittyCount[_from] = ownerKittyCount[_from].sub(1);
        kittyToOwner[_tokenId] = _to;
        // Update owner enumerations
        if (_from != address(0)) {
            _removeKittyFromOwnerEnumeration(_from, _tokenId);
        }
        _addKittyToOwnerEnumeration(_to, _tokenId);
        emit Transfer(_from, _to, _tokenId);
    }

    function transferFrom(address _from, address _to, uint256 _tokenId) external payable {
        require(kittyToOwner[_tokenId] == msg.sender || kittyApprovals[_tokenId] == msg.sender);
        _transfer(_from, _to, _tokenId);
    }

    // Create a kitty for testing. Public for local dev convenience.
    // Note: use `public` so this function can be called internally (e.g. createKittyFor).
    function createKitty(uint256 _genes) public returns (uint256) {
        Kitty memory _kitty = Kitty({
            genes: _genes,
            birthTime: uint64(now),
            matronId: 0,
            sireId: 0,
            generation: 0,
            level: 1
        });
        uint256 id = kitties.push(_kitty) - 1;
        kittyToOwner[id] = msg.sender;
        ownerKittyCount[msg.sender] = ownerKittyCount[msg.sender].add(1);
        // add to enumeration
        _addKittyToOwnerEnumeration(msg.sender, id);
        emit Transfer(address(0), msg.sender, id);
        return id;
    }

    // Return the tuple shape expected by ZombieFeeding.getKitty/usage
    function getKitty(uint256 _id) external view returns (
        bool isGestating,
        bool isReady,
        uint256 cooldownIndex,
        uint256 nextActionAt,
        uint256 siringWithId,
        uint256 birthTime,
        uint256 matronId,
        uint256 sireId,
        uint256 generation,
        uint256 genes
    ) {
        Kitty storage k = kitties[_id];
        isGestating = false;
        isReady = true;
        cooldownIndex = 0;
        nextActionAt = 0;
        siringWithId = 0;
        birthTime = k.birthTime;
        matronId = k.matronId;
        sireId = k.sireId;
        generation = k.generation;
        genes = k.genes;
    }

    // Optional: owner-only function to mint to a specific address
    function createKittyFor(address _to, uint256 _genes) external onlyOwner returns (uint256) {
        uint256 id = createKitty(_genes);
        // transfer to _to
        _transfer(msg.sender, _to, id);
        return id;
    }

    // Return total number of kitties
    function totalKitties() external view returns (uint256) {
        return kitties.length;
    }

    // Return list of kitty IDs owned by an address
    function getKittiesByOwner(address _owner) external view returns (uint256[]) {
        uint256[] storage list = ownerToKitties[_owner];
        uint256[] memory result = new uint256[](list.length);
        for (uint i = 0; i < list.length; i++) {
            result[i] = list[i];
        }
        return result;
    }

    // Level up a kitty (payable). Match zombie level up cost of 0.001 ether for parity.
    function levelUp(uint256 _kittyId) external payable onlyOwnerOf(_kittyId) {
        require(msg.value >= 0.001 ether, "level up requires 0.001 ETH");
        Kitty storage k = kitties[_kittyId];
        k.level = k.level + 1;
        emit LevelUp(_kittyId, msg.sender, k.level);
    }

    // Helper to add a kitty to an owner's enumeration
    function _addKittyToOwnerEnumeration(address _owner, uint256 _tokenId) internal {
        ownerToKitties[_owner].push(_tokenId);
    }

    // Helper to remove a kitty from an owner's enumeration (swap and pop)
    function _removeKittyFromOwnerEnumeration(address _owner, uint256 _tokenId) internal {
        uint256[] storage list = ownerToKitties[_owner];
        for (uint i = 0; i < list.length; i++) {
            if (list[i] == _tokenId) {
                // move last into place i
                list[i] = list[list.length - 1];
                // reduce array length
                list.length--;
                break;
            }
        }
    }

    // Expose kitty level for convenience
    function getKittyLevel(uint256 _id) external view returns (uint32) {
        return kitties[_id].level;
    }
}
