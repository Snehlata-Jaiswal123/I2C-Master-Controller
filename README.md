# I2C Master Controller using Verilog HDL

## 1. Project Overview

This project implements an I2C Master Controller using Verilog HDL. It enables communication between an I2C master and slave device.

The controller uses an APB interface for configuration and data transfer. The design is verified using Icarus Verilog and GTKWave.

## 2. Features

- APB-based register interface
- I2C START and STOP generation
- Serial data transmission and reception
- 8-bit data transfer
- ACK and NACK detection
- Master ACK/NACK generation during read operations
- Synchronous TX FIFO
- Clock divider
- Active-low asynchronous reset
- Open-drain SDA and SCL control

## 3. Architecture

The design consists of these modules:

1. APB Registers
2. Clock Divider
3. I2C Bit Controller
4. I2C Byte Controller
5. Synchronous FIFO
6. I2C APB Top Module

## 4. Repository Structure

```text
I2C_Master_Controller/
├── rtl/
├── testbench/
├── documentation/
├── simulation/
├── synthesis/
├── physical_design/
├── .gitignore
└── README.md
```

## 5. APB Register Map

| Address | Register | Description |
|---------|----------|-------------|
| 0x00 | CTRL | Control register |
| 0x04 | STATUS | Status register |
| 0x08 | TXDATA | Transmit data register |
| 0x0C | RXDATA | Receive data register |

## 6. Verification Results

| Test | Description | Result |
|------|-------------|--------|
| WRITE | Master transmits 0xA5 and receives ACK | PASS |
| READ | Master receives 0x3C from slave | PASS |
| NACK | Master detects slave NACK | PASS |
| RESET | Reset during active transaction | PASS |

## 7. Tools Used

- Verilog HDL
- Icarus Verilog
- GTKWave
- Visual Studio Code
- Ubuntu / WSL
- Git and GitHub

## 8. Running the Simulations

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

## 9. Project Status

The I2C Master Controller RTL implementation and the main WRITE, READ, NACK and RESET integration tests have been completed successfully.
