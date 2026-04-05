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
// Used: - xpm_fifo_axis.    AXI Stream FIFO
//       - xpm_cdc_sync_rst. Synchronous Reset Synchronizer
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


module axis_fifo_cdc #(
    parameter CDC_SYNC_STAGES     = 2,       //  Range: 2 - 8. Default value = 2.
    parameter CLOCKING_MODE       = "independent_clock", // Allowed values: common_clock, independent_clock. Default value = common_clock
    parameter ECC_MODE            = "no_ecc",// Allowed values: no_ecc, en_ecc. Default value = no_ecc.
    parameter FIFO_DEPTH          = 16,      // Range: 16 - 4194304. Default value = 16.
    parameter FIFO_MEMORY_TYPE    = "auto",  // Allowed values: auto, block, distributed. Default value = auto.
    parameter PACKET_FIFO         = "false", // Allowed values: false, true. Default value = false.
    parameter PROG_EMPTY_THRESH   = 10,      // Range: 5 - 4194301. Default value = 10.
    parameter PROG_FULL_THRESH    = 10,      // Range: 5 - 4194301. Default value = 10.
    parameter RD_DATA_COUNT_WIDTH = 1,       // Range: 1 - 23. Default value = 1.
    parameter WR_DATA_COUNT_WIDTH = 1,       // Range: 1 - 23. Default value = 1. 
    parameter RELATED_CLOCKS      = 0,       // Range: 0 - 1. Default value = 0.
    // Specifies if the s_aclk and m_aclk are related having the same source but different clock ratios                    |
    // Applicable only if CLOCKING_MODE = "independent_clock" 
    parameter TDATA_WIDTH         = 32,      // Range: 8 - 2048. Default value = 32. 
    parameter TDEST_WIDTH         = 1,       // Range: 1 - 32. Default value = 1.
    parameter TID_WIDTH           = 1,       // Range: 1 - 32. Default value = 1.
    parameter TUSER_WIDTH         = 1,       // Range: 1 - 4086. Default value = 1.
    parameter USE_ADV_FEATURES    = "1000"   // Default value = 1000. 
    // | Enables almost_empty_axis, rd_data_count_axis, prog_empty_axis, almost_full_axis, wr_data_count_axis,               |
    // | prog_full_axis sideband signals.                                                                                    |
    // |                                                                                                                     |
    // |  Setting USE_ADV_FEATURES[1]  to 1 enables prog_full flag;    Default value of this bit is 0                        |
    // |   Setting USE_ADV_FEATURES[2]  to 1 enables wr_data_count;     Default value of this bit is 0                       |
    // |   Setting USE_ADV_FEATURES[3]  to 1 enables almost_full flag;  Default value of this bit is 0                       |
    // |   Setting USE_ADV_FEATURES[9]  to 1 enables prog_empty flag;   Default value of this bit is 0                       |
    // |   Setting USE_ADV_FEATURES[10] to 1 enables rd_data_count;     Default value of this bit is 0                       |
    // |   Setting USE_ADV_FEATURES[11] to 1 enables almost_empty flag; Default value of this bit is 0                       |
    // |                                                                                                                     |
    // | CAUTION: DO NOT change the default value of USE_ADV_FEATURES[12]. 
    )(
    // Input chain
    // Master AXI (user logic) -->> Slave_AXI (Bus Synchronizer)
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 S_AXIS TDATA" *)
    input wire [TDATA_WIDTH - 1 :0] S_AXIS_tdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 S_AXIS TKEEP" *)
    input wire [TDATA_WIDTH/8 -1:0] S_AXIS_tkeep,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 S_AXIS TLAST" *)
    input wire                     S_AXIS_tlast,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 S_AXIS TREADY" *)
    output wire                    S_AXIS_tready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 S_AXIS TVALID" *)
    input  wire                    S_AXIS_tvalid,
    
    // Master_AXI (Bus Synchronizer) -->> Slave AXI (user logic)
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS_cdc TDATA" *)
    output wire [TDATA_WIDTH - 1:0] M_AXIS_tdata_cdc,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS_cdc TKEEP" *)
    output wire [TDATA_WIDTH/8-1:0] M_AXIS_tkeep_cdc,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS_cdc TLAST" *)
    output wire                    M_AXIS_tlast_cdc,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS_cdc TREADY" *)
    input  wire                    M_AXIS_tready_cdc,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS_cdc TVALID" *)
    output wire                    M_AXIS_tvalid_cdc,
    
    // Output chain
    // Slave_AXI (Bus Synchronizer) <<-- Master AXI (user logic)
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 S_AXIS_cdc TDATA" *)
    input wire [TDATA_WIDTH - 1 :0] S_AXIS_tdata_cdc,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 S_AXIS_cdc TKEEP" *)
    input wire [TDATA_WIDTH/8 -1:0] S_AXIS_tkeep_cdc,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 S_AXIS_cdc TLAST" *)
    input wire                     S_AXIS_tlast_cdc,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 S_AXIS_cdc TREADY" *)
    output wire                    S_AXIS_tready_cdc,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 S_AXIS_cdc TVALID" *)
    input  wire                    S_AXIS_tvalid_cdc,
    
    // Slave AXI (user logic) <<--  Master_AXI (Bus Synchronizer)
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS TDATA" *)
    output wire [TDATA_WIDTH - 1:0] M_AXIS_tdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS TKEEP" *)
    output wire [TDATA_WIDTH/8-1:0] M_AXIS_tkeep,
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


    
      xpm_fifo_axis #(
        .CDC_SYNC_STAGES(CDC_SYNC_STAGES),        // 
        .CLOCKING_MODE(CLOCKING_MODE),            // 
        .ECC_MODE(ECC_MODE),                      // 
        .FIFO_DEPTH(FIFO_DEPTH),                  // 
        .FIFO_MEMORY_TYPE(FIFO_MEMORY_TYPE),      // 
        .PACKET_FIFO(PACKET_FIFO),                // 
        .PROG_EMPTY_THRESH(PROG_EMPTY_THRESH),    // 
        .PROG_FULL_THRESH(PROG_FULL_THRESH),      // 
        .RD_DATA_COUNT_WIDTH(RD_DATA_COUNT_WIDTH),// 
        .WR_DATA_COUNT_WIDTH(WR_DATA_COUNT_WIDTH),// 
        .RELATED_CLOCKS(RELATED_CLOCKS),          // 
        .TDATA_WIDTH(TDATA_WIDTH),                // 
        .TDEST_WIDTH(TDEST_WIDTH),                // 
        .TID_WIDTH(TID_WIDTH),                    // 
        .TUSER_WIDTH(TUSER_WIDTH),                // 
        .USE_ADV_FEATURES(USE_ADV_FEATURES)       // 
     )
     xpm_fifo_input (
        // Master
        .almost_empty_axis(),             // 1-bit output: Almost Empty : When asserted, this signal
                                          // indicates that only one more read can be performed before the
                                          // FIFO goes to empty.
  
        .almost_full_axis(),              // 1-bit output: Almost Full: When asserted, this signal
                                          // indicates that only one more write can be performed before
                                          // the FIFO is full.
  
        .dbiterr_axis(),                  // 1-bit output: Double Bit Error- Indicates that the ECC
                                          // decoder detected a double-bit error and data in the FIFO core
                                          // is corrupted.
  
        .m_axis_tdata(M_AXIS_tdata_cdc),  // TDATA_WIDTH-bit output: TDATA: The primary payload that is
                                          // used to provide the data that is passing across the
                                          // interface. The width of the data payload is an integer number
                                          // of bytes.
  
        .m_axis_tdest(),                  // TDEST_WIDTH-bit output: TDEST: Provides routing information
                                          // for the data stream.
  
        .m_axis_tid(),                    // TID_WIDTH-bit output: TID: The data stream identifier that
                                          // indicates different streams of data.
  
        .m_axis_tkeep(M_AXIS_tkeep_cdc),  // TDATA_WIDTH-bit output: TKEEP: The byte qualifier that
                                          // indicates whether the content of the associated byte of TDATA
                                          // is processed as part of the data stream. Associated bytes
                                          // that have the TKEEP byte qualifier deasserted are null bytes
                                          // and can be removed from the data stream. For a 64-bit DATA,
                                          // bit 0 corresponds to the least significant byte on DATA, and
                                          // bit 7 corresponds to the most significant byte. For example:
                                          // KEEP[0] = 1b, DATA[7:0] is not a NULL byte KEEP[7] = 0b,
                                          // DATA[63:56] is a NULL byte .
  
        .m_axis_tlast(M_AXIS_tlast_cdc),  // 1-bit output: TLAST: Indicates the boundary of a packet.
        .m_axis_tstrb(),                  // TDATA_WIDTH-bit output: TSTRB: The byte qualifier that
                                          // indicates whether the content of the associated byte of TDATA
                                          // is processed as a data byte or a position byte. For a 64-bit
                                          // DATA, bit 0 corresponds to the least significant byte on
                                          // DATA, and bit 0 corresponds to the least significant byte on
                                          // DATA, and bit 7 corresponds to the most significant byte. For
                                          // example: STROBE[0] = 1b, DATA[7:0] is valid STROBE[7] = 0b,
                                          // DATA[63:56] is not valid .
  
        .m_axis_tuser(),                  // TUSER_WIDTH-bit output: TUSER: The user-defined sideband
                                          // information that can be transmitted alongside the data
                                          // stream.
  
        .m_axis_tvalid(M_AXIS_tvalid_cdc),// 1-bit output: TVALID: Indicates that the master is driving a
                                          // valid transfer. A transfer takes place when both TVALID and
                                          // TREADY are asserted .
  
        .prog_empty_axis(),               // 1-bit output: Programmable Empty- This signal is asserted
                                          // when the number of words in the FIFO is less than or equal to
                                          // the programmable empty threshold value. It is de-asserted
                                          // when the number of words in the FIFO exceeds the programmable
                                          // empty threshold value.
  
        .prog_full_axis(),                // 1-bit output: Programmable Full: This signal is asserted when
                                          // the number of words in the FIFO is greater than or equal to
                                          // the programmable full threshold value. It is de-asserted when
                                          // the number of words in the FIFO is less than the programmable
                                          // full threshold value.
  
        .rd_data_count_axis(),            // RD_DATA_COUNT_WIDTH-bit output: Read Data Count- This bus
                                          // indicates the number of words available for reading in the
                                          // FIFO.
        .m_aclk(clk_cdc),                 // 1-bit input: Master Interface Clock: All signals on master
                                          // interface are sampled on the rising edge of this clock.
                                           
        .m_axis_tready(M_AXIS_tready_cdc),// 1-bit input: TREADY: Indicates that the slave can accept a
                                          // transfer in the current cycle.
  
        //Slave
        .s_axis_tready(S_AXIS_tready),    // 1-bit output: TREADY: Indicates that the slave can accept a
                                          // transfer in the current cycle.
  
        .sbiterr_axis(),                  // 1-bit output: Single Bit Error- Indicates that the ECC
                                          // decoder detected and fixed a single-bit error.
  
        .wr_data_count_axis(),            // WR_DATA_COUNT_WIDTH-bit output: Write Data Count: This bus
                                          // indicates the number of words written into the FIFO.
  
        .injectdbiterr_axis(0),            // 1-bit input: Double Bit Error Injection- Injects a double bit
                                          // error if the ECC feature is used.
  
        .injectsbiterr_axis(0),            // 1-bit input: Single Bit Error Injection- Injects a single bit
                                          // error if the ECC feature is used.
  
  
        .s_aclk(aclk),                    // 1-bit input: Slave Interface Clock: All signals on slave
                                          // interface are sampled on the rising edge of this clock.
  
        .s_aresetn(aresetn),              // 1-bit input: Active low asynchronous reset.
        .s_axis_tdata(S_AXIS_tdata),      // TDATA_WIDTH-bit input: TDATA: The primary payload that is
                                          // used to provide the data that is passing across the
                                          // interface. The width of the data payload is an integer number
                                          // of bytes.
  
        .s_axis_tdest(0),                  // TDEST_WIDTH-bit input: TDEST: Provides routing information
                                          // for the data stream.
  
        .s_axis_tid(0),                    // TID_WIDTH-bit input: TID: The data stream identifier that
                                          // indicates different streams of data.
  
        .s_axis_tkeep(S_AXIS_tkeep),      // TDATA_WIDTH-bit input: TKEEP: The byte qualifier that
                                          // indicates whether the content of the associated byte of TDATA
                                          // is processed as part of the data stream. Associated bytes
                                          // that have the TKEEP byte qualifier deasserted are null bytes
                                          // and can be removed from the data stream. For a 64-bit DATA,
                                          // bit 0 corresponds to the least significant byte on DATA, and
                                          // bit 7 corresponds to the most significant byte. For example:
                                          // KEEP[0] = 1b, DATA[7:0] is not a NULL byte KEEP[7] = 0b,
                                          // DATA[63:56] is a NULL byte .
  
        .s_axis_tlast(S_AXIS_tlast),      // 1-bit input: TLAST: Indicates the boundary of a packet.
        .s_axis_tstrb(0),                  // TDATA_WIDTH-bit input: TSTRB: The byte qualifier that
                                          // indicates whether the content of the associated byte of TDATA
                                          // is processed as a data byte or a position byte. For a 64-bit
                                          // DATA, bit 0 corresponds to the least significant byte on
                                          // DATA, and bit 0 corresponds to the least significant byte on
                                          // DATA, and bit 7 corresponds to the most significant byte. For
                                          // example: STROBE[0] = 1b, DATA[7:0] is valid STROBE[7] = 0b,
                                          // DATA[63:56] is not valid .
  
        .s_axis_tuser(0),                  // TUSER_WIDTH-bit input: TUSER: The user-defined sideband
                                          // information that can be transmitted alongside the data
                                          // stream.
  
        .s_axis_tvalid(S_AXIS_tvalid)     // 1-bit input: TVALID: Indicates that the master is driving a
                                          // valid transfer. A transfer takes place when both TVALID and
                                          // TREADY are asserted .
     );  


      xpm_fifo_axis #(
        .CDC_SYNC_STAGES(CDC_SYNC_STAGES),        // 
        .CLOCKING_MODE(CLOCKING_MODE),            // 
        .ECC_MODE(ECC_MODE),                      // 
        .FIFO_DEPTH(FIFO_DEPTH),                  // 
        .FIFO_MEMORY_TYPE(FIFO_MEMORY_TYPE),      // 
        .PACKET_FIFO(PACKET_FIFO),                // 
        .PROG_EMPTY_THRESH(PROG_EMPTY_THRESH),    // 
        .PROG_FULL_THRESH(PROG_FULL_THRESH),      // 
        .RD_DATA_COUNT_WIDTH(RD_DATA_COUNT_WIDTH),// 
        .WR_DATA_COUNT_WIDTH(WR_DATA_COUNT_WIDTH),// 
        .RELATED_CLOCKS(RELATED_CLOCKS),          // 
        .TDATA_WIDTH(TDATA_WIDTH),                // 
        .TDEST_WIDTH(TDEST_WIDTH),                // 
        .TID_WIDTH(TID_WIDTH),                    // 
        .TUSER_WIDTH(TUSER_WIDTH),                // 
        .USE_ADV_FEATURES(USE_ADV_FEATURES)       // 
     )
     xpm_fifo_output (
        // Master
        .almost_empty_axis(),             // 1-bit output: Almost Empty : When asserted, this signal
                                          // indicates that only one more read can be performed before the
                                          // FIFO goes to empty.
  
        .almost_full_axis(),              // 1-bit output: Almost Full: When asserted, this signal
                                          // indicates that only one more write can be performed before
                                          // the FIFO is full.
  
        .dbiterr_axis(),                  // 1-bit output: Double Bit Error- Indicates that the ECC
                                          // decoder detected a double-bit error and data in the FIFO core
                                          // is corrupted.
  
        .m_axis_tdata(M_AXIS_tdata),      // TDATA_WIDTH-bit output: TDATA: The primary payload that is
                                          // used to provide the data that is passing across the
                                          // interface. The width of the data payload is an integer number
                                          // of bytes.
  
        .m_axis_tdest(),                  // TDEST_WIDTH-bit output: TDEST: Provides routing information
                                          // for the data stream.
  
        .m_axis_tid(),                    // TID_WIDTH-bit output: TID: The data stream identifier that
                                          // indicates different streams of data.
  
        .m_axis_tkeep(M_AXIS_tkeep),      // TDATA_WIDTH-bit output: TKEEP: The byte qualifier that
                                          // indicates whether the content of the associated byte of TDATA
                                          // is processed as part of the data stream. Associated bytes
                                          // that have the TKEEP byte qualifier deasserted are null bytes
                                          // and can be removed from the data stream. For a 64-bit DATA,
                                          // bit 0 corresponds to the least significant byte on DATA, and
                                          // bit 7 corresponds to the most significant byte. For example:
                                          // KEEP[0] = 1b, DATA[7:0] is not a NULL byte KEEP[7] = 0b,
                                          // DATA[63:56] is a NULL byte .
  
        .m_axis_tlast(M_AXIS_tlast),      // 1-bit output: TLAST: Indicates the boundary of a packet.
        .m_axis_tstrb(),                  // TDATA_WIDTH-bit output: TSTRB: The byte qualifier that
                                          // indicates whether the content of the associated byte of TDATA
                                          // is processed as a data byte or a position byte. For a 64-bit
                                          // DATA, bit 0 corresponds to the least significant byte on
                                          // DATA, and bit 0 corresponds to the least significant byte on
                                          // DATA, and bit 7 corresponds to the most significant byte. For
                                          // example: STROBE[0] = 1b, DATA[7:0] is valid STROBE[7] = 0b,
                                          // DATA[63:56] is not valid .
  
        .m_axis_tuser(),                  // TUSER_WIDTH-bit output: TUSER: The user-defined sideband
                                          // information that can be transmitted alongside the data
                                          // stream.
  
        .m_axis_tvalid(M_AXIS_tvalid),    // 1-bit output: TVALID: Indicates that the master is driving a
                                          // valid transfer. A transfer takes place when both TVALID and
                                          // TREADY are asserted .
  
        .prog_empty_axis(),               // 1-bit output: Programmable Empty- This signal is asserted
                                          // when the number of words in the FIFO is less than or equal to
                                          // the programmable empty threshold value. It is de-asserted
                                          // when the number of words in the FIFO exceeds the programmable
                                          // empty threshold value.
  
        .prog_full_axis(),                // 1-bit output: Programmable Full: This signal is asserted when
                                          // the number of words in the FIFO is greater than or equal to
                                          // the programmable full threshold value. It is de-asserted when
                                          // the number of words in the FIFO is less than the programmable
                                          // full threshold value.
  
        .rd_data_count_axis(),            // RD_DATA_COUNT_WIDTH-bit output: Read Data Count- This bus
                                          // indicates the number of words available for reading in the
                                          // FIFO.
        .m_aclk(aclk),                    // 1-bit input: Master Interface Clock: All signals on master
                                          // interface are sampled on the rising edge of this clock.
                                           
        .m_axis_tready(M_AXIS_tready),    // 1-bit input: TREADY: Indicates that the slave can accept a
                                          // transfer in the current cycle.
  
        //Slave
        .s_axis_tready(S_AXIS_tready_cdc),// 1-bit output: TREADY: Indicates that the slave can accept a
                                          // transfer in the current cycle.
  
        .sbiterr_axis(),                  // 1-bit output: Single Bit Error- Indicates that the ECC
                                          // decoder detected and fixed a single-bit error.
  
        .wr_data_count_axis(),            // WR_DATA_COUNT_WIDTH-bit output: Write Data Count: This bus
                                                 // indicates the number of words written into the FIFO.
  
        .injectdbiterr_axis(),            // 1-bit input: Double Bit Error Injection- Injects a double bit
                                                 // error if the ECC feature is used.
  
        .injectsbiterr_axis(),            // 1-bit input: Single Bit Error Injection- Injects a single bit
                                          // error if the ECC feature is used.
  
  
        .s_aclk(clk_cdc),                 // 1-bit input: Slave Interface Clock: All signals on slave
                                          // interface are sampled on the rising edge of this clock.
  
        .s_aresetn(aresetn),              // 1-bit input: Active low asynchronous reset.
        .s_axis_tdata(S_AXIS_tdata_cdc),  // TDATA_WIDTH-bit input: TDATA: The primary payload that is
                                          // used to provide the data that is passing across the
                                          // interface. The width of the data payload is an integer number
                                          // of bytes.
  
        .s_axis_tdest(),                  // TDEST_WIDTH-bit input: TDEST: Provides routing information
                                          // for the data stream.
  
        .s_axis_tid(),                    // TID_WIDTH-bit input: TID: The data stream identifier that
                                          // indicates different streams of data.
  
        .s_axis_tkeep(S_AXIS_tkeep_cdc),  // TDATA_WIDTH-bit input: TKEEP: The byte qualifier that
                                          // indicates whether the content of the associated byte of TDATA
                                          // is processed as part of the data stream. Associated bytes
                                          // that have the TKEEP byte qualifier deasserted are null bytes
                                          // and can be removed from the data stream. For a 64-bit DATA,
                                          // bit 0 corresponds to the least significant byte on DATA, and
                                          // bit 7 corresponds to the most significant byte. For example:
                                          // KEEP[0] = 1b, DATA[7:0] is not a NULL byte KEEP[7] = 0b,
                                          // DATA[63:56] is a NULL byte .
  
        .s_axis_tlast(S_AXIS_tlast_cdc),  // 1-bit input: TLAST: Indicates the boundary of a packet.
        .s_axis_tstrb(),                  // TDATA_WIDTH-bit input: TSTRB: The byte qualifier that
                                          // indicates whether the content of the associated byte of TDATA
                                          // is processed as a data byte or a position byte. For a 64-bit
                                          // DATA, bit 0 corresponds to the least significant byte on
                                          // DATA, and bit 0 corresponds to the least significant byte on
                                          // DATA, and bit 7 corresponds to the most significant byte. For
                                          // example: STROBE[0] = 1b, DATA[7:0] is valid STROBE[7] = 0b,
                                          // DATA[63:56] is not valid .
  
        .s_axis_tuser(),                  // TUSER_WIDTH-bit input: TUSER: The user-defined sideband
                                          // information that can be transmitted alongside the data
                                          // stream.
  
        .s_axis_tvalid(S_AXIS_tvalid_cdc) // 1-bit input: TVALID: Indicates that the master is driving a
                                          // valid transfer. A transfer takes place when both TVALID and
                                          // TREADY are asserted .
  
     );  

   /////////////
   //  Reset  //
   ///////////// 
   // xpm_cdc_sync_rst: Synchronous Reset Synchronizer
 
   xpm_cdc_sync_rst #(
       .DEST_SYNC_FF(CDC_SYNC_STAGES),// DECIMAL; range: 2-10
       .INIT(0),                      // DECIMAL; 0=initialize synchronization registers to 0, 1=initialize synchronization
                                      // registers to 1
       .INIT_SYNC_FF(0),              // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
       .SIM_ASSERT_CHK(0)             // DECIMAL; 0=disable simulation messages, 1=enable simulation messages
   )
   xpm_cdc_sync_rst_inst (
       .dest_rst(aresetn_cdc), // 1-bit output: src_rst synchronized to the destination clock domain. This output
                               // is registered.
 
       .dest_clk(clk_cdc),     // 1-bit input: Destination clock.
       .src_rst(aresetn)       // 1-bit input: Source reset signal.
   );
 

endmodule
