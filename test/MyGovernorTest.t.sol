// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test, console} from "forge-std/Test.sol";
import {MyGovernor} from "../src/MyGovernor.sol";
import {GovToken} from "../src/GovToken.sol";
import {TimeLock} from "../src/TimeLock.sol";
import {Box} from "../src/Box.sol";
import {console2} from "forge-std/console2.sol";

contract MyGovernorTest is Test {
    GovToken token;
    TimeLock timelock;
    MyGovernor governor;
    Box box;

    uint256 public constant MIN_DELAY = 3600; // 1 hour - after a vote passes, you have 1 hour before you can enact
    uint256 public constant QUORUM_PERCENTAGE = 4; // Need 4% of voters to pass
    uint256 public constant VOTING_PERIOD = 50400; // This is how long voting lasts
    uint256 public constant VOTING_DELAY = 1; // How many blocks till a proposal vote becomes active

    address[] proposers;
    address[] executors;

    bytes[] functionCalls;
    address[] addressesToCall;
    uint256[] values;

    address public constant VOTER = address(1);

    function setUp() public {
        token = new GovToken();
        token.mint(VOTER, 100e18);

        vm.prank(VOTER);
        token.delegate(VOTER);
        timelock = new TimeLock(MIN_DELAY, proposers, executors);
        governor = new MyGovernor(token, timelock);
        bytes32 proposerRole = timelock.PROPOSER_ROLE();
        bytes32 executorRole = timelock.EXECUTOR_ROLE();
        bytes32 adminRole = timelock.TIMELOCK_ADMIN_ROLE();

        console2.log("Test setup msg.sender", msg.sender);
        console2.log("MyGovernorTest contract address:", address(this));
        console2.log("timelock address:", address(timelock));
        console2.log("msg.sender has admin role in tomlock before revoke:", timelock.hasRole(adminRole, msg.sender));
        console2.log("MyGovernorTest contract has admin role in tomlock:", timelock.hasRole(adminRole, address(this)));
        timelock.grantRole(proposerRole, address(governor));
        timelock.grantRole(executorRole, address(0));
        timelock.revokeRole(adminRole, msg.sender);
        console2.log("msg.sender has admin role in tomlock after revoke:", timelock.hasRole(adminRole, msg.sender));
        timelock.revokeRole(adminRole, address(this));
        console2.log("MyGovernorTest contract has admin role in tomlock:", timelock.hasRole(adminRole, address(this)));
        box = new Box();
        console2.log("Box owner before transfer:", box.owner());
        box.transferOwnership(address(timelock));
        console2.log("Box owner after transfer:", box.owner());
    }

    function testCantUpdateBoxWithoutGovernance() public {
        vm.expectRevert();
        box.store(1);
    }

    function testGovernanceUpdatesBox() public {
        uint256 valueToStore = 777;
        string memory description = "Store 1 in Box";
        bytes memory encodedFunctionCall = abi.encodeWithSignature("store(uint256)", valueToStore);
        addressesToCall.push(address(box));
        values.push(0);
        functionCalls.push(encodedFunctionCall);
        // 1. Propose to the DAO
        uint256 proposalId = governor.propose(addressesToCall, values, functionCalls, description);

        console.log("Proposal State:", uint256(governor.state(proposalId))); //Pending, 0
        assertEq(uint256(governor.state(proposalId)), 0);
        // governor.proposalSnapshot(proposalId)
        // governor.proposalDeadline(proposalId)

        //vm.warp(block.timestamp + VOTING_DELAY + 1);
        vm.roll(block.number + VOTING_DELAY + 1);

        console.log("Proposal State:", uint256(governor.state(proposalId))); //Active, 1
        assertEq(uint256(governor.state(proposalId)), 1);

        // 2. Vote
        string memory reason = "I like a do da cha cha";
        // 0 = Against, 1 = For, 2 = Abstain for this example
        uint8 voteWay = 1;
        vm.prank(VOTER);
        governor.castVoteWithReason(proposalId, voteWay, reason);

        vm.warp(block.timestamp + VOTING_PERIOD + 1);
        vm.roll(block.number + VOTING_PERIOD + 1);

        console.log("Proposal State:", uint256(governor.state(proposalId))); //Succeeded, 4
        assertEq(uint256(governor.state(proposalId)), 4);
        // 3. Queue
        bytes32 descriptionHash = keccak256(abi.encodePacked(description));
        governor.queue(addressesToCall, values, functionCalls, descriptionHash);
        vm.roll(block.number + MIN_DELAY + 1);
        vm.warp(block.timestamp + MIN_DELAY + 1);
        console.log("Proposal State:", uint256(governor.state(proposalId))); //Queued, 5
        assertEq(uint256(governor.state(proposalId)), 5);
        // 4. Execute
        governor.execute(addressesToCall, values, functionCalls, descriptionHash);
        console.log("Proposal State:", uint256(governor.state(proposalId))); //Executed, 7
        assertEq(uint256(governor.state(proposalId)), 7);
        assert(box.retrieve() == valueToStore);
    }
}
