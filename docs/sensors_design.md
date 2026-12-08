# Member 3 sensor and cycle monitoring

The Nexys A7 demo uses these switch inputs:

| Switch | Signal |
|---|---|
| SW0 | Door closed when high |
| SW2:SW1 | Water level: 00 empty, 01 low, 10 normal, 11 high |
| SW3 | Digital overtemperature flag |
| SW4 | Motor feedback: running when high |

Inputs are synchronized to the FPGA clock and qualified for 10 ms at 100 MHz.
The door signal clears as soon as the opening reaches the synchronizer.
The two water bits are qualified together. The temperature input expects a
digital threshold signal from a comparator or simulated switch.

| Fault bit | Condition |
|---|---|
| 0 | Door opens during a timed stage |
| 1 | Fill timer expires below the normal water level |
| 2 | Either drain timer expires before the tub is empty |
| 3 | Overtemperature asserted |
| 4 | Motor feedback stays stopped during commanded spin, or running during OFF, for 3 seconds |

The fault output stays asserted until reset. An open door during the initial
door check lights the warning LED without latching a fault. Wash mode includes
intentional pauses, so the motor monitor allows missing feedback in that mode.

Use `washing_machine_top` as the design top, `sensor_manager_tb` as the
simulation top, and `constraints/nexys_a7.xdc` for board pin assignments.

## Shared top-level integration

- Member 1 takes conditioned door and water-level inputs. The demo wrapper uses
  the sensor fault to inhibit starting and advancing the FSM.
- Member 2 supplies the raw stage completion signal before it is gated with
  fault status. Qualify it with the current stage's load and pause signals as
  shown in the wrapper. Connect the monitored motor feedback signal and gate
  timer and actuator enables with `!fault`. The demo wrapper currently has
  switch inputs and a timer stub.
- Member 4 connects `warning` to the warning LED. Reset clears latched faults
  after the fault conditions have been corrected.
