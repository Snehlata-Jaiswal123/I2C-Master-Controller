# APB Protocol Documentation

## 1. Introduction

APB stands for Advanced Peripheral Bus.

It is a low-complexity synchronous communication protocol belonging to the AMBA (Advanced Microcontroller Bus Architecture) family.

APB is commonly used to connect processors with low-speed peripheral devices.

In our project, APB provides communication between the processor and the I2C Master Controller.

## 2. Purpose of APB in Our Project

The APB interface allows the processor to:

- Configure the I2C controller.
- Set the slave device address.
- Configure the I2C clock frequency.
- Provide data for transmission.
- Initiate read and write operations.
- Read received data.
- Monitor controller status.

## 3. Important APB Signals

| Signal | Description |
|---|---|
| PCLK | APB clock signal |
| PRESETn | Active-low reset signal |
| PADDR | Address of the register being accessed |
| PSEL | Selects the peripheral |
| PENABLE | Indicates the access phase |
| PWRITE | Determines read or write operation |
| PWDATA | Data transferred from processor to peripheral |
| PRDATA | Data transferred from peripheral to processor |
| PREADY | Indicates completion of the transfer |
| PSLVERR | Indicates an error in the transfer |

## 4. APB Transfer Phases

An APB transfer consists of two main phases.

### 4.1 Setup Phase

During the setup phase:

- PSEL is HIGH.
- PENABLE is LOW.
- PADDR contains the register address.
- PWRITE indicates the operation.
- PWDATA contains write data when performing a write.

The processor establishes the transfer information.

### 4.2 Access Phase

During the access phase:

- PSEL remains HIGH.
- PENABLE becomes HIGH.
- The peripheral performs the requested operation.
- PREADY indicates whether the transfer has completed.

If PREADY is LOW, the access phase continues until the peripheral is ready.

For a read operation, the peripheral provides data through PRDATA.

## 5. APB Read and Write Operations

### 5.1 Write Operation

1. Processor selects the I2C peripheral.
2. Processor provides the register address.
3. Processor sets PWRITE = 1.
4. Processor provides data through PWDATA.
5. Access phase begins.
6. Register is updated when the transfer completes.

### 5.2 Read Operation

1. Processor selects the I2C peripheral.
2. Processor provides the register address.
3. Processor sets PWRITE = 0.
4. Access phase begins.
5. Peripheral provides the requested data through PRDATA.
6. Transfer completes when PREADY = 1.

## 6. APB Integration with I2C Master Controller

The APB interface connects the processor to the internal register block of our I2C controller.

The processor uses APB to configure and control the I2C operations.

The register block stores configuration, control and status information.

The I2C controller then performs the requested communication with the external slave device.

## 7. Overall Data Flow

Processor
    |
    v
APB Interface
    |
    v
Register Block
    |
    v
I2C Master Controller
    |
    v
External I2C Slave

Received data follows the reverse path through the controller and APB interface to the processor.

## 8. Conclusion

APB provides a simple and structured interface for processor-to-peripheral communication.

In our project, it allows the processor to configure, control and monitor the I2C Master Controller through register-based read and write operations.