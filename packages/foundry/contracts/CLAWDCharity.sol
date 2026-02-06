// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title CLAWDCharity
 * @notice Donation campaigns. Owner creates campaigns with a beneficiary.
 *         2% burned per donation, 98% goes to beneficiary.
 */
contract CLAWDCharity is Ownable {
    using SafeERC20 for IERC20;

    IERC20 public immutable clawd;
    address public constant DEAD = 0x000000000000000000000000000000000000dEaD;

    uint256 public nextCampaignId;
    uint256 public totalBurned;
    uint256 public totalDonated;

    struct Campaign {
        string name;
        address beneficiary;
        uint256 goal;
        uint256 raised;
        bool active;
    }

    mapping(uint256 => Campaign) public campaigns;

    event CampaignCreated(uint256 indexed id, string name, address beneficiary, uint256 goal);
    event Donated(uint256 indexed id, address indexed donor, uint256 amount, uint256 burned);

    constructor(address _clawd, address _owner) Ownable(_owner) {
        clawd = IERC20(_clawd);
    }

    function createCampaign(string calldata name, address beneficiary, uint256 goal) external onlyOwner returns (uint256) {
        require(beneficiary != address(0), "Zero addr");
        require(goal >= 1000 * 1e18, "Min 1000 CLAWD goal");
        require(bytes(name).length > 0 && bytes(name).length <= 100, "Name 1-100");

        uint256 id = nextCampaignId++;
        campaigns[id] = Campaign(name, beneficiary, goal, 0, true);
        emit CampaignCreated(id, name, beneficiary, goal);
        return id;
    }

    function donate(uint256 id, uint256 amount) external {
        Campaign storage c = campaigns[id];
        require(c.active, "Inactive");
        require(amount >= 100 * 1e18, "Min 100 CLAWD");

        uint256 burnAmt = amount * 2 / 100;
        uint256 donation = amount - burnAmt;

        clawd.safeTransferFrom(msg.sender, DEAD, burnAmt);
        clawd.safeTransferFrom(msg.sender, c.beneficiary, donation);

        totalBurned += burnAmt;
        totalDonated += donation;
        c.raised += donation;

        emit Donated(id, msg.sender, donation, burnAmt);
    }

    function closeCampaign(uint256 id) external onlyOwner {
        campaigns[id].active = false;
    }
}
