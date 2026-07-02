// SPDX-License-Identifier: MIT

pragma solidity ^0.8.27;

import {Box} from "src/Box.sol";
import {GovToken} from "src/GovToken.sol";
import {MyGov} from "src/MyGov.sol";
import {TimeLock} from "src/TimeLock.sol";
import {Script} from "lib/forge-std/src/Script.sol";

contract Deployer is Script {
    function run(uint256 minDelay, address[] memory proposers, address[] memory executors)
        public
        returns (Box, GovToken, TimeLock, MyGov)
    {
        vm.startBroadcast();

        GovToken token = new GovToken();

        TimeLock timeLock = new TimeLock(minDelay, proposers, executors);

        MyGov myGov = new MyGov(token, timeLock);

        bytes32 proposerRole = timeLock.PROPOSER_ROLE();
        bytes32 executorRole = timeLock.EXECUTOR_ROLE();

        timeLock.grantRole(proposerRole, address(myGov));
        timeLock.grantRole(executorRole, address(0));

        Box box = new Box();

        box.transferOwnership(address(timeLock));
        vm.stopBroadcast();
        return (box, token, timeLock, myGov);
    }
}
