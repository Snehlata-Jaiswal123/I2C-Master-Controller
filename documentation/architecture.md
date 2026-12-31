# I2C Master Controller Architecture

## 1. Introduction

The I2C Master Controller is a digital hardware design that enables communication between a processor and external I2C-compatible slave devices.

Our project uses an APB interface for processor-based configuration and control.

The architecture consists of different functional blocks, each responsible for a specific operation.

## 2. Overall Architecture

The major blocks of our I2C Master Controller are:

1. APB Interface
2. APB Register Block
3. Transmit FIFO (TX FIFO)
4. Main Control Finite State Machine (FSM)
5. I2C Byte Controller
6. I2C Bit Controller
7. Clock Divider
8. SDA/SCL Open-Drain Interface

Each block performs a specific function and works together to execute I2C communication.

The design uses a TX FIFO to temporarily store outgoing data. Received data is transferred from the Byte Controller to the APB Register Block. A separate RX FIFO is not implemented.

## 3. Architecture Block Diagram

The following diagram illustrates the internal architecture and interconnection of the I2C Master Controller.

The APB interface receives configuration and data from the processor. The Main Control FSM coordinates the transaction. The TX FIFO stores outgoing data, while the Byte Controller manages 8-bit data transfers.

The Bit Controller performs individual I2C bus operations, and the Clock Divider generates the timing reference required for communication.

```mermaid
flowchart TB
    CPU["Processor / APB Master"]

    subgraph TOP["I2C Master Controller"]
        APB["APB Register Block"]
        FSM["Main Control FSM"]
        FIFO["TX FIFO"]
        CLK["Clock Divider"]
        BYTE["I2C Byte Controller"]
        BIT["I2C Bit Controller"]

        APB -->|"Control"| FSM
        APB -->|"TX Data"| FIFO
        FIFO -->|"8-bit Data"| BYTE
        FSM -->|"Sequencing"| BYTE
        FSM -->|"START / STOP"| BIT
        BYTE <-->|"Bit Commands / Data"| BIT
        CLK -->|"Tick"| BIT
        BYTE -->|"RX Data / Status"| APB
    end

    SLAVE["External I2C Slave"]

    CPU <-->|"APB Interface"| APB
    BIT <-->|"SDA / SCL"| SLAVE
```

## 4. Description of Functional Blocks


### 4.1 APB Interface

The APB Interface connects the processor to the I2C Master Controller.

Functions:
- Receives processor commands.
- Decodes register addresses.
- Handles APB read and write operations.
- Transfers configuration and status information.

### 4.2 APB Register Block

The APB Register Block stores configuration, control, transmit data, receive data and status information.

The implemented registers are:

- **CTRL:** Controls the I2C transaction, including read/write selection and NACK configuration.
- **STATUS:** Provides controller busy, transaction completion and ACK error information.
- **TXDATA:** Stores data provided by the processor for transmission.
- **RXDATA:** Stores received data from the I2C slave.

The register block communicates with the Main Control FSM and Byte Controller to coordinate data transfers and monitor transaction status.

Note: The slave address and clock frequency are not configured through separate programmable registers in the current implementation.

### 4.3 Transmit FIFO (TX FIFO)

The TX FIFO temporarily stores data waiting to be transmitted to an external slave.

It follows the First In First Out principle.

The first data byte inserted is the first byte removed for transmission.


### 4.4 Byte Controller

The Byte Controller manages complete 8-bit data transfers.

Functions:
- Loads bytes for transmission.
- Organizes received bits into bytes.
- Controls byte-level transfer sequencing.
- Coordinates acknowledgment handling.

### 4.5 Bit Controller

The Bit Controller manages individual I2C bits and bus signaling.

Functions:
- Controls SDA and SCL timing.
- Generates START and STOP conditions.
- Transmits and receives individual bits.
- Samples ACK and NACK responses.

### 4.6 Clock Divider

The Clock Divider generates timing enables required for I2C communication.

Our initial target is Standard Mode operation at 100 kHz.

The divider uses the system clock to generate suitable timing for the Bit Controller.

### 4.7 Finite State Machine (FSM)

The FSM controls and coordinates the complete communication process.

It manages:
- Idle condition.
- START generation.
- Slave address transmission.
- ACK/NACK checking.
- Data transmission.
- Data reception.
- STOP generation.

### 4.8 SDA/SCL Interface

The SDA/SCL Interface connects the internal controller logic to the external I2C bus.

It handles:
- SDA output control.
- SCL output control.
- External data sampling.
- Open-drain signaling.
- Pull-up resistor compatibility.

## 5. Overall Functional Data Flow

### 5.1 Write Operation

During a write operation, the processor provides transmission data through the APB interface.

The data is stored in the TX FIFO and subsequently transferred to the Byte Controller.

The Byte Controller divides the data into individual bits and communicates with the Bit Controller, which generates the required I2C bus signals.

**Data flow:**

Processor → APB Interface → Register Block → TX FIFO → Byte Controller → Bit Controller → SDA/SCL Interface → External I2C Slave

### 5.2 Read Operation

During a read operation, the external I2C slave transmits data to the master through the SDA line.

The Bit Controller samples individual bits and passes them to the Byte Controller, which assembles the received byte.

The received data is then transferred to the APB Register Block, where the processor can read it through the APB interface.

**Data flow:**

External I2C Slave → SDA/SCL Interface → Bit Controller → Byte Controller → APB Register Block → APB Interface → Processor
## 6. Control Flow

The FSM coordinates the operation of the Byte Controller, Bit Controller and other functional blocks.

The Clock Divider provides the required timing enables.

The Register Block supplies configuration information and receives status information.

## 7. Project Design Specifications

The major design specifications of the I2C Master Controller are:

| Parameter | Specification |
|---|---|
| Protocol | I2C |
| Controller Role | Master |
| Addressing Mode | 7-bit |
| Communication Mode | Standard Mode |
| Target I2C Frequency | 100 kHz |
| Processor Interface | APB |
| Data Width | 8 bits |
| Supported Operations | Read and Write |
| Hardware Description Language | Verilog RTL |
| System Clock Frequency | 50 MHz |
| Clock Divider Configuration | Fixed parameters in RTL |

The controller is designed to support standard-mode I2C communication with an APB-based processor interface. The clock divider uses fixed RTL parameters to generate the timing reference for 100 kHz I2C operation.

## 8. Conclusion

The proposed architecture divides the I2C Master Controller into smaller functional blocks.

This modular approach simplifies RTL implementation, functional verification, debugging and future integration.

The completed design will provide a processor-controlled I2C communication interface for external peripheral devices.
