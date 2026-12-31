# I2C Master Controller Architecture

## 1. Introduction

This document describes the architecture of the I2C Master Controller implemented using Verilog RTL.

The design uses an APB interface for processor communication and an I2C interface for communication with external peripheral devices.

The controller is divided into modular functional blocks to simplify implementation, simulation, verification and physical design.

## 2. Overall Architecture

The I2C Master Controller consists of the following major functional blocks:

1. APB Register Block
2. Main Transaction FSM
3. Transmit FIFO (TX FIFO)
4. I2C Byte Controller
5. I2C Bit Controller
6. Clock Divider
7. SDA/SCL Interface

The Main Transaction FSM coordinates the overall transaction. The Byte Controller manages byte-level operations, while the Bit Controller handles individual I2C bus operations.

The Clock Divider generates the timing reference required for communication.

## 3. Architecture Block Diagram

```mermaid
flowchart TB
    CPU["Processor / APB Master"]

    subgraph TOP["I2C Master Controller"]
        APB["APB Register Block"]
        FSM["Main Transaction FSM"]
        FIFO["TX FIFO - 8 bit, Depth 4"]
        CLK["Clock Divider"]
        BYTE["I2C Byte Controller FSM"]
        BIT["I2C Bit Controller FSM"]

        APB -->|"Control signals"| FSM
        APB -->|"TX data"| FIFO
        FIFO -->|"8-bit data"| BYTE
        FSM -->|"Sequencing"| BYTE
        FSM -->|"START / STOP"| BIT
        BYTE <-->|"Bit commands / data"| BIT
        CLK -->|"Timing tick"| BIT
        BYTE -->|"RX data / status"| APB
    end

    SLAVE["External I2C Slave"]

    CPU <-->|"APB interface"| APB
    BIT <-->|"SDA / SCL"| SLAVE
```

## 4. Description of Functional Blocks

### 4.1 APB Interface

The APB interface connects the processor to the I2C Master Controller.

Functions:
- Receives processor commands.
- Decodes register addresses.
- Handles APB read and write operations.
- Transfers configuration, data and status information.

### 4.2 APB Register Block

The APB Register Block stores transaction control information, transmit data, receive data and status information.

The implemented register functions include:

- **CTRL:** Controls transaction initiation, read/write selection and NACK configuration.
- **STATUS:** Provides controller busy, transaction completion and ACK error information.
- **TXDATA:** Accepts data provided by the processor for transmission.
- **RXDATA:** Stores received data from the I2C slave.

The register block communicates with the Main Transaction FSM and the Byte Controller through the top-level module.

Note: The slave address and clock frequency are not configured through separate programmable registers in the current implementation.

### 4.3 Transmit FIFO (TX FIFO)

The TX FIFO temporarily stores data waiting to be transmitted to an external I2C slave.

It follows the First In First Out principle, meaning the first data byte inserted is the first byte removed.

Implemented configuration:
- Data width: 8 bits.
- FIFO depth: 4 entries.

The FIFO receives transmit data from the APB Register Block and supplies it to the Byte Controller.

### 4.4 I2C Byte Controller

The Byte Controller manages byte-level data operations.

Functions:
- Handles transmission of byte data.
- Assembles received bits into bytes.
- Controls byte-level transfer sequencing.
- Coordinates acknowledgment handling.
- Exchanges bit-level commands and data with the Bit Controller.

### 4.5 I2C Bit Controller

The Bit Controller manages individual I2C bits and bus signaling.

Functions:
- Controls SDA and SCL timing.
- Generates START and STOP conditions.
- Transmits individual bits.
- Receives and samples individual bits.
- Handles ACK and NACK signaling.

It communicates with the external I2C bus through SDA and SCL signals.

### 4.6 Clock Divider

The Clock Divider generates the timing reference required for I2C communication.

Implemented parameters:
- System clock frequency: 50 MHz.
- Target I2C clock frequency: 100 kHz.

The divider generates the SCL clock, and the top-level module derives a timing tick for the Bit Controller.

### 4.7 Finite State Machines (FSMs)

The design contains three separate finite state machines operating at different levels.

