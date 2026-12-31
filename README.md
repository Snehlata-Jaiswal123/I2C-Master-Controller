# I2C Master Controller using Verilog HDL

## 1. Project Overview

This project implements an I2C Master Controller using Verilog HDL. It enables communication between an I2C master and slave devices.

The controller uses an AMBA APB (Advanced Peripheral Bus) interface for configuration and data transfer. It supports serial data transmission and reception, ACK/NACK handling, clock stretching and repeated START conditions.

The RTL design is verified using Icarus Verilog and GTKWave. The design is also taken through synthesis and an open-source physical-design flow using LibreLane and the SkyWater SKY130 PDK.

## 2. Design Specifications

| Parameter | Specification |
|---|---|
| Protocol | I2C |
| Controller Role | Master |
| Processor Interface | APB |
| Data Width | 8 bits |
| System Clock | 50 MHz |
| Target I2C Clock | 100 kHz |
| I2C Mode | Standard Mode |
| Reset | Active-low asynchronous |
| HDL | Verilog |

## 3. Features

- APB-based register interface
- I2C START and STOP generation
- Serial data transmission and reception
- 8-bit data transfer
- ACK and NACK detection
- Master ACK/NACK generation during read operations
- Synchronous TX FIFO
- Clock divider
- Clock stretching support
- Repeated START support
- Active-low asynchronous reset
- Open-drain SDA and SCL control

## 4. Architecture

The design consists of the following RTL modules:

1. **APB Registers:** Handles processor-side configuration and data access.
2. **Clock Divider:** Generates the I2C clock from the system clock.
3. **I2C Bit Controller:** Handles individual I2C bits and bus-level signalling.
4. **I2C Byte Controller:** Controls byte-level transfers and the I2C state machine.
5. **Synchronous FIFO:** Provides buffering for transmit data.
6. **I2C APB Top Module:** Integrates the controller modules.

## 5. Repository Structure

```text
I2C_Master_Controller/
├── rtl/
├── testbench/
├── documentation/
├── simulation/
├── synthesis/
├── physical_design/
│   └── librelane/
│       └── config.json
├── .gitignore
└── README.md
```

## 6. APB Register Map

| Address | Register | Description |
|---------|----------|-------------|
| 0x00 | CTRL | Control register |
| 0x04 | STATUS | Status register |
| 0x08 | TXDATA | Transmit data register |
| 0x0C | RXDATA | Receive data register |

## 7. Verification Results

The RTL design has been tested using individual module testbenches and integration testbenches.

| Test | Description | Result |
|---|---|---|
| APB Register | Register read/write operations | PASS |
| FIFO | Synchronous FIFO operation | PASS |
| Clock Divider | Generation of 100 kHz I2C clock | PASS |
| Bit Controller | Bit-level I2C operations | PASS |
| Byte Controller | Byte-level transfer operations | PASS |
| WRITE | Master transmits data and receives ACK | PASS |
| READ | Master receives data from slave | PASS |
| NACK | Master detects slave NACK | PASS |
| RESET | Reset during active transaction | PASS |
| Clock Stretching | Slave holds SCL low | PASS |
| Repeated START | Repeated START condition | PASS |

## 8. Tools and Technologies

### RTL Design and Verification
- Verilog HDL
- Icarus Verilog
- GTKWave
- Verilator

### Synthesis and Physical Design
- Yosys
- LibreLane
- OpenROAD
- Magic
- KLayout
- SkyWater SKY130 PDK

### Development Environment
- Visual Studio Code
- Ubuntu / WSL2
- Git and GitHub

## 9. Running the Simulations

Run the following commands from the project root directory.

### WRITE Test

```bash
iverilog -g2012 -Wall -o slave_integration.vvp rtl/*.v testbench/i2c_slave_model.v testbench/i2c_slave_integration_tb.v
vvp slave_integration.vvp
```

### READ Test

```bash
iverilog -g2012 -Wall -o slave_read.vvp rtl/*.v testbench/i2c_slave_model.v testbench/i2c_slave_read_integration_tb.v
vvp slave_read.vvp
```

### NACK Test

```bash
iverilog -g2012 -Wall -o nack_test.vvp rtl/*.v testbench/i2c_slave_model.v testbench/i2c_nack_integration_tb.v
vvp nack_test.vvp
```

### RESET Test

```bash
iverilog -g2012 -Wall -o reset_test.vvp rtl/*.v testbench/i2c_reset_tb.v
vvp reset_test.vvp
```

## 10. Physical Design

The RTL design was taken through an open-source physical-design flow using LibreLane with the SkyWater SKY130 PDK.

The flow included:

- RTL synthesis
- Floorplanning
- Global placement
- Clock tree synthesis (CTS)
- Global routing
- Detailed routing
- Design Rule Checking (DRC)
- Layout Versus Schematic (LVS)
- GDSII generation

The final physical-design output is available at:

```text
runs/i2c_signoff_01/final/gds/i2c_apb_top.gds
```

An original GDSII backup is preserved in the documentation directory.

**Physical-design observations:** The reported flow completed with zero routing DRC errors, zero Magic DRC errors, zero KLayout DRC errors and zero LVS differences. However, maximum-slew and maximum-fanout violations remain in the reported timing checks and require further optimisation.

## 11. Project Status

The I2C Master Controller RTL implementation, functional verification and initial physical-design implementation have been completed.

The project successfully generates a GDSII layout using the SKY130 standard-cell library. Further timing optimisation remains a possible improvement.
