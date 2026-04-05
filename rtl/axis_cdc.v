`timescale 1ns / 100ps
//////////////////////////////////////////////////////////////////////////////////
// Apache License
// Version 2.0, January 2004
// http://www.apache.org/licenses/
//
// Copyright 2026 [Yaroslav Zazulyak]
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
// 
// ```
// http://www.apache.org/licenses/LICENSE-2.0  
// ```
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.
// 
// ---
//
// NOTICE
//
// This project includes Verilog design sources and may incorporate or depend on
// third-party components, including Xilinx Parameterized Macros (XPM) and/or
// other intellectual property (IP) provided by Xilinx, Inc.
// 
// Used: - xpm_cdc_array_single. Single-bit Array Synchronizer
//       - xpm_cdc_single.       Single-bit Synchronizer
//       - xpm_cdc_sync_rst.     Synchronous Reset Synchronizer
//
// Such components are subject to their own licenses and terms provided by
// Xilinx (e.g., via Vivado Design Suite). The Apache License 2.0 applies only
// to the original source code of this project and does not grant any rights
// to Xilinx proprietary IP cores, libraries, or bitstreams.
//
// Users are responsible for complying with all applicable third-party
// licenses when synthesizing, implementing, or distributing FPGA bitstreams.
// 
//////////////////////////////////////////////////////////////////////////////////


