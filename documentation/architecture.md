# I2C Master Controller Architecture

## 1. Introduction

The I2C Master Controller is a digital hardware design that enables communication between a processor and external I2C-compatible slave devices.

Our project uses an APB interface for processor-based configuration and control.

The architecture consists of different functional blocks, each responsible for a specific operation.

## 2. Overall Architecture

The major blocks of our design are:

1. APB Interface
2. Register Block
3. Transmit FIFO (TX FIFO)
4. Receive FIFO (RX FIFO)
5. Byte Controller
6. Bit Controller
7. Clock Divider
8. Finite State Machine (FSM)
9. SDA/SCL Interface

## 3. Description of Functional Blocks

### 3.1 APB Interface

The APB Interface connects the processor to the I2C Master Controller.

Functions:
- Receives processor commands.
- Decodes register addresses.
- Handles APB read and write operations.
- Transfers configuration and status information.

### 3.2 Register Block

The Register Block stores configuration, control and status information.

Proposed registers:

- CTRL: Controller enable and transaction control.
- STATUS: Busy, done and error indicators.
- ADDR: Slave address.
- CLKDIV: Clock divider configuration.
- TXDATA: Transmit data register.
- RXDATA: Receive data register.

### 3.3 Transmit FIFO (TX FIFO)

The TX FIFO temporarily stores data waiting to be transmitted to an external slave.

It follows the First In First Out principle.

The first data byte inserted is the first byte removed for transmission.

### 3.4 Receive FIFO (RX FIFO)

The RX FIFO temporarily stores data received from external I2C slave devices.

The processor can retrieve the received data through the APB interface.

### 3.5 Byte Controller

The Byte Controller manages complete 8-bit data transfers.

Functions:
- Loads bytes for transmission.
- Organizes received bits into bytes.
- Controls byte-level transfer sequencing.
- Coordinates acknowledgment handling.

### 3.6 Bit Controller

The Bit Controller manages individual I2C bits and bus signaling.

Functions:
- Controls SDA and SCL timing.
- Generates START and STOP conditions.
- Transmits and receives individual bits.
- Samples ACK and NACK responses.

### 3.7 Clock Divider

The Clock Divider generates timing enables required for I2C communication.

Our initial target is Standard Mode operation at 100 kHz.

The divider uses the system clock to generate suitable timing for the Bit Controller.

### 3.8 Finite State Machine (FSM)

The FSM controls and coordinates the complete communication process.

It manages:
- Idle condition.
- START generation.
- Slave address transmission.
- ACK/NACK checking.
- Data transmission.
- Data reception.
- STOP generation.

### 3.9 SDA/SCL Interface

The SDA/SCL Interface connects the internal controller logic to the external I2C bus.

It handles:
- SDA output control.
- SCL output control.
- External data sampling.
- Open-drain signaling.
- Pull-up resistor compatibility.

## 4. Overall Functional Data Flow

### Write Operation

Processor
    |
    v
APB Interface
    |
    v
Register Block
    |
    v
TX FIFO
    |
    v
Byte Controller
    |
    v
Bit Controller
    |
    v
SDA/SCL Interface
    |
    v
External I2C Slave

### Read Operation

External I2C Slave
    |
    v
SDA/SCL Interface
    |
    v
Bit Controller
    |
    v
Byte Controller
    |
    v
RX FIFO
    |
    v
Register Block / APB Interface
    |
    v
Processor

## 5. Control Flow

The FSM coordinates the operation of the Byte Controller, Bit Controller and other functional blocks.

The Clock Divider provides the required timing enables.

The Register Block supplies configuration information and receives status information.

## 6. Project Design Specifications

Initial design targets:

- Protocol: I2C.
- Controller role: Master.
- Addressing: 7-bit.
- Communication speed: Standard Mode (100 kHz).
- Processor interface: APB.
- Data width: 8 bits.
- Operations: Read and Write.
- Hardware description language: Verilog RTL.

## 7. Conclusion

The proposed architecture divides the I2C Master Controller into smaller functional blocks.

This modular approach simplifies RTL implementation, functional verification, debugging and future integration.

The completed design will provide a processor-controlled I2C communication interface for external peripheral devices.