# FSM Design – I2C Master Controller

## 1. Introduction

A Finite State Machine (FSM) is a digital control circuit that operates through a fixed number of states.

In our APB-based I2C Master Controller, the FSM controls the sequence of operations required to communicate with an external I2C slave device.

It decides what operation should happen at each stage of communication.

## 2. Why Do We Need an FSM?

An I2C transaction consists of several operations:

1. Wait for a command from the processor.
2. Generate the START condition.
3. Send the slave address.
4. Check the ACK/NACK response.
5. Transmit or receive data.
6. Generate the STOP condition.
7. Return to the idle state.

The FSM coordinates these operations in the correct order.

## 3. Proposed FSM States

Our initial design will use the following states:

| State | Description |
|---|---|
| IDLE | Waits for a new command |
| START | Generates the I2C START condition |
| ADDRESS | Transmits the 7-bit slave address and R/W bit |
| ADDR_ACK | Checks the slave's ACK/NACK response |
| WRITE | Transmits 8-bit data |
| WRITE_ACK | Checks the slave's response after transmitting data |
| READ | Receives 8-bit data from the slave |
| MASTER_ACK | Sends ACK or NACK after receiving data |
| STOP | Generates the I2C STOP condition |

These are proposed states. The final implementation may be adjusted during RTL design.

## 4. State Transition Description

The FSM follows this general sequence:

1. IDLE → START: A valid command is received.
2. START → ADDRESS: The START condition is generated.
3. ADDRESS → ADDR_ACK: The slave address is transmitted.
4. ADDR_ACK → WRITE/READ: The slave responds with ACK and the selected operation determines the next state.
5. WRITE → WRITE_ACK: Eight data bits are transmitted.
6. WRITE_ACK → WRITE/STOP: Continue writing if more data is required; otherwise stop.
7. READ → MASTER_ACK: Eight data bits are received.
8. MASTER_ACK → READ/STOP: Continue reading if more data is required; otherwise send NACK and stop.
9. STOP → IDLE: The transaction is completed.

If the slave does not acknowledge, the controller should handle the NACK condition and terminate or report an error according to the final design.

## 5. Reset Operation

The controller will use an active-low reset signal named PRESETn.

When PRESETn = 0:
- The FSM returns to IDLE.
- Control signals are initialized.
- The controller waits for a new transaction.

## 6. Clocking

The FSM operates using the system clock PCLK.

The clock divider generates timing enables for I2C communication. These enables help the controller generate the required I2C bus timing.

## 7. Conclusion

The FSM acts as the control unit of the I2C Master Controller.

It coordinates address transmission, data transfer, acknowledgment checking, and START/STOP generation.

The FSM will be implemented using Verilog RTL and verified through simulation.