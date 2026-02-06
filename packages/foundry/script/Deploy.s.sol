//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;
import "./DeployHelpers.s.sol";
import { DeployCLAWDCharity } from "./DeployCLAWDCharity.s.sol";
contract DeployScript is ScaffoldETHDeploy {
  function run() external { DeployCLAWDCharity d = new DeployCLAWDCharity(); d.run(); }
}