module axis_cdc#(
    parameter DEST_SYNC_FF     = 2, // DECIMAL; range: 2-10
    parameter INIT_SYNC_FF     = 1, // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
    parameter SIM_ASSERT_CHK   = 1, // DECIMAL; 0=disable simulation messages, 1=enable simulation messages
    parameter SRC_INPUT_REG    = 0, // DECIMAL; 0=do not register input, 1=register input
    parameter DATA_WIDTH       = 32 // DECIMAL; range: 1-1024

    )(
    // Input chain
    // Master AXI (user logic) -->> Slave_AXI (Bus Synchronizer)
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 S_AXIS TDATA" *)
    input wire [DATA_WIDTH - 1 :0] S_AXIS_tdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 S_AXIS TKEEP" *)
    input wire [DATA_WIDTH/8 -1:0] S_AXIS_tkeep,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 S_AXIS TLAST" *)
    input wire                     S_AXIS_tlast,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 S_AXIS TREADY" *)
    output wire                    S_AXIS_tready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 S_AXIS TVALID" *)
    input  wire                    S_AXIS_tvalid,

    // Master_AXI (Bus Synchronizer) -->> Slave AXI (user logic)
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS_cdc TDATA" *)
    output wire [DATA_WIDTH - 1:0] M_AXIS_tdata_cdc,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS_cdc TKEEP" *)
    output wire [DATA_WIDTH/8-1:0] M_AXIS_tkeep_cdc,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS_cdc TLAST" *)
    output wire                    M_AXIS_tlast_cdc,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS_cdc TREADY" *)
    input  wire                    M_AXIS_tready_cdc,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS_cdc TVALID" *)
    output wire                    M_AXIS_tvalid_cdc,
    
    // Output chain
    // Slave_AXI (Bus Synchronizer) <<-- Master AXI (user logic)
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 S_AXIS_cdc TDATA" *)
    input wire [DATA_WIDTH - 1 :0] S_AXIS_tdata_cdc,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 S_AXIS_cdc TKEEP" *)
    input wire [DATA_WIDTH/8 -1:0] S_AXIS_tkeep_cdc,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 S_AXIS_cdc TLAST" *)
    input wire                     S_AXIS_tlast_cdc,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 S_AXIS_cdc TREADY" *)
    output wire                    S_AXIS_tready_cdc,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 S_AXIS_cdc TVALID" *)
    input  wire                    S_AXIS_tvalid_cdc,
    
    // Slave AXI (user logic) <<--  Master_AXI (Bus Synchronizer)
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS TDATA" *)
    output wire [DATA_WIDTH - 1:0] M_AXIS_tdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS TKEEP" *)
    output wire [DATA_WIDTH/8-1:0] M_AXIS_tkeep,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS TLAST" *)
    output wire                    M_AXIS_tlast,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS TREADY" *)
    input  wire                    M_AXIS_tready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS TVALID" *)
    output wire                    M_AXIS_tvalid,
    
    // CLK    
    (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME ACLK, ASSOCIATED_BUSIF S_AXIS:M_AXIS" *)
    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 ACLK CLK" *)
    input wire aclk,
    
    (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME CLK_cdc, ASSOCIATED_BUSIF S_AXIS_cdc:M_AXIS_cdc" *)
    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 CLK_cdc CLK" *)
    input wire clk_cdc,
    
    // RESET
    (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 aresetn RST" *)
    (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME aresetn, POLARITY ACTIVE_LOW, ASSOCIATED_CLOCK ACLK" *)
    input wire aresetn,
    
    (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 aresetn_cdc RST" *)
    (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME aresetn_cdc, POLARITY ACTIVE_LOW, ASSOCIATED_CLOCK CLK_cdc" *)
    output wire aresetn_cdc
    );

   ///////////////////////////////////////////////////////////////////////////////////////////////
   // Master AXI (user logic) -->> Slave_AXI (Bus Synchronizer) -->> Master AXI (Bus Synchronizer)
   ///////////////////////////////////////////////////////////////////////////////////////////////
   
   // xpm_cdc_array_single: Single-bit Array Synchronizer
   // DATA 
   xpm_cdc_array_single #(
      .DEST_SYNC_FF(DEST_SYNC_FF),    // DECIMAL; range: 2-10
      .INIT_SYNC_FF(INIT_SYNC_FF),    // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
      .SIM_ASSERT_CHK(SIM_ASSERT_CHK),// DECIMAL; 0=disable simulation messages, 1=enable simulation messages
      .SRC_INPUT_REG(SRC_INPUT_REG),  // DECIMAL; 0=do not register input, 1=register input
      .WIDTH(DATA_WIDTH)              // DECIMAL; range: 1-1024
   )
   xpm_cdc_array_single_inst (
      .dest_out(M_AXIS_tdata_cdc),// WIDTH-bit output: src_in synchronized to the destination clock domain. This
                                  // output is registered.
      .dest_clk(clk_cdc),         // 1-bit input: Clock signal for the destination clock domain.

      .src_clk(aclk),             // 1-bit input: optional; required when SRC_INPUT_REG = 1
      .src_in(S_AXIS_tdata)       // WIDTH-bit input: Input single-bit array to be synchronized to destination clock
                                  // domain. It is assumed that each bit of the array is unrelated to the others. This
                                  // is reflected in the constraints applied to this macro. To transfer a binary value
                                  // losslessly across the two clock domains, use the XPM_CDC_GRAY macro instead.
   );

   // End DATA 


   // TKEEP 
   xpm_cdc_array_single #(
      .DEST_SYNC_FF(DEST_SYNC_FF),    // DECIMAL; range: 2-10
      .INIT_SYNC_FF(INIT_SYNC_FF),    // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
      .SIM_ASSERT_CHK(SIM_ASSERT_CHK),// DECIMAL; 0=disable simulation messages, 1=enable simulation messages
      .SRC_INPUT_REG(SRC_INPUT_REG),  // DECIMAL; 0=do not register input, 1=register input
      .WIDTH(DATA_WIDTH/8)            // DECIMAL; range: 1-1024
   )
   xpm_cdc_array_single_tkeep (
      .dest_out(M_AXIS_tkeep_cdc),// WIDTH-bit output: src_in synchronized to the destination clock domain. This
                                  // output is registered.
      .dest_clk(clk_cdc),         // 1-bit input: Clock signal for the destination clock domain.

      .src_clk(aclk),             // 1-bit input: optional; required when SRC_INPUT_REG = 1
      .src_in(S_AXIS_tkeep)       // WIDTH-bit input: Input single-bit array to be synchronized to destination clock
                                  // domain. It is assumed that each bit of the array is unrelated to the others. This
                                  // is reflected in the constraints applied to this macro. To transfer a binary value
                                  // losslessly across the two clock domains, use the XPM_CDC_GRAY macro instead.
   );

   // End TKEEP 


   // xpm_cdc_single: Single-bit Synchronizer
   // TVALID
   xpm_cdc_single #(
      .DEST_SYNC_FF(DEST_SYNC_FF),    // DECIMAL; range: 2-10
      .INIT_SYNC_FF(INIT_SYNC_FF),    // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
      .SIM_ASSERT_CHK(SIM_ASSERT_CHK),// DECIMAL; 0=disable simulation messages, 1=enable simulation messages
      .SRC_INPUT_REG(SRC_INPUT_REG)   // DECIMAL; 0=do not register input, 1=register input
   )
   xpm_cdc_single_tvalid (
      .dest_out(M_AXIS_tvalid_cdc),// 1-bit output: src_in synchronized to the destination clock domain. This output is
                                   // registered.
      .dest_clk(clk_cdc),          // 1-bit input: Clock signal for the destination clock domain.

      .src_clk(aclk),              // 1-bit input: optional; required when SRC_INPUT_REG = 1
      .src_in(S_AXIS_tvalid)       // 1-bit input: Input signal to be synchronized to dest_clk domain.
   );
   // End TVALID 


   // xpm_cdc_single: Single-bit Synchronizer
   // TREADY
   xpm_cdc_single #(
      .DEST_SYNC_FF(DEST_SYNC_FF),    // DECIMAL; range: 2-10
      .INIT_SYNC_FF(INIT_SYNC_FF),    // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
      .SIM_ASSERT_CHK(SIM_ASSERT_CHK),// DECIMAL; 0=disable simulation messages, 1=enable simulation messages
      .SRC_INPUT_REG(SRC_INPUT_REG)   // DECIMAL; 0=do not register input, 1=register input
   )
   xpm_cdc_single_tready (
      .dest_out(S_AXIS_tready), // 1-bit output: src_in synchronized to the destination clock domain. This output is
                                // registered.
      .dest_clk(aclk),          // 1-bit input: Clock signal for the destination clock domain.

      .src_clk(clk_cdc),        // 1-bit input: optional; required when SRC_INPUT_REG = 1
      .src_in(M_AXIS_tready_cdc)// 1-bit input: Input signal to be synchronized to dest_clk domain.
   );

   // End TREADY 


   // xpm_cdc_single: Single-bit Synchronizer
   // TLAST
   xpm_cdc_single #(
      .DEST_SYNC_FF(DEST_SYNC_FF),    // DECIMAL; range: 2-10
      .INIT_SYNC_FF(INIT_SYNC_FF),    // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
      .SIM_ASSERT_CHK(SIM_ASSERT_CHK),// DECIMAL; 0=disable simulation messages, 1=enable simulation messages
      .SRC_INPUT_REG(SRC_INPUT_REG)   // DECIMAL; 0=do not register input, 1=register input
   )
   xpm_cdc_single_tlast (
      .dest_out(M_AXIS_tlast_cdc), // 1-bit output: src_in synchronized to the destination clock domain. This output is
                                   // registered.
      .dest_clk(clk_cdc),          // 1-bit input: Clock signal for the destination clock domain.

      .src_clk(aclk),              // 1-bit input: optional; required when SRC_INPUT_REG = 1
      .src_in(S_AXIS_tlast)        // 1-bit input: Input signal to be synchronized to dest_clk domain.
   );

   // End TLAST 


/////////////////////////////////////////////////////////////////////////////////////////////
// Slave_AXI (user logic) <<-- Master_AXI (Bus Synchronizer) <<--Slave_AXI (Bus Synchronizer)
/////////////////////////////////////////////////////////////////////////////////////////////


   // xpm_cdc_array_single: Single-bit Array Synchronizer
   // DATA 
   xpm_cdc_array_single #(
      .DEST_SYNC_FF(DEST_SYNC_FF),    // DECIMAL; range: 2-10
      .INIT_SYNC_FF(INIT_SYNC_FF),    // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
      .SIM_ASSERT_CHK(SIM_ASSERT_CHK),// DECIMAL; 0=disable simulation messages, 1=enable simulation messages
      .SRC_INPUT_REG(SRC_INPUT_REG),  // DECIMAL; 0=do not register input, 1=register input
      .WIDTH(DATA_WIDTH)              // DECIMAL; range: 1-1024
   )
   xpm_cdc_array_single_cdc (
      .dest_out(M_AXIS_tdata), // WIDTH-bit output: src_in synchronized to the destination clock domain. This
                               // output is registered.
      .dest_clk(aclk),         // 1-bit input: Clock signal for the destination clock domain.

      .src_clk(clk_cdc),       // 1-bit input: optional; required when SRC_INPUT_REG = 1
      .src_in(S_AXIS_tdata_cdc)// WIDTH-bit input: Input single-bit array to be synchronized to destination clock
                               // domain. It is assumed that each bit of the array is unrelated to the others. This
                               // is reflected in the constraints applied to this macro. To transfer a binary value
                               // losslessly across the two clock domains, use the XPM_CDC_GRAY macro instead.
   );
   // End DATA 

   // TKEEP 
   xpm_cdc_array_single #(
      .DEST_SYNC_FF(DEST_SYNC_FF),    // DECIMAL; range: 2-10
      .INIT_SYNC_FF(INIT_SYNC_FF),    // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
      .SIM_ASSERT_CHK(SIM_ASSERT_CHK),// DECIMAL; 0=disable simulation messages, 1=enable simulation messages
      .SRC_INPUT_REG(SRC_INPUT_REG),  // DECIMAL; 0=do not register input, 1=register input
      .WIDTH(DATA_WIDTH/8)              // DECIMAL; range: 1-1024
   )
   xpm_cdc_array_single_tkeep_cdc (
      .dest_out(M_AXIS_tkeep), // WIDTH-bit output: src_in synchronized to the destination clock domain. This
                               // output is registered.
      .dest_clk(aclk),         // 1-bit input: Clock signal for the destination clock domain.

      .src_clk(clk_cdc),       // 1-bit input: optional; required when SRC_INPUT_REG = 1
      .src_in(S_AXIS_tkeep_cdc)// WIDTH-bit input: Input single-bit array to be synchronized to destination clock
                               // domain. It is assumed that each bit of the array is unrelated to the others. This
                               // is reflected in the constraints applied to this macro. To transfer a binary value
                               // losslessly across the two clock domains, use the XPM_CDC_GRAY macro instead.
   );
   // End TKEEP
   
   // TVALID
   xpm_cdc_single #(
      .DEST_SYNC_FF(DEST_SYNC_FF),    // DECIMAL; range: 2-10
      .INIT_SYNC_FF(INIT_SYNC_FF),    // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
      .SIM_ASSERT_CHK(SIM_ASSERT_CHK),// DECIMAL; 0=disable simulation messages, 1=enable simulation messages
      .SRC_INPUT_REG(SRC_INPUT_REG)   // DECIMAL; 0=do not register input, 1=register input
   )
   xpm_cdc_single_tvalid_cdc (
      .dest_out(M_AXIS_tvalid), // 1-bit output: src_in synchronized to the destination clock domain. This output is
                                // registered.
      .dest_clk(aclk),          // 1-bit input: Clock signal for the destination clock domain.

      .src_clk(clk_cdc),        // 1-bit input: optional; required when SRC_INPUT_REG = 1
      .src_in(S_AXIS_tvalid_cdc)// 1-bit input: Input signal to be synchronized to dest_clk domain.
   );
   // End TVALID 

   // TREADY
   xpm_cdc_single #(
      .DEST_SYNC_FF(DEST_SYNC_FF),    // DECIMAL; range: 2-10
      .INIT_SYNC_FF(INIT_SYNC_FF),    // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
      .SIM_ASSERT_CHK(SIM_ASSERT_CHK),// DECIMAL; 0=disable simulation messages, 1=enable simulation messages
      .SRC_INPUT_REG(SRC_INPUT_REG)   // DECIMAL; 0=do not register input, 1=register input
   )
   xpm_cdc_single_tready_cdc (
      .dest_out(S_AXIS_tready_cdc), // 1-bit output: src_in synchronized to the destination clock domain. This output is
                                    // registered.
      .dest_clk(clk_cdc),           // 1-bit input: Clock signal for the destination clock domain.

      .src_clk(aclk),               // 1-bit input: optional; required when SRC_INPUT_REG = 1
      .src_in(M_AXIS_tready)        // 1-bit input: Input signal to be synchronized to dest_clk domain.
   );
   // End TREADY 

   // TLAST
   xpm_cdc_single #(
      .DEST_SYNC_FF(DEST_SYNC_FF),    // DECIMAL; range: 2-10
      .INIT_SYNC_FF(INIT_SYNC_FF),    // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
      .SIM_ASSERT_CHK(SIM_ASSERT_CHK),// DECIMAL; 0=disable simulation messages, 1=enable simulation messages
      .SRC_INPUT_REG(SRC_INPUT_REG)   // DECIMAL; 0=do not register input, 1=register input
   )
   xpm_cdc_single_tlast_cdc (
      .dest_out(M_AXIS_tlast), // 1-bit output: src_in synchronized to the destination clock domain. This output is
                               // registered.
      .dest_clk(aclk),         // 1-bit input: Clock signal for the destination clock domain.

      .src_clk(clk_cdc),       // 1-bit input: optional; required when SRC_INPUT_REG = 1
      .src_in(S_AXIS_tlast_cdc)// 1-bit input: Input signal to be synchronized to dest_clk domain.
   );
   // End TLAST 


   /////////////
   //  Reset  //
   ///////////// 
   // xpm_cdc_sync_rst: Synchronous Reset Synchronizer
 
   xpm_cdc_sync_rst #(
       .DEST_SYNC_FF(DEST_SYNC_FF),   // DECIMAL; range: 2-10
       .INIT(1),                      // DECIMAL; 0=initialize synchronization registers to 0, 1=initialize synchronization
                                      // registers to 1
       .INIT_SYNC_FF(INIT_SYNC_FF),   // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
       .SIM_ASSERT_CHK(SIM_ASSERT_CHK)// DECIMAL; 0=disable simulation messages, 1=enable simulation messages
   )
   xpm_cdc_sync_rst_inst (
       .dest_rst(aresetn_cdc), // 1-bit output: src_rst synchronized to the destination clock domain. This output
                               // is registered.
 
       .dest_clk(clk_cdc),     // 1-bit input: Destination clock.
       .src_rst(aresetn)       // 1-bit input: Source reset signal.
   );
 
   // End Reset


endmodule
