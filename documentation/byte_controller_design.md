## Day 4 – Byte Controller Implementation and Verification

### Objective
To design and simulate an I²C Byte Controller that manages 8-bit data transfers using the I²C Bit Controller.

### Features implemented
1. 8-bit data transmission (WRITE operation).
2. 8-bit data reception (READ operation).
3. MSB-first data transfer.
4. Slave ACK detection after WRITE.
5. Master ACK/NACK transmission after READ.
6. Byte transfer completion indication.

### WRITE Test
- Input data: `10110010`
- Operation: Master transmits data to the slave.
- Expected result: Slave ACK received.
- Result: WRITE test passed.

### READ Test
- Data transmitted by simulated slave: `10110101`
- Expected received data: `10110101`
- Result: READ test passed.

### Tools Used
- Verilog HDL
- Icarus Verilog
- GTKWave
- Visual Studio Code
- Ubuntu

### Conclusion
The Byte Controller was implemented and tested with a simulated slave model. The tests exercised 8-bit WRITE and READ operations and checked the received data and slave acknowledgement.


