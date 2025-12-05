// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {AggregatorV3Interface} from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";
import {PriceConverter} from "./PriceConverter.sol";

contract FundMe {
    error NotOwner();

    using PriceConverter for uint256;
    uint256 public constant MINIMUM_USD = 5e18;

    mapping(address founder => uint256 amountFounded) private sAddressToAmountFunded;
    address[] private sFounders;

    address private immutable I_OWNER;
    AggregatorV3Interface private sPriceFeed;

    constructor(address priceFeed) {
        I_OWNER = msg.sender;
        sPriceFeed = AggregatorV3Interface(priceFeed);
        // sepolia ETH/USD 0x694AA1769357215DE4FAC081bf1f309aDC325306
    }
    
    function fund() public payable {
        require(msg.value.getConversionRate(sPriceFeed) >= MINIMUM_USD); // 1e18 = 1 ETH = 1000000000000000000 = 1 * 10 ** 18
        sFounders.push(msg.sender);
        sAddressToAmountFunded[msg.sender] =
            sAddressToAmountFunded[msg.sender] +
            msg.value;
    }

    function cheperWithdraw() public onlyOwner {
        uint256 foundersLength = sFounders.length;
        address[] memory founders = sFounders;
        for(uint256 founderIndex = 0; founderIndex < foundersLength; founderIndex++){
            address founder = founders[founderIndex];
            sAddressToAmountFunded[founder] = 0;
        }
        sFounders = new address[](0);

        // Call
        (bool callSuccess, ) = payable(msg.sender).call{
            value: address(this).balance
        }("");
        require(callSuccess, "call Failed!");
    }


    function withdraw() public onlyOwner {
        for (
            uint256 founderIndex = 0;
            founderIndex < sFounders.length;
            founderIndex++
        ) {
            address fonder = sFounders[founderIndex];
            sAddressToAmountFunded[fonder] = 0;
        }
        sFounders = new address[](0);

        // call
        (bool callSuccess, ) = payable(msg.sender).call{
            value: address(this).balance
        }("");
        require(callSuccess, "call Failed!");
    }

    modifier onlyOwner() {
        _onlyOwner();
        _;
    }

    function _onlyOwner() internal view {
        if (msg.sender != I_OWNER) {
            revert NotOwner();
        }
        // require(msg.sender == I_OWNER, "Must be owner!");
    }

    // antisipasi jika ada yang mengirim $ lewat address contract
    receive() external payable {
        fund;
    }

    fallback() external payable {
        fund;
    }

    // View / Pure functions (Getters)

    function getAddressToAmountFounded(address fundingAddress) external view returns (uint256) {
        return sAddressToAmountFunded[fundingAddress];
    }

    function getFounder(uint256 index) external view returns (address) {
        return sFounders[index];
    }

    function getOwner() external view returns (address) {
        return I_OWNER;
    }

    function getVersion() external view returns (uint256) {
        return sPriceFeed.version();
    }
}
