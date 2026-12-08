# FPGA-Based Automatic Washing Machine Controller

FPGA-Based Automatic Washing Machine Controller with Multiple Programmes and Fault Handling, developed in Verilog HDL for the Digilent Nexys A7 board (Phase 1).

## Repository Structure

```text
.
├── README.md
├── .gitignore
├── src/
│   ├── washing_machine_top.v    # Integrated top-level board wrapper (Members 1-4)
│   ├── washing_fsm.v            # Member 1: Main 10-state FSM
│   ├── programme_controller.v   # Member 1: P1-P4 selection and stage durations
│   ├── cycle_controller.v       # Member 1: Wrapper connecting FSM and programme controller
│   ├── timer_controller.v       # Member 2: Stage countdown timer and 1 Hz tick
│   ├── motor_controller.v       # Member 2: Drum wash (CW/CCW) and spin controller
│   ├── water_controller.v       # Member 2: Water inlet valve controller
│   ├── pump_controller.v        # Member 2: Drain pump controller
│   ├── sensor_filter.v          # Member 3: Input synchronizer and stability filter
│   ├── door_sensor.v            # Member 3: Door status monitoring
│   ├── water_level_sensor.v     # Member 3: Water level monitoring
│   ├── temperature_sensor.v     # Member 3: Overtemperature monitoring
│   ├── motor_feedback.v         # Member 3: Motor operating feedback monitoring
│   ├── sensor_manager.v         # Member 3: Combined sensor manager and safety flags
│   ├── debounce.v               # Member 4: Push-button debouncer
│   ├── input_controller.v       # Member 4: User button input controller
│   ├── led_controller.v         # Member 4: Status LED controller (LED0-LED7)
│   ├── display_decoder.v        # Member 4: Seven-segment character decoder
│   └── sevenseg_controller.v    # Member 4: 8-digit multiplexed display controller
├── sim/
│   ├── washing_fsm_tb.v         # Member 1: Main FSM and programme testbench
│   ├── timer_controller_tb.v    # Member 2: Stage timing and pause testbench
│   ├── motor_controller_tb.v    # Member 2: Motor direction and spin testbench
│   ├── water_pump_tb.v          # Member 2: Water inlet and drain pump testbench
│   ├── sensor_manager_tb.v      # Member 3: Sensor and safety monitoring testbench
│   └── member4_ui_tb.v          # Member 4: Buttons, LED, and 7-segment testbench
├── constraints/
│   └── nexys_a7.xdc             # Nexys A7 pin assignments
└── docs/
    ├── architecture.md          # System block diagram and team I/O mapping
    ├── fsm_design.md            # Member 1: State diagram, transition table, and interface
    ├── actuators_design.md      # Member 2: Timing and actuator design notes
    └── sensors_design.md        # Member 3: Sensor monitoring design notes
```

## Phase 1 Team Allocation

| Member | Subsystem | Workload |
|---|---|---|
| Member 1 | Main FSM & Programme Control | 30% |
| Member 2 | Timing & Actuator Control | 30% |
| Member 3 | Sensors & Cycle Monitoring | 25% |
| Member 4 | User Interface & Display | 15% |

## Nexys A7 Board Controls and Display

- **Buttons:** `BTNC` Start/Pause, `BTNU` Programme Up, `BTND` Programme Down, `BTNR` Confirm, `BTNL` Reset
- **Switches (simulated sensors):** `SW0` Door Closed, `SW2:1` Water Level (`00` Empty, `01` Low, `10` Normal, `11` High), `SW3` Overtemperature, `SW4` Motor Running Feedback
- **LEDs:** `LED0` Machine ON, `LED1` Filling, `LED2` Washing, `LED3` Rinsing, `LED4` Draining, `LED5` Spinning, `LED6` Pause/Warning/Fault, `LED7` Complete, `LED8` Motor CW, `LED9` Motor CCW, `LED10` Motor Spin, `LED11` Water Inlet Valve, `LED12` Drain Pump
- **7-Segment Display:** Shows programme, state, and countdown (e.g., `P2 S4 030` during Wash with 30 seconds remaining, or `---` when idle)

## How to Import and Run in Vivado

1. Open Vivado and click **Create Project** -> **RTL Project** (check *Do not specify sources at this time*).
2. Place the Vivado project inside a local `vivado_proj/` folder (ignored by `.gitignore`).
3. Select the Nexys A7 FPGA part:
   - Nexys A7-100T: `xc7a100tcsg324-1`
   - Nexys A7-50T: `xc7a50tcsg324-1`
4. Click **Add Sources** (uncheck *Copy sources into project*):
   - **Design Sources**: add all `.v` files from `src/` (set `washing_machine_top` as Design Top)
   - **Simulation Sources**: add the testbenches from `sim/`
   - **Constraints**: add `constraints/nexys_a7.xdc`
5. To simulate a subsystem, right-click its testbench under *Simulation Sources* -> **Set as Top** -> **Run Behavioral Simulation**.
6. For hardware testing on Nexys A7: **Run Synthesis** -> **Run Implementation** -> **Generate Bitstream** -> **Program Device**.
