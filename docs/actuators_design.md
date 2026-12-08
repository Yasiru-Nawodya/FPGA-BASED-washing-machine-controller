# Member 2 – Timing and Actuator Control Design

## 1. Overview

Member 2 handles stage countdown timing and simulated actuator outputs driven by the main FSM (`cycle_controller.v`):

- `src/timer_controller.v` — 1-second tick generator and stage countdown timer
- `src/motor_controller.v` — washing drum rotation and spin sequence controller
- `src/water_controller.v` — water inlet valve controller with overflow and drain interlock
- `src/pump_controller.v` — drain pump controller with water-inlet interlock

## 2. Timer Design (`timer_controller.v`)

- Default `CLK_FREQ = 100_000_000` (100 MHz Nexys A7 clock -> 1 Hz `sec_tick`).
- For simulation, `CLK_FREQ` can be overridden (e.g., `CLK_FREQ = 4`) to keep waveforms short.
- Loads `stage_time` when `timer_load = 1`, counts down while `timer_en = 1`, holds count when paused (`timer_en = 0`), and asserts `timer_done = 1` when `time_remaining` reaches `0`.

Demonstration durations (Normal Wash):

| Stage | Duration |
|---|---|
| Fill | 10 s |
| Wash | 30 s |
| Drain | 10 s |
| Rinse | 20 s |
| Spin | 20 s |

## 3. Motor Sequences (`motor_controller.v`)

Driven by `motor_mode[1:0]` from Member 1 and `sec_tick` from `timer_controller`:

- **`2'b00` (OFF):** `M_STOP` — all motor outputs low.
- **`2'b01` (WASH):** `M_WASH_CW` (4 s) -> `M_WASH_STOP1` (2 s) -> `M_WASH_CCW` (4 s) -> `M_WASH_STOP2` (2 s) -> repeat.
- **`2'b10` (SPIN):** `M_SPIN_START` (2 s ramp) -> `M_SPIN_RUN` (continuous spin) -> `M_STOP` when `motor_mode` returns to OFF.

## 4. Water Inlet and Drain Pump Control

| FSM Stage | `inlet_cmd` | `drain_cmd` | `valve_open` | `pump_on` |
|---|---|---|---|---|
| `FILL` | 1 | 0 | 1 (off if `water_level == HIGH`) | 0 |
| `WASH` | 0 | 0 | 0 | 0 |
| `DRAIN` | 0 | 1 | 0 | 1 |
| Both active (safety interlock) | 1 | 1 | 0 | 0 |

## 5. Signals Connected to Other Subsystems

| Signal | Direction | Connected To | Description |
|---|---|---|---|
| `timer_load`, `timer_en`, `stage_time[7:0]` | Input | Member 1 | Countdown load, enable, and duration in seconds |
| `timer_done` | Output | Member 1 | `1` when stage countdown reaches 0 |
| `time_remaining[7:0]` | Output | Member 4 | Seconds remaining for 7-segment display |
| `motor_mode[1:0]` | Input | Member 1 | `00`=OFF, `01`=WASH, `10`=SPIN |
| `motor_cw`, `motor_ccw`, `motor_spin` | Output | Member 4 (LEDs) | Simulated drum rotation outputs |
| `motor_running` | Output | Member 3 | Motor operating status for feedback monitoring |
| `water_inlet`, `drain_pump` | Input | Member 1 | Valve and pump commands |
| `water_level[1:0]` | Input | Member 3 | `11` (HIGH) closes water inlet valve |
| `valve_open`, `pump_on` | Output | Member 4 (LEDs) | Simulated inlet valve and drain pump outputs |
