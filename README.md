# FPGA-Based Automatic Washing Machine Controller

## Member 4: Nexys A7 user interface

Use `washing_machine_top` as the Vivado design top and add `constraints/nexys_a7.xdc`.
The centre button starts or pauses the cycle, up/down changes programmes, right
confirms, and left resets. The display reads `P2 S4 030` for programme 2,
wash state 4, and 30 seconds remaining in the current stage. LED6 indicates
pause or an open door while the controller is waiting to start.

The board wrapper currently uses switches for door and water-level inputs.
During timer integration, drive `timer_done` from the timer's completion output
and `remaining_seconds` from its live 8-bit countdown. Assert `remaining_valid` when the countdown should
be displayed. Until then, the display shows `---` for time and the FSM waits
in its first timed stage. During sensor integration, include the sensor fault
signal in `warning` to show it on LED6.

Add `sim/member4_ui_tb.v` as a simulation source and select `member4_ui_tb`
as the simulation top to check the button, LED, and display logic independently.

FPGA-Based Automatic Washing Machine Controller with Multiple Programmes and Fault Handling, developed in Verilog HDL for the Digilent Nexys A7 board (Phase 1).

## Repository Structure

```text
.
├── README.md
├── .gitignore
├── src/
│   ├── washing_machine_top.v    # Top-level board wrapper for Phase 1 integration
│   ├── washing_fsm.v            # Member 1: Main 10-state FSM
│   ├── programme_controller.v   # Member 1: P1-P4 selection and stage durations
│   └── cycle_controller.v       # Member 1: Wrapper connecting FSM and programme controller
├── sim/
│   └── washing_fsm_tb.v         # Member 1: Simulation testbench
├── constraints/
│   └── nexys_a7.xdc             # Nexys A7 pin assignments
└── docs/
    ├── architecture.md          # System block diagram and team I/O mapping
    └── fsm_design.md            # State diagram, transition table, and module interface
```

*(Modules from Members 2, 3, and 4 and the Nexys A7 `.xdc` constraints file will be added during integration.)*

## Phase 1 Team Allocation

| Member | Subsystem | Workload |
|---|---|---|
| Member 1 | Main FSM & Programme Control | 30% |
| Member 2 | Timing & Actuator Control | 30% |
| Member 3 | Sensors & Cycle Monitoring | 25% |
| Member 4 | User Interface & Display | 15% |

## How to Import and Simulate in Vivado

1. Open Vivado and click **Create Project** -> **RTL Project** (check *Do not specify sources at this time*).
2. Place the Vivado project inside a local `vivado_proj/` folder (ignored by `.gitignore`).
3. Select the Nexys A7 FPGA part:
   - Nexys A7-100T: `xc7a100tcsg324-1`
   - Nexys A7-50T: `xc7a50tcsg324-1`
4. Click **Add Sources** (uncheck *Copy sources into project*):
   - **Design Sources**: add all `.v` files from `src/`
   - **Simulation Sources**: add `sim/washing_fsm_tb.v`
   - **Constraints**: add `constraints/nexys_a7.xdc`
5. In the **Sources** window, right-click `washing_fsm_tb` under *Simulation Sources* -> **Set as Top**.
6. Click **Run Simulation -> Run Behavioral Simulation** to view the waveforms and Tcl Console output.
