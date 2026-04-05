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
// Such components are subject to their own licenses and terms provided by
// Xilinx (e.g., via Vivado Design Suite). The Apache License 2.0 applies only
// to the original source code of this project and does not grant any rights
// to Xilinx proprietary IP cores, libraries, or bitstreams.
//
// Users are responsible for complying with all applicable third-party
// licenses when synthesizing, implementing, or distributing FPGA bitstreams.
// 
//////////////////////////////////////////////////////////////////////////////////

module axis_fifo_cdc_tb;

  parameter DATA_WIDTH = 32;
  parameter FIFO_DEPTH = 16;
    
    // Wires
    reg aclk;    // write clock
    reg clk_cdc; // read clock

    reg aresetn;
    wire aresetn_cdc;

    // AXI Stream Slave signals (input to Synchronizer)
    reg [31:0] s_axis_tdata;
    reg [3 :0] s_axis_tkeep;
    reg        s_axis_tvalid;
    wire       s_axis_tready;
    reg        s_axis_tlast;

    // AXI Stream Master signals (output from Synchronizer)
    wire [31:0] m_axis_tdata;
    wire [3 :0] m_axis_tkeep;
    wire        m_axis_tvalid;
    reg         m_axis_tready;
    wire        m_axis_tlast;

    // AXI Stream CDC signals LoopBack
    wire [31:0] axis_tdata_cdc;
    wire [3 :0] axis_tkeep_cdc;
    wire        axis_tvalid_cdc;
    wire        axis_tready_cdc;
    wire        axis_tlast_cdc;


  // Domain Clocks
  always #5  aclk    = ~aclk;   // 100 MHz
  always #7  clk_cdc = ~clk_cdc;// ~71 MHz 

  // DUT
  axis_fifo_cdc #(
    .TDATA_WIDTH(DATA_WIDTH),
    .FIFO_DEPTH(FIFO_DEPTH),
    .CLOCKING_MODE("independent_clock"),
    .ECC_MODE("no_ecc"),
    .FIFO_MEMORY_TYPE("auto")
  ) dut (
     .aclk(aclk),
     .clk_cdc(clk_cdc),
     .aresetn(aresetn),
     .aresetn_cdc(aresetn_cdc),
  
     // Slave Input
     .S_AXIS_tdata(s_axis_tdata),
     .S_AXIS_tkeep(s_axis_tkeep),
     .S_AXIS_tvalid(s_axis_tvalid),
     .S_AXIS_tready(s_axis_tready),
     .S_AXIS_tlast(s_axis_tlast),
  
     // CDC Master
     .M_AXIS_tdata_cdc(axis_tdata_cdc),
     .M_AXIS_tkeep_cdc(axis_tkeep_cdc),
     .M_AXIS_tvalid_cdc(axis_tvalid_cdc),
     .M_AXIS_tready_cdc(axis_tready_cdc),
     .M_AXIS_tlast_cdc(axis_tlast_cdc),
     // CDC Slave
     .S_AXIS_tdata_cdc(axis_tdata_cdc),
     .S_AXIS_tkeep_cdc(axis_tkeep_cdc),
     .S_AXIS_tvalid_cdc(axis_tvalid_cdc),
     .S_AXIS_tready_cdc(axis_tready_cdc),
     .S_AXIS_tlast_cdc(axis_tlast_cdc),
          
     // Master Output
     .M_AXIS_tdata(m_axis_tdata),
     .M_AXIS_tkeep(m_axis_tkeep),
     .M_AXIS_tvalid(m_axis_tvalid),
     .M_AXIS_tready(m_axis_tready),
     .M_AXIS_tlast(m_axis_tlast)
  );

  // 
  initial begin
    aclk    = 0;
    clk_cdc = 1;
    aresetn = 0;

    // Reset
    #30;
    aresetn = 1;
  end

  // WRITE to AXI Slave
  initial begin
    s_axis_tvalid = 0;
    s_axis_tdata  = 0;
    m_axis_tready = 0;
    s_axis_tlast  = 0;
    s_axis_tkeep  = 0;
    @(posedge aclk);
    @(posedge aclk);
    @(posedge aclk);
    wait(s_axis_tready)
    repeat (FIFO_DEPTH) begin
      @(posedge aclk);
      if (s_axis_tready) begin
        s_axis_tvalid = 1;
        s_axis_tkeep  = 4'hf;
        s_axis_tdata  = $random;  
      end
      //@(posedge s_clk);
    end
    
    s_axis_tlast  = 1;
    @(posedge aclk);
    s_axis_tvalid = 0;
    s_axis_tkeep  = 0;
    s_axis_tdata  = 0;
    s_axis_tlast  = 0;
  end

  // READ from AXI Master
  initial begin
    @(posedge aresetn);
    @(posedge aclk);
    @(posedge aclk);
    @(posedge aclk);
    m_axis_tready = 1;

    forever begin
      @(posedge aclk);
      if (m_axis_tvalid && m_axis_tready) begin
        $display("[%0t] Read data: %h", $time, m_axis_tdata);
      end
      wait(m_axis_tlast)
      @(posedge aclk);
      m_axis_tready = 0;
    end
    
  end

  // 
  initial begin
        
    wait(m_axis_tlast)
    @(posedge aclk);
    @(posedge aclk);
    @(posedge aclk);
    @(posedge aclk);
    //#1000;
    $finish;
  end

endmodule
