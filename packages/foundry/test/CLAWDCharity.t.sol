// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "forge-std/Test.sol";
import "../contracts/CLAWDCharity.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockCLAWD is ERC20 {
    constructor() ERC20("CLAWD","CLAWD") { _mint(msg.sender, 100e27); }
}

contract CLAWDCharityTest is Test {
    CLAWDCharity public charity;
    MockCLAWD public clawd;
    address owner = address(0xBEEF);
    address beneficiary = address(0xCAFE);
    address alice = address(0xA11CE);
    address constant DEAD = 0x000000000000000000000000000000000000dEaD;
    uint256 constant AMT = 10000 * 1e18;

    function setUp() public {
        clawd = new MockCLAWD();
        charity = new CLAWDCharity(address(clawd), owner);
        clawd.transfer(alice, 1e24);
        vm.prank(alice); clawd.approve(address(charity), type(uint256).max);
    }

    function test_CreateCampaign() public {
        vm.prank(owner); uint256 id = charity.createCampaign("Save the Lobsters", beneficiary, 1e24);
        assertEq(id, 0);
    }

    function test_Donate() public {
        vm.prank(owner); charity.createCampaign("Fund", beneficiary, 1e24);
        uint256 deadBefore = clawd.balanceOf(DEAD);
        uint256 benBefore = clawd.balanceOf(beneficiary);
        vm.prank(alice); charity.donate(0, AMT);
        assertEq(clawd.balanceOf(DEAD), deadBefore + AMT * 2 / 100);
        assertEq(clawd.balanceOf(beneficiary), benBefore + AMT * 98 / 100);
    }

    function test_RevertMinDonation() public {
        vm.prank(owner); charity.createCampaign("Fund", beneficiary, 1e24);
        vm.prank(alice);
        vm.expectRevert(bytes("Min 100 CLAWD"));
        charity.donate(0, 10 * 1e18);
    }

    function test_CloseCampaign() public {
        vm.prank(owner); charity.createCampaign("Fund", beneficiary, 1e24);
        vm.prank(owner); charity.closeCampaign(0);
        vm.prank(alice);
        vm.expectRevert(bytes("Inactive"));
        charity.donate(0, AMT);
    }

    function test_Stats() public {
        vm.prank(owner); charity.createCampaign("Fund", beneficiary, 1e24);
        vm.prank(alice); charity.donate(0, AMT);
        assertEq(charity.totalBurned(), AMT * 2 / 100);
        assertEq(charity.totalDonated(), AMT * 98 / 100);
    }

    function test_CampaignRaised() public {
        vm.prank(owner); charity.createCampaign("Fund", beneficiary, 1e24);
        vm.prank(alice); charity.donate(0, AMT);
        (,,,uint256 raised,) = charity.campaigns(0);
        assertEq(raised, AMT * 98 / 100);
    }
}