**1. Main Transaction FSM**
- Implemented inside `i2c_apb_top.v`.
- Controls the overall transaction sequence.
- Coordinates START, FIFO access, byte transfer, STOP and transaction completion.

**2. Byte Controller FSM**
- Implemented inside `i2c_byte_controller.v`.
- Manages byte-level transmission and reception.
- Coordinates bit commands and acknowledgment handling.

**3. Bit Controller FSM**
- Implemented inside `i2c_bit_controller.v`.
- Controls individual bit-level operations.
- Generates START and STOP conditions and handles SDA/SCL signaling.

### 4.8 SDA/SCL Interface

The SDA/SCL interface connects the internal controller logic to the external I2C bus.

The top-level interface provides:
- `sda_in`: External SDA input.
- `scl_in`: External SCL input.
- `sda_drive_low`: SDA drive-low control.
- `scl_drive_low`: SCL drive-low control.

The output signals implement open-drain drive-low control. External pull-up resistors are required for normal I2C bus operation.

## 5. Overall Functional Data Flow

### 5.1 Write Operation

During a write operation, the processor provides transmission data through the APB interface.

The APB Register Block supplies transmit data and a write enable signal to the TX FIFO.

The Main Transaction FSM controls FIFO reading and starts the Byte Controller.

The Byte Controller manages byte-level transmission and sends bit-level commands and data to the Bit Controller.

The Bit Controller controls the SDA and SCL signals to communicate with the external I2C slave.

**Data flow:**

Processor → APB Interface → APB Register Block → TX FIFO → Byte Controller → Bit Controller → I2C Bus → External Slave

### 5.2 Read Operation

During a read operation, incoming data is sampled from the SDA line by the Bit Controller.

The received bits are passed to the Byte Controller, which assembles them into a byte.

The Byte Controller provides the received data to the APB Register Block, where the processor can access it through an APB read operation.

**Data flow:**

External Slave → I2C Bus → Bit Controller → Byte Controller → APB Register Block → APB Interface → Processor

## 6. Control Flow

The Main Transaction FSM coordinates the overall I2C transaction.

The Byte Controller FSM manages byte-level operations, while the Bit Controller FSM manages individual bit-level bus operations.

The Clock Divider provides the timing reference used by the Bit Controller.

The APB Register Block supplies transaction control information and receives received data and transaction status.

Together, these functional blocks coordinate the controller's read and write operations.

## 7. Project Design Specifications

| Parameter | Specification |
|---|---|
| Protocol | I2C |
| Controller Role | Master |
| Addressing Mode | 7-bit address phase verification pending |
| Communication Mode | Standard Mode target |
| Target I2C Frequency | 100 kHz |
| Processor Interface | APB |
| Data Width | 8 bits |
| TX FIFO Width | 8 bits |
| TX FIFO Depth | 4 entries |
| Supported Operations | Read and Write |
| Hardware Description Language | Verilog RTL |
| System Clock Frequency | 50 MHz |
| Clock Divider Configuration | Fixed parameters in RTL |
| Target Technology | SkyWater SKY130 |

## 8. Verification and Physical Design

The RTL design has undergone functional simulation and verification of its individual modules and integrated operation.

Verification activities include:
- APB register testing.
- TX FIFO testing.
- Clock divider testing.
- Byte Controller testing.
- Bit Controller testing.
- Top-level integration testing.
- ACK/NACK and reset-condition testing.
- I2C slave interaction testing.
- Clock stretching testing.
- Repeated START testing.

The design has also been processed through the LibreLane physical design flow targeting the SkyWater SKY130 technology.

The physical design flow generated layout and implementation outputs, including a GDSII file.

Physical verification reports should be reviewed alongside timing and electrical checks. The initial signoff run reported zero routing DRC and LVS errors, but some maximum-slew and fanout violations remained.

## 9. Conclusion

The I2C Master Controller has been implemented using modular Verilog RTL.

The architecture consists of an APB Register Block, TX FIFO, Main Transaction FSM, Byte Controller, Bit Controller and Clock Divider.

The modular design supports functional verification, debugging and physical design implementation.

The RTL has been simulated and processed through the LibreLane physical design flow targeting the SkyWater SKY130 technology.
