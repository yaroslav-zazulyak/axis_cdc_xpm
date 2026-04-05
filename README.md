# Loopback testing CDC chaine for AXI Stream interface 

## 📌 Overview

This project implements an FPGA-based design using **Xilinx Parameterized Macros (XPM)** and is intended for synthesis and simulation in Vivado.

The design includes:

* AXI Stream interfaces
* Clock domain crossing (CDC)
* Testbenches for verification

---

## 🧰 Requirements

* Xilinx Vivado (recommended: 2019.1 or newer)
* Simulator (Vivado Simulator / ModelSim / Questa)

---

## 📁 Project Structure
```
.
├── rtl/        # RTL source files (Verilog)
├── tb/         # Testbenches (Verilog)
├── images/     # Waveforms and other snapshoot
├── LICENSE
└── README.md
```

---

## 🚀 Getting Started

### 1. Clone repository

```
git clone https://github.com/yaroslav-zazulyak/axis_cdc_xpm.git
cd axis_cdc_xpm/
```

### 2. Open in Vivado

* Launch Vivado
* Add source file from `rtl/` folder

Source files also could be integrated to Vivado Block Design.

![1. Add Module to Block Design](images/add_module.png)

Select the appropriate file

![2. Select file name](images/add_m_bd.png)

### 3. Run Simulation

* Open testbench from `tb/` folder
* Run behavioral simulation

In general testbench working as Loopback chaine. Next imege represent this schematic.
![3. BD schematic for testing](images/axis_cdc_bd.png)

Here you can check simulation result waveforms.
![4. Simulation axis_cdc.v](images/axis_cdc_waves.png)

![5. Simulation axis_fifo_cdc.v](images/axis_fifo_cdc_waves.png)

### 4. Synthesis & Implementation

* Run synthesis
* Run implementation
* Generate bitstream

---

## 🔧 Notes on XPM Usage

This project uses Xilinx Parameterized Macros (XPM), such as:

* `xpm_cdc_array_single`
* `xpm_cdc_single`
* `xpm_cdc_sync_rst`
* `xpm_fifo_axis`

⚠️ Important:

* XPM libraries are provided as part of Vivado
* They are **not redistributed** with this repository
* Some features (e.g., AXI Stream packet FIFO) depend on Vivado version

---

## ⚠️ Known Issues

* AXI Stream Packet FIFO is **not supported in older Vivado versions (e.g., 2018.2)**
* Use newer Vivado versions if you need full AXI Stream support

---

## 📜 License

This project is licensed under the Apache License 2.0.

See the `LICENSE` file for details.

---

## ⚖️ Third-Party Components

This project includes FPGA design sources and may incorporate or depend on
third-party components, including Xilinx Parameterized Macros (XPM) and/or
other intellectual property (IP) provided by Xilinx, Inc.

Such components are subject to their own licenses and terms provided by
Xilinx (e.g., via Vivado Design Suite). The Apache License 2.0 applies only
to the original source code of this project and does not grant any rights
to Xilinx proprietary IP cores, libraries, or bitstreams.

Users are responsible for complying with all applicable third-party
licenses when synthesizing, implementing, or distributing FPGA bitstreams.

---

## 🤝 Contributing

Contributions are welcome!

Please:

1. Fork the repository
2. Create a feature branch
3. Submit a pull request

---

## 📬 Contact

Author: Yaroslav Zazulyak
Email: [zazulyak.yaroslav@gmail.com](mailto:zazulyak.yaroslav@gmail.com)

---

## ⭐ Acknowledgments

* Xilinx Vivado tools and XPM libraries
* FPGA community resources
