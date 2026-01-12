// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import "forge-std/Test.sol";

// ityfuzz evm -t '/home/quan/ityfuzz/tests/evm/verilog-2/*' -f
/*

😊😊 Found violations!


================ Description ================
[Bug]: Invariant "Bug" violated
[Bug]: Invariant "we hacked it!" violated
================ Trace ================
[38;2;220;144;36m[Sender] 0x68Dd4F5AC792eAaa5e36f4f4e0474E0625dc9024
   ├─[1] [38;2;127;56;157m0xDA3AF9c51F6953988a46C21d43A5152AFC7f389d.[38;2;255;123;114mdepositMATIC{value: [38;2;153;0;204m9.2171 ether}()
   ├─[1] [38;2;127;56;157m0xDA3AF9c51F6953988a46C21d43A5152AFC7f389d.[38;2;255;123;114mredeem(9.1513 ether)
   │  ├─[2] [38;2;220;144;36m[Sender] 0x68Dd4F5AC792eAaa5e36f4f4e0474E0625dc9024.fallback()
   │  [38;2;156;133;16m[Sender] 0xe1A425f1AC34A8a441566f93c82dD730639c8510
   │  │  ├─[3] [38;2;183;101;42m0x887dB5715868498Cff494b5Dcc8eDA6CE5B7652a.[38;2;255;123;114mgetBounty()
   │  │  └─[3] [38;2;127;56;157m0xDA3AF9c51F6953988a46C21d43A5152AFC7f389d.[38;2;255;123;114mreceive{value: [38;2;153;0;204m148.9290 ether}()


 */

contract Verilog2 is Test {
    function setUp() public {
    }

    function test() public {
        vm.prank(0x68Dd4F5AC792eAaa5e36f4f4e0474E0625dc9024);
        I(0xDA3AF9c51F6953988a46C21d43A5152AFC7f389d).depositMATIC{value: 9.2171 ether}();
        vm.prank(0x68Dd4F5AC792eAaa5e36f4f4e0474E0625dc9024);
        I(0xDA3AF9c51F6953988a46C21d43A5152AFC7f389d).redeem(9.1513 ether);
        vm.prank(0xe1A425f1AC34A8a441566f93c82dD730639c8510);
        I(0x887dB5715868498Cff494b5Dcc8eDA6CE5B7652a).getBounty();
    }

    // Stepping with return
    receive() external payable {}
}

interface I {
    function depositMATIC() external payable;
    function redeem(uint256) external payable;
    function getBounty() external payable;
}
