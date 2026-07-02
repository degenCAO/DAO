// SPDX-License-Identifier: MIT

pragma solidity ^0.8.27;

import {Deployer} from "script/Deployer.s.sol";
import {Test} from "lib/forge-std/src/Test.sol";
import {Box} from "src/Box.sol";
import {GovToken} from "src/GovToken.sol";
import {MyGov} from "src/MyGov.sol";
import {TimeLock} from "src/TimeLock.sol";
import {console2} from "lib/forge-std/src/console2.sol";

contract DAOTest is Test {
    address public user = makeAddr("user");
    Box public box;
    GovToken public token;
    TimeLock public timeLock;
    MyGov public myGov;
    address[] public proposers;
    address[] public executors;
    uint256[] public values;
    bytes[] public calldatas;
    address[] public targets;

    uint256 public constant INITIAL_SUPPLY = 100 ether;
    uint256 public constant MIN_DELAY = 10;
    uint256 public constant VOTING_DELAY = 7200;
    uint256 public constant VOTING_PERIOD = 50400; // 1 week

    function setUp() public {
        Deployer deployer = new Deployer();
        (box, token, timeLock, myGov) = deployer.run(MIN_DELAY, proposers, executors);
        token.mint(user, INITIAL_SUPPLY);
    }

    function testCantStoreWithoutGovernance() public {
        vm.expectRevert();
        box.store(3);
    }

    function testGovernanceUpdatesBox() public {
        uint256 valueToStore = 10;

        targets.push(address(box));
        values.push(0);
        calldatas.push(abi.encodeWithSignature("store(uint256)", valueToStore));
        string memory description = "Updating box value to 10";

        //Creating the proposal
        uint256 proposalId = myGov.propose(targets, values, calldatas, description);

        //Delegating to the user
        vm.prank(user);
        token.delegate(user);

        //Checking the proposal status
        console2.log("Proposal state:", uint256(myGov.state(proposalId)));

        vm.warp(block.timestamp + VOTING_DELAY + 1);
        vm.roll(block.number + VOTING_DELAY + 1);

        console2.log("Proposal state now:", uint256(myGov.state(proposalId)));

        //Voting

        uint8 voteWay = 1; //YES vote
        vm.prank(user);
        myGov.castVote(proposalId, voteWay);

        vm.warp(block.timestamp + VOTING_PERIOD + 1);
        vm.roll(block.number + VOTING_PERIOD + 1);

        console2.log("Proposal state after voting:", uint256(myGov.state(proposalId)));

        //Queue the TX
        bytes32 descriptionHash = keccak256(abi.encodePacked(description));

        myGov.queue(targets, values, calldatas, descriptionHash);

        vm.roll(block.number + MIN_DELAY + 1);
        vm.warp(block.timestamp + MIN_DELAY + 1);

        console2.log("Proposal state after queueing:", uint256(myGov.state(proposalId)));

        //Executing

        myGov.execute(targets, values, calldatas, descriptionHash);

        assert(box.getNumber() == valueToStore);
    }
}
