// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Script} from "forge-std/Script.sol";
import {FundMe} from "../src/FundMe.sol";
import {HelperConfig} from "./HelperConfig.s.sol";

contract DeployFundMe is Script {
    function run() external returns (FundMe) {
        // 1. Create the switchboard
        HelperConfig helperConfig = new HelperConfig();

        // 2. Grab the correct address from the active network config
        address ethUsdPriceFeed = helperConfig.activeNetworkConfig();

        // 3. Deploy FundMe using that address
        vm.startBroadcast();
        FundMe fundMe = new FundMe(ethUsdPriceFeed);
        vm.stopBroadcast();

        return fundMe;
    }
}
