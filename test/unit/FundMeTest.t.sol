// SPDX-License-Identifier: MIT

pragma solidity ^0.8.18;

import {Test, console} from "forge-std/Test.sol";
import {FundMe} from "../../src/FundMe.sol";
import {DeployFundMe} from "../../script/DeployFundMe.s.sol";

contract FundMeTest is Test {
    FundMe fundMe;

    // 🧑‍🤝‍🧑 Our Fake User and Constant Variables
    address USER = makeAddr("user");
    uint256 constant SEND_VALUE = 0.1 ether; // 100000000000000000 wei
    uint256 constant STARTING_BALANCE = 10 ether;

    function setUp() external {
        // 1. Create a new deployment script object
        DeployFundMe deployFundMe = new DeployFundMe();
        fundMe = deployFundMe.run();

        vm.deal(USER, STARTING_BALANCE);
    }

    function testMinimumDollarIsFive() public {
        assertEq(fundMe.MINIMUM_USD(), 5e18);
    }

    function testOwnerIsMsgSender() public {
        assertEq(fundMe.getOwner(), msg.sender);
    }

    function testPriceFeedVersionIsAccurate() public {
        uint256 version = fundMe.getVersion();
        assertEq(version, 4);
    }

    function testFundFailsWithoutEnoughEth() public {
        vm.expectRevert(); // 1. Tell Foundry to expect a crash
        fundMe.fund(); // 2. Call the fund function with 0 ETH (this should trigger the crash)
    }

    function testFundUpdatesFundedDataStructure() public {
        vm.prank(USER); // 2. Pretend to be that user

        fundMe.fund{value: STARTING_BALANCE}(); // 3. Have the user send 10 ETH to the contract
        // (10e18 is 10 with 18 zeros, which is how Solidity reads 10 full ETH)

        uint256 amountFunded = fundMe.getAddressToAmountFunded(USER); // 4. Use our new Getter function to check the user's recorded balance

        // 5. Assert that the recorded balance equals the 10 ETH they sent
        assertEq(amountFunded, STARTING_BALANCE);
    }

    function testAddsFunderToArrayOfFunders() public {
        // 1. Pretend to be the USER
        vm.prank(USER);

        // 2. Fund the contract using our constant value
        fundMe.fund{value: SEND_VALUE}();

        // 3. Check the array. Since they are the first funder, they should be at index 0.
        address funder = fundMe.getFunder(0);

        // 4. Assert the address saved in the array matches our USER address
        assertEq(funder, USER);
    }

    function testOnlyOwnerCanWithdraw() public {
        // 1. Pretend to be the USER
        vm.prank(USER);

        // 2. Expect a revert since the USER is not the owner
        vm.expectRevert();

        // 3. Try to withdraw as the USER (this should fail)
        fundMe.withdraw();
    }

    function testWithdrawWithASingleFunder() public {
        // 1. Pretend to be the USER
        vm.prank(USER);

        // 2. Fund the contract using our constant value
        fundMe.fund{value: SEND_VALUE}();

        address owner = fundMe.getOwner();

        // 3. Check the starting balance of the contract and the USER
        uint256 startingFundMeBalance = address(fundMe).balance;
        uint256 startingUserBalance = USER.balance;

        vm.expectRevert();
        fundMe.withdraw(); // 4. Withdraw as the owner

        // 5. Check the ending balance of the contract and the USER
        uint256 endingFundMeBalance = address(fundMe).balance;
        uint256 endingUserBalance = USER.balance;

        // 6. Assert that the ending balance of the contract is 0
        assertEq(endingFundMeBalance, 0);

        // 7. Assert that the ending balance of the USER increased by the amount they sent
        assertEq(
            endingUserBalance,
            startingUserBalance + startingFundMeBalance
        );
    }

    function testWithdrawFromMultipleFunders() public {
        // 🛠️ ARRANGE (The Setup)

        // We want 10 total users. We start at index 1 because sometimes address(0) reverts.
        uint160 numberOfFunders = 10;
        uint160 startingFunderIndex = 1;

        // Loop through and create 10 users, giving them each ETH, and having them fund the contract
        for (uint160 i = startingFunderIndex; i < numberOfFunders; i++) {
            // hoax sets up a prank AND deals ETH to the address in one line!
            hoax(address(i), SEND_VALUE);
            fundMe.fund{value: SEND_VALUE}();
        }

        // Take the snapshots
        uint256 startingFundMeBalance = address(fundMe).balance;
        uint256 startingOwnerBalance = fundMe.getOwner().balance;

        // ==========================================
        // 🎬 ACT (The Withdrawal)
        // ==========================================

        // vm.startPrank keeps the mask on until we explicitly take it off!
        vm.startPrank(fundMe.getOwner());
        fundMe.withdraw();
        vm.stopPrank();

        // ==========================================
        // 🧮 ASSERT (The Math Verification)
        // ==========================================

        assertEq(address(fundMe).balance, 0);
        assertEq(
            fundMe.getOwner().balance,
            startingOwnerBalance + startingFundMeBalance
        );
    }

    function testWithdrawFromMultipleFundersCheaper() public {
        // 🛠️ ARRANGE (The Setup)

        // We want 10 total users. We start at index 1 because sometimes address(0) reverts.
        uint160 numberOfFunders = 10;
        uint160 startingFunderIndex = 1;

        // Loop through and create 10 users, giving them each ETH, and having them fund the contract
        for (uint160 i = startingFunderIndex; i < numberOfFunders; i++) {
            // hoax sets up a prank AND deals ETH to the address in one line!
            hoax(address(i), SEND_VALUE);
            fundMe.fund{value: SEND_VALUE}();
        }

        // Take the snapshots
        uint256 startingFundMeBalance = address(fundMe).balance;
        uint256 startingOwnerBalance = fundMe.getOwner().balance;

        // ==========================================
        // 🎬 ACT (The Withdrawal)
        // ==========================================

        // vm.startPrank keeps the mask on until we explicitly take it off!
        vm.startPrank(fundMe.getOwner());
        fundMe.cheaperWithdraw();
        vm.stopPrank();

        // ==========================================
        // 🧮 ASSERT (The Math Verification)
        // ==========================================

        assertEq(address(fundMe).balance, 0);
        assertEq(
            fundMe.getOwner().balance,
            startingOwnerBalance + startingFundMeBalance
        );
    }
}
