// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Governor} from "@openzeppelin/contracts/governance/Governor.sol";
import {GovernorSettings} from "@openzeppelin/contracts/governance/extensions/GovernorSettings.sol";
import {GovernorCountingSimple} from "@openzeppelin/contracts/governance/extensions/GovernorCountingSimple.sol";
import {GovernorVotes} from "@openzeppelin/contracts/governance/extensions/GovernorVotes.sol";
import {GovernorVotesQuorumFraction} from
    "@openzeppelin/contracts/governance/extensions/GovernorVotesQuorumFraction.sol";
import {GovernorTimelockControl} from "@openzeppelin/contracts/governance/extensions/GovernorTimelockControl.sol";
import {TimelockController} from "@openzeppelin/contracts/governance/TimelockController.sol";

import {IVotes} from "@openzeppelin/contracts/governance/utils/IVotes.sol";
import {IGovernor} from "@openzeppelin/contracts/governance/IGovernor.sol";

/**
 * @title MyGovernor
 * @dev A comprehensive governance contract that combines multiple OpenZeppelin governance extensions
 * @notice This contract implements a full-featured DAO governance system with timelock control
 */
contract MyGovernor is
    Governor,
    GovernorSettings,
    GovernorCountingSimple,
    GovernorVotes,
    GovernorVotesQuorumFraction,
    GovernorTimelockControl
{
    /**
     * @dev Initializes the governance contract with token and timelock
     * @param _token The ERC20Votes token used for voting power
     * @param _timelock The TimelockController for delayed execution
     * @notice Sets voting delay to 1 block, voting period to 1 week, and quorum to 4%
     */
    constructor(IVotes _token, TimelockController _timelock)
        Governor("MyGovernor")
        GovernorSettings(1, /* 1 block */ 50400, /* 1 week */ 0)
        GovernorVotes(_token)
        GovernorVotesQuorumFraction(4)
        GovernorTimelockControl(_timelock)
    {}

    // The following functions are overrides required by Solidity.

    /**
     * @dev Returns the delay between proposal creation and voting start
     * @return The number of blocks to wait before voting begins
     * @notice Override required due to multiple inheritance from IGovernor and GovernorSettings
     */
    function votingDelay() public view override(IGovernor, GovernorSettings) returns (uint256) {
        return super.votingDelay();
    }

    /**
     * @dev Returns the duration of the voting period
     * @return The number of blocks during which voting is active
     * @notice Override required due to multiple inheritance from IGovernor and GovernorSettings
     */
    function votingPeriod() public view override(IGovernor, GovernorSettings) returns (uint256) {
        return super.votingPeriod();
    }

    /**
     * @dev Returns the minimum number of votes required for a proposal to succeed
     * @param blockNumber The block number at which to calculate quorum
     * @return The quorum threshold in number of votes
     * @notice Quorum is calculated as a percentage of total token supply at the given block
     */
    function quorum(uint256 blockNumber)
        public
        view
        override(IGovernor, GovernorVotesQuorumFraction)
        returns (uint256)
    {
        return super.quorum(blockNumber);
    }

    /**
     * @dev Returns the current state of a proposal
     * @param proposalId The unique identifier of the proposal
     * @return The current ProposalState (Pending, Active, Canceled, Defeated, Succeeded, Queued, Expired, Executed)
     * @notice Override required due to timelock integration affecting proposal states
     */
    function state(uint256 proposalId)
        public
        view
        override(Governor, GovernorTimelockControl)
        returns (ProposalState)
    {
        return super.state(proposalId);
    }

    /**
     * @dev Creates a new governance proposal
     * @param targets Array of contract addresses to call
     * @param values Array of ETH values to send with each call
     * @param calldatas Array of encoded function calls
     * @param description Human-readable description of the proposal
     * @return proposalId The unique identifier of the created proposal
     * @notice Anyone with sufficient voting power can create proposals
     */
    function propose(
        address[] memory targets,
        uint256[] memory values,
        bytes[] memory calldatas,
        string memory description
    ) public override(Governor, IGovernor) returns (uint256) {
        return super.propose(targets, values, calldatas, description);
    }

    /**
     * @dev Returns the minimum voting power required to create a proposal
     * @return The proposal threshold in number of votes
     * @notice Currently set to 0, meaning anyone can create proposals
     */
    function proposalThreshold() public view override(Governor, GovernorSettings) returns (uint256) {
        return super.proposalThreshold();
    }

    /**
     * @dev Internal function to execute a successful proposal
     * @param proposalId The unique identifier of the proposal
     * @param targets Array of contract addresses to call
     * @param values Array of ETH values to send with each call
     * @param calldatas Array of encoded function calls
     * @param descriptionHash Hash of the proposal description
     * @notice Execution is handled through the timelock for security
     */
    function _execute(
        uint256 proposalId,
        address[] memory targets,
        uint256[] memory values,
        bytes[] memory calldatas,
        bytes32 descriptionHash
    ) internal override(Governor, GovernorTimelockControl) {
        super._execute(proposalId, targets, values, calldatas, descriptionHash);
    }

    /**
     * @dev Internal function to cancel a proposal
     * @param targets Array of contract addresses that would be called
     * @param values Array of ETH values that would be sent
     * @param calldatas Array of encoded function calls that would be made
     * @param descriptionHash Hash of the proposal description
     * @return proposalId The unique identifier of the canceled proposal
     * @notice Cancellation may require timelock admin privileges
     */
    function _cancel(
        address[] memory targets,
        uint256[] memory values,
        bytes[] memory calldatas,
        bytes32 descriptionHash
    ) internal override(Governor, GovernorTimelockControl) returns (uint256) {
        return super._cancel(targets, values, calldatas, descriptionHash);
    }

    /**
     * @dev Returns the address that will execute proposals
     * @return The executor address (timelock controller)
     * @notice All proposals are executed through the timelock for security delays
     */
    function _executor() internal view override(Governor, GovernorTimelockControl) returns (address) {
        return super._executor();
    }

    /**
     * @dev Checks if the contract supports a given interface
     * @param interfaceId The interface identifier to check
     * @return True if the interface is supported, false otherwise
     * @notice Required for ERC165 compliance and contract introspection
     */
    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(Governor, GovernorTimelockControl)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }
}
