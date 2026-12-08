# FPGA-Based Automatic Washing Machine Controller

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
│   ├── cycle_controller.v       # Member 1: Wrapper connecting FSM and programme controller
│   ├── timer_controller.v       # Member 2: Stage countdown timer and 1 Hz tick
│   ├── motor_controller.v       # Member 2: Drum wash (CW/CCW) and spin controller
│   ├── water_controller.v       # Member 2: Water inlet valve controller
│   └── pump_controller.v        # Member 2: Drain pump controller
├── sim/
│   ├── washing_fsm_tb.v         # Member 1: Main FSM and programme testbench
│   ├── timer_controller_tb.v    # Member 2: Stage timing and pause testbench
│   ├── motor_controller_tb.v    # Member 2: Motor direction and spin testbench
│   └── water_pump_tb.v          # Member 2: Water inlet and drain pump testbench
├── constraints/
│   └── nexys_a7.xdc             # Nexys A7 pin assignments
└── docs/
    ├── architecture.md          # System block diagram and team I/O mapping
    ├── fsm_design.md            # Member 1: State diagram, transition table, and interface
    └── actuators_design.md      # Member 2: Timing and actuator design notes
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
